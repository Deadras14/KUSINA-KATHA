class_name PlayerCharacterController
extends CharacterBody3D
## Player character foundation ready for Phase 2 movement and customization.
## Supports Male/Female character selection, clothing/apron tinting, and collision capsule setup.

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

@export var gender_variant: GenderVariant = GenderVariant.FEMALE
@export_range(0, 2) var style_index: int = 0
@export var show_apron: bool = true
@export var apron_color: Color = Color(0.84, 0.36, 0.16, 1.0)

@onready var visual_pivot: Node3D = $VisualPivot
@onready var model_mount: Node3D = $VisualPivot/ModelMount
@onready var apron_mesh: MeshInstance3D = $VisualPivot/PlayerApron

var current_model_path: String = ""


func _ready() -> void:
	add_to_group(&"player")
	add_to_group(&"characters")
	apply_customization()


func apply_customization() -> void:
	var pool: Array[String] = FEMALE_MODELS if gender_variant == GenderVariant.FEMALE else MALE_MODELS
	var idx: int = clampi(style_index, 0, pool.size() - 1)
	current_model_path = pool[idx]

	for c: Node in model_mount.get_children():
		c.queue_free()
	if ResourceLoader.exists(current_model_path):
		var ps: PackedScene = load(current_model_path) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			model_mount.add_child(inst)
			_auto_ground(inst)

	if apron_mesh != null:
		apron_mesh.visible = show_apron
		var base_mat: Material = apron_mesh.get_surface_override_material(0)
		if base_mat is StandardMaterial3D:
			var dup: StandardMaterial3D = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			dup.albedo_color = apron_color
			apron_mesh.set_surface_override_material(0, dup)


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
