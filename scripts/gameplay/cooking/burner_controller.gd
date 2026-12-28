class_name BurnerController
extends Node3D
## Individual gas stove burner with 5 heat levels, real-time 3D flame visual scaling, and LPG consumption.

signal heat_changed(burner_index: int, new_heat: int)

@export var burner_index: int = 0
@onready var flame_mesh: MeshInstance3D = get_node_or_null("FlameVisual") as MeshInstance3D
@onready var flame_light: OmniLight3D = get_node_or_null("FlameLight") as OmniLight3D

var temp_sim: CookingTemperature = CookingTemperature.new()
var vessel_placed: bool = false
var active_vessel_type: String = ""


func set_heat(level: int) -> void:
	var clamped: int = clampi(level, 0, 5)
	temp_sim.heat_setting = clamped as CookingTemperature.HeatSetting
	_update_flame_visuals()
	heat_changed.emit(burner_index, clamped)


func get_heat() -> int:
	return int(temp_sim.heat_setting)


func tick_burner(delta: float) -> float:
	temp_sim.step_temperature(delta, vessel_placed)
	if temp_sim.heat_setting == CookingTemperature.HeatSetting.OFF:
		return 0.0
	# Balanced LPG consumption in grams/sec (Level 1=0.6g/s .. Level 5=2.4g/s)
	return (0.45 + (float(temp_sim.heat_setting) * 0.38)) * delta


func _update_flame_visuals() -> void:
	var lvl: int = int(temp_sim.heat_setting)
	var active: bool = lvl > 0
	if flame_mesh != null:
		flame_mesh.visible = active
		var sc: float = 0.45 + (float(lvl) * 0.16)
		flame_mesh.scale = Vector3(sc, sc * 0.9, sc)
	if flame_light != null:
		flame_light.visible = active
		flame_light.light_energy = 0.25 + (float(lvl) * 0.25)
