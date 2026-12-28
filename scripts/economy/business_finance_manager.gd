extends Node
## Global BusinessFinance autoload orchestrating all Phase 7 Restaurant Operating Expenses,
## Utilities (Electricity, Water, LPG), Rent, Payroll, Maintenance, Operating Supplies,
## Bill Payments, Notifications, Business Upgrades, and Daily/Weekly/Monthly Profit & Loss.

signal finance_updated()
signal business_notification_added(entry: Dictionary)
signal bill_paid(bill: Dictionary)

const RATES_PATH: String = "res://data/economy/utility_rates.json"
const APPLIANCES_PATH: String = "res://data/economy/appliance_data.json"
const MAINTENANCE_PATH: String = "res://data/economy/maintenance_data.json"
const SUPPLIES_PATH: String = "res://data/economy/expense_categories.json"

var electricity: ElectricityManager = null
var water: WaterManager = null
var lpg: LPGManager = null
var rent: RentManager = null
var payroll: EmployeePayrollManager = null
var maintenance: MaintenanceManager = null
var profit_loss: ProfitLossManager = null

var difficulty_id: String = "standard" # "relaxed" | "standard" | "business_challenge"
var difficulty_profiles: Dictionary = {}

# Operating supplies inventory (dishwashing_liquid, cleaning_materials, trash_bags, paper_packaging, takeaway_containers, tissue)
var supplies: Dictionary = {} # supply_id -> Dictionary

# Billing ledger with unique bill_id keys to guarantee zero duplicate billing or double payment
var bills: Array[Dictionary] = [] # {"bill_id", "category", "period_key", "label", "amount_centavos", "due_day", "status": "UNPAID"|"PAID", "paid_on_day"}
var expense_transactions: Array[Dictionary] = []
var notifications: Array[Dictionary] = []

# Daily accumulators for accurate P&L (COGS vs OpEx — never double-counted with cash inventory purchases)
var daily_cogs_centavos: int = 0
var daily_maintenance_expense_centavos: int = 0
var daily_supplies_expense_centavos: int = 0
var _last_stove_lpg_grams: float = 11000.0
var _next_exp_seq: int = 1


func _ready() -> void:
	electricity = ElectricityManager.new()
	water = WaterManager.new()
	lpg = LPGManager.new()
	rent = RentManager.new()
	payroll = EmployeePayrollManager.new()
	maintenance = MaintenanceManager.new()
	profit_loss = ProfitLossManager.new()
	reset_business_finance()
	call_deferred("_connect_gameplay_hooks")


func _connect_gameplay_hooks() -> void:
	if CookingManager != null:
		if CookingManager.stove != null:
			_last_stove_lpg_grams = CookingManager.stove.lpg_grams_remaining
			if not CookingManager.stove.lpg_level_changed.is_connected(_on_stove_lpg_changed):
				CookingManager.stove.lpg_level_changed.connect(_on_stove_lpg_changed)
		if not CookingManager.dish_completed.is_connected(_on_dish_completed_cogs):
			CookingManager.dish_completed.connect(_on_dish_completed_cogs)


func _on_stove_lpg_changed(grams_remaining: float, _max_grams: float) -> void:
	if grams_remaining < _last_stove_lpg_grams:
		lpg.daily_consumed_grams += (_last_stove_lpg_grams - grams_remaining)
	_last_stove_lpg_grams = grams_remaining
	if lpg.is_low():
		push_notification("LPG Low", "Gasul LPG tank is below 20%%! Refill in Business Management.", "WARNING")
	finance_updated.emit()


