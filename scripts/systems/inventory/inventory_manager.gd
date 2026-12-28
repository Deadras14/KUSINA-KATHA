extends Node
## Complete offline-first Filipino Ingredient Inventory, Storage & Freshness Manager.
## Uses integer base units (g, mL, pcs), controlled simulation clock (immune to OS clock changes),
## storage capacities (Refrigerator 4C, Freezer -18C, Dry Storage 24C, Kitchen Station), and spoilage tracking.

signal inventory_changed()
signal item_spoiled(slot: InventorySlot, waste_value_centavos: int)
signal storage_capacity_reached(storage_id: StringName)

const DB_PATH: String = "res://data/ingredients/filipino_ingredients_db.json"

const STORAGE_CONFIG: Dictionary = {
	&"REFRIGERATOR": {"label": "Refrigerator (4°C)", "temp_c": 4.0, "capacity": 40},
	&"FREEZER": {"label": "Freezer (-18°C)", "temp_c": -18.0, "capacity": 30},
	&"DRY_STORAGE": {"label": "Dry Storage (24°C)", "temp_c": 24.0, "capacity": 50},
	&"KITCHEN_STATION": {"label": "Kitchen Prep Station", "temp_c": 26.0, "capacity": 16},
}

var ingredient_db: Dictionary = {} # StringName -> IngredientData
var slots: Array[InventorySlot] = []
var bonus_storage_capacity: Dictionary = {} # StringName -> int (from Phase 8 Upgrades & Expansions)
var sim_hours_elapsed: float = 0.0
var total_spoiled_waste_centavos: int = 0
var usage_history: Array[Dictionary] = []

var _next_slot_seq: int = 1


func _ready() -> void:
	_load_ingredient_database()
	seed_starter_karinderya_stock()


## Seeds realistic morning karinderya starter ingredients so fresh games can immediately accept orders & cook!
func seed_starter_karinderya_stock() -> void:
	if not slots.is_empty():
		return
	var starter: Array[Array] = [
		[&"chicken_thigh", 3000, 22000, &"REFRIGERATOR"],
		[&"pork_belly", 2500, 28000, &"REFRIGERATOR"],
		[&"chicken_egg", 24, 900, &"REFRIGERATOR"],
		[&"eggplant", 1500, 12000, &"REFRIGERATOR"],
		[&"garlic", 600, 12000, &"DRY_STORAGE"],
		[&"onion", 800, 11000, &"DRY_STORAGE"],
		[&"soy_sauce", 1500, 6500, &"DRY_STORAGE"],
		[&"vinegar", 1500, 5500, &"DRY_STORAGE"],
		[&"cooking_oil", 2000, 11000, &"DRY_STORAGE"],
		[&"bay_leaves", 60, 2500, &"DRY_STORAGE"],
		[&"black_pepper", 250, 6000, &"DRY_STORAGE"],
		[&"salt", 500, 2000, &"DRY_STORAGE"],
		[&"regular_rice", 5000, 25000, &"DRY_STORAGE"],
		[&"bottled_water", 5000, 2500, &"DRY_STORAGE"],
	]
	for entry: Array in starter:
		add_purchased_stock(entry[0], int(entry[1]), int(entry[2]), entry[3])


func _load_ingredient_database() -> void:
	ingredient_db.clear()
	if not FileAccess.file_exists(DB_PATH):
		push_warning("InventoryManager: Missing ingredient DB at %s" % DB_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DB_PATH))
	if not (parsed is Dictionary):
		return
	for key: String in (parsed as Dictionary).keys():
		var data: IngredientData = IngredientData.from_dict(parsed[key])
		ingredient_db[data.ingredient_id] = data


func get_ingredient_data(ingredient_id: StringName) -> IngredientData:
	return ingredient_db.get(ingredient_id, null) as IngredientData


func get_all_ingredients(unlocked_only: bool = false, current_stage: int = 1) -> Array[IngredientData]:
	var out: Array[IngredientData] = []
	for key: StringName in ingredient_db.keys():
		var data: IngredientData = ingredient_db[key]
		if unlocked_only and data.unlock_stage > current_stage:
			continue
		out.append(data)
	out.sort_custom(func(a: IngredientData, b: IngredientData) -> bool: return a.display_name < b.display_name)
	return out


func get_storage_used_slots(storage_id: StringName) -> int:
	var count: int = 0
	for s: InventorySlot in slots:
		if s.storage_location == storage_id:
			count += 1
	return count


func get_storage_capacity(storage_id: StringName) -> int:
	var cfg: Dictionary = STORAGE_CONFIG.get(storage_id, {})
	return int(cfg.get("capacity", 30)) + int(bonus_storage_capacity.get(storage_id, 0))


