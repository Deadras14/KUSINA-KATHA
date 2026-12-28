class_name EmployeeCharacterController
extends CharacterBody3D
## Reusable restaurant employee foundation supporting Cook, Cashier, Server, and Cleaner roles.
## Uses rigged 43-joint Quaternius characters bound to the 30-clip restaurant AnimationLibrary.

const ROLE_MODELS: Dictionary = {
	"Cook": {"path": "res://assets/characters/quaternius_normal/Panda.gltf", "anim": &"Pan_Loop"},
	"Cashier": {"path": "res://assets/characters/quaternius_normal/Rabbit_Purple.gltf", "anim": &"Idle"},
	"Server": {"path": "res://assets/characters/quaternius_normal/Rabbit_Blond.gltf", "anim": &"Idle_Holding"},
	"Cleaner": {"path": "res://assets/characters/quaternius_normal/Rabbit_Cyan.gltf", "anim": &"Assembly_Loop"},
}

const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

@export_enum("Cook", "Cashier", "Server", "Cleaner") var staff_role: String = "Cook"
@export var employee_profile: EmployeeProfileResource = null

@onready var model_mount: Node3D = $VisualPivot/ModelMount

var _anim_player: AnimationPlayer = null


func _ready() -> void:
	add_to_group(&"employees")
	add_to_group(&"characters")
	load_employee_visual()


func load_employee_visual() -> void:
	for c: Node in model_mount.get_children():
		c.queue_free()

	var spec: Dictionary = ROLE_MODELS.get(staff_role, ROLE_MODELS["Cook"])
	var mpath: String = String(spec["path"])
	var anim_clip: StringName = spec["anim"]
	if employee_profile != null and not employee_profile.character_model_path.is_empty():
		mpath = employee_profile.character_model_path
		anim_clip = employee_profile.default_idle_animation

	if not ResourceLoader.exists(mpath):
		push_warning("EmployeeCharacterController: Missing model %s" % mpath)
		return
	var ps: PackedScene = load(mpath) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	model_mount.add_child(inst)
	model_mount.scale = Vector3.ONE * 0.44

	_anim_player = _find_node_by_class(inst, "AnimationPlayer") as AnimationPlayer
	if _anim_player != null:
		if ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
			var lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
			if lib != null and not _anim_player.has_animation_library(&"restaurant"):
				_anim_player.add_animation_library(&"restaurant", lib)
		play_work_animation(anim_clip)


func play_work_animation(clip_name: StringName) -> void:
	if _anim_player == null:
		return
	if _anim_player.has_animation(clip_name):
		_anim_player.play(clip_name)
	elif _anim_player.has_animation(StringName("restaurant/" + String(clip_name))):
		_anim_player.play(StringName("restaurant/" + String(clip_name)))


func _find_node_by_class(node: Node, cname: String) -> Node:
	if node.is_class(cname):
		return node
	for c: Node in node.get_children():
		var found: Node = _find_node_by_class(c, cname)
		if found != null:
			return found
	return null
