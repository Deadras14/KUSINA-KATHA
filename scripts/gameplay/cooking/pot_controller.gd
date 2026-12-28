class_name PotController
extends Node3D
## Interactive Cooking Pot / Saucepan / Rice Cooker vessel supporting boiling, simmering, lid cover/uncover, and steam.

@export var vessel_type: String = "POT" # POT or RICE_COOKER
@onready var lid_node: Node3D = get_node_or_null("LidNode") as Node3D
@onready var food_state: FoodStateManager = get_node_or_null("FoodStateManager") as FoodStateManager

var contents: PackedStringArray = []
var is_covered: bool = false
var stir_count: int = 0


func set_covered(covered: bool) -> void:
	is_covered = covered
	if lid_node != null:
		lid_node.visible = covered
	AudioManager.play_ui_tap()


func add_item(item_id: String) -> void:
	if not contents.has(item_id):
		contents.append(item_id)
	if food_state != null:
		food_state.set_food_visual_state(FoodStateManager.VisualState.RAW)


func perform_stir() -> void:
	stir_count += 1
	AudioManager.play_ui_tap()


func clear_vessel() -> void:
	contents.clear()
	is_covered = false
	stir_count = 0
	if lid_node != null:
		lid_node.visible = false
	if food_state != null:
		food_state.set_food_visual_state(FoodStateManager.VisualState.EMPTY)
