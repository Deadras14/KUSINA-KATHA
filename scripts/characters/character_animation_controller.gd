class_name CharacterAnimationController
extends Node
## Reusable skeletal animation controller shared across Player, Customers, and Staff (Phase 8.5).
## Validates AnimationPlayer clip availability, blends smoothly (0.16s), and syncs Walk/Run playback speed to velocity.

const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

var anim_player: AnimationPlayer = null
var has_skeletal_rig: bool = false
var current_clip: StringName = &""


func bind_model(model_root: Node3D) -> bool:
	has_skeletal_rig = _find_node_by_class(model_root, "Skeleton3D") != null
	anim_player = _find_node_by_class(model_root, "AnimationPlayer") as AnimationPlayer
	if has_skeletal_rig and anim_player != null and ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
		var lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
		if lib != null and not anim_player.has_animation_library(&"restaurant"):
			anim_player.add_animation_library(&"restaurant", lib)
	return has_skeletal_rig and anim_player != null


func play_clip(clip_name: StringName, blend_sec: float = 0.16, speed_scale: float = 1.0) -> bool:
	if not has_skeletal_rig or anim_player == null:
		return false
	var target: StringName = clip_name
	if not anim_player.has_animation(target):
		var prefixed: StringName = StringName("restaurant/" + String(clip_name))
		if anim_player.has_animation(prefixed):
			target = prefixed
		else:
			return false
	anim_player.speed_scale = speed_scale
	if anim_player.current_animation != target or not anim_player.is_playing():
		anim_player.play(target, blend_sec)
		current_clip = target
	return true


func _find_node_by_class(node: Node, cname: String) -> Node:
	if node.is_class(cname):
		return node
	for c: Node in node.get_children():
		var found: Node = _find_node_by_class(c, cname)
		if found != null:
			return found
	return null
