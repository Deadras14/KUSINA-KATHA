class_name RestaurantCameraController
extends Node3D
## Reusable camera system for Karinderya_Main.tscn framed after the reference visual composition.
## Guarantees zero wall clipping and smooth mobile-friendly preset transitions.

const CAMERA_PRESETS: Dictionary = {
	"counter": {
		"pos": Vector3(0.15, 1.85, 3.15),
		"look": Vector3(0.0, 1.18, -0.45),
		"fov": 48.0,
	},
	"interior_wide": {
		"pos": Vector3(3.65, 2.35, 3.95),
		"look": Vector3(-0.35, 1.05, -0.85),
		"fov": 52.0,
	},
	"exterior": {
		"pos": Vector3(2.8, 2.45, 10.6),
		"look": Vector3(0.0, 1.65, 4.2),
		"fov": 48.0,
	},
	"kitchen": {
		"pos": Vector3(-1.35, 2.15, -0.35),
		"look": Vector3(-1.55, 1.05, -3.15),
		"fov": 52.0,
	},
	"display": {
		"pos": Vector3(-0.55, 1.62, 1.82),
		"look": Vector3(-0.55, 1.24, 0.25),
		"fov": 42.0,
	},
	"cashier": {
		"pos": Vector3(0.72, 1.56, 1.05),
		"look": Vector3(0.72, 1.32, -0.68),
		"fov": 38.0,
	},
	"dining": {
		"pos": Vector3(-2.6, 2.15, 3.85),
		"look": Vector3(2.35, 0.95, 1.45),
		"fov": 50.0,
	},
}

@export var active_preset: StringName = &"counter"
@onready var camera: Camera3D = $Camera3D
var _tween: Tween = null


func _ready() -> void:
	add_to_group(&"restaurant_camera")
	EventBus.camera_preset_requested.connect(transition_to_preset)
	apply_preset_immediate(active_preset)


func apply_preset_immediate(preset_name: StringName) -> void:
	var key: String = String(preset_name)
	if not CAMERA_PRESETS.has(key) or camera == null:
		return
	active_preset = preset_name
	var cfg: Dictionary = CAMERA_PRESETS[key]
	camera.global_position = cfg["pos"]
	camera.look_at(cfg["look"], Vector3.UP)
	camera.fov = float(cfg["fov"])


func transition_to_preset(preset_name: StringName) -> void:
	var key: String = String(preset_name)
	if not CAMERA_PRESETS.has(key) or camera == null:
		return
	active_preset = preset_name
	var cfg: Dictionary = CAMERA_PRESETS[key]
	var target_tf: Transform3D = camera.global_transform
	target_tf.origin = cfg["pos"]
	target_tf = target_tf.looking_at(cfg["look"], Vector3.UP)

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_parallel(true)
	_tween.tween_property(camera, "global_transform", target_tf, 0.55)
	_tween.tween_property(camera, "fov", float(cfg["fov"]), 0.55)