func add_purchased_stock(ingredient_id: StringName, add_qty_base: int, unit_cost_centavos: int, preferred_storage: StringName = &"") -> bool:
	if add_qty_base <= 0:
		return false
	var data: IngredientData = get_ingredient_data(ingredient_id)
	if data == null:
		return false

	var target_storage: StringName = preferred_storage if not String(preferred_storage).is_empty() else data.recommended_storage
	var remaining: int = add_qty_base

	# 1. Try stacking into an existing FRESH slot of the same ingredient in the same storage
	for s: InventorySlot in slots:
		if remaining <= 0:
			break
		if s.ingredient_id == ingredient_id and s.storage_location == target_storage and s.get_freshness_state() == InventorySlot.FreshnessState.FRESH:
			var room: int = maxi(0, data.stack_limit_base - s.quantity_base)
			if room > 0:
				var add_here: int = mini(room, remaining)
				s.quantity_base += add_here
				remaining -= add_here

	# 2. Allocate new slots if remaining quantity exceeds existing stack limits
	while remaining > 0:
		if get_storage_used_slots(target_storage) >= get_storage_capacity(target_storage):
			storage_capacity_reached.emit(target_storage)
			break
		var chunk: int = mini(data.stack_limit_base, remaining)
		var slot: InventorySlot = InventorySlot.new()
		slot.slot_id = "SLOT-%05d" % _next_slot_seq
		_next_slot_seq += 1
		slot.ingredient_id = ingredient_id
		slot.quantity_base = chunk
		slot.unit_cost_centavos = unit_cost_centavos
		slot.storage_location = target_storage
		slot.purchased_sim_hour = sim_hours_elapsed
		var dur: float = _get_storage_freshness_hours(data, target_storage)
		slot.max_fresh_hours = dur
		slot.remaining_fresh_hours = dur
		slots.append(slot)
		remaining -= chunk

	inventory_changed.emit()
	return remaining < add_qty_base


func move_slot_to_storage(slot_id: String, new_storage: StringName) -> bool:
	var target: InventorySlot = find_slot(slot_id)
	if target == null or target.storage_location == new_storage:
		return false
	if get_storage_used_slots(new_storage) >= get_storage_capacity(new_storage):
		storage_capacity_reached.emit(new_storage)
		return false
	var data: IngredientData = get_ingredient_data(target.ingredient_id)
	var ratio_before: float = target.get_freshness_ratio()
	target.storage_location = new_storage
	if data != null and target.get_freshness_state() != InventorySlot.FreshnessState.EXPIRED:
		var new_max: float = _get_storage_freshness_hours(data, new_storage)
		target.max_fresh_hours = new_max
		target.remaining_fresh_hours = new_max * ratio_before
	inventory_changed.emit()
	return true


func consume_fresh_ingredient(ingredient_id: StringName, needed_base_qty: int, reason: String = "cooking") -> bool:
	if needed_base_qty <= 0:
		return true
	if get_usable_quantity(ingredient_id) < needed_base_qty:
		return false

	# FIFO: consume oldest non-expired slots first (blocks EXPIRED batches!)
	var usable: Array[InventorySlot] = []
	for s: InventorySlot in slots:
		if s.ingredient_id == ingredient_id and s.get_freshness_state() != InventorySlot.FreshnessState.EXPIRED and s.quantity_base > 0:
			usable.append(s)
	usable.sort_custom(func(a: InventorySlot, b: InventorySlot) -> bool: return a.remaining_fresh_hours < b.remaining_fresh_hours)

	var remaining: int = needed_base_qty
	for s: InventorySlot in usable:
		if remaining <= 0:
			break
		var take: int = mini(s.quantity_base, remaining)
		s.quantity_base -= take
		remaining -= take

	_prune_empty_slots()
	usage_history.append({
		"sim_hour": sim_hours_elapsed,
		"ingredient_id": String(ingredient_id),
		"quantity_base": needed_base_qty,
		"reason": reason,
	})
	inventory_changed.emit()
	return true


func discard_slot(slot_id: String) -> int:
	var target: InventorySlot = find_slot(slot_id)
	if target == null:
		return 0
	var data: IngredientData = get_ingredient_data(target.ingredient_id)
	var lost_value: int = 0
	if data != null and data.purchase_base_qty > 0:
		lost_value = int(round(float(target.quantity_base) * float(target.unit_cost_centavos) / float(data.purchase_base_qty)))
	total_spoiled_waste_centavos += lost_value
	EconomyManager.active_ledger.maintenance_centavos += lost_value
	slots.erase(target)
	usage_history.append({
		"sim_hour": sim_hours_elapsed,
		"ingredient_id": String(target.ingredient_id),
		"quantity_base": target.quantity_base,
		"reason": "discarded_spoiled",
		"waste_centavos": lost_value,
	})
	inventory_changed.emit()
	return lost_value


