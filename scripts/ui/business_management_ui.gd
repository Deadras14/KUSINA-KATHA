class_name BusinessManagementUI
extends Control
## Unified 9-Tab Karinderya Business Management, Utilities, Expenses & Profit/Loss Dashboard (Phase 7).

signal business_closed()

const TABS: PackedStringArray = [
	"Overview", "Electricity", "Water", "LPG", "Rent", "Payroll", "Maintenance", "Supplies", "P&L & Bills"
]

@onready var lbl_header_balance: Label = %LblHeaderBalance
@onready var btn_difficulty: Button = %BtnDifficulty
@onready var btn_close: Button = %BtnClose
@onready var tab_bar: HBoxContainer = %TabBar
@onready var content_box: VBoxContainer = %ContentBox
@onready var lbl_status: Label = %LblStatus

var active_tab: String = "Overview"
var _pl_period: String = "DAILY" # DAILY | WEEKLY | MONTHLY


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(close_dashboard)
	if btn_difficulty != null:
		btn_difficulty.pressed.connect(_on_cycle_difficulty)
	_build_tab_buttons()
	if BusinessFinance != null:
		BusinessFinance.finance_updated.connect(_refresh_if_visible)


func open_dashboard(tab_name: String = "Overview") -> void:
	visible = true
	if TABS.has(tab_name):
		active_tab = tab_name
	refresh_ui()


func close_dashboard() -> void:
	visible = false
	business_closed.emit()


func _refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func _build_tab_buttons() -> void:
	if tab_bar == null:
		return
	for c: Node in tab_bar.get_children():
		c.queue_free()
	for t: String in TABS:
		var b: Button = Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(108, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			active_tab = t
			refresh_ui()
		)
		tab_bar.add_child(b)


func refresh_ui() -> void:
	if BusinessFinance == null or content_box == null:
		return
	if lbl_header_balance != null:
		lbl_header_balance.text = "Balance: %s   |   Drawer: %s   |   Day %d" % [
			PesoMoney.format_php(EconomyManager.wallet_centavos, true),
			PesoMoney.format_php(PaymentProcessor.drawer.get_total_centavos(), true),
			BusinessFinance.get_business_day(),
		]
	if btn_difficulty != null:
		var prof: Dictionary = BusinessFinance.difficulty_profiles.get(BusinessFinance.difficulty_id, {})
		btn_difficulty.text = "Difficulty: %s" % String(prof.get("label", "Standard"))

	for c: Node in content_box.get_children():
		c.queue_free()

	match active_tab:
		"Overview": _render_overview()
		"Electricity": _render_electricity()
		"Water": _render_water()
		"LPG": _render_lpg()
		"Rent": _render_rent()
		"Payroll": _render_payroll()
		"Maintenance": _render_maintenance()
		"Supplies": _render_supplies()
		"P&L & Bills": _render_pl_and_bills()


func _add_heading(text_val: String) -> void:
	var l: Label = Label.new()
	l.text = text_val
	l.add_theme_color_override("font_color", Color(0.42, 0.18, 0.08, 1))
	l.add_theme_font_size_override("font_size", 18)
	content_box.add_child(l)


func _add_body(text_val: String, col: Color = Color(0.20, 0.16, 0.12, 1)) -> void:
	var l: Label = Label.new()
	l.text = text_val
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", 15)
	content_box.add_child(l)


