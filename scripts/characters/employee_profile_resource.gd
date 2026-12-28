class_name EmployeeProfileResource
extends Resource
## Defines a player, cashier, cook, or helper character profile and wage structure.

enum StaffRole {
	PLAYER_OWNER = 0,
	CASHIER_KAHERA = 1,
	ASSISTANT_COOK = 2,
	DINING_HELPER = 3,
}

@export var employee_id: StringName = &""
@export var display_name: String = ""
@export var role: StaffRole = StaffRole.CASHIER_KAHERA
@export var daily_salary_centavos: int = 55000 # ₱550/day
@export var speed_efficiency: float = 1.0
@export_file("*.glb", "*.gltf") var character_model_path: String = ""
@export var has_skeletal_rig: bool = false
@export var default_idle_animation: StringName = &"Idle"