func _on_dish_completed_cogs(result: Dictionary) -> void:
	# Recognize COGS based on consumed recipe ingredient value (~35% of menu value as fallback if unit cost is 0)
	var rid: StringName = StringName(String(result.get("recipe_id", "")))
	var rec: Dictionary = CookingManager.validator.get_recipe(rid)
	var est_cogs: int = 0
	for ing: Variant in rec.get("ingredients", []):
		if ing is Dictionary:
			var iid: StringName = StringName(String(ing.get("ingredient_id", "")))
			var qty: int = int(ing.get("qty_base", 0))
			var idata: IngredientData = InventoryManager.get_ingredient_data(iid)
			if idata != null and idata.purchase_base_qty > 0:
				est_cogs += int(round((float(qty) / float(idata.purchase_base_qty)) * float(idata.purchase_price_centavos)))
	if est_cogs <= 0:
		est_cogs = int(round(float(int(result.get("selling_price_centavos", 7500))) * 0.35))
	daily_cogs_centavos += est_cogs
	maintenance.apply_wear("gas_stove", 1.5, get_wear_multiplier())
	finance_updated.emit()


func reset_business_finance() -> void:
	var rates: Dictionary = _read_json_dict(RATES_PATH)
	var app_cfg: Dictionary = _read_json_dict(APPLIANCES_PATH)
	var maint_cfg: Dictionary = _read_json_dict(MAINTENANCE_PATH)
	var sup_cfg: Dictionary = _read_json_dict(SUPPLIES_PATH)

	difficulty_profiles = (rates.get("difficulty_profiles", {}) as Dictionary).duplicate(true)
	difficulty_id = "standard"

	electricity.load_defaults(rates, app_cfg)
	water.load_defaults(rates)
	lpg.load_defaults(rates)
	rent.load_defaults(rates)
	payroll.clear_all()
	maintenance.load_defaults(maint_cfg)
	profit_loss.clear_all()

	supplies.clear()
	for s: Variant in sup_cfg.get("supplies", []):
		if s is Dictionary:
			var sc: Dictionary = (s as Dictionary).duplicate(true)
			sc["qty"] = int(sc.get("starting_qty", 20))
			supplies[String(sc["id"])] = sc

	bills.clear()
	expense_transactions.clear()
	notifications.clear()
	daily_cogs_centavos = 0
	daily_maintenance_expense_centavos = 0
	daily_supplies_expense_centavos = 0
	_next_exp_seq = 1
	finance_updated.emit()


func get_business_day() -> int:
	if PaymentProcessor != null and PaymentProcessor.accounting != null:
		return PaymentProcessor.accounting.current_business_day
	return 1


func set_difficulty(profile_id: String) -> void:
	if difficulty_profiles.has(profile_id):
		difficulty_id = profile_id
		finance_updated.emit()


func get_utility_multiplier() -> float:
	return float(difficulty_profiles.get(difficulty_id, {}).get("utility_multiplier", 1.0))


func get_wear_multiplier() -> float:
	return float(difficulty_profiles.get(difficulty_id, {}).get("wear_multiplier", 1.0))


func get_rent_multiplier() -> float:
	return float(difficulty_profiles.get(difficulty_id, {}).get("rent_multiplier", 1.0))


## Advances utility simulation by in-game hours (called by game clock or day progression — never unbounded offline).
func advance_business_hours(hours: float) -> void:
	if hours <= 0.0:
		return
	electricity.advance_sim_hours(hours)
	if not electricity.is_appliance_on("refrigerator") or maintenance.is_broken("refrigerator"):
		push_notification("Cold Storage Alert", "Refrigerator is off or broken — chilled stock freshness will degrade faster!", "WARNING")
	finance_updated.emit()


func consume_supply(supply_id: String, qty: int = 1) -> bool:
	if qty <= 0 or not supplies.has(supply_id):
		return false
	var s: Dictionary = supplies[supply_id]
	var cur: int = int(s.get("qty", 0))
	if cur < qty:
		push_notification("Supply Depleted", "%s is out of stock! Restock in Business Management." % String(s["name"]), "WARNING")
		return false
	s["qty"] = cur - qty
	# Pro-rate consumed supply cost into daily operating expenses
	var pack_qty: int = maxi(1, int(s.get("pack_qty", 1)))
	var pack_cost: int = int(s.get("pack_cost_centavos", 5000))
	daily_supplies_expense_centavos += int(round((float(qty) / float(pack_qty)) * float(pack_cost)))
	if int(s["qty"]) <= int(s.get("low_threshold", 5)):
		push_notification("Low Supplies", "%s is running low (%d left)." % [String(s["name"]), int(s["qty"])], "INFO")
	finance_updated.emit()
	return true


