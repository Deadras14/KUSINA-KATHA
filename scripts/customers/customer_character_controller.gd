class_name CustomerCharacterController
extends CharacterBody3D
## Reusable customer character foundation supporting diverse Filipino neighborhood archetypes:
## Adult Male, Adult Female, Elderly Male, Elderly Female, Young Customer, Office Workers, Nurse.

## Restored to the user's actual Mint.gg anime human character models (Phase 8.9 Part 2)
## preserving original faces, hairstyles, clothing, textures, and proportions!
const ARCHETYPE_MODELS: Dictionary = {
	"AdultFemale": {"path": "res://assets/characters/mint/anime-girl-in-hijab.glb", "scale": 0.86, "rigged": false},
	"AdultMale": {"path": "res://assets/characters/mint/anime-boy-in-hoodie.glb", "scale": 0.88, "rigged": false},
	"ElderlyMale": {"path": "res://assets/characters/mint/anime-man-in-business-suit.glb", "scale": 0.89, "rigged": false},
	"ElderlyFemale": {"path": "res://assets/characters/mint/anime-girl-in-casual-clothes.glb", "scale": 0.85, "rigged": false},
	"YoungCustomer": {"path": "res://assets/characters/mint/anime-schoolboy-in-blazer-uniform.glb", "scale": 0.82, "rigged": false},
	"OfficeFemale": {"path": "res://assets/characters/mint/anime-woman-in-business-suit.glb", "scale": 0.87, "rigged": false},
	"OfficeMale": {"path": "res://assets/characters/mint/anime-man-in-business-suit.glb", "scale": 0.90, "rigged": false},
	"Nurse": {"path": "res://assets/characters/mint/anime-nurse-character.glb", "scale": 0.86, "rigged": false},
	"VarsityYouth": {"path": "res://assets/characters/mint/anime-basketball-player.glb", "scale": 0.90, "rigged": false},
	"GamerGirl": {"path": "res://assets/characters/mint/anime-gamer-girl.glb", "scale": 0.85, "rigged": false},
	"GamerBoy": {"path": "res://assets/characters/mint/anime-gamer-boy.glb", "scale": 0.86, "rigged": false},
}

const SHARED_ANIM_LIB_PATH: String = "res://assets/animations/quaternius_restaurant_anims.tres"

@export_enum("AdultFemale", "AdultMale", "ElderlyMale", "ElderlyFemale", "YoungCustomer", "OfficeFemale", "OfficeMale", "Nurse", "VarsityYouth", "GamerGirl", "GamerBoy") var archetype_preset: String = "AdultFemale"
@export var customer_profile: CustomerProfileResource = null
@export var initial_state: StringName = &"Idle"

@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_mount: Node3D = $VisualPivot/ModelMount

var has_skeletal_rig: bool = false
var _rig_anim_player: AnimationPlayer = null
var _phase: float = 0.0
var current_state: StringName = &"Idle"


func _ready() -> void:
	add_to_group(&"customers")
	add_to_group(&"characters")
	_phase = float(get_instance_id() % 991) * 0.017
	load_archetype()
	play_customer_state(initial_state)


func load_archetype() -> void:
	for c: Node in model_mount.get_children():
		c.queue_free()

	var mpath: String = ""
	var mscale: float = 0.86
	if customer_profile != null and not customer_profile.character_model_path.is_empty():
		mpath = customer_profile.character_model_path
		mscale = 0.44 if customer_profile.has_skeletal_rig else 0.86
	else:
		var spec: Dictionary = ARCHETYPE_MODELS.get(archetype_preset, ARCHETYPE_MODELS["AdultFemale"])
		mpath = String(spec["path"])
		mscale = float(spec["scale"])

	if not ResourceLoader.exists(mpath):
		push_warning("CustomerCharacterController: Missing model %s" % mpath)
		return
	var ps: PackedScene = load(mpath) as PackedScene
	if ps == null:
		return
	var inst: Node3D = ps.instantiate() as Node3D
	model_mount.add_child(inst)
	model_mount.scale = Vector3.ONE * mscale
	_auto_ground(inst)

	has_skeletal_rig = _find_node_by_class(inst, "Skeleton3D") != null
	_rig_anim_player = _find_node_by_class(inst, "AnimationPlayer") as AnimationPlayer
	if has_skeletal_rig and _rig_anim_player != null and ResourceLoader.exists(SHARED_ANIM_LIB_PATH):
		var lib: AnimationLibrary = load(SHARED_ANIM_LIB_PATH) as AnimationLibrary
		if lib != null and not _rig_anim_player.has_animation_library(&"restaurant"):
			_rig_anim_player.add_animation_library(&"restaurant", lib)


func play_customer_state(state_name: StringName) -> void:
	current_state = state_name
	if has_skeletal_rig and _rig_anim_player != null:
		var clip_map: Dictionary = {
			&"Idle": &"restaurant/Idle",
			&"Standing": &"restaurant/Idle",
			&"Walking": &"restaurant/Walk",
			&"LookingAround": &"restaurant/Idle",
			&"Talking": &"restaurant/Yes",
			&"Sitting": &"restaurant/Sitting_Idle",
			&"Eating": &"restaurant/Sitting_Eating",
			&"PaymentReady": &"restaurant/Wave",
		}
		var target: StringName = clip_map.get(state_name, &"restaurant/Idle")
		if _rig_anim_player.has_animation(target) and (_rig_anim_player.current_animation != target or not _rig_anim_player.is_playing()):
			_rig_anim_player.play(target, 0.16)


func _process(delta: float) -> void:
	if has_skeletal_rig or visual_pivot == null:
		return
	var t: float = (Time.get_ticks_msec() * 0.0024) + _phase
	var target_y: float = 0.0
	var target_pitch: float = 0.0
	var target_roll: float = 0.0
	var target_scale: Vector3 = Vector3(1.0, 1.0 + sin(t) * 0.008, 1.0)
	if current_state == &"Walking":
		var stride: float = (Time.get_ticks_msec() * 0.011) + _phase
		target_y = absf(sin(stride)) * 0.055
		target_pitch = 0.08
		target_roll = sin(stride) * 0.055
	elif current_state == &"Sitting":
		target_y = -0.22
	elif current_state == &"Eating":
		var eat_t: float = (Time.get_ticks_msec() * 0.0065) + _phase
		target_y = -0.22
		target_pitch = 0.14 + sin(eat_t) * 0.06
	elif current_state == &"Talking":
		target_pitch = sin(t * 2.2) * 0.04
	var w: float = clampf(delta * 10.0, 0.0, 1.0)
	visual_pivot.position.y = lerpf(visual_pivot.position.y, target_y, w)
	visual_pivot.rotation.x = lerpf(visual_pivot.rotation.x, target_pitch, w)
	visual_pivot.rotation.z = lerpf(visual_pivot.rotation.z, target_roll, w)
	visual_pivot.scale = visual_pivot.scale.lerp(target_scale, w)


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