func _render_overview() -> void:
	var pl: Dictionary = BusinessFinance.build_current_daily_pl()
	var outstanding: int = BusinessFinance.get_total_outstanding_bills_centavos()
	var inv_val: int = BusinessFinance.get_inventory_asset_value_centavos()
	var net_p: int = int(pl["net_profit_centavos"])

	_add_heading("KARINDERYA FINANCIAL OVERVIEW (DAY %d)" % BusinessFinance.get_business_day())
	_add_body(
		("Restaurant Cash Balance : %s\n"
		+ "Cash Drawer (Kaha)      : %s\n"
		+ "Inventory Asset Value   : %s\n"
		+ "Outstanding Unpaid Bills: %s\n\n"
		+ "Today's Gross Revenue   : %s  (Cash: %s | Digital: %s)\n"
		+ "Today's Ingredient COGS : %s\n"
		+ "Today's Operating Exp.  : %s  (Elec: %s | Water: %s | LPG: %s | Rent Alloc: %s)\n"
		+ "Today's Net Result      : %s (%s)") % [
			PesoMoney.format_php(EconomyManager.wallet_centavos, true),
			PesoMoney.format_php(PaymentProcessor.drawer.get_total_centavos(), true),
			PesoMoney.format_php(inv_val, true),
			PesoMoney.format_php(outstanding, true),
			PesoMoney.format_php(int(pl["revenue_centavos"]), true),
			PesoMoney.format_php(int(pl["cash_sales_centavos"]), true),
			PesoMoney.format_php(int(pl["digital_sales_centavos"]), true),
			PesoMoney.format_php(int(pl["cogs_centavos"]), true),
			PesoMoney.format_php(int(pl["total_opex_centavos"]), true),
			PesoMoney.format_php(int(pl["electricity_centavos"]), true),
			PesoMoney.format_php(int(pl["water_centavos"]), true),
			PesoMoney.format_php(int(pl["lpg_centavos"]), true),
			PesoMoney.format_php(int(pl["rent_allocation_centavos"]), true),
			PesoMoney.format_php(net_p, true),
			"PROFITABLE" if net_p >= 0 else "OPERATING AT A LOSS",
		],
		Color(0.14, 0.42, 0.20, 1) if net_p >= 0 else Color(0.72, 0.18, 0.14, 1)
	)

	var btn_gen: Button = Button.new()
	btn_gen.text = "Generate Current Period Utility & Rent Statements"
	btn_gen.custom_minimum_size = Vector2(0, 44)
	btn_gen.pressed.connect(func() -> void:
		AudioManager.play_ui_tap()
		BusinessFinance.generate_period_utility_and_rent_bills()
		_set_status("Generated utility & rent billing statements for current period.")
		refresh_ui()
	)
	content_box.add_child(btn_gen)

	_add_heading("RECENT BUSINESS NOTIFICATIONS")
	if BusinessFinance.notifications.is_empty():
		_add_body("No business alerts yet. Keep your Karinderya running smoothly!")
	else:
		var start_i: int = maxi(0, BusinessFinance.notifications.size() - 5)
		for i: int in range(BusinessFinance.notifications.size() - 1, start_i - 1, -1):
			var n: Dictionary = BusinessFinance.notifications[i]
			_add_body("[Day %d • %s] %s — %s" % [int(n["day"]), String(n["severity"]), String(n["title"]), String(n["message"])])