func purchase_supply_pack(supply_id: String) -> Dictionary:
	if not supplies.has(supply_id):
		return {"ok": false, "error": "UNKNOWN_SUPPLY"}
	var s: Dictionary = supplies[supply_id]
	var cost: int = int(s.get("pack_cost_centavos", 5000))
	if not EconomyManager.record_expense(&"maintenance", cost):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}
	s["qty"] = int(s.get("qty", 0)) + int(s.get("pack_qty", 20))
	_record_expense_tx("supplies", "Restocked %s" % String(s["name"]), cost)
	finance_updated.emit()
	return {"ok": true, "new_qty": int(s["qty"]), "cost_centavos": cost}


func purchase_appliance_upgrade(appliance_id: String) -> Dictionary:
	var check: Dictionary = electricity.upgrade_appliance(appliance_id)
	if not bool(check.get("ok", false)):
		return check
	var cost: int = int(check["cost_centavos"])
	if not EconomyManager.record_expense(&"maintenance", cost):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}
	electricity.mark_appliance_upgraded(appliance_id)
	_record_expense_tx("upgrade", "Upgraded %s" % String(check["name"]), cost)
	push_notification("Upgrade Installed", "%s is now active and saving electricity!" % String(check["name"]), "SUCCESS")
	finance_updated.emit()
	return {"ok": true, "cost_centavos": cost}


func refill_lpg() -> Dictionary:
	var res: Dictionary = lpg.record_refill(get_business_day())
	if bool(res.get("ok", false)):
		_last_stove_lpg_grams = lpg.get_remaining_grams()
		_record_expense_tx("lpg", "11kg Gasul LPG Cylinder Refill", lpg.refill_cost_centavos)
		push_notification("LPG Refilled", "Full 11kg Gasul tank installed on stove.", "SUCCESS")
		finance_updated.emit()
	return res


func repair_equipment(equipment_id: String) -> Dictionary:
	var res: Dictionary = maintenance.repair_equipment(equipment_id, get_business_day())
	if bool(res.get("ok", false)):
		var cost: int = int(res["record"]["cost_centavos"])
		daily_maintenance_expense_centavos += cost
		_record_expense_tx("maintenance", "Repaired %s" % String(res["record"]["name"]), cost)
		finance_updated.emit()
	return res


## Generates a unique bill for a category & billing period (never duplicates the same period!).
func generate_bill_for_period(category: String, period_key: String, label: String, amount_centavos: int, due_day: int) -> Dictionary:
	if amount_centavos <= 0:
		return {"ok": false, "error": "ZERO_AMOUNT"}
	var bill_id: String = "%s_%s" % [category.to_upper(), period_key]
	for b: Dictionary in bills:
		if String(b["bill_id"]) == bill_id:
			return {"ok": false, "error": "DUPLICATE_BILLING_PERIOD", "bill": b}
	var new_bill: Dictionary = {
		"bill_id": bill_id,
		"category": category,
		"period_key": period_key,
		"label": label,
		"amount_centavos": amount_centavos,
		"due_day": due_day,
		"status": "UNPAID",
		"paid_on_day": 0,
	}
	bills.append(new_bill)
	push_notification("Bill Statement Ready", "%s (%s) due Day %d." % [label, PesoMoney.format_php(amount_centavos, true), due_day], "INFO")
	finance_updated.emit()
	return {"ok": true, "bill": new_bill}


