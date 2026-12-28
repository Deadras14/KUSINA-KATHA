extends Node
## Global OrderManager autoload connecting Menu/Food Display stock, Phase 4 Cooking, Customer AI,
## Satisfaction Scoring (0-100), Reputation, Loyalty, Payment Handoff, and Save v4 persistence.

signal menu_stock_changed()
signal orders_changed()
signal order_created(order: CustomerOrder)
signal order_ready(order: CustomerOrder)
signal order_served(order: CustomerOrder)
signal customer_satisfaction_recorded(customer_name: String, score: int, category: String, comment: String)

## Live servings currently stocked in Food_Display_Cabinet: recipe_id (String) -> {"servings": int, "quality": int}
var display_menu_stock: Dictionary = {}
var configured_menu_recipes: PackedStringArray = [
	"chicken_adobo", "steamed_white_rice", "sinigang_na_baboy",
	"fried_chicken", "lumpiang_shanghai", "tortang_talong",
	"pork_adobo", "pork_menudo", "pancit_bihon", "tinolang_manok",
]

var active_orders: Array[CustomerOrder] = []
var completed_orders_history: Array[Dictionary] = []

# Persistent Reputation & Loyalty Stats (Saved in SaveManager v4)
var restaurant_reputation: float = 65.0 # 0..100
var customer_loyalty: Dictionary = {} # customer_name -> int (visit count / loyalty points)
var total_customers_served: int = 0
var total_customers_lost: int = 0
var average_satisfaction: float = 80.0

var _next_order_seq: int = 1


func _ready() -> void:
	if CookingManager != null:
		CookingManager.dish_completed.connect(_on_cooking_dish_completed)


func _on_cooking_dish_completed(result: Dictionary) -> void:
	if not bool(result.get("sellable", false)):
		return
	var rid: String = String(result.get("recipe_id", ""))
	var servings: int = int(result.get("servings", 6))
	var qual: int = int(result.get("score", 80))
	add_cooked_servings_to_display(StringName(rid), servings, qual)


func add_cooked_servings_to_display(recipe_id: StringName, servings: int, quality_score: int) -> void:
	if servings <= 0:
		return
	var key: String = String(recipe_id)
	var cur: Dictionary = display_menu_stock.get(key, {"servings": 0, "quality": quality_score})
	cur["servings"] = int(cur.get("servings", 0)) + servings
	cur["quality"] = quality_score
	display_menu_stock[key] = cur
	if not configured_menu_recipes.has(key):
		configured_menu_recipes.append(key)
	menu_stock_changed.emit()
	_check_pending_kitchen_orders()


func get_display_servings(recipe_id: StringName) -> int:
	return int(display_menu_stock.get(String(recipe_id), {}).get("servings", 0))


func get_available_orderable_recipes() -> Array[String]:
	var available: Array[String] = []
	for rid: String in configured_menu_recipes:
		if not CookingManager.unlocked_recipes.has(rid):
			continue
		# Orderable ONLY if stocked in display OR cookable from real Phase 3 inventory!
		if get_display_servings(StringName(rid)) > 0:
			available.append(rid)
		elif bool(CookingManager.validator.check_inventory_availability(StringName(rid)).get("ok", false)):
			available.append(rid)
	return available


