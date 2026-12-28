class_name CharacterVisualRig
extends Node3D
## Instantiates a 3D character model (.glb or .gltf), attaches the shared restaurant AnimationLibrary
## when a compatible Skeleton3D is present, or provides gentle mobile-safe procedural breathing idle
## for static high-detail anime meshes pending skeletal rigging.

const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

@export_file("*.glb", "*.gltf") var model_path: String = ""
@export var initial_animation: StringName = &"Idle"
@export var enable_procedural_idle_on_static: bool = true

var model_instance: Node3D = null
var anim_player: AnimationPlayer = null
var has_skeleton: bool = false
var _phase_offset: float = 0.0
var _base_scale: Vector3 = Vector3.ONE


func _ready() -> void:
	_phase_offset = float(get_instance_id() % 997) * 0.013
	_base_scale = scale
	if not model_path.is_empty():
		load_character_model(model_path)


func load_character_model(path: String) -> bool:
	if model_instance != null:
		model_instance.queue_free()
		model_instance = null
	if not ResourceLoader.exists(path):
		push_warning("CharacterVisualRig: Missing model at %s" % path)
		return false
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return false
	model_instance = packed.instantiate() as Node3D
	add_child(model_instance)
	_auto_ground_model(model_instance)

	has_skeleton = _find_first_of_type(model_instance, "Skeleton3D") != null
	anim_player = _find_first_of_type(model_instance, "AnimationPlayer") as AnimationPlayer

	if has_skeleton and anim_player != null:
		if ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
			var shared_lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
			if shared_lib != null and not anim_player.has_animation_library(&"restaurant"):
				anim_player.add_animation_library(&"restaurant", shared_lib)
		play_clip(initial_animation)
	return true


func play_clip(clip_name: StringName) -> void:
	if anim_player == null:
		return
	if anim_player.has_animation(clip_name):
		anim_player.play(clip_name)
	elif anim_player.has_animation(StringName("restaurant/" + String(clip_name))):
		anim_player.play(StringName("restaurant/" + String(clip_name)))


func _process(_delta: float) -> void:
	if has_skeleton or not enable_procedural_idle_on_static or model_instance == null:
		return
	var t: float = (Time.get_ticks_msec() * 0.0022) + _phase_offset
	var breath: float = 1.0 + (sin(t) * 0.008)
	model_instance.scale = Vector3(1.0, breath, 1.0)


func _find_first_of_type(root: Node, target_class: String) -> Node:
	if root.is_class(target_class):
		return root
	for child: Node in root.get_children():
		var found: Node = _find_first_of_type(child, target_class)
		if found != null:
			return found
	return null


func _auto_ground_model(root_node: Node3D) -> void:
	var min_y: float = INF
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is VisualInstance3D:
			var vi: VisualInstance3D = n as VisualInstance3D
			var aabb: AABB = vi.get_aabb()
			if aabb.size.length_squared() > 0.0001:
				var bottom_local: Vector3 = Vector3(aabb.position.x, aabb.position.y, aabb.position.z)
				min_y = minf(min_y, bottom_local.y)
		for child: Node in n.get_children():
			stack.append(child)
	if min_y != INF and absf(min_y) > 0.02:
		root_node.position.y -= min_y
