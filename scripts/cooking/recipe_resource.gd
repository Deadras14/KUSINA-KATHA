class_name RecipeResource
extends Resource
## Data-driven resource defining an authentic Filipino karinderya dish and its cooking workflow.

@export var recipe_id: StringName = &""
@export var dish_name_fil: String = ""
@export var dish_name_en: String = ""
@export var dish_category: StringName = &"ulam" # ulam, kanin, sabaw, merienda, palamig
@export var regional_note: String = ""
@export var selling_price_centavos: int = 6500
@export var servings_per_batch: int = 8
@export var target_temp_celsius: float = 95.0
@export var cook_duration_sec: float = 25.0
@export var unlock_stage: int = 1

## Dictionary mapping ingredient_id (String) -> quantity_units (float).
@export var required_ingredients: Dictionary = {}

## Ordered preparation step dictionaries: {"action": String, "station": String, "duration_sec": float, "instruction": String}
@export var preparation_steps: Array[Dictionary] = []

@export_file("*.glb", "*.gltf", "*.fbx") var plated_model_path: String = ""
@export_file("*.glb", "*.gltf", "*.fbx") var pot_or_tray_model_path: String = ""
@export_file("*.png", "*.svg") var icon_path: String = ""