func create_order_for_customer(customer_id: String, customer_name: String, archetype_id: StringName, force_recipe_id: StringName = &"") -> CustomerOrder:
	# Prevent duplicate active orders for the same customer
	for existing: CustomerOrder in active_orders:
		if existing.customer_id == customer_id and existing.status not in [CustomerOrder.OrderStatus.PAID, CustomerOrder.OrderStatus.CANCELLED]:
			return existing

	var orderable: Array[String] = get_available_orderable_recipes()
	if orderable.is_empty():
		return null

	var arch: Dictionary = CustomerArchetypeDB.get_archetype(archetype_id)
	var chosen_rid: String = ""
	if not String(force_recipe_id).is_empty() and orderable.has(String(force_recipe_id)):
		chosen_rid = String(force_recipe_id)
	else:
		# Pick first preferred recipe that is actually available & within budget
		var prefs: Array = arch.get("preferred_recipes", [])
		var max_budget: int = int(arch.get("budget_max", 20000))
		for p: Variant in prefs:
			var ps: String = String(p)
			if orderable.has(ps):
				var rec_p: Dictionary = CookingManager.validator.get_recipe(StringName(ps))
				if int(rec_p.get("selling_price_centavos", 7500)) <= max_budget:
					chosen_rid = ps
					break
		if chosen_rid.is_empty():
			chosen_rid = orderable[_next_order_seq % orderable.size()]

	var rec: Dictionary = CookingManager.validator.get_recipe(StringName(chosen_rid))
	if rec.is_empty():
		return null

	var order: CustomerOrder = CustomerOrder.new()
	order.order_id = "ORD-%05d" % _next_order_seq
	_next_order_seq += 1
	order.customer_id = customer_id
	order.customer_name = customer_name
	order.archetype_id = archetype_id
	order.creation_sim_hour = InventoryManager.sim_hours_elapsed
	order.estimated_prep_sec = float(rec.get("cook_duration_sec", 16.0))

	var unit_price: int = int(rec.get("selling_price_centavos", 7500))
	order.food_items = [{
		"recipe_id": chosen_rid,
		"recipe_name": String(rec.get("recipe_name", chosen_rid)),
		"qty": 1,
		"unit_price_centavos": unit_price,
	}]
	order.total_price_centavos = unit_price

	# Optionally add Steamed White Rice if main viand & rice is available
	if bool(rec.get("requires_rice_on_plate", false)) and chosen_rid != "steamed_white_rice" and orderable.has("steamed_white_rice"):
		var rice_rec: Dictionary = CookingManager.validator.get_recipe(&"steamed_white_rice")
		var rice_price: int = int(rice_rec.get("selling_price_centavos", 1500))
		order.food_items.append({
			"recipe_id": "steamed_white_rice",
			"recipe_name": "Steamed White Rice",
			"qty": 1,
			"unit_price_centavos": rice_price,
		})
		order.total_price_centavos += rice_price

	var takeaway_chance: float = float(arch.get("takeaway_chance", 0.25))
	order.order_type = CustomerOrder.OrderType.TAKEAWAY if (takeaway_chance >= 0.99 or (_next_order_seq % 4 == 0 and takeaway_chance > 0.2)) else CustomerOrder.OrderType.DINE_IN

	# If primary dish is already stocked in display, mark READY immediately; otherwise enter IN_KITCHEN queue!
	if _are_order_items_in_display(order):
		order.status = CustomerOrder.OrderStatus.READY
	else:
		order.status = CustomerOrder.OrderStatus.IN_KITCHEN

	active_orders.append(order)
	order_created.emit(order)
	if order.status == CustomerOrder.OrderStatus.READY:
		order_ready.emit(order)
	orders_changed.emit()
	return order


func can_serve_order(order: CustomerOrder) -> bool:
	if order == null:
		return false
	if order.status in [CustomerOrder.OrderStatus.SERVED, CustomerOrder.OrderStatus.PAID, CustomerOrder.OrderStatus.CANCELLED]:
		return false
	return _are_order_items_in_display(order)


func serve_order(order: CustomerOrder) -> Dictionary:
	if not can_serve_order(order):
		return {"ok": false, "error": "FOOD_NOT_READY_OR_ALREADY_SERVED"}

	var total_qual: int = 0
	var count_q: int = 0
	for item: Dictionary in order.food_items:
		var rid: String = String(item["recipe_id"])
		var qty: int = int(item["qty"])
		var entry: Dictionary = display_menu_stock.get(rid, {"servings": 0, "quality": 80})
		entry["servings"] = maxi(0, int(entry["servings"]) - qty)
		total_qual += int(entry.get("quality", 80))
		count_q += 1
		display_menu_stock[rid] = entry

	order.served_quality_score = int(round(float(total_qual) / float(maxi(1, count_q))))
	order.status = CustomerOrder.OrderStatus.SERVED
	if BusinessFinance != null and order.order_type == CustomerOrder.OrderType.TAKEAWAY:
		BusinessFinance.consume_supply("takeaway_containers", 1)
		BusinessFinance.consume_supply("paper_packaging", 1)
	AudioManager.play_cue(&"service_bell", &"SFX")
	menu_stock_changed.emit()
	order_served.emit(order)
	orders_changed.emit()
	return {"ok": true, "order_id": order.order_id, "quality": order.served_quality_score}


