class_name IngredientPreparation
extends RefCounted
## Manages ingredient reservation, washing, meat portioning/seasoning, measuring, and safe inventory consumption/rollback.

enum PrepState {
	WHOLE = 0,
	WASHED = 1,
	PEELED = 2,
	SLICED = 3,
	CHOPPED = 4,
	MINCED = 5,
	DICED = 6,
	PORTIONED = 7,
	SEASONED = 8,
	MEASURED = 9,
}

## Maps ingredient_id (String) -> {"qty_base": int, "required_prep": String, "current_prep": String, "consumed": bool, "freshness": float}
var reserved_items: Dictionary = {}


func reserve_for_recipe(recipe: Dictionary) -> bool:
	reserved_items.clear()
	for req: Dictionary in recipe.get("ingredients", []):
		var iid: String = String(req["ingredient_id"])
		var need: int = int(req["qty_base"])
		if InventoryManager.get_usable_quantity(StringName(iid)) < need:
			reserved_items.clear()
			return false
		var avg_fresh: float = _sample_freshness(StringName(iid))
		reserved_items[iid] = {
			"qty_base": need,
			"required_prep": String(req.get("prep", "MEASURED")),
			"current_prep": "WHOLE",
			"consumed": false,
			"freshness": avg_fresh,
		}
	return true


func mark_washed(ingredient_id: String = "") -> int:
	var count: int = 0
	for iid: String in reserved_items.keys():
		if not ingredient_id.is_empty() and iid != ingredient_id:
			continue
		if reserved_items[iid]["current_prep"] == "WHOLE":
			reserved_items[iid]["current_prep"] = "WASHED"
			count += 1
	return count


func mark_prepared(ingredient_id: String, target_prep: String) -> bool:
	if not reserved_items.has(ingredient_id):
		return false
	reserved_items[ingredient_id]["current_prep"] = target_prep
	return true


func prepare_all_of_kind(kind: String) -> int:
	var count: int = 0
	for iid: String in reserved_items.keys():
		var req_p: String = String(reserved_items[iid]["required_prep"])
		var data: IngredientData = InventoryManager.get_ingredient_data(StringName(iid))
		if data == null:
			continue
		if kind == "WASH" and (data.category == &"vegetables" or data.category == &"meat" or data.category == &"seafood" or data.category == &"rice_grains"):
			if reserved_items[iid]["current_prep"] == "WHOLE":
				reserved_items[iid]["current_prep"] = "WASHED"
				count += 1
		elif kind == "CHOP" and data.category == &"vegetables" and req_p in ["PEELED", "SLICED", "CHOPPED", "MINCED", "DICED"]:
			reserved_items[iid]["current_prep"] = req_p
			count += 1
		elif kind == "PREP_MEAT" and (data.category == &"meat" or data.category == &"seafood"):
			reserved_items[iid]["current_prep"] = req_p
			count += 1
		elif kind == "MEASURE" and req_p == "MEASURED":
			reserved_items[iid]["current_prep"] = "MEASURED"
			count += 1
	return count


func consume_reserved_into_vessel() -> bool:
	for iid: String in reserved_items.keys():
		var item: Dictionary = reserved_items[iid]
		if bool(item["consumed"]):
			continue
		var ok: bool = InventoryManager.consume_fresh_ingredient(StringName(iid), int(item["qty_base"]), "cooking")
		if not ok:
			return false
		item["consumed"] = true
	return true


func cancel_unconsumed_reservations() -> void:
	reserved_items.clear()


func get_prep_accuracy() -> float:
	if reserved_items.is_empty():
		return 0.0
	var matched: float = 0.0
	for iid: String in reserved_items.keys():
		var item: Dictionary = reserved_items[iid]
		if String(item["current_prep"]) == String(item["required_prep"]):
			matched += 1.0
		elif String(item["current_prep"]) != "WHOLE":
			matched += 0.55
	return matched / float(reserved_items.size())


func get_average_freshness() -> float:
	if reserved_items.is_empty():
		return 1.0
	var total: float = 0.0
	for iid: String in reserved_items.keys():
		total += float(reserved_items[iid].get("freshness", 1.0))
	return total / float(reserved_items.size())


func _sample_freshness(iid: StringName) -> float:
	var slots: Array[InventorySlot] = InventoryManager.query_slots(&"ALL", &"ALL", "")
	for s: InventorySlot in slots:
		if s.ingredient_id == iid and s.get_freshness_state() != InventorySlot.FreshnessState.EXPIRED:
			return s.get_freshness_ratio()
	return 1.0
