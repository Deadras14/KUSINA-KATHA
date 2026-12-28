class_name TimeOfDayLighting
extends Node
## Controls Morning, Afternoon, Evening, and Night atmosphere presets for Karinderya_Main.tscn.
## Mobile-optimized: uses 1 shadow-casting DirectionalLight3D + low-range interior warm lights.

enum TimeSlot {
	MORNING = 0,
	AFTERNOON = 1,
	EVENING = 2,
	NIGHT = 3,
}

const PRESETS: Dictionary = {
	TimeSlot.MORNING: {
		"sun_rot_deg": Vector3(-34.0, 42.0, 0.0),
		"sun_color": Color(1.0, 0.96, 0.88, 1.0),
		"sun_energy": 1.35,
		"ambient_color": Color(0.95, 0.96, 1.0, 1.0),
		"ambient_energy": 0.78,
		"interior_lamp_energy": 0.85,
		"label": "08:30 AM • Fresh Morning",
	},
	TimeSlot.AFTERNOON: {
		"sun_rot_deg": Vector3(-42.0, 32.0, 0.0),
		"sun_color": Color(1.0, 0.88, 0.70, 1.0),
		"sun_energy": 1.48,
		"ambient_color": Color(1.0, 0.91, 0.78, 1.0),
		"ambient_energy": 0.76,
		"interior_lamp_energy": 1.45,
		"label": "02:30 PM • Warm Afternoon",
	},
	TimeSlot.EVENING: {
		"sun_rot_deg": Vector3(-18.0, -35.0, 0.0),
		"sun_color": Color(1.0, 0.62, 0.36, 1.0),
		"sun_energy": 0.95,
		"ambient_color": Color(0.75, 0.56, 0.48, 1.0),
		"ambient_energy": 0.55,
		"interior_lamp_energy": 2.1,
		"label": "05:45 PM • Golden Dusk",
	},
	TimeSlot.NIGHT: {
		"sun_rot_deg": Vector3(-55.0, -25.0, 0.0),
		"sun_color": Color(0.45, 0.58, 0.85, 1.0),
		"sun_energy": 0.32,
		"ambient_color": Color(0.32, 0.38, 0.52, 1.0),
		"ambient_energy": 0.35,
		"interior_lamp_energy": 2.5,
		"label": "08:00 PM • Cozy Night",
	},
}

@export var initial_time_slot: TimeSlot = TimeSlot.AFTERNOON
@export var sun_light_path: NodePath
@export var world_env_path: NodePath

var current_slot: TimeSlot = TimeSlot.AFTERNOON


func _ready() -> void:
	apply_time_slot(initial_time_slot)


func apply_time_slot(slot: TimeSlot) -> void:
	current_slot = slot
	var cfg: Dictionary = PRESETS.get(slot, PRESETS[TimeSlot.AFTERNOON])

	var sun: DirectionalLight3D = get_node_or_null(sun_light_path) as DirectionalLight3D
	if sun != null:
		sun.rotation_degrees = cfg["sun_rot_deg"]
		sun.light_color = cfg["sun_color"]
		sun.light_energy = float(cfg["sun_energy"])

	var wenv: WorldEnvironment = get_node_or_null(world_env_path) as WorldEnvironment
	if wenv != null and wenv.environment != null:
		wenv.environment.ambient_light_color = cfg["ambient_color"]
		wenv.environment.ambient_light_energy = float(cfg["ambient_energy"])

	for lamp: Node in get_tree().get_nodes_in_group(&"interior_lamps"):
		if lamp is OmniLight3D:
			(lamp as OmniLight3D).light_energy = float(cfg["interior_lamp_energy"])
