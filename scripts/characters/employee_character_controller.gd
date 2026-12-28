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
@export var patrol_enabled: bool = true
@export var walk_speed: float = 1.45

@onready var model_mount: Node3D = $VisualPivot/ModelMount

var _anim_player: AnimationPlayer = null
var _home_pos: Vector3 = Vector3.ZERO
var _patrol_points: Array[Vector3] = []
var _patrol_idx: int = 0
var _is_walking: bool = false
var _work_timer: float = 3.5


func _ready() -> void:
	add_to_group(&"employees")
	add_to_group(&"characters")
	_home_pos = global_position
	_setup_role_patrol()
	load_employee_visual()


func _setup_role_patrol() -> void:
	_patrol_points.clear()
	if staff_role == "Cook":
		_patrol_points = [_home_pos, _home_pos + Vector3(0.95, 0.0, 0.0)]
	elif staff_role == "Server":
		_patrol_points = [_home_pos, _home_pos + Vector3(-0.85, 0.0, -0.35)]
	else:
		_patrol_points = [_home_pos]


func _physics_process(delta: float) -> void:
	if not patrol_enabled or _patrol_points.size() < 2:
		return
	if _is_walking:
		var target: Vector3 = _patrol_points[_patrol_idx]
		var diff: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
		if diff.length() <= 0.14:
			_is_walking = false
			velocity = Vector3.ZERO
			_work_timer = 4.0
			var spec: Dictionary = ROLE_MODELS.get(staff_role, ROLE_MODELS["Cook"])
			play_work_animation(spec["anim"])
		else:
			var dir: Vector3 = diff.normalized()
			velocity.x = dir.x * walk_speed
			velocity.z = dir.z * walk_speed
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
			move_and_slide()
			play_work_animation(&"Walk")
	else:
		_work_timer -= delta
		if _work_timer <= 0.0:
			_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
			_is_walking = true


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
	var target: StringName = clip_name
	if not _anim_player.has_animation(target):
		target = StringName("restaurant/" + String(clip_name))
	if _anim_player.has_animation(target) and (_anim_player.current_animation != target or not _anim_player.is_playing()):
		_anim_player.play(target, 0.16)


func _find_node_by_class(node: Node, cname: String) -> Node:
	if node.is_class(cname):
		return node
	for c: Node in node.get_children():
		var found: Node = _find_node_by_class(c, cname)
		if found != null:
			return found
	return null