func generate_period_utility_and_rent_bills(period_key: String = "") -> void:
	var day: int = get_business_day()
	var pkey: String = period_key if not period_key.is_empty() else ("M%02d" % rent.get_month_for_day(day))
	var elec_cost: int = electricity.get_period_cost_centavos(get_utility_multiplier())
	if elec_cost > 0:
		generate_bill_for_period("electricity", pkey, "Electricity Bill (%s)" % pkey, elec_cost, day + 5)
	var water_cost: int = water.get_period_cost_centavos(get_utility_multiplier())
	if water_cost > 0:
		generate_bill_for_period("water", pkey, "Water Utility Bill (%s)" % pkey, water_cost, day + 5)
	var month_idx: int = rent.get_month_for_day(day)
	if not rent.is_month_paid(month_idx):
		generate_bill_for_period("rent", "M%02d" % month_idx, "Karinderya Stall Rent (Month %d)" % month_idx, rent.get_effective_monthly_rent(get_rent_multiplier()), rent.get_next_due_day(day))
	var payroll_due: int = payroll.get_period_payroll_due_centavos()
	if payroll_due > 0 and not payroll.is_period_paid(pkey):
		generate_bill_for_period("payroll", pkey, "Employee Payroll (%s)" % pkey, payroll_due, day + 2)


func pay_bill(bill_id: String) -> Dictionary:
	var target: Dictionary = {}
	for b: Dictionary in bills:
		if String(b["bill_id"]) == bill_id:
			target = b
			break
	if target.is_empty():
		return {"ok": false, "error": "BILL_NOT_FOUND"}
	if String(target["status"]) == "PAID":
		return {"ok": false, "error": "BILL_ALREADY_PAID"}

	var amt: int = int(target["amount_centavos"])
	var cat: String = String(target["category"])
	var exp_cat: StringName = &"salaries" if cat == "payroll" else StringName(cat)
	if not EconomyManager.record_expense(exp_cat, amt):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}

	target["status"] = "PAID"
	target["paid_on_day"] = get_business_day()

	if cat == "rent":
		var m_idx: int = rent.get_month_for_day(get_business_day())
		rent.mark_month_paid(m_idx, amt, get_business_day())
	elif cat == "payroll":
		payroll.mark_payroll_paid(String(target["period_key"]), amt, get_business_day())
	elif cat == "electricity":
		electricity.period_kwh = 0.0
	elif cat == "water":
		water.period_liters = 0.0
		water.water_supply_active = true

	_record_expense_tx(cat, "Paid %s" % String(target["label"]), amt)
	AudioManager.play_cue(&"register_chime", &"SFX")
	bill_paid.emit(target)
	finance_updated.emit()
	return {"ok": true, "bill": target}


func get_total_outstanding_bills_centavos() -> int:
	var total: int = 0
	for b: Dictionary in bills:
		if String(b["status"]) == "UNPAID":
			total += int(b["amount_centavos"])
	return total


func build_current_daily_pl() -> Dictionary:
	var day: int = get_business_day()
	var sales_sum: Dictionary = PaymentProcessor.accounting.build_daily_summary(PaymentProcessor.ledger, PaymentProcessor.drawer)
	return profit_loss.build_daily_report(
		day,
		int(sales_sum.get("cash_sales_centavos", 0)),
		int(sales_sum.get("digital_sales_centavos", 0)),
		daily_cogs_centavos,
		electricity.get_daily_cost_centavos(get_utility_multiplier()),
		water.get_daily_cost_centavos(get_utility_multiplier()),
		lpg.get_daily_lpg_expense_centavos(),
		rent.get_daily_rent_allocation_centavos(get_rent_multiplier()),
		payroll.get_total_daily_payroll_centavos(),
		daily_maintenance_expense_centavos,
		daily_supplies_expense_centavos
	)


func build_weekly_pl() -> Dictionary:
	return profit_loss.build_rollup_report("WEEKLY", 7, build_current_daily_pl())


func build_monthly_pl() -> Dictionary:
	return profit_loss.build_rollup_report("MONTHLY", 30, build_current_daily_pl())


func finalize_business_day() -> Dictionary:
	var pl: Dictionary = build_current_daily_pl()
	profit_loss.archive_daily_report(pl)
	maintenance.apply_daily_wear(get_wear_multiplier())
	electricity.reset_daily_meter()
	water.reset_daily_meter()
	lpg.daily_consumed_grams = 0.0
	daily_cogs_centavos = 0
	daily_maintenance_expense_centavos = 0
	daily_supplies_expense_centavos = 0
	if not bool(pl["profitable"]):
		push_notification("Operating Loss", "Day %d ended at a net loss of %s." % [int(pl["business_day"]), PesoMoney.format_php(int(pl["net_profit_centavos"]), true)], "WARNING")
	finance_updated.emit()
	return pl


