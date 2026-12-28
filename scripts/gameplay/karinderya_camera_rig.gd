class_name KarinderyaCameraRig
extends Node3D
## Restaurant simulator camera system framed after the KUSINA KATHA reference composition:
## warm afternoon angle across the wooden turo-turo service counter, glass display trays, and cashier,
## with smooth mobile transitions to Kitchen Cooking View and Dining Hall View.

const PRESETS: Dictionary = {
	"counter": {
		"pos": Vector3(0.15, 1.82, 3.35),
		"look": Vector3(-0.15, 1.18, -0.35),
		"fov": 46.0,
	},
	"kitchen": {
		"pos": Vector3(-1.45, 2.35, 0.85),
		"look": Vector3(-1.55, 1.05, -2.55),
		"fov": 50.0,
	},
	"dining": {
		"pos": Vector3(3.15, 2.25, 3.65),
		"look": Vector3(0.55, 1.05, 0.25),
		"fov": 50.0,
	},
}

@export var active_preset: StringName = &"counter"
@onready var camera: Camera3D = $Camera3D
var _tween: Tween = null


func _ready() -> void:
	EventBus.camera_preset_requested.connect(transition_to_preset)
	apply_preset_immediate(active_preset)


func apply_preset_immediate(preset_name: StringName) -> void:
	var key: String = String(preset_name)
	if not PRESETS.has(key) or camera == null:
		return
	active_preset = preset_name
	var cfg: Dictionary = PRESETS[key]
	camera.global_position = cfg["pos"]
	camera.look_at(cfg["look"], Vector3.UP)
	camera.fov = float(cfg["fov"])


func transition_to_preset(preset_name: StringName) -> void:
	var key: String = String(preset_name)
	if not PRESETS.has(key) or camera == null:
		return
	active_preset = preset_name
	var cfg: Dictionary = PRESETS[key]
	var target_transform: Transform3D = camera.global_transform
	target_transform.origin = cfg["pos"]
	target_transform = target_transform.looking_at(cfg["look"], Vector3.UP)

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_parallel(true)
	_tween.tween_property(camera, "global_transform", target_transform, 0.55)
	_tween.tween_property(camera, "fov", float(cfg["fov"]), 0.55)
