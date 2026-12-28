class_name PanController
extends Node3D
## Interactive Wok / Frying Pan vessel supporting frying, sauteing, stirring, flipping, and 3D state visuals.

@export var vessel_type: String = "FRYING_PAN" # FRYING_PAN or WOK
@onready var food_state: FoodStateManager = get_node_or_null("FoodStateManager") as FoodStateManager

var contents: PackedStringArray = []
var stir_count: int = 0
var flip_count: int = 0


func add_item(item_id: String) -> void:
	if not contents.has(item_id):
		contents.append(item_id)
	if food_state != null:
		food_state.set_food_visual_state(FoodStateManager.VisualState.RAW)


func perform_stir() -> void:
	stir_count += 1
	AudioManager.play_cue(&"stove_sizzle", &"SFX")


func perform_flip() -> void:
	flip_count += 1
	AudioManager.play_cue(&"stove_sizzle", &"SFX")


func clear_vessel() -> void:
	contents.clear()
	stir_count = 0
	flip_count = 0
	if food_state != null:
		food_state.set_food_visual_state(FoodStateManager.VisualState.EMPTY)
