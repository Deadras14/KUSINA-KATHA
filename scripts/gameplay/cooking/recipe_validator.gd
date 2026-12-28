class_name RecipeValidator
extends RefCounted
## Loads all 20 Filipino cooking recipes and validates inventory availability, prep states, vessels, and step sequences.

const RECIPES_DB_PATH: String = "res://data/recipes/filipino_recipes_v2.json"

var recipes: Dictionary = {} # recipe_id (String) -> Dictionary


func _init() -> void:
	reload_recipes()


func reload_recipes() -> void:
	recipes.clear()
	if not FileAccess.file_exists(RECIPES_DB_PATH):
		push_warning("RecipeValidator: Missing %s" % RECIPES_DB_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECIPES_DB_PATH))
	if parsed is Dictionary:
		recipes = parsed


func get_recipe(recipe_id: StringName) -> Dictionary:
	return recipes.get(String(recipe_id), {})


func get_all_recipe_ids() -> Array[String]:
	var out: Array[String] = []
	for k: String in recipes.keys():
		out.append(k)
	out.sort()
	return out


func check_inventory_availability(recipe_id: StringName) -> Dictionary:
	var rec: Dictionary = get_recipe(recipe_id)
	if rec.is_empty():
		return {"ok": false, "missing": ["UNKNOWN_RECIPE"]}
	var missing: Array[String] = []
	for req: Dictionary in rec.get("ingredients", []):
		var iid: StringName = StringName(String(req["ingredient_id"]))
		var need: int = int(req["qty_base"])
		var avail: int = InventoryManager.get_usable_quantity(iid)
		if avail < need:
			var data: IngredientData = InventoryManager.get_ingredient_data(iid)
			var label: String = data.display_name if data != null else String(iid)
			missing.append("%s (need %d, have %d)" % [label, need, avail])
	return {"ok": missing.is_empty(), "missing": missing}


func is_vessel_compatible(recipe_id: StringName, vessel_type: String) -> bool:
	var rec: Dictionary = get_recipe(recipe_id)
	if rec.is_empty():
		return false
	return String(rec.get("vessel", "POT")) == vessel_type
