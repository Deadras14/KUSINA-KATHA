class_name FemaleCashierController
extends CharacterBody3D
## Main female karinderya cashier ("Ate Maya") controller.
## Hosts the anime-inspired character model, warm brown karinderya apron attachment,
## collision capsule, attachment markers, and multi-state AnimationPlayer supporting
## Idle, Standing, Breathing, LookingAround, Smiling, Talking, Waving, HandInteraction, and ServingPreparation.

const DEFAULT_MODEL_PATH: String = "res://assets/characters/mint/anime-girl-in-casual-clothes.glb"
const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

@export_file("*.glb", "*.gltf") var character_model_path: String = DEFAULT_MODEL_PATH
@export var initial_state: StringName = &"Idle"

@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_mount: Node3D = $VisualPivot/ModelMount
@onready var apron_mesh: MeshInstance3D = $VisualPivot/KarinderyaApron
@onready var anim_player: AnimationPlayer = $AnimationPlayer

var has_skeletal_rig: bool = false
var _rig_anim_player: AnimationPlayer = null
var current_state: StringName = &"Idle"


func _ready() -> void:
	add_to_group(&"cashier")
	add_to_group(&"characters")
	_load_model()
	_build_procedural_animation_library()
	play_state(initial_state)


func _load_model() -> void:
	for child: Node in model_mount.get_children():
		child.queue_free()
	if not ResourceLoader.exists(character_model_path):
		push_warning("FemaleCashierController: Missing model at %s" % character_model_path)
		return
	var packed: PackedScene = load(character_model_path) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	model_mount.add_child(inst)
	_auto_ground(inst)

	has_skeletal_rig = _find_node_by_class(inst, "Skeleton3D") != null
	_rig_anim_player = _find_node_by_class(inst, "AnimationPlayer") as AnimationPlayer
	if has_skeletal_rig and _rig_anim_player != null and ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
		var lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
		if lib != null and not _rig_anim_player.has_animation_library(&"restaurant"):
			_rig_anim_player.add_animation_library(&"restaurant", lib)


func play_state(state_name: StringName) -> void:
	current_state = state_name
	if has_skeletal_rig and _rig_anim_player != null:
		var skeletal_map: Dictionary = {
			&"Idle": &"restaurant/Idle",
			&"Standing": &"restaurant/Idle",
			&"Breathing": &"restaurant/Idle",
			&"LookingAround": &"restaurant/Idle",
			&"Smiling": &"restaurant/Yes",
			&"Talking": &"restaurant/Yes",
			&"Waving": &"restaurant/Wave",
			&"HandInteraction": &"restaurant/Assembly_Loop",
			&"ServingPreparation": &"restaurant/Idle_Holding",
			&"Walking": &"restaurant/Walk",
		}
		var mapped: StringName = skeletal_map.get(state_name, &"restaurant/Idle")
		if _rig_anim_player.has_animation(mapped):
			_rig_anim_player.play(mapped)
			return
	if anim_player != null and anim_player.has_animation(state_name):
		anim_player.play(state_name)


func _build_procedural_animation_library() -> void:
	if anim_player == null:
		return
	var lib: AnimationLibrary = AnimationLibrary.new()
	# 1. Idle / Breathing (gentle torso breathing + subtle weight shift)
	lib.add_animation(&"Idle", _make_scale_rot_anim(2.8, Vector3(1.0, 1.012, 1.0), Vector3(0.0, 0.04, 0.0), true))
	lib.add_animation(&"Standing", _make_scale_rot_anim(3.2, Vector3(1.0, 1.006, 1.0), Vector3(0.0, 0.015, 0.0), true))
	lib.add_animation(&"Breathing", _make_scale_rot_anim(2.4, Vector3(1.004, 1.016, 1.004), Vector3.ZERO, true))
	lib.add_animation(&"LookingAround", _make_scale_rot_anim(3.6, Vector3(1.0, 1.008, 1.0), Vector3(0.0, 0.18, 0.0), true))
	lib.add_animation(&"Smiling", _make_scale_rot_anim(1.4, Vector3(1.0, 1.022, 1.0), Vector3(-0.03, 0.03, 0.0), false))
	lib.add_animation(&"Talking", _make_scale_rot_anim(1.1, Vector3(1.0, 1.018, 1.0), Vector3(0.04, 0.06, 0.0), true))
	lib.add_animation(&"Waving", _make_scale_rot_anim(1.2, Vector3(1.0, 1.025, 1.0), Vector3(0.0, 0.10, 0.05), true))
	lib.add_animation(&"HandInteraction", _make_scale_rot_anim(0.9, Vector3(1.0, 0.99, 1.0), Vector3(0.06, 0.0, 0.0), false))
	lib.add_animation(&"ServingPreparation", _make_scale_rot_anim(1.5, Vector3(1.0, 1.01, 1.0), Vector3(0.05, -0.08, 0.0), true))
	if anim_player.has_animation_library(&""):
		anim_player.remove_animation_library(&"")
	anim_player.add_animation_library(&"", lib)


func _make_scale_rot_anim(duration: float, peak_scale: Vector3, peak_rot: Vector3, loop: bool) -> Animation:
	var a: Animation = Animation.new()
	a.length = duration
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var t_scale: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_scale, NodePath("VisualPivot:scale"))
	a.track_insert_key(t_scale, 0.0, Vector3.ONE)
	a.track_insert_key(t_scale, duration * 0.5, peak_scale)
	a.track_insert_key(t_scale, duration, Vector3.ONE)

	var t_rot: int = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_rot, NodePath("VisualPivot:rotation"))
	a.track_insert_key(t_rot, 0.0, Vector3.ZERO)
	a.track_insert_key(t_rot, duration * 0.33, peak_rot)
	a.track_insert_key(t_rot, duration * 0.67, -peak_rot * 0.7)
	a.track_insert_key(t_rot, duration, Vector3.ZERO)
	return a


func _auto_ground(root_node: Node3D) -> void:
	var min_y: float = INF
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is VisualInstance3D:
			var aabb: AABB = (n as VisualInstance3D).get_aabb()
			if aabb.size.length_squared() > 0.0001:
				min_y = minf(min_y, aabb.position.y)
		for c: Node in n.get_children():
			stack.append(c)
	if min_y != INF and absf(min_y) > 0.02:
		root_node.position.y -= min_y


func _find_node_by_class(node: Node, cname: String) -> Node:
	if node.is_class(cname):
		return node
	for c: Node in node.get_children():
		var found: Node = _find_node_by_class(c, cname)
		if found != null:
			return found
	return null