func settle_order_payment(order: CustomerOrder, patience_ratio: float) -> Dictionary:
	if order == null or order.status == CustomerOrder.OrderStatus.PAID:
		return {"ok": false}

	order.status = CustomerOrder.OrderStatus.PAID
	EconomyManager.add_revenue(order.total_price_centavos, "customer_order_" + order.order_id)
	AudioManager.play_cue(&"register_chime", &"SFX")

	var sat: Dictionary = evaluate_satisfaction(patience_ratio, order.served_quality_score, true, true)
	var score: int = int(sat["score"])
	var cat: String = String(sat["category"])
	var comment: String = CustomerArchetypeDB.pick_satisfaction_line(score)

	total_customers_served += 1
	average_satisfaction = ((average_satisfaction * float(maxi(0, total_customers_served - 1))) + float(score)) / float(total_customers_served)
	restaurant_reputation = clampf(restaurant_reputation + ((float(score) - 60.0) * 0.08), 0.0, 100.0)
	customer_loyalty[order.customer_name] = int(customer_loyalty.get(order.customer_name, 0)) + (2 if score >= 80 else 1)

	var rec: Dictionary = order.to_dict()
	rec["satisfaction_score"] = score
	rec["satisfaction_category"] = cat
	completed_orders_history.append(rec)
	active_orders.erase(order)

	customer_satisfaction_recorded.emit(order.customer_name, score, cat, comment)
	orders_changed.emit()
	return {"ok": true, "paid_centavos": order.total_price_centavos, "satisfaction": sat, "comment": comment}


func cancel_order(order: CustomerOrder, lost_patience: bool = true) -> void:
	if order == null:
		return
	order.status = CustomerOrder.OrderStatus.CANCELLED
	active_orders.erase(order)
	if lost_patience:
		total_customers_lost += 1
		restaurant_reputation = clampf(restaurant_reputation - 2.5, 0.0, 100.0)
		customer_satisfaction_recorded.emit(order.customer_name, 15, "Very Dissatisfied", CustomerArchetypeDB.pick_satisfaction_line(15))
	orders_changed.emit()


static func evaluate_satisfaction(patience_ratio: float, food_quality_0_100: int, correct_order: bool, had_seat_or_takeaway: bool) -> Dictionary:
	var wait_pts: float = clampf(patience_ratio, 0.0, 1.0) * 30.0
	var food_pts: float = (clampf(float(food_quality_0_100), 0.0, 100.0) / 100.0) * 40.0
	var acc_pts: float = 20.0 if correct_order else 0.0
	var dine_pts: float = 10.0 if had_seat_or_takeaway else 4.0
	var total: int = clampi(int(round(wait_pts + food_pts + acc_pts + dine_pts)), 0, 100)
	var cat: String = "Very Dissatisfied"
	if total >= 88:
		cat = "Very Satisfied"
	elif total >= 70:
		cat = "Satisfied"
	elif total >= 50:
		cat = "Neutral"
	elif total >= 30:
		cat = "Dissatisfied"
	return {"score": total, "category": cat}


func clear_runtime_state() -> void:
	display_menu_stock.clear()
	active_orders.clear()
	completed_orders_history.clear()
	total_customers_served = 0
	total_customers_lost = 0
	restaurant_reputation = 65.0
	customer_loyalty.clear()
	_next_order_seq = 1
	orders_changed.emit()
	menu_stock_changed.emit()


func serialize_state() -> Dictionary:
	return {
		"restaurant_reputation": restaurant_reputation,
		"customer_loyalty": customer_loyalty.duplicate(true),
		"total_customers_served": total_customers_served,
		"total_customers_lost": total_customers_lost,
		"average_satisfaction": average_satisfaction,
		"display_menu_stock": display_menu_stock.duplicate(true),
		"completed_orders_history": completed_orders_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	restaurant_reputation = float(raw.get("restaurant_reputation", 65.0))
	customer_loyalty = (raw.get("customer_loyalty", {}) as Dictionary).duplicate(true)
	total_customers_served = int(raw.get("total_customers_served", 0))
	total_customers_lost = int(raw.get("total_customers_lost", 0))
	average_satisfaction = float(raw.get("average_satisfaction", 80.0))
	display_menu_stock = (raw.get("display_menu_stock", {}) as Dictionary).duplicate(true)
	completed_orders_history.clear()
	for h: Variant in raw.get("completed_orders_history", []):
		if h is Dictionary:
			completed_orders_history.append(h)
	menu_stock_changed.emit()
	orders_changed.emit()


func _are_order_items_in_display(order: CustomerOrder) -> bool:
	for item: Dictionary in order.food_items:
		if get_display_servings(StringName(String(item["recipe_id"]))) < int(item["qty"]):
			return false
	return not order.food_items.is_empty()


func _check_pending_kitchen_orders() -> void:
	for o: CustomerOrder in active_orders:
		if o.status == CustomerOrder.OrderStatus.IN_KITCHEN and _are_order_items_in_display(o):
			o.status = CustomerOrder.OrderStatus.READY
			order_ready.emit(o)
			orders_changed.emit()
