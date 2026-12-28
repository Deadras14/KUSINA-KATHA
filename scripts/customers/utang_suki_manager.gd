extends Node
## Global UtangSukiManager autoload (Phase 8.7) managing:
## 1. Customer Profiles & Suki Loyalty Levels (New -> Returning -> Regular Suki -> Favorite Customer)
## 2. Utang (In-Game Credit) Ledger: eligibility, credit recording (NEVER counted as cash until repaid),
##    partial & full repayment collection, duplicate repayment guard, and toggleable credit setting.
## 3. Custom Menu Prices & Live Daily Dish Sales Stats for the 3D Menu & Sales Chalkboard.
## 4. Data-driven Filipino/Taglish dialogue database (`res://data/dialogue/customer_dialogue.json`).

signal utang_ledger_changed()
signal suki_profiles_changed()
signal menu_prices_changed()

const DIALOGUE_PATH: String = "res://data/dialogue/customer_dialogue.json"

var utang_enabled: bool = true
var restaurant_custom_name: String = "KUSINA KATHA"
var signboard_color_hex: String = "#5C2A14"

## customer_key (String) -> {"id", "name", "visits", "total_spent_centavos", "satisfaction_avg", "favorite_dish", "loyalty_level", "utang_balance_centavos", "credit_eligible"}
var customer_profiles: Dictionary = {}

## utang_records: Array[Dictionary] -> {"utang_id", "customer_id", "customer_name", "order_id", "day", "original_centavos", "paid_centavos", "remaining_centavos", "status": "UNPAID"|"PARTIAL"|"PAID"}
var utang_records: Array[Dictionary] = []
var repayment_history: Array[Dictionary] = []

## Custom menu price overrides: recipe_id (String) -> price_centavos (int)
var custom_menu_prices: Dictionary = {}
## Dish sold counts today: recipe_id (String) -> int
var daily_dish_sold_counts: Dictionary = {}

var dialogue_db: Dictionary = {}
var _next_utang_seq: int = 1
var _next_repay_seq: int = 1
var _processed_repay_keys: Dictionary = {}


func _ready() -> void:
	_load_dialogue_db()
	_seed_initial_neighborhood_profiles()
	call_deferred("_connect_payment_hooks")


func _load_dialogue_db() -> void:
	if FileAccess.file_exists(DIALOGUE_PATH):
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIALOGUE_PATH))
		if p is Dictionary:
			dialogue_db = p as Dictionary


func _connect_payment_hooks() -> void:
	if PaymentProcessor != null and not PaymentProcessor.payment_completed.is_connected(_on_payment_completed):
		PaymentProcessor.payment_completed.connect(_on_payment_completed)


func _on_payment_completed(tx: Dictionary, receipt: Dictionary) -> void:
	var cname: String = String(tx.get("customer_name", "Suki"))
	var cid: String = String(tx.get("customer_id", cname))
	var amt: int = int(tx.get("amount_due_centavos", 0))
	var fav: String = ""
	for it: Variant in receipt.get("items", []):
		if it is Dictionary:
			var rid: String = String(it.get("recipe_id", ""))
			var qty: int = int(it.get("qty", 1))
			if not rid.is_empty():
				daily_dish_sold_counts[rid] = int(daily_dish_sold_counts.get(rid, 0)) + qty
				if fav.is_empty():
					fav = String(it.get("recipe_name", rid))
	record_customer_visit(cid, cname, amt, 90.0, fav)


func _seed_initial_neighborhood_profiles() -> void:
	if not customer_profiles.is_empty():
		return
	customer_profiles["kuya_joey"] = {
		"id": "kuya_joey",
		"name": "Kuya Joey (Tanod)",
		"visits": 4,
		"total_spent_centavos": 54000,
		"satisfaction_avg": 88.0,
		"favorite_dish": "Chicken Adobo",
		"loyalty_level": "Regular Suki",
		"utang_balance_centavos": 0,
		"credit_eligible": true,
	}
	customer_profiles["ate_nena"] = {
		"id": "ate_nena",
		"name": "Ate Nena",
		"visits": 2,
		"total_spent_centavos": 24000,
		"satisfaction_avg": 85.0,
		"favorite_dish": "Sinigang na Baboy",
		"loyalty_level": "Returning Customer",
		"utang_balance_centavos": 0,
		"credit_eligible": true,
	}


func reset_state() -> void:
	customer_profiles.clear()
	utang_records.clear()
	repayment_history.clear()
	custom_menu_prices.clear()
	daily_dish_sold_counts.clear()
	_processed_repay_keys.clear()
	utang_enabled = true
	restaurant_custom_name = "KUSINA KATHA"
	_next_utang_seq = 1
	_next_repay_seq = 1
	_seed_initial_neighborhood_profiles()
	utang_ledger_changed.emit()
	suki_profiles_changed.emit()
	menu_prices_changed.emit()