func _render_electricity() -> void:
	var elec: ElectricityManager = BusinessFinance.electricity
	var mult: float = BusinessFinance.get_utility_multiplier()
	_add_heading("ELECTRICITY USAGE & APPLIANCE MANAGEMENT")
	_add_body("Tariff: %s / kWh  |  Today: %.3f kWh (%s)  |  Billing Period: %.3f kWh (%s)" % [
		PesoMoney.format_php(elec.tariff_centavos_per_kwh, true),
		elec.daily_kwh,
		PesoMoney.format_php(elec.get_daily_cost_centavos(mult), true),
		elec.period_kwh,
		PesoMoney.format_php(elec.get_period_cost_centavos(mult), true),
	])

	for aid: String in elec.appliances.keys():
		var a: Dictionary = elec.appliances[aid]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var watts: float = float(a.get("upgrade_watts", a["watts"])) if bool(a.get("upgraded", false)) else float(a["watts"])
		lbl.text = "%s — %.0f W  |  Used: %.3f kWh  |  %s" % [
			String(a["name"]), watts, float(a.get("kwh_used", 0.0)), "UPGRADED" if bool(a.get("upgraded", false)) else "Standard"
		]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
		row.add_child(lbl)

		var btn_tog: Button = Button.new()
		btn_tog.custom_minimum_size = Vector2(90, 38)
		btn_tog.text = "ON" if bool(a.get("is_on", false)) else "OFF"
		btn_tog.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			elec.set_appliance_on(aid, not bool(a.get("is_on", false)))
			_set_status("%s turned %s." % [String(a["name"]), "ON" if elec.is_appliance_on(aid) else "OFF"])
			refresh_ui()
		)
		row.add_child(btn_tog)

		if not bool(a.get("upgraded", false)):
			var btn_up: Button = Button.new()
			btn_up.custom_minimum_size = Vector2(170, 38)
			btn_up.text = "Upgrade (%s)" % PesoMoney.format_php(int(a.get("upgrade_cost_centavos", 100000)), false)
			btn_up.pressed.connect(func() -> void:
				var res: Dictionary = BusinessFinance.purchase_appliance_upgrade(aid)
				_set_status("Upgraded %s!" % String(a["name"]) if bool(res.get("ok", false)) else String(res.get("error", "Failed")))
				refresh_ui()
			)
			row.add_child(btn_up)
		content_box.add_child(row)


func _render_water() -> void:
	var w: WaterManager = BusinessFinance.water
	var mult: float = BusinessFinance.get_utility_multiplier()
	_add_heading("WATER CONSUMPTION & BILLING")
	_add_body("Tariff: %s / m³ (1,000 L)  |  Supply Status: %s\nToday: %.1f L (%s)  |  Billing Period: %.1f L (%s)" % [
		PesoMoney.format_php(w.tariff_centavos_per_m3, true),
		"ACTIVE" if w.water_supply_active else "SUSPENDED (Pay Water Bill)",
		w.daily_liters,
		PesoMoney.format_php(w.get_daily_cost_centavos(mult), true),
		w.period_liters,
		PesoMoney.format_php(w.get_period_cost_centavos(mult), true),
	])
	for act: String in w.action_liters.keys():
		_add_body("• %s: %.1f L per action" % [act.capitalize(), float(w.action_liters[act])])


func _render_lpg() -> void:
	var lpg_m: LPGManager = BusinessFinance.lpg
	_add_heading("GASUL 11KG LPG CYLINDER MANAGEMENT")
	_add_body("Remaining LPG: %.0f g / %.0f g (%.1f%%)\nEstimated Remaining Cooking Time: %.1f min\nConsumed Today: %.0f g (%s pro-rated)\nRefill Cost (11kg): %s" % [
		lpg_m.get_remaining_grams(),
		LPGManager.MAX_LPG_GRAMS,
		lpg_m.get_ratio() * 100.0,
		lpg_m.get_estimated_remaining_minutes(),
		lpg_m.daily_consumed_grams,
		PesoMoney.format_php(lpg_m.get_daily_lpg_expense_centavos(), true),
		PesoMoney.format_php(lpg_m.refill_cost_centavos, true),
	])
	var btn_refill: Button = Button.new()
	btn_refill.custom_minimum_size = Vector2(260, 46)
	btn_refill.text = "Order 11kg LPG Refill (%s)" % PesoMoney.format_php(lpg_m.refill_cost_centavos, true)
	btn_refill.pressed.connect(func() -> void:
		var res: Dictionary = BusinessFinance.refill_lpg()
		_set_status("11kg Gasul LPG tank refilled!" if bool(res.get("ok", false)) else "Insufficient funds for LPG refill.")
		refresh_ui()
	)
	content_box.add_child(btn_refill)


