class_name CustomerSeat
extends Node3D
## Reusable dining seat marker managing occupancy, facing direction, table ID, meal mount, and cleaning status.

@export var table_id: StringName = &"table_1"
@export var seat_id: String = "T1_S1"
@export var face_target_offset: Vector3 = Vector3(0, 0, 0.78)

@onready var meal_mount: Node3D = get_node_or_null("TableMealMount") as Node3D

var occupied_by_customer_id: String = ""
var needs_cleaning: bool = false


func is_available() -> bool:
	return occupied_by_customer_id.is_empty() and not needs_cleaning


func reserve_seat(customer_id: String) -> bool:
	if not is_available():
		return false
	occupied_by_customer_id = customer_id
	return true


func release_seat(mark_dirty: bool = true) -> void:
	occupied_by_customer_id = ""
	if mark_dirty:
		needs_cleaning = true
	clear_table_meal()


func clean_seat() -> void:
	needs_cleaning = false


func show_served_meal(model_path: String) -> void:
	clear_table_meal()
	if meal_mount == null or model_path.is_empty() or not ResourceLoader.exists(model_path):
		return
	var ps: PackedScene = load(model_path) as PackedScene
	if ps != null:
		var inst: Node3D = ps.instantiate() as Node3D
		if inst != null:
			var s: float = 0.24 if model_path.contains("kaykit") else 0.72
			inst.scale = Vector3.ONE * s
			meal_mount.add_child(inst)


func clear_table_meal() -> void:
	if meal_mount == null:
		return
	for c: Node in meal_mount.get_children():
		c.queue_free()


func get_look_target_world() -> Vector3:
	return global_position + face_target_offset
