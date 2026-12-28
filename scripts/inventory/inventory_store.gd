class_name InventoryStore
extends RefCounted
## Offline-first local ingredient & dry-goods stock tracker with FIFO freshness batches.

## Maps ingredient_id (String) -> Array of {"qty": float, "expires_on_day": int}
var _batches_by_id: Dictionary = {}


func add_stock(ingredient_id: StringName, quantity: float, current_day: int, shelf_life_days: int = 3) -> void:
	if quantity <= 0.0:
		return
	var key: String = String(ingredient_id)
	var list: Array = _batches_by_id.get(key, [])
	list.append({
		"qty": quantity,
		"expires_on_day": current_day + maxi(1, shelf_life_days),
	})
	_batches_by_id[key] = list


func get_available_quantity(ingredient_id: StringName, current_day: int) -> float:
	var key: String = String(ingredient_id)
	var total: float = 0.0
	for batch: Dictionary in _batches_by_id.get(key, []):
		if int(batch.get("expires_on_day", 0)) >= current_day:
			total += float(batch.get("qty", 0.0))
	return total


func consume_stock(ingredient_id: StringName, needed_qty: float, current_day: int) -> bool:
	if get_available_quantity(ingredient_id, current_day) + 0.0001 < needed_qty:
		return false
	var key: String = String(ingredient_id)
	var remaining: float = needed_qty
	var updated: Array = []
	for batch: Dictionary in _batches_by_id.get(key, []):
		var exp_day: int = int(batch.get("expires_on_day", 0))
		var bqty: float = float(batch.get("qty", 0.0))
		if exp_day < current_day or bqty <= 0.0:
			continue
		if remaining > 0.0:
			var take: float = minf(bqty, remaining)
			bqty -= take
			remaining -= take
		if bqty > 0.0001:
			updated.append({"qty": bqty, "expires_on_day": exp_day})
	_batches_by_id[key] = updated
	return true


func serialize_state() -> Dictionary:
	return _batches_by_id.duplicate(true)


func deserialize_state(raw: Dictionary) -> void:
	_batches_by_id = raw.duplicate(true)