## Advances controlled offline simulation clock and ages all stored ingredients.
func advance_simulation_hours(hours: float) -> int:
	if hours <= 0.0:
		return 0
	sim_hours_elapsed += hours
	var newly_expired: int = 0
	for s: InventorySlot in slots:
		var was_expired: bool = (s.get_freshness_state() == InventorySlot.FreshnessState.EXPIRED)
		var data: IngredientData = get_ingredient_data(s.ingredient_id)
		var decay_mult: float = _get_decay_multiplier(data, s.storage_location)
		s.remaining_fresh_hours = maxf(0.0, s.remaining_fresh_hours - (hours * decay_mult))
		if not was_expired and s.get_freshness_state() == InventorySlot.FreshnessState.EXPIRED:
			newly_expired += 1
			var waste_val: int = 0
			if data != null and data.purchase_base_qty > 0:
				waste_val = int(round(float(s.quantity_base) * float(s.unit_cost_centavos) / float(data.purchase_base_qty)))
			item_spoiled.emit(s, waste_val)
	inventory_changed.emit()
	return newly_expired


func get_usable_quantity(ingredient_id: StringName) -> int:
	var total: int = 0
	for s: InventorySlot in slots:
		if s.ingredient_id == ingredient_id and s.get_freshness_state() != InventorySlot.FreshnessState.EXPIRED:
			total += s.quantity_base
	return total


func get_total_inventory_valuation_centavos() -> int:
	var total: int = 0
	for s: InventorySlot in slots:
		total += s.get_estimated_value_centavos(get_ingredient_data(s.ingredient_id))
	return total


func find_slot(slot_id: String) -> InventorySlot:
	for s: InventorySlot in slots:
		if s.slot_id == slot_id:
			return s
	return null


func query_slots(storage_filter: StringName = &"ALL", category_filter: StringName = &"ALL", search_text: String = "", sort_by: StringName = &"name") -> Array[InventorySlot]:
	var q: String = search_text.strip_edges().to_lower()
	var out: Array[InventorySlot] = []
	for s: InventorySlot in slots:
		if storage_filter != &"ALL" and s.storage_location != storage_filter:
			continue
		var data: IngredientData = get_ingredient_data(s.ingredient_id)
		if data == null:
			continue
		if category_filter != &"ALL" and data.category != category_filter:
			continue
		if not q.is_empty():
			if not data.display_name.to_lower().contains(q) and not data.filipino_name.to_lower().contains(q):
				continue
		out.append(s)

	match sort_by:
		&"quantity":
			out.sort_custom(func(a: InventorySlot, b: InventorySlot) -> bool: return a.quantity_base > b.quantity_base)
		&"freshness":
			out.sort_custom(func(a: InventorySlot, b: InventorySlot) -> bool: return a.get_freshness_ratio() < b.get_freshness_ratio())
		_:
			out.sort_custom(func(a: InventorySlot, b: InventorySlot) -> bool:
				var da: IngredientData = get_ingredient_data(a.ingredient_id)
				var db: IngredientData = get_ingredient_data(b.ingredient_id)
				return (da.display_name if da != null else "") < (db.display_name if db != null else "")
			)
	return out


func serialize_state() -> Dictionary:
	var raw_slots: Array = []
	for s: InventorySlot in slots:
		raw_slots.append(s.to_dict())
	return {
		"sim_hours_elapsed": sim_hours_elapsed,
		"total_spoiled_waste_centavos": total_spoiled_waste_centavos,
		"next_slot_seq": _next_slot_seq,
		"slots": raw_slots,
		"usage_history": usage_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	sim_hours_elapsed = float(raw.get("sim_hours_elapsed", 0.0))
	total_spoiled_waste_centavos = int(raw.get("total_spoiled_waste_centavos", 0))
	_next_slot_seq = maxi(1, int(raw.get("next_slot_seq", 1)))
	slots.clear()
	for entry: Variant in raw.get("slots", []):
		if entry is Dictionary:
			slots.append(InventorySlot.from_dict(entry))
	usage_history.clear()
	for h: Variant in raw.get("usage_history", []):
		if h is Dictionary:
			usage_history.append(h)
	inventory_changed.emit()


func clear_all_stock() -> void:
	slots.clear()
	sim_hours_elapsed = 0.0
	total_spoiled_waste_centavos = 0
	usage_history.clear()
	_next_slot_seq = 1
	inventory_changed.emit()


func _get_storage_freshness_hours(data: IngredientData, storage: StringName) -> float:
	if storage == data.recommended_storage:
		return data.freshness_hours_proper
	if storage == &"FREEZER" and (data.category == &"meat" or data.category == &"seafood"):
		return data.freshness_hours_proper * 2.5
	if storage == &"REFRIGERATOR" and data.recommended_storage == &"DRY_STORAGE":
		return data.freshness_hours_proper
	return data.freshness_hours_improper


func _get_decay_multiplier(data: IngredientData, storage: StringName) -> float:
	if data == null:
		return 1.0
	if storage == data.recommended_storage:
		return 1.0
	if storage == &"FREEZER" and (data.category == &"meat" or data.category == &"seafood"):
		return 0.5
	if storage == &"DRY_STORAGE" and (data.recommended_storage == &"REFRIGERATOR" or data.recommended_storage == &"FREEZER"):
		return 2.5 # Improper ambient storage accelerates spoilage
	return 1.25


func _prune_empty_slots() -> void:
	for i: int in range(slots.size() - 1, -1, -1):
		if slots[i].quantity_base <= 0:
			slots.remove_at(i)