# --- FILIPINO DIALOGUE ---

func pick_dialogue(category: String, dish_name: String = "", is_suki: bool = false, seed_hint: int = 1) -> String:
	var pool: Array = []
	if category == "ordering":
		var ord_dict: Dictionary = dialogue_db.get("ordering", {})
		pool = ord_dict.get("suki", []) if is_suki else ord_dict.get("default", [])
	else:
		pool = dialogue_db.get(category, [])
	if pool.is_empty():
		return "Magandang araw po!"
	var line: String = String(pool[absi(seed_hint) % pool.size()])
	return line.replace("{dish}", dish_name if not dish_name.is_empty() else "ulam")


# --- SUKI LOYALTY ---

func get_or_create_profile(customer_id: String, customer_name: String) -> Dictionary:
	var key: String = customer_id if not customer_id.is_empty() else customer_name.to_lower().replace(" ", "_")
	if not customer_profiles.has(key):
		customer_profiles[key] = {
			"id": key,
			"name": customer_name,
			"visits": 0,
			"total_spent_centavos": 0,
			"satisfaction_avg": 80.0,
			"favorite_dish": "Chicken Adobo",
			"loyalty_level": "New Customer",
			"utang_balance_centavos": 0,
			"credit_eligible": false,
		}
	return customer_profiles[key]


func record_customer_visit(customer_id: String, customer_name: String, spent_centavos: int, satisfaction: float = 85.0, favorite_dish: String = "") -> Dictionary:
	var p: Dictionary = get_or_create_profile(customer_id, customer_name)
	var visits: int = int(p["visits"]) + 1
	p["visits"] = visits
	p["total_spent_centavos"] = int(p["total_spent_centavos"]) + maxi(0, spent_centavos)
	p["satisfaction_avg"] = ((float(p["satisfaction_avg"]) * float(visits - 1)) + satisfaction) / float(visits)
	if not favorite_dish.is_empty():
		p["favorite_dish"] = favorite_dish
	p["loyalty_level"] = compute_loyalty_level(visits)
	p["credit_eligible"] = visits >= 2 and float(p["satisfaction_avg"]) >= 65.0
	suki_profiles_changed.emit()
	return p


static func compute_loyalty_level(visits: int) -> String:
	if visits >= 8: return "Favorite Customer"
	if visits >= 4: return "Regular Suki"
	if visits >= 2: return "Returning Customer"
	return "New Customer"


# --- UTANG (IN-GAME CREDIT) LEDGER ---

## Records an unpaid credit (utang) order. STRICTLY does NOT add cash to drawer or EconomyManager until repaid!
func record_utang_order(order: CustomerOrder) -> Dictionary:
	if not utang_enabled:
		return {"ok": false, "error": "UTANG_DISABLED"}
	if order == null or order.total_price_centavos <= 0:
		return {"ok": false, "error": "INVALID_ORDER"}
	for existing: Dictionary in utang_records:
		if String(existing["order_id"]) == order.order_id:
			return {"ok": false, "error": "DUPLICATE_UTANG_RECORD"}

	var prof: Dictionary = get_or_create_profile(order.customer_id, order.customer_name)
	var uid: String = "UTG-%05d" % _next_utang_seq
	_next_utang_seq += 1
	var day: int = BusinessFinance.get_business_day() if BusinessFinance != null else 1

	var rec: Dictionary = {
		"utang_id": uid,
		"customer_id": String(prof["id"]),
		"customer_name": String(prof["name"]),
		"order_id": order.order_id,
		"day": day,
		"original_centavos": order.total_price_centavos,
		"paid_centavos": 0,
		"remaining_centavos": order.total_price_centavos,
		"status": "UNPAID",
	}
	utang_records.append(rec)
	prof["utang_balance_centavos"] = int(prof["utang_balance_centavos"]) + order.total_price_centavos
	order.status = CustomerOrder.OrderStatus.PAID # Order settled via credit ledger (cash NOT received yet!)
	OrderManager.active_orders.erase(order)
	OrderManager.orders_changed.emit()
	utang_ledger_changed.emit()
	suki_profiles_changed.emit()
	return {"ok": true, "record": rec}


