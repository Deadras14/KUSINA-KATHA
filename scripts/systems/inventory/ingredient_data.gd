class_name IngredientData
extends Resource
## Data-driven ingredient record with integer base-unit measurements (g, mL, pcs) and storage/freshness rules.

@export var ingredient_id: StringName = &""
@export var display_name: String = ""
@export var filipino_name: String = ""
@export var category: StringName = &"vegetables"
@export var base_unit: StringName = &"g" # g, ml, pcs
@export var purchase_unit_label: String = "kg"
@export var purchase_base_qty: int = 1000
@export var purchase_price_centavos: int = 5000
@export var recommended_storage: StringName = &"DRY_STORAGE"
@export var freshness_hours_proper: float = 72.0
@export var freshness_hours_improper: float = 18.0
@export var stack_limit_base: int = 20000
@export var unlock_stage: int = 1
@export var suppliers: PackedStringArray = []
@export var icon_path: String = ""
@export var model_path: String = ""


static func from_dict(d: Dictionary) -> IngredientData:
	var item: IngredientData = IngredientData.new()
	item.ingredient_id = StringName(String(d.get("ingredient_id", "")))
	item.display_name = String(d.get("display_name", ""))
	item.filipino_name = String(d.get("filipino_name", ""))
	item.category = StringName(String(d.get("category", "vegetables")))
	item.base_unit = StringName(String(d.get("base_unit", "g")))
	item.purchase_unit_label = String(d.get("purchase_unit_label", "kg"))
	item.purchase_base_qty = int(d.get("purchase_base_qty", 1000))
	item.purchase_price_centavos = int(d.get("purchase_price_centavos", 5000))
	item.recommended_storage = StringName(String(d.get("recommended_storage", "DRY_STORAGE")))
	item.freshness_hours_proper = float(d.get("freshness_hours_proper", 72.0))
	item.freshness_hours_improper = float(d.get("freshness_hours_improper", 18.0))
	item.stack_limit_base = int(d.get("stack_limit_base", 20000))
	item.unlock_stage = int(d.get("unlock_stage", 1))
	var sup_arr: PackedStringArray = []
	for s: Variant in d.get("suppliers", []):
		sup_arr.append(String(s))
	item.suppliers = sup_arr
	item.icon_path = String(d.get("icon_path", ""))
	item.model_path = String(d.get("model_path", ""))
	return item


func format_base_quantity(qty_base: int) -> String:
	var safe_qty: int = maxi(0, qty_base)
	match base_unit:
		&"g":
			if safe_qty >= 1000:
				return "%.2f kg" % (float(safe_qty) / 1000.0)
			return "%d g" % safe_qty
		&"ml":
			if safe_qty >= 1000:
				return "%.2f L" % (float(safe_qty) / 1000.0)
			return "%d mL" % safe_qty
		_:
			return "%d pcs" % safe_qty
