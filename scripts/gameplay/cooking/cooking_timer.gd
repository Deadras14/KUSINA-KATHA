class_name CookingTimer
extends RefCounted
## Tracks recipe-driven cooking progress and evaluates Undercooked, Properly Cooked, Overcooked, and Burned states.

enum DoneState {
	RAW = 0,
	UNDERCOOKED = 1,
	PROPERLY_COOKED = 2,
	OVERCOOKED = 3,
	BURNED = 4,
}

var elapsed_sec: float = 0.0
var target_duration_sec: float = 16.0
var burn_accumulation: float = 0.0


func reset(duration_sec: float) -> void:
	elapsed_sec = 0.0
	target_duration_sec = maxf(4.0, duration_sec)
	burn_accumulation = 0.0


func advance(delta: float, heat_setting: int, target_heat: int) -> DoneState:
	if heat_setting <= 0:
		return get_done_state()
	var speed_mult: float = 1.0 + (float(heat_setting - target_heat) * 0.22)
	speed_mult = clampf(speed_mult, 0.45, 1.85)
	elapsed_sec += delta * speed_mult
	if heat_setting >= target_heat + 2:
		burn_accumulation += delta * 1.4
	return get_done_state()


func get_progress_ratio() -> float:
	return clampf(elapsed_sec / maxf(1.0, target_duration_sec), 0.0, 1.6)


func get_done_state() -> DoneState:
	var r: float = elapsed_sec / maxf(1.0, target_duration_sec)
	if burn_accumulation >= target_duration_sec * 0.45 or r >= 1.42:
		return DoneState.BURNED
	if r >= 1.18:
		return DoneState.OVERCOOKED
	if r >= 0.86:
		return DoneState.PROPERLY_COOKED
	if r > 0.12:
		return DoneState.UNDERCOOKED
	return DoneState.RAW


func get_state_label() -> String:
	match get_done_state():
		DoneState.RAW:
			return "Raw"
		DoneState.UNDERCOOKED:
			return "Undercooked"
		DoneState.PROPERLY_COOKED:
			return "Properly Cooked"
		DoneState.OVERCOOKED:
			return "Overcooked"
		_:
			return "Burned"