func get_inventory_asset_value_centavos() -> int:
	if InventoryManager == null:
		return 0
	var val: int = 0
	for s: InventorySlot in InventoryManager.slots:
		var idata: IngredientData = InventoryManager.get_ingredient_data(s.ingredient_id)
		if idata != null and idata.purchase_base_qty > 0:
			val += int(round((float(s.quantity_base) / float(idata.purchase_base_qty)) * float(s.unit_cost_centavos)))
	return val


func push_notification(title: String, message: String, severity: String = "INFO") -> void:
	var entry: Dictionary = {
		"day": get_business_day(),
		"title": title,
		"message": message,
		"severity": severity,
	}
	notifications.append(entry)
	if notifications.size() > 40:
		notifications.pop_front()
	business_notification_added.emit(entry)


func _record_expense_tx(category: String, description: String, amount_centavos: int) -> void:
	expense_transactions.append({
		"expense_id": "EXP-%05d" % _next_exp_seq,
		"day": get_business_day(),
		"category": category,
		"description": description,
		"amount_centavos": amount_centavos,
		"timestamp_unix": int(Time.get_unix_time_from_system()),
	})
	_next_exp_seq += 1


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func serialize_state() -> Dictionary:
	return {
		"difficulty_id": difficulty_id,
		"electricity": electricity.serialize_state(),
		"water": water.serialize_state(),
		"lpg": lpg.serialize_state(),
		"rent": rent.serialize_state(),
		"payroll": payroll.serialize_state(),
		"maintenance": maintenance.serialize_state(),
		"profit_loss": profit_loss.serialize_state(),
		"supplies": supplies.duplicate(true),
		"bills": bills.duplicate(true),
		"expense_transactions": expense_transactions.duplicate(true),
		"notifications": notifications.duplicate(true),
		"daily_cogs_centavos": daily_cogs_centavos,
		"daily_maintenance_expense_centavos": daily_maintenance_expense_centavos,
		"daily_supplies_expense_centavos": daily_supplies_expense_centavos,
		"next_exp_seq": _next_exp_seq,
	}


func deserialize_state(raw: Dictionary) -> void:
	difficulty_id = String(raw.get("difficulty_id", "standard"))
	electricity.deserialize_state(raw.get("electricity", {}))
	water.deserialize_state(raw.get("water", {}))
	lpg.deserialize_state(raw.get("lpg", {}))
	rent.deserialize_state(raw.get("rent", {}))
	payroll.deserialize_state(raw.get("payroll", {}))
	maintenance.deserialize_state(raw.get("maintenance", {}))
	profit_loss.deserialize_state(raw.get("profit_loss", {}))
	if raw.has("supplies") and raw["supplies"] is Dictionary:
		supplies = (raw["supplies"] as Dictionary).duplicate(true)
	bills.clear()
	for b: Variant in raw.get("bills", []):
		if b is Dictionary:
			bills.append(b)
	expense_transactions.clear()
	for e: Variant in raw.get("expense_transactions", []):
		if e is Dictionary:
			expense_transactions.append(e)
	notifications.clear()
	for n: Variant in raw.get("notifications", []):
		if n is Dictionary:
			notifications.append(n)
	daily_cogs_centavos = maxi(0, int(raw.get("daily_cogs_centavos", 0)))
	daily_maintenance_expense_centavos = maxi(0, int(raw.get("daily_maintenance_expense_centavos", 0)))
	daily_supplies_expense_centavos = maxi(0, int(raw.get("daily_supplies_expense_centavos", 0)))
	_next_exp_seq = maxi(1, int(raw.get("next_exp_seq", 1)))
	_last_stove_lpg_grams = lpg.get_remaining_grams()
	finance_updated.emit()
