extends Node
## Filipino Supplier Market System: Wet Market (Palengke), Rice & Grocery, Supermarket, and Wholesale (Bagsakan).
## Handles supplier catalogs, wholesale bulk pricing/minimums, stock limits, shopping cart,
## strict Peso cash validation, Immediate Pickup vs Scheduled Delivery, and transaction receipts.

signal cart_updated()
signal purchase_completed(receipt: Dictionary)
signal delivery_received(order: Dictionary)

enum DeliveryMethod {
	IMMEDIATE_PICKUP = 0,
	SCHEDULED_DELIVERY = 1,
}

const SUPPLIERS: Dictionary = {
	&"wet_market": {
		"name": "Palengke (Wet Market)",
		"subtitle": "Fresh meat, seafood, vegetables & eggs",
		"price_multiplier": 1.0,
		"min_qty_units": 1,
		"max_qty_units": 15,
		"delivery_fee_centavos": 5000, # ₱50 tricycle delivery if scheduled
	},
	&"rice_grocery": {
		"name": "Bigasan & Grocery",
		"subtitle": "Rice, cooking oil, flour, noodles & seasonings",
		"price_multiplier": 1.0,
		"min_qty_units": 1,
		"max_qty_units": 20,
		"delivery_fee_centavos": 6000,
	},
	&"supermarket": {
		"name": "Neighborhood Supermarket",
		"subtitle": "Dairy, packaged goods, beverages & ice",
		"price_multiplier": 1.08,
		"min_qty_units": 1,
		"max_qty_units": 20,
		"delivery_fee_centavos": 8500,
	},
	&"wholesale": {
		"name": "Bagsakan (Wholesale)",
		"subtitle": "Bulk discounts (min. 5 units per item)",
		"price_multiplier": 0.84,
		"min_qty_units": 5,
		"max_qty_units": 50,
		"delivery_fee_centavos": 12000,
	},
}

var active_supplier_id: StringName = &"wet_market"
var cart: Dictionary = {} # StringName(ingredient_id) -> int(unit_count)
var daily_stock_remaining: Dictionary = {} # "supplier::ingredient" -> int(units)
var transaction_history: Array[Dictionary] = []
var pending_deliveries: Array[Dictionary] = []
var total_purchase_expenses_centavos: int = 0

var _next_tx_seq: int = 1


func _ready() -> void:
	restock_daily_supplier_inventories()


func restock_daily_supplier_inventories() -> void:
	daily_stock_remaining.clear()
	for sup_id: StringName in SUPPLIERS.keys():
		var sup_cfg: Dictionary = SUPPLIERS[sup_id]
		var max_u: int = int(sup_cfg["max_qty_units"])
		for data: IngredientData in InventoryManager.get_all_ingredients():
			if data.suppliers.has(String(sup_id)):
				daily_stock_remaining[_stock_key(sup_id, data.ingredient_id)] = max_u


func set_active_supplier(supplier_id: StringName) -> void:
	if SUPPLIERS.has(supplier_id) and active_supplier_id != supplier_id:
		active_supplier_id = supplier_id
		cart.clear()
		cart_updated.emit()


func get_supplier_catalog(supplier_id: StringName = active_supplier_id, current_stage: int = 300) -> Array[IngredientData]:
	var out: Array[IngredientData] = []
	for data: IngredientData in InventoryManager.get_all_ingredients():
		if data.unlock_stage <= current_stage and data.suppliers.has(String(supplier_id)):
			out.append(data)
	return out


func get_unit_price_centavos(ingredient_id: StringName, supplier_id: StringName = active_supplier_id) -> int:
	var data: IngredientData = InventoryManager.get_ingredient_data(ingredient_id)
	if data == null:
		return 0
	var mult: float = float(SUPPLIERS.get(supplier_id, {}).get("price_multiplier", 1.0))
	return int(round(float(data.purchase_price_centavos) * mult))


func get_available_stock(ingredient_id: StringName, supplier_id: StringName = active_supplier_id) -> int:
	return int(daily_stock_remaining.get(_stock_key(supplier_id, ingredient_id), 0))


func get_min_purchase_units(supplier_id: StringName = active_supplier_id) -> int:
	return int(SUPPLIERS.get(supplier_id, {}).get("min_qty_units", 1))


func set_cart_quantity(ingredient_id: StringName, units: int) -> bool:
	var avail: int = get_available_stock(ingredient_id, active_supplier_id)
	if units <= 0:
		cart.erase(ingredient_id)
		cart_updated.emit()
		return true
	var min_u: int = get_min_purchase_units(active_supplier_id)
	var clamped: int = clampi(units, min_u, avail)
	if avail < min_u:
		return false
	cart[ingredient_id] = clamped
	cart_updated.emit()
	return true


func add_to_cart(ingredient_id: StringName, delta_units: int = 1) -> bool:
	var cur: int = int(cart.get(ingredient_id, 0))
	var min_u: int = get_min_purchase_units(active_supplier_id)
	var next_u: int = (min_u if cur == 0 and delta_units > 0 else cur + delta_units)
	if next_u < min_u:
		next_u = 0
	return set_cart_quantity(ingredient_id, next_u)


func get_cart_subtotal_centavos() -> int:
	var total: int = 0
	for iid: StringName in cart.keys():
		total += get_unit_price_centavos(iid, active_supplier_id) * int(cart[iid])
	return total


