extends Node
## Central registry indexing all 844 organized project assets (3D models, PBR materials, textures,
## 2D item icons, audio cues, recipes, ingredients, equipment, customer profiles, and employees).

const INGREDIENT_CATALOG_PATH: String = "res://data/ingredients/ingredient_asset_catalog.json"
const FOOD_CATALOG_PATH: String = "res://data/menus/food_visual_catalog.json"
const EQUIPMENT_CATALOG_PATH: String = "res://data/economy/equipment_asset_catalog.json"
const ENVIRONMENT_CATALOG_PATH: String = "res://data/economy/restaurant_environment_catalog.json"

var ingredient_entries: Dictionary = {}
var food_entries: Dictionary = {}
var equipment_entries: Dictionary = {}
var environment_entries: Dictionary = {}

var recipes: Dictionary = {}
var customer_profiles: Dictionary = {}
var employee_profiles: Dictionary = {}
var materials: Dictionary = {}


func _ready() -> void:
	reload_all_catalogs()


func reload_all_catalogs() -> void:
	ingredient_entries = _load_json_dict(INGREDIENT_CATALOG_PATH)
	food_entries = _load_json_dict(FOOD_CATALOG_PATH)
	equipment_entries = _load_json_dict(EQUIPMENT_CATALOG_PATH)
	environment_entries = _load_json_dict(ENVIRONMENT_CATALOG_PATH)

	recipes = _load_tres_directory("res://resources/recipes")
	customer_profiles = _load_tres_directory("res://resources/customers")
	employee_profiles = _load_tres_directory("res://resources/employees")

	materials.clear()
	materials.merge(_load_tres_directory("res://assets/materials/ambientcg"))
	materials.merge(_load_tres_directory("res://assets/materials/karinderya"))


func get_total_registered_catalog_items() -> int:
	return (
		ingredient_entries.size()
		+ food_entries.size()
		+ equipment_entries.size()
		+ environment_entries.size()
		+ customer_profiles.size()
		+ employee_profiles.size()
		+ materials.size()
	)


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed
	return {}


func _load_tres_directory(dir_path: String) -> Dictionary:
	var result: Dictionary = {}
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return result
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var clean_name: String = fname.trim_suffix(".remap")
			if clean_name.ends_with(".tres"):
				var full_path: String = "%s/%s" % [dir_path, clean_name]
				if ResourceLoader.exists(full_path):
					var res: Resource = load(full_path)
					if res != null:
						result[clean_name.get_basename()] = res
		fname = dir.get_next()
	dir.list_dir_end()
	return result
