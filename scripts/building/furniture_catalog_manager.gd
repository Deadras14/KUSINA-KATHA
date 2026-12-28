class_name FurnitureCatalogManager
extends RefCounted
## Loads and queries all Phase 8 data-driven building catalogs:
## Furniture, Expansions, Interior/Exterior Materials, Kitchen Upgrades, and Layout Presets.

const CATALOG_PATH: String = "res://data/building/furniture_catalog.json"
const EXPANSIONS_PATH: String = "res://data/building/restaurant_expansions.json"
const MATERIALS_PATH: String = "res://data/building/interior_materials.json"
const UPGRADES_PATH: String = "res://data/building/building_upgrades.json"
const PRESETS_PATH: String = "res://data/building/restaurant_layout_presets.json"

var furniture_items: Array[Dictionary] = []
var furniture_by_id: Dictionary = {}
var expansions: Array[Dictionary] = []
var expansion_by_id: Dictionary = {}
var materials: Dictionary = {} # "floors"|"walls"|"counters"|"exteriors" -> Array[Dictionary]
var upgrades: Array[Dictionary] = []
var upgrade_by_id: Dictionary = {}
var presets: Array[Dictionary] = []


func _init() -> void:
	load_all()


func load_all() -> void:
	furniture_items.clear()
	furniture_by_id.clear()
	for it: Variant in _read_dict(CATALOG_PATH).get("items", []):
		if it is Dictionary:
			furniture_items.append(it)
			furniture_by_id[String(it["id"])] = it

	expansions.clear()
	expansion_by_id.clear()
	for ex: Variant in _read_dict(EXPANSIONS_PATH).get("expansions", []):
		if ex is Dictionary:
			expansions.append(ex)
			expansion_by_id[String(ex["id"])] = ex

	materials = _read_dict(MATERIALS_PATH)

	upgrades.clear()
	upgrade_by_id.clear()
	for up: Variant in _read_dict(UPGRADES_PATH).get("upgrades", []):
		if up is Dictionary:
			upgrades.append(up)
			upgrade_by_id[String(up["id"])] = up

	presets.clear()
	for pr: Variant in _read_dict(PRESETS_PATH).get("presets", []):
		if pr is Dictionary:
			presets.append(pr)


func get_furniture(item_id: String) -> Dictionary:
	return furniture_by_id.get(item_id, {})


func get_furniture_by_category(cat: String) -> Array[Dictionary]:
	if cat.is_empty() or cat == "All":
		return furniture_items.duplicate()
	var out: Array[Dictionary] = []
	for it: Dictionary in furniture_items:
		if String(it.get("category", "")) == cat:
			out.append(it)
	return out


func get_material_entry(surface_group: String, mat_id: String) -> Dictionary:
	for m: Variant in materials.get(surface_group, []):
		if m is Dictionary and String(m.get("id", "")) == mat_id:
			return m
	return {}


func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}