## Collects full or partial repayment for an existing utang record; credits EconomyManager ONLY on actual payment.
func collect_utang_repayment(utang_id: String, amount_centavos: int, repayment_key: String = "") -> Dictionary:
	if amount_centavos <= 0:
		return {"ok": false, "error": "INVALID_REPAYMENT_AMOUNT"}
	if not repayment_key.is_empty() and _processed_repay_keys.has(repayment_key):
		return {"ok": false, "error": "DUPLICATE_REPAYMENT_BLOCKED"}

	var target: Dictionary = {}
	for r: Dictionary in utang_records:
		if String(r["utang_id"]) == utang_id:
			target = r
			break
	if target.is_empty():
		return {"ok": false, "error": "UTANG_NOT_FOUND"}
	if String(target["status"]) == "PAID" or int(target["remaining_centavos"]) <= 0:
		return {"ok": false, "error": "UTANG_ALREADY_PAID"}

	var apply_amt: int = mini(amount_centavos, int(target["remaining_centavos"]))
	target["paid_centavos"] = int(target["paid_centavos"]) + apply_amt
	target["remaining_centavos"] = int(target["remaining_centavos"]) - apply_amt
	target["status"] = "PAID" if int(target["remaining_centavos"]) == 0 else "PARTIAL"

	var cid: String = String(target["customer_id"])
	if customer_profiles.has(cid):
		customer_profiles[cid]["utang_balance_centavos"] = maxi(0, int(customer_profiles[cid]["utang_balance_centavos"]) - apply_amt)

	# Credit actual cash revenue ONLY NOW when repayment is collected!
	EconomyManager.add_revenue(apply_amt, "utang_repayment_" + utang_id)
	AudioManager.play_cue(&"register_chime", &"SFX")

	var rep_id: String = "RPY-%05d" % _next_repay_seq
	_next_repay_seq += 1
	var rep_rec: Dictionary = {
		"repayment_id": rep_id,
		"utang_id": utang_id,
		"customer_name": String(target["customer_name"]),
		"amount_centavos": apply_amt,
		"remaining_after_centavos": int(target["remaining_centavos"]),
		"day": BusinessFinance.get_business_day() if BusinessFinance != null else 1,
	}
	repayment_history.append(rep_rec)
	if not repayment_key.is_empty():
		_processed_repay_keys[repayment_key] = rep_id

	utang_ledger_changed.emit()
	suki_profiles_changed.emit()
	return {"ok": true, "repayment": rep_rec, "record": target}


func get_total_outstanding_utang_centavos() -> int:
	var tot: int = 0
	for r: Dictionary in utang_records:
		tot += int(r.get("remaining_centavos", 0))
	return tot


# --- CUSTOM MENU PRICES & SALES BOARD ---

func set_menu_price(recipe_id: String, price_centavos: int) -> bool:
	if recipe_id.is_empty() or price_centavos < 500:
		return false
	custom_menu_prices[recipe_id] = price_centavos
	if CookingManager != null and CookingManager.validator != null:
		var rec: Dictionary = CookingManager.validator.get_recipe(StringName(recipe_id))
		if not rec.is_empty():
			rec["selling_price_centavos"] = price_centavos
	menu_prices_changed.emit()
	return true


func get_menu_price_centavos(recipe_id: String) -> int:
	if custom_menu_prices.has(recipe_id):
		return int(custom_menu_prices[recipe_id])
	if CookingManager != null and CookingManager.validator != null:
		var rec: Dictionary = CookingManager.validator.get_recipe(StringName(recipe_id))
		return int(rec.get("selling_price_centavos", 7500))
	return 7500


func serialize_state() -> Dictionary:
	return {
		"utang_enabled": utang_enabled,
		"restaurant_custom_name": restaurant_custom_name,
		"signboard_color_hex": signboard_color_hex,
		"customer_profiles": customer_profiles.duplicate(true),
		"utang_records": utang_records.duplicate(true),
		"repayment_history": repayment_history.duplicate(true),
		"custom_menu_prices": custom_menu_prices.duplicate(true),
		"daily_dish_sold_counts": daily_dish_sold_counts.duplicate(true),
		"next_utang_seq": _next_utang_seq,
		"next_repay_seq": _next_repay_seq,
	}


func deserialize_state(raw: Dictionary) -> void:
	utang_enabled = bool(raw.get("utang_enabled", true))
	restaurant_custom_name = String(raw.get("restaurant_custom_name", "KUSINA KATHA"))
	signboard_color_hex = String(raw.get("signboard_color_hex", "#5C2A14"))
	if raw.has("customer_profiles") and raw["customer_profiles"] is Dictionary:
		customer_profiles = (raw["customer_profiles"] as Dictionary).duplicate(true)
	utang_records.clear()
	for r: Variant in raw.get("utang_records", []):
		if r is Dictionary:
			utang_records.append(r)
	repayment_history.clear()
	for h: Variant in raw.get("repayment_history", []):
		if h is Dictionary:
			repayment_history.append(h)
	custom_menu_prices = (raw.get("custom_menu_prices", {}) as Dictionary).duplicate(true)
	for rid: String in custom_menu_prices.keys():
		set_menu_price(rid, int(custom_menu_prices[rid]))
	daily_dish_sold_counts = (raw.get("daily_dish_sold_counts", {}) as Dictionary).duplicate(true)
	_next_utang_seq = maxi(1, int(raw.get("next_utang_seq", 1)))
	_next_repay_seq = maxi(1, int(raw.get("next_repay_seq", 1)))
	utang_ledger_changed.emit()
	suki_profiles_changed.emit()
	menu_prices_changed.emit()
