class_name PlayerCameraController
extends Node3D
## Third-person elevated cozy follow camera with SpringArm3D wall collision avoidance,
## smooth follow, adjustable height/distance/zoom, and optional yaw orbit.

@export var target_path: NodePath
@export var follow_height: float = 1.48
@export var follow_smoothing: float = 8.5
@export var camera_distance: float = 4.35
@export var min_distance: float = 2.6
@export var max_distance: float = 6.2
@export var pitch_degrees: float = -30.0
@export var yaw_degrees: float = 0.0
@export var rotation_sensitivity: float = 0.25
@export var make_current_on_ready: bool = true

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _target: Node3D = null
var _is_dragging: bool = false


func _ready() -> void:
	add_to_group(&"player_camera")
	_resolve_target()
	_apply_rig_settings()
	if make_current_on_ready and camera != null:
		camera.current = true
	if _target != null:
		global_position = _target.global_position + Vector3(0.0, follow_height, 0.0)


func _resolve_target() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	if _target == null:
		_target = get_tree().get_first_node_in_group(&"player") as Node3D


func _apply_rig_settings() -> void:
	if spring_arm != null:
		spring_arm.spring_length = clampf(camera_distance, min_distance, max_distance)
		spring_arm.rotation_degrees = Vector3(pitch_degrees, yaw_degrees, 0.0)


func set_camera_zoom(new_distance: float) -> void:
	camera_distance = clampf(new_distance, min_distance, max_distance)
	if spring_arm != null:
		spring_arm.spring_length = camera_distance


func activate_follow_camera() -> void:
	if camera != null:
		camera.current = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_camera_zoom(camera_distance - 0.35)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_camera_zoom(camera_distance + 0.35)
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		yaw_degrees = wrapf(yaw_degrees - (mm.relative.x * rotation_sensitivity), -180.0, 180.0)
		pitch_degrees = clampf(pitch_degrees - (mm.relative.y * rotation_sensitivity * 0.6), -52.0, -14.0)
		_apply_rig_settings()


func _physics_process(delta: float) -> void:
	if _target == null:
		_resolve_target()
		if _target == null:
			return
	var desired_pos: Vector3 = _target.global_position + Vector3(0.0, follow_height, 0.0)
	global_position = global_position.lerp(desired_pos, clampf(delta * follow_smoothing, 0.0, 1.0))
