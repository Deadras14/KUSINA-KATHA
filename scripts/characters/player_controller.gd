class_name PlayerController
extends CharacterBody3D
## Complete CharacterBody3D Player Controller for KUSINA KATHA.
## Preserves Phase 1 customization (Female/Male, style, apron) while adding smooth acceleration/deceleration,
## camera-relative walking/running, smooth turning, gravity, slope/step handling, footsteps, and interaction/pickup hooks.

enum GenderVariant {
	FEMALE = 0,
	MALE = 1,
}

const FEMALE_MODELS: Array[String] = [
	"res://assets/characters/mint/semi-realistic-anime-girl.glb",
	"res://assets/characters/mint/anime-girl-with-dark-skin.glb",
	"res://assets/characters/mint/anime-girl-with-pink-hair.glb",
]

const MALE_MODELS: Array[String] = [
	"res://assets/characters/mint/anime-boy-with-black-hair.glb",
	"res://assets/characters/mint/anime-boy-in-hoodie.glb",
	"res://assets/characters/mint/anime-boy-with-dark-skin.glb",
]

## Fully rigged 43-bone skeletal chef models with real Walk, Run, Idle, Interact & Carry animations (Phase 8.5)
const RIGGED_FEMALE_CHEFS: Array[String] = [
	"res://assets/characters/quaternius_chef/Rabbit_Pink_Chef.gltf",
	"res://assets/characters/quaternius_chef/Rabbit_Blond_Chef.gltf",
	"res://assets/characters/quaternius_chef/Rabbit_Purple_Chef.gltf",
]

const RIGGED_MALE_CHEFS: Array[String] = [
	"res://assets/characters/quaternius_chef/Panda_Chef.gltf",
	"res://assets/characters/quaternius_chef/Rabbit_Cyan_Chef.gltf",
	"res://assets/characters/quaternius_chef/Rabbit_Green_Chef.gltf",
]

@export_group("Appearance & Customization")
@export var gender_variant: GenderVariant = GenderVariant.FEMALE
@export_range(0, 2) var style_index: int = 0
@export var use_rigged_skeletal_chef: bool = false
@export var show_apron: bool = true
@export var apron_color: Color = Color(0.84, 0.36, 0.16, 1.0)

@export_group("Locomotion Tuning")
@export var walk_speed: float = 3.15
@export var run_speed: float = 5.25
@export var acceleration: float = 14.0
@export var deceleration: float = 18.0
@export var turn_speed: float = 11.5
@export var gravity_strength: float = 18.0
@export var controls_enabled: bool = true

@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_mount: Node3D = $VisualPivot/ModelMount
@onready var apron_mesh: MeshInstance3D = $VisualPivot/PlayerApron
@onready var anim_controller: PlayerAnimationController = $PlayerAnimationController
@onready var interaction_detector: InteractionDetector = $InteractionDetector
@onready var object_pickup: ObjectPickup = $ObjectPickup
@onready var interaction_manager: InteractionManager = $InteractionManager

var current_model_path: String = ""
var _footstep_timer: float = 0.0
var _last_yaw: float = 0.0


func _ready() -> void:
	add_to_group(&"player")
	add_to_group(&"characters")
	floor_max_angle = deg_to_rad(42.0)
	floor_snap_length = 0.15
	apply_customization()
	_last_yaw = rotation.y

	if object_pickup != null and anim_controller != null:
		object_pickup.object_picked_up.connect(func(_p: Node3D, _i: Interactable) -> void:
			anim_controller.trigger_one_shot(PlayerAnimationController.AnimState.PICKING_UP, 0.32)
		)
		object_pickup.object_dropped.connect(func(_p: Node3D, _pos: Vector3) -> void:
			anim_controller.trigger_one_shot(PlayerAnimationController.AnimState.DROPPING, 0.28)
		)
	if interaction_manager != null and anim_controller != null:
		interaction_manager.interaction_result_received.connect(func(_t: String, _d: String) -> void:
			anim_controller.trigger_one_shot(PlayerAnimationController.AnimState.INTERACTING, 0.35)
		)


func apply_customization() -> void:
	var pool: Array[String] = FEMALE_MODELS if gender_variant == GenderVariant.FEMALE else MALE_MODELS
	var idx: int = clampi(style_index, 0, pool.size() - 1)
	current_model_path = pool[idx]

	var rigged_pool: Array[String] = RIGGED_FEMALE_CHEFS if gender_variant == GenderVariant.FEMALE else RIGGED_MALE_CHEFS
	var visual_path: String = rigged_pool[idx] if use_rigged_skeletal_chef else current_model_path

	for c: Node in model_mount.get_children():
		c.queue_free()
	if ResourceLoader.exists(visual_path):
		var ps: PackedScene = load(visual_path) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			model_mount.add_child(inst)
			model_mount.scale = Vector3.ONE * (0.44 if use_rigged_skeletal_chef else 0.90)
			_auto_ground(inst)
			if anim_controller != null:
				anim_controller.bind_model_root(inst)

	if apron_mesh != null:
		apron_mesh.visible = show_apron and not use_rigged_skeletal_chef
		var base_mat: Material = apron_mesh.get_surface_override_material(0)
		if base_mat is StandardMaterial3D:
			var dup: StandardMaterial3D = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.albedo_color = apron_color
			apron_mesh.set_surface_override_material(0, dup)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity_strength * delta
	else:
		velocity.y = 0.0

	var input_vec: Vector2 = InputManager.get_move_vector() if controls_enabled else Vector2.ZERO
	var running: bool = InputManager.is_running() if controls_enabled else false
	var target_speed: float = run_speed if running else walk_speed

	var move_dir: Vector3 = _compute_camera_relative_dir(input_vec)
	var planar_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)

	if move_dir.length_squared() > 0.001:
		var desired_vel: Vector3 = move_dir * target_speed
		planar_vel = planar_vel.move_toward(desired_vel, acceleration * delta)
		var target_yaw: float = atan2(move_dir.x, move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
	else:
		planar_vel = planar_vel.move_toward(Vector3.ZERO, deceleration * delta)

	velocity.x = planar_vel.x
	velocity.z = planar_vel.z
	move_and_slide()

	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	var turn_delta: float = wrapf(rotation.y - _last_yaw, -PI, PI)
	_last_yaw = rotation.y

	var carrying: bool = object_pickup != null and object_pickup.is_carrying()
	if anim_controller != null:
		anim_controller.update_locomotion(delta, planar_speed, walk_speed, running, turn_delta, carrying)

	if is_on_floor() and planar_speed > 0.45:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			AudioManager.play_footstep()
			_footstep_timer = 0.28 if running else 0.44
	else:
		_footstep_timer = 0.08


func _compute_camera_relative_dir(input_vec: Vector2) -> Vector3:
	if input_vec.length_squared() <= 0.0001:
		return Vector3.ZERO
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return Vector3(input_vec.x, 0.0, input_vec.y).normalized()
	var cam_forward: Vector3 = -cam.global_transform.basis.z
	cam_forward.y = 0.0
	if cam_forward.length_squared() < 0.0001:
		cam_forward = Vector3.FORWARD
	cam_forward = cam_forward.normalized()
	var cam_right: Vector3 = cam.global_transform.basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()
	return (cam_right * input_vec.x - cam_forward * input_vec.y).normalized()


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