func _render_rent() -> void:
	var r: RentManager = BusinessFinance.rent
	var day: int = BusinessFinance.get_business_day()
	var mult: float = BusinessFinance.get_rent_multiplier()
	_add_heading("KARINDERYA STALL RENT & PROPERTY MANAGEMENT")
	_add_body("Monthly Stall Rent: %s  |  Daily Accrual Allocation: %s\nCurrent Month: Month %d  |  Next Due Day: Day %d\nOutstanding Rent: %s" % [
		PesoMoney.format_php(r.get_effective_monthly_rent(mult), true),
		PesoMoney.format_php(r.get_daily_rent_allocation_centavos(mult), true),
		r.get_month_for_day(day),
		r.get_next_due_day(day),
		PesoMoney.format_php(r.get_outstanding_rent_centavos(day, mult), true),
	])


func _render_payroll() -> void:
	var p: EmployeePayrollManager = BusinessFinance.payroll
	_add_heading("HIRED EMPLOYEE WAGES & PAYROLL")
	_add_body("Hired Staff: %d  |  Daily Payroll: %s  |  Current Period Due: %s" % [
		p.hired_employees.size(),
		PesoMoney.format_php(p.get_total_daily_payroll_centavos(), true),
		PesoMoney.format_php(p.get_period_payroll_due_centavos(), true),
	])
	if p.hired_employees.is_empty():
		_add_body("No employees currently hired (zero payroll charged).")
	else:
		for eid: String in p.hired_employees.keys():
			var e: Dictionary = p.hired_employees[eid]
			_add_body("• %s (%s) — %s/day • Days worked: %d" % [
				String(e["name"]), String(e["role"]), PesoMoney.format_php(int(e["daily_wage_centavos"]), true), int(e["days_worked_in_period"])
			])
	var btn_hire: Button = Button.new()
	btn_hire.custom_minimum_size = Vector2(260, 42)
	btn_hire.text = "Hire Kitchen Assistant (₱550/day)"
	btn_hire.disabled = p.hired_employees.has("emp_helper_1")
	btn_hire.pressed.connect(func() -> void:
		p.hire_employee("emp_helper_1", "Kuya Jun", "Kitchen Assistant", 55000)
		_set_status("Hired Kuya Jun (Kitchen Assistant, ₱550/day).")
		refresh_ui()
	)
	content_box.add_child(btn_hire)


func _render_maintenance() -> void:
	var m: MaintenanceManager = BusinessFinance.maintenance
	_add_heading("EQUIPMENT MAINTENANCE & REPAIRS")
	for eid: String in m.equipment.keys():
		var eq: Dictionary = m.equipment[eid]
		var cond: float = m.get_condition(eid)
		var cost: int = m.get_repair_cost_centavos(eid)
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — %.0f%% (%s)" % [String(eq["name"]), cond, m.get_condition_label(eid)]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
		row.add_child(lbl)
		var btn_rep: Button = Button.new()
		btn_rep.custom_minimum_size = Vector2(180, 38)
		btn_rep.text = "Repair (%s)" % PesoMoney.format_php(cost, false) if cost > 0 else "Excellent"
		btn_rep.disabled = (cost <= 0)
		btn_rep.pressed.connect(func() -> void:
			var res: Dictionary = BusinessFinance.repair_equipment(eid)
			_set_status("Repaired %s!" % String(eq["name"]) if bool(res.get("ok", false)) else String(res.get("error", "Cannot repair")))
			refresh_ui()
		)
		row.add_child(btn_rep)
		content_box.add_child(row)


func _render_supplies() -> void:
	_add_heading("CLEANING & PACKAGING OPERATING SUPPLIES")
	for sid: String in BusinessFinance.supplies.keys():
		var s: Dictionary = BusinessFinance.supplies[sid]
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — %d %s in stock" % [String(s["name"]), int(s["qty"]), String(s["unit"])]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
		row.add_child(lbl)
		var btn_buy: Button = Button.new()
		btn_buy.custom_minimum_size = Vector2(190, 38)
		btn_buy.text = "Restock +%d (%s)" % [int(s["pack_qty"]), PesoMoney.format_php(int(s["pack_cost_centavos"]), false)]
		btn_buy.pressed.connect(func() -> void:
			var res: Dictionary = BusinessFinance.purchase_supply_pack(sid)
			_set_status("Restocked %s!" % String(s["name"]) if bool(res.get("ok", false)) else "Insufficient funds.")
			refresh_ui()
		)
		row.add_child(btn_buy)
		content_box.add_child(row)


