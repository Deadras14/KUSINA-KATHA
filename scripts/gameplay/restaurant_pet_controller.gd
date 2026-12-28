class_name RestaurantPetController
extends Node3D
## Optional Neighborhood Karinderya Pet ("Bantay") — Phase 8.9 Part 12.
## Walks, idles, eats, rests, and sleeps strictly inside approved dining/patio bounds (z >= 2.2),
## NEVER entering the kitchen or food preparation zones (z < 1.2 strictly forbidden).

signal pet_state_changed()

enum PetState {
	IDLE = 0,
	WALKING = 1,
	EATING = 2,
	RESTING = 3,
	SLEEPING = 4,
	HAPPY = 5,
}

# Strict approved pet roaming zone (strictly outside kitchen z < 1.2!)
const SAFE_MIN_X: float = 1.8
const SAFE_MAX_X: float = 4.6
const SAFE_MIN_Z: float = 2.25
const SAFE_MAX_Z: float = 3.95

@export var pet_name: String = "Bantay"
@export var pet_enabled: bool = true

var state: PetState = PetState.IDLE
var hunger: float = 85.0 # 0..100 (forgiving decay)
var thirst: float = 85.0
var happiness: float = 90.0
var area_cleanliness: float = 100.0

var _target_pos: Vector3 = Vector3(3.4, 0.0, 3.2)
var _state_timer: float = 3.0


func _ready() -> void:
	add_to_group(&"restaurant_pet")
	visible = pet_enabled
	_clamp_to_safe_zone()


func _process(delta: float) -> void:
	if not pet_enabled:
		return
	# Gentle, forgiving needs decay
	hunger = maxf(20.0, hunger - (delta * 0.15))
	thirst = maxf(20.0, thirst - (delta * 0.18))

	if state == PetState.WALKING:
		var diff: Vector3 = Vector3(_target_pos.x - global_position.x, 0.0, _target_pos.z - global_position.z)
		if diff.length() <= 0.12:
			state = PetState.RESTING
			_state_timer = 4.0
			pet_state_changed.emit()
		else:
			var dir: Vector3 = diff.normalized()
			global_position.x += dir.x * 0.95 * delta
			global_position.z += dir.z * 0.95 * delta
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))
			_clamp_to_safe_zone()
	else:
		_state_timer -= delta
		if _state_timer <= 0.0:
			if state == PetState.RESTING:
				state = PetState.SLEEPING
				_state_timer = 5.0
			else:
				_pick_next_safe_target()
				state = PetState.WALKING
			pet_state_changed.emit()


func _pick_next_safe_target() -> void:
	_target_pos = Vector3(
		randf_range(SAFE_MIN_X, SAFE_MAX_X),
		0.0,
		randf_range(SAFE_MIN_Z, SAFE_MAX_Z)
	)


func _clamp_to_safe_zone() -> void:
	global_position.x = clampf(global_position.x, SAFE_MIN_X, SAFE_MAX_X)
	global_position.z = clampf(global_position.z, SAFE_MIN_Z, SAFE_MAX_Z)
	global_position.y = 0.0


func is_outside_kitchen() -> bool:
	return global_position.z >= SAFE_MIN_Z - 0.05


func feed_pet() -> void:
	hunger = 100.0
	happiness = minf(100.0, happiness + 10.0)
	state = PetState.EATING
	_state_timer = 3.0
	AudioManager.play_ui_tap()
	pet_state_changed.emit()


func refill_water() -> void:
	thirst = 100.0
	happiness = minf(100.0, happiness + 6.0)
	if BusinessFinance != null:
		BusinessFinance.water.record_activity("handwashing", 1)
	AudioManager.play_ui_tap()
	pet_state_changed.emit()


func pet_interact() -> void:
	happiness = minf(100.0, happiness + 15.0)
	state = PetState.HAPPY
	_state_timer = 2.5
	AudioManager.play_ui_tap()
	pet_state_changed.emit()


func clean_pet_area() -> void:
	area_cleanliness = 100.0
	AudioManager.play_ui_tap()
	pet_state_changed.emit()


func get_state_label() -> String:
	return String(PetState.keys()[state])


func serialize_state() -> Dictionary:
	return {
		"pet_name": pet_name,
		"pet_enabled": pet_enabled,
		"hunger": hunger,
		"thirst": thirst,
		"happiness": happiness,
		"area_cleanliness": area_cleanliness,
	}


func deserialize_state(raw: Dictionary) -> void:
	pet_name = String(raw.get("pet_name", "Bantay"))
	pet_enabled = bool(raw.get("pet_enabled", true))
	visible = pet_enabled
	hunger = clampf(float(raw.get("hunger", 85.0)), 0.0, 100.0)
	thirst = clampf(float(raw.get("thirst", 85.0)), 0.0, 100.0)
	happiness = clampf(float(raw.get("happiness", 90.0)), 0.0, 100.0)
	area_cleanliness = clampf(float(raw.get("area_cleanliness", 100.0)), 0.0, 100.0)
	_clamp_to_safe_zone()
	pet_state_changed.emit()
