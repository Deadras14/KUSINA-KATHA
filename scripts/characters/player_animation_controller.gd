class_name PlayerAnimationController
extends Node
## Smoothly blends Player animation states: Idle, Walking, Running, Turning, PickingUp, Dropping, Interacting, Carrying.
## Uses skeletal `quaternius_restaurant_anims.tres` when a Skeleton3D is available, or natural procedural motion
## for static Mint anime character meshes (strictly stopping walk bob when speed is near zero).

enum AnimState {
	IDLE = 0,
	WALKING = 1,
	RUNNING = 2,
	TURNING = 3,
	PICKING_UP = 4,
	DROPPING = 5,
	INTERACTING = 6,
	CARRYING_IDLE = 7,
	CARRYING_WALK = 8,
}

const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

@export var visual_pivot_path: NodePath
@export var blend_speed: float = 12.0

var current_state: AnimState = AnimState.IDLE
var has_skeletal_rig: bool = false

var _pivot: Node3D = null
var _rig_anim_player: AnimationPlayer = null
var _stride_phase: float = 0.0
var _one_shot_timer: float = 0.0
var _one_shot_state: AnimState = AnimState.IDLE


func _ready() -> void:
	_pivot = get_node_or_null(visual_pivot_path) as Node3D


func bind_model_root(model_root: Node3D) -> void:
	has_skeletal_rig = _find_class(model_root, "Skeleton3D") != null
	_rig_anim_player = _find_class(model_root, "AnimationPlayer") as AnimationPlayer
	if has_skeletal_rig and _rig_anim_player != null and ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
		var lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
		if lib != null and not _rig_anim_player.has_animation_library(&"restaurant"):
			_rig_anim_player.add_animation_library(&"restaurant", lib)


func trigger_one_shot(state: AnimState, duration_sec: float = 0.35) -> void:
	_one_shot_state = state
	_one_shot_timer = duration_sec
	current_state = state


func update_locomotion(delta: float, planar_speed: float, walk_speed: float, is_running_flag: bool, turn_delta_rad: float, is_carrying: bool) -> void:
	if _one_shot_timer > 0.0:
		_one_shot_timer = maxf(0.0, _one_shot_timer - delta)
		current_state = _one_shot_state
	else:
		if planar_speed > 0.18:
			if is_carrying:
				current_state = AnimState.CARRYING_WALK
			elif is_running_flag and planar_speed > (walk_speed * 1.12):
				current_state = AnimState.RUNNING
			else:
				current_state = AnimState.WALKING
		elif absf(turn_delta_rad) > 0.04:
			current_state = AnimState.TURNING
		else:
			current_state = AnimState.CARRYING_IDLE if is_carrying else AnimState.IDLE

	if has_skeletal_rig and _rig_anim_player != null:
		var spd_scale: float = 1.0
		if current_state == AnimState.WALKING or current_state == AnimState.CARRYING_WALK:
			spd_scale = clampf(planar_speed / maxf(0.5, walk_speed), 0.75, 1.35)
		elif current_state == AnimState.RUNNING:
			spd_scale = clampf(planar_speed / maxf(0.5, walk_speed), 1.15, 1.65)
		_apply_skeletal_clip(spd_scale)
		return

	if _pivot == null:
		return

	var target_pos_y: float = 0.0
	var target_pitch: float = 0.0
	var target_roll: float = 0.0
	var target_scale: Vector3 = Vector3.ONE

	match current_state:
		AnimState.IDLE, AnimState.CARRYING_IDLE:
			var t_idle: float = Time.get_ticks_msec() * 0.0024
			target_scale = Vector3(1.0, 1.0 + sin(t_idle) * 0.008, 1.0)
			target_pitch = 0.04 if current_state == AnimState.CARRYING_IDLE else 0.0
		AnimState.WALKING, AnimState.CARRYING_WALK:
			_stride_phase += delta * 9.5
			target_pos_y = absf(sin(_stride_phase)) * 0.045
			target_pitch = 0.075
			target_roll = sin(_stride_phase) * 0.04
		AnimState.RUNNING:
			_stride_phase += delta * 14.0
			target_pos_y = absf(sin(_stride_phase)) * 0.085
			target_pitch = 0.16
			target_roll = sin(_stride_phase) * 0.065
		AnimState.TURNING:
			target_roll = clampf(-turn_delta_rad * 0.6, -0.09, 0.09)
		AnimState.PICKING_UP, AnimState.DROPPING:
			target_pos_y = -0.06
			target_pitch = 0.22
		AnimState.INTERACTING:
			target_pitch = 0.12
			target_scale = Vector3(1.0, 1.015, 1.0)

	var w: float = clampf(delta * blend_speed, 0.0, 1.0)
	_pivot.position.y = lerpf(_pivot.position.y, target_pos_y, w)
	_pivot.rotation.x = lerpf(_pivot.rotation.x, target_pitch, w)
	_pivot.rotation.z = lerpf(_pivot.rotation.z, target_roll, w)
	_pivot.scale = _pivot.scale.lerp(target_scale, w)


func get_state_name() -> String:
	return String(AnimState.keys()[current_state])


func _apply_skeletal_clip(speed_scale: float = 1.0) -> void:
	var clip_map: Dictionary = {
		AnimState.IDLE: &"restaurant/Idle",
		AnimState.WALKING: &"restaurant/Walk",
		AnimState.RUNNING: &"restaurant/Run",
		AnimState.TURNING: &"restaurant/Walk",
		AnimState.PICKING_UP: &"restaurant/Assembly_Start",
		AnimState.DROPPING: &"restaurant/Assembly_End",
		AnimState.INTERACTING: &"restaurant/Assembly_Loop",
		AnimState.CARRYING_IDLE: &"restaurant/Idle_Holding",
		AnimState.CARRYING_WALK: &"restaurant/Walk_Holding",
	}
	var target: StringName = clip_map.get(current_state, &"restaurant/Idle")
	_rig_anim_player.speed_scale = speed_scale
	if _rig_anim_player.has_animation(target) and (_rig_anim_player.current_animation != target or not _rig_anim_player.is_playing()):
		_rig_anim_player.play(target, 0.16)


func _find_class(root_node: Node, cname: String) -> Node:
	if root_node.is_class(cname):
		return root_node
	for c: Node in root_node.get_children():
		var found: Node = _find_class(c, cname)
		if found != null:
			return found
	return null
