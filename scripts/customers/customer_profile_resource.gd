class_name CustomerProfileResource
extends Resource
## Defines a karinderya customer archetype, patience profile, food preferences, and 3D character visual.

enum Demographic {
	FEMALE_ADULT = 0,
	MALE_ADULT = 1,
	STUDENT_YOUTH = 2,
	OFFICE_WORKER = 3,
	ELDERLY_SUKI = 4,
	CHILD_OR_TEEN = 5,
}

@export var customer_id: StringName = &""
@export var display_name: String = ""
@export var demographic: Demographic = Demographic.FEMALE_ADULT
@export_file("*.glb", "*.gltf") var character_model_path: String = ""
@export var has_skeletal_rig: bool = false
@export var base_patience_sec: float = 45.0
@export var preferred_recipe_ids: PackedStringArray = []
@export var budget_min_centavos: int = 6000
@export var budget_max_centavos: int = 25000
@export var large_bill_probability: float = 0.25
@export var order_greetings_fil: PackedStringArray = []
