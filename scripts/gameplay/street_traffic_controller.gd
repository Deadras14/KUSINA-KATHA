class_name StreetTrafficController
extends Node3D
## Lightweight mobile-friendly 3D Filipino Neighborhood Street Life Simulator (Phase 8.7).
## Drives bounded ambient vehicles (Jeepney/Truck/Tricycle) strictly along the road lane (z = 9.4..11.6)
## and ambient sidewalk pedestrians strictly along the outer sidewalk (z = 7.45), NEVER blocking the restaurant entrance!

const TRUCK_MODEL: String = "res://assets/environment/quaternius_sushi/Truck.gltf"
const PED_MODELS: Array[String] = [
	"res://assets/characters/mint/anime-gamer-boy.glb",
	"res://assets/characters/mint/anime-girl-in-casual-clothes.glb",
]
const SHARED_ANIM_LIB: String = "res://assets/animations/quaternius_restaurant_anims.tres"

var vehicles: Array[Dictionary] = []
var pedestrians: Array[Dictionary] = []


func _ready() -> void:
	add_to_group(&"street_traffic")
	_spawn_bounded_street_life()


func _spawn_bounded_street_life() -> void:
	# 2 bounded vehicles driving in opposite road lanes (strictly outside sidewalk & entrance)
	for i: int in range(2):
		var v_root: Node3D = Node3D.new()
		v_root.name = "StreetVehicle_%d" % i
		if ResourceLoader.exists(TRUCK_MODEL):
			var ps: PackedScene = load(TRUCK_MODEL) as PackedScene
			if ps != null:
				var inst: Node3D = ps.instantiate() as Node3D
				inst.scale = Vector3.ONE * 0.78
				v_root.add_child(inst)
		var dir_x: float = 1.0 if i == 0 else -1.0
		var lane_z: float = 9.6 if i == 0 else 11.4
		v_root.position = Vector3(-11.0 if i == 0 else 11.0, -0.08, lane_z)
		v_root.rotation.y = PI * 0.5 if dir_x > 0 else -PI * 0.5
		add_child(v_root)
		vehicles.append({"node": v_root, "dir_x": dir_x, "speed": 3.6 + (float(i) * 0.8), "lane_z": lane_z})

	# 2 bounded ambient neighborhood pedestrians walking along the outer sidewalk edge (z = 7.45, clear of entrance z = 4.35..6.4)
	for j: int in range(PED_MODELS.size()):
		var p_root: Node3D = Node3D.new()
		p_root.name = "StreetPedestrian_%d" % j
		if ResourceLoader.exists(PED_MODELS[j]):
			var ps: PackedScene = load(PED_MODELS[j]) as PackedScene
			if ps != null:
				var inst: Node3D = ps.instantiate() as Node3D
				inst.scale = Vector3.ONE * 0.85
				inst.position.y = 0.82
				p_root.add_child(inst)
				var ap: AnimationPlayer = _find_ap(inst)
				if ap != null and ResourceLoader.exists(SHARED_ANIM_LIB):
					var lib: AnimationLibrary = load(SHARED_ANIM_LIB) as AnimationLibrary
					if lib != null and not ap.has_animation_library(&"restaurant"):
						ap.add_animation_library(&"restaurant", lib)
					if ap.has_animation(&"restaurant/Walk"):
						ap.play(&"restaurant/Walk")
		var dir_x: float = 1.0 if j == 0 else -1.0
		p_root.position = Vector3(-8.5 if j == 0 else 8.5, -0.02, 7.45 + (float(j) * 0.35))
		p_root.rotation.y = PI * 0.5 if dir_x > 0 else -PI * 0.5
		add_child(p_root)
		pedestrians.append({"node": p_root, "dir_x": dir_x, "speed": 1.35 + (float(j) * 0.25)})


func _process(delta: float) -> void:
	for v: Dictionary in vehicles:
		var n: Node3D = v["node"] as Node3D
		if is_instance_valid(n):
			n.position.x += float(v["dir_x"]) * float(v["speed"]) * delta
			if n.position.x > 16.0:
				n.position.x = -16.0
			elif n.position.x < -16.0:
				n.position.x = 16.0

	for p: Dictionary in pedestrians:
		var n: Node3D = p["node"] as Node3D
		if is_instance_valid(n):
			n.position.x += float(p["dir_x"]) * float(p["speed"]) * delta
			if n.position.x > 12.5:
				n.position.x = -12.5
			elif n.position.x < -12.5:
				n.position.x = 12.5


func _find_ap(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c: Node in node.get_children():
		var found: AnimationPlayer = _find_ap(c)
		if found != null:
			return found
	return null
