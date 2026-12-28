class_name ChoppingController
extends Node3D
## Cutting board chopping controller transitioning 3D ingredient visuals from WHOLE -> CHOPPED/SLICED/DICED/MINCED.

signal chop_completed(ingredient_id: StringName, prep_state: String)

const CHOPPED_MODEL_MAP: Dictionary = {
	"carrot": {"whole": "res://assets/ingredients/kenney/carrot.glb", "chopped": "res://assets/ingredients/kaykit/food_ingredient_carrot_chopped.gltf"},
	"tomato": {"whole": "res://assets/ingredients/kenney/tomato.glb", "chopped": "res://assets/ingredients/kenney/tomato-slice.glb"},
	"onion": {"whole": "res://assets/ingredients/kenney/onion.glb", "chopped": "res://assets/ingredients/kaykit/food_ingredient_onion_chopped.gltf"},
	"garlic": {"whole": "res://assets/ingredients/kaykit/food_ingredient_onion.gltf", "chopped": "res://assets/ingredients/kaykit/food_ingredient_onion_chopped.gltf"},
	"potato": {"whole": "res://assets/ingredients/kaykit/food_ingredient_potato.gltf", "chopped": "res://assets/ingredients/kaykit/food_ingredient_potato_chopped.gltf"},
	"cabbage": {"whole": "res://assets/ingredients/kenney/cabbage.glb", "chopped": "res://assets/ingredients/kaykit/food_ingredient_lettuce_chopped.gltf"},
	"eggplant": {"whole": "res://assets/ingredients/kenney/eggplant.glb", "chopped": "res://assets/ingredients/quaternius_food/Eggplant.fbx"},
	"bell_pepper": {"whole": "res://assets/ingredients/kenney/paprika.glb", "chopped": "res://assets/ingredients/kenney/paprika-slice.glb"},
	"chicken_thigh": {"whole": "res://assets/ingredients/quaternius_food/ChickenLeg.fbx", "chopped": "res://assets/ingredients/kaykit/food_ingredient_steak_pieces.gltf"},
	"pork_belly": {"whole": "res://assets/ingredients/kenney/meat-raw.glb", "chopped": "res://assets/ingredients/kaykit/food_ingredient_steak_pieces.gltf"},
}

@onready var item_mount: Node3D = get_node_or_null("ItemMount") as Node3D
@onready var knife_node: Node3D = get_node_or_null("KnifeNode") as Node3D

var current_ingredient: StringName = &""
var is_chopped_visual: bool = false


func show_ingredient(ingredient_id: StringName, chopped: bool = false) -> void:
	current_ingredient = ingredient_id
	is_chopped_visual = chopped
	if item_mount == null:
		return
	for c: Node in item_mount.get_children():
		c.queue_free()
	var spec: Dictionary = CHOPPED_MODEL_MAP.get(String(ingredient_id), CHOPPED_MODEL_MAP["carrot"])
	var mpath: String = String(spec["chopped"] if chopped else spec["whole"])
	if ResourceLoader.exists(mpath):
		var ps: PackedScene = load(mpath) as PackedScene
		if ps != null:
			item_mount.add_child(ps.instantiate())


func perform_chop(ingredient_id: StringName, target_prep: String = "CHOPPED") -> void:
	show_ingredient(ingredient_id, true)
	AudioManager.play_ui_tap()
	if knife_node != null:
		var tw: Tween = create_tween()
		tw.tween_property(knife_node, "rotation:x", deg_to_rad(-28.0), 0.08)
		tw.tween_property(knife_node, "rotation:x", 0.0, 0.10)
	chop_completed.emit(ingredient_id, target_prep)
