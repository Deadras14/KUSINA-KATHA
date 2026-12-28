class_name IngredientResource
extends Resource
## Data-driven resource defining an authentic raw or prepped karinderya ingredient.

@export var ingredient_id: StringName = &""
@export var display_name_fil: String = ""
@export var display_name_en: String = ""
@export var category: StringName = &"vegetable" # meat, poultry, seafood, vegetable, grain, condiment, dairy
@export var unit_label: String = "kg"
@export var market_cost_centavos: int = 5000
@export var shelf_life_days: int = 3
@export var requires_washing: bool = true
@export var requires_chopping: bool = true
@export_file("*.glb", "*.gltf", "*.fbx") var raw_model_path: String = ""
@export_file("*.glb", "*.gltf", "*.fbx") var chopped_model_path: String = ""
@export_file("*.glb", "*.gltf", "*.fbx") var cooked_model_path: String = ""
@export_file("*.png", "*.svg") var icon_path: String = ""
