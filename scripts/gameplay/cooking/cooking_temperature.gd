class_name CookingTemperature
extends RefCounted
## 5-level gas stove heat simulation (Low, Medium-Low, Medium, Medium-High, High) + thermal ramp/overheat model.

enum HeatSetting {
	OFF = 0,
	LOW = 1,
	MEDIUM_LOW = 2,
	MEDIUM = 3,
	MEDIUM_HIGH = 4,
	HIGH = 5,
}

const TARGET_CELSIUS: Dictionary = {
	HeatSetting.OFF: 26.0,
	HeatSetting.LOW: 85.0,
	HeatSetting.MEDIUM_LOW: 96.0,
	HeatSetting.MEDIUM: 120.0,
	HeatSetting.MEDIUM_HIGH: 160.0,
	HeatSetting.HIGH: 198.0,
}

const HEAT_LABELS: Dictionary = {
	HeatSetting.OFF: "Off",
	HeatSetting.LOW: "1 - Low",
	HeatSetting.MEDIUM_LOW: "2 - Med-Low",
	HeatSetting.MEDIUM: "3 - Medium",
	HeatSetting.MEDIUM_HIGH: "4 - Med-High",
	HeatSetting.HIGH: "5 - High",
}

var current_celsius: float = 26.0
var heat_setting: HeatSetting = HeatSetting.OFF


func step_temperature(delta: float, has_vessel: bool = true) -> void:
	var target: float = float(TARGET_CELSIUS.get(heat_setting, 26.0)) if has_vessel else 26.0
	var rate: float = 34.0 if target > current_celsius else 18.0
	current_celsius = move_toward(current_celsius, target, rate * delta)


func get_accuracy_against_target(target_heat: int) -> float:
	if heat_setting == HeatSetting.OFF:
		return 0.0
	var diff: int = absi(int(heat_setting) - target_heat)
	if diff == 0:
		return 1.0
	if diff == 1:
		return 0.80
	if diff == 2:
		return 0.45
	return 0.15


func is_overheating(target_heat: int) -> bool:
	return int(heat_setting) >= target_heat + 2 and current_celsius >= 165.0