func _render_pl_and_bills() -> void:
	_add_heading("PROFIT & LOSS STATEMENT (%s) & BILL PAYMENTS" % _pl_period)
	var period_row: HBoxContainer = HBoxContainer.new()
	for pmode: String in ["DAILY", "WEEKLY", "MONTHLY"]:
		var b: Button = Button.new()
		b.text = pmode
		b.custom_minimum_size = Vector2(110, 36)
		b.pressed.connect(func() -> void:
			_pl_period = pmode
			refresh_ui()
		)
		period_row.add_child(b)
	content_box.add_child(period_row)

	var pl: Dictionary = BusinessFinance.build_current_daily_pl() if _pl_period == "DAILY" else (BusinessFinance.build_weekly_pl() if _pl_period == "WEEKLY" else BusinessFinance.build_monthly_pl())
	_add_body(
		("Revenue                : %s\n"
		+ "Cost of Goods Sold     : -%s\n"
		+ "Gross Profit           : %s\n"
		+ "Electricity            : -%s\n"
		+ "Water                  : -%s\n"
		+ "LPG                    : -%s\n"
		+ "Rent Allocation        : -%s\n"
		+ "Payroll                : -%s\n"
		+ "Maintenance & Supplies : -%s\n"
		+ "NET OPERATING PROFIT   : %s") % [
			PesoMoney.format_php(int(pl["revenue_centavos"]), true),
			PesoMoney.format_php(int(pl["cogs_centavos"]), true),
			PesoMoney.format_php(int(pl["gross_profit_centavos"]), true),
			PesoMoney.format_php(int(pl["electricity_centavos"]), true),
			PesoMoney.format_php(int(pl["water_centavos"]), true),
			PesoMoney.format_php(int(pl["lpg_centavos"]), true),
			PesoMoney.format_php(int(pl["rent_allocation_centavos"]), true),
			PesoMoney.format_php(int(pl["payroll_centavos"]), true),
			PesoMoney.format_php(int(pl["maintenance_centavos"]) + int(pl["supplies_centavos"]), true),
			PesoMoney.format_php(int(pl["net_profit_centavos"]), true),
		]
	)

	_add_heading("OUTSTANDING & PAID BILLS")
	if BusinessFinance.bills.is_empty():
		_add_body("No utility or rent bills generated yet.")
	else:
		for b: Dictionary in BusinessFinance.bills:
			var row: HBoxContainer = HBoxContainer.new()
			var lbl: Label = Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s — %s  [%s]" % [String(b["label"]), PesoMoney.format_php(int(b["amount_centavos"]), true), String(b["status"])]
			lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
			row.add_child(lbl)
			if String(b["status"]) == "UNPAID":
				var bid: String = String(b["bill_id"])
				var btn_pay: Button = Button.new()
				btn_pay.custom_minimum_size = Vector2(130, 38)
				btn_pay.text = "Pay Bill"
				btn_pay.pressed.connect(func() -> void:
					var res: Dictionary = BusinessFinance.pay_bill(bid)
					_set_status("Paid %s!" % String(b["label"]) if bool(res.get("ok", false)) else String(res.get("error", "Cannot pay")))
					refresh_ui()
				)
				row.add_child(btn_pay)
			content_box.add_child(row)


func _on_cycle_difficulty() -> void:
	AudioManager.play_ui_tap()
	var order: Array[String] = ["relaxed", "standard", "business_challenge"]
	var idx: int = (order.find(BusinessFinance.difficulty_id) + 1) % order.size()
	BusinessFinance.set_difficulty(order[idx])
	refresh_ui()


func _set_status(msg: String) -> void:
	if lbl_status != null:
		lbl_status.text = msg