func get_cart_total_centavos(delivery_method: DeliveryMethod = DeliveryMethod.IMMEDIATE_PICKUP) -> int:
	var sub: int = get_cart_subtotal_centavos()
	if sub <= 0:
		return 0
	if delivery_method == DeliveryMethod.SCHEDULED_DELIVERY:
		return sub + int(SUPPLIERS.get(active_supplier_id, {}).get("delivery_fee_centavos", 5000))
	return sub


func checkout_cart(delivery_method: DeliveryMethod = DeliveryMethod.IMMEDIATE_PICKUP) -> Dictionary:
	if cart.is_empty():
		return {"ok": false, "error": "EMPTY_CART"}

	var total_cost: int = get_cart_total_centavos(delivery_method)
	if EconomyManager.wallet_centavos < total_cost:
		return {
			"ok": false,
			"error": "INSUFFICIENT_FUNDS",
			"needed_centavos": total_cost,
			"available_centavos": EconomyManager.wallet_centavos,
		}

	var items_summary: Array[Dictionary] = []
	for iid: StringName in cart.keys():
		var qty_u: int = int(cart[iid])
		var data: IngredientData = InventoryManager.get_ingredient_data(iid)
		if data == null:
			continue
		var u_price: int = get_unit_price_centavos(iid, active_supplier_id)
		var skey: String = _stock_key(active_supplier_id, iid)
		daily_stock_remaining[skey] = maxi(0, int(daily_stock_remaining.get(skey, 0)) - qty_u)
		items_summary.append({
			"ingredient_id": String(iid),
			"display_name": data.display_name,
			"units": qty_u,
			"base_qty": qty_u * data.purchase_base_qty,
			"unit_price_centavos": u_price,
			"line_total_centavos": u_price * qty_u,
		})

	# Deduct from EconomyManager & record ingredient purchase expense
	EconomyManager.record_expense(&"ingredients", total_cost)
	total_purchase_expenses_centavos += total_cost

	var receipt: Dictionary = {
		"ok": true,
		"receipt_no": "SUP-%05d" % _next_tx_seq,
		"day_number": EconomyManager.active_ledger.day_number,
		"sim_hour": InventoryManager.sim_hours_elapsed,
		"supplier_id": String(active_supplier_id),
		"supplier_name": String(SUPPLIERS[active_supplier_id]["name"]),
		"delivery_method": "IMMEDIATE_PICKUP" if delivery_method == DeliveryMethod.IMMEDIATE_PICKUP else "SCHEDULED_DELIVERY",
		"delivery_status": "DELIVERED" if delivery_method == DeliveryMethod.IMMEDIATE_PICKUP else "IN_TRANSIT",
		"eta_sim_hour": InventoryManager.sim_hours_elapsed + (0.0 if delivery_method == DeliveryMethod.IMMEDIATE_PICKUP else 2.0),
		"items": items_summary,
		"total_centavos": total_cost,
		"total_formatted": PesoMoney.format_php(total_cost, true),
		"remaining_cash_centavos": EconomyManager.wallet_centavos,
	}
	_next_tx_seq += 1
	transaction_history.append(receipt)

	if delivery_method == DeliveryMethod.IMMEDIATE_PICKUP:
		_deliver_items_to_inventory(items_summary)
	else:
		pending_deliveries.append(receipt)

	cart.clear()
	AudioManager.play_cue(&"register_chime", &"SFX")
	cart_updated.emit()
	purchase_completed.emit(receipt)
	return receipt


func process_due_deliveries() -> int:
	var delivered_count: int = 0
	for i: int in range(pending_deliveries.size() - 1, -1, -1):
		var order: Dictionary = pending_deliveries[i]
		if InventoryManager.sim_hours_elapsed >= float(order.get("eta_sim_hour", 0.0)):
			_deliver_items_to_inventory(order.get("items", []))
			order["delivery_status"] = "DELIVERED"
			pending_deliveries.remove_at(i)
			delivered_count += 1
			delivery_received.emit(order)
	return delivered_count


func _deliver_items_to_inventory(items_summary: Array) -> void:
	for item: Dictionary in items_summary:
		InventoryManager.add_purchased_stock(
			StringName(String(item["ingredient_id"])),
			int(item["base_qty"]),
			int(item["unit_price_centavos"])
		)


func serialize_state() -> Dictionary:
	return {
		"next_tx_seq": _next_tx_seq,
		"total_purchase_expenses_centavos": total_purchase_expenses_centavos,
		"transaction_history": transaction_history.duplicate(true),
		"pending_deliveries": pending_deliveries.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	_next_tx_seq = maxi(1, int(raw.get("next_tx_seq", 1)))
	total_purchase_expenses_centavos = int(raw.get("total_purchase_expenses_centavos", 0))
	transaction_history.clear()
	for tx: Variant in raw.get("transaction_history", []):
		if tx is Dictionary:
			transaction_history.append(tx)
	pending_deliveries.clear()
	for pd: Variant in raw.get("pending_deliveries", []):
		if pd is Dictionary:
			pending_deliveries.append(pd)


func _stock_key(sup_id: StringName, ing_id: StringName) -> String:
	return "%s::%s" % [String(sup_id), String(ing_id)]
