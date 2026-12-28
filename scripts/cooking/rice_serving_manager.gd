extends Node
## Global RiceServingManager autoload (Phase 8.9 Part 7):
## Dedicated Filipino Rice Cooker & Rice Scooping system.
## Workflow: EMPTY -> MEASURED -> WASHED -> WATER_ADDED -> COOKING -> READY_TO_SCOOP.
## Never creates unlimited rice: each batch consumes real InventoryManager rice & water and yields exact scoopable servings.

signal rice_state_changed()

enum CookerState {
	EMPTY = 0,
	MEASURED = 1,
	WASHED = 2,
	WATER_ADDED = 3,
	COOKING = 4,
	READY_TO_SCOOP = 5,
}

const BATCH_RAW_RICE_GRAMS: int = 500
const BATCH_WATER_ML: int = 600
const BATCH_COOK_SEC: float = 10.0
const SERVINGS_PER_BATCH: int = 10

var state: CookerState = CookerState.EMPTY
var cook_elapsed_sec: float = 0.0
var servings_remaining: int = 0
var scoop_held: bool = false
var daily_scoops_served: int = 0
var total_batches_cooked: int = 0


func _process(delta: float) -> void:
	if state == CookerState.COOKING:
		advance_cooking(delta)


func reset_rice_state() -> void:
	state = CookerState.EMPTY
	cook_elapsed_sec = 0.0
	servings_remaining = 0
	scoop_held = false
	daily_scoops_served = 0
	total_batches_cooked = 0
	rice_state_changed.emit()


func measure_raw_rice() -> Dictionary:
	if state != CookerState.EMPTY:
		return {"ok": false, "error": "COOKER_NOT_EMPTY"}
	var avail: int = InventoryManager.get_usable_quantity(&"regular_rice")
	if avail < BATCH_RAW_RICE_GRAMS:
		return {"ok": false, "error": "INSUFFICIENT_RAW_RICE", "needed_g": BATCH_RAW_RICE_GRAMS, "have_g": avail}
	var consumed: bool = InventoryManager.consume_fresh_ingredient(&"regular_rice", BATCH_RAW_RICE_GRAMS, "rice_cooker_batch")
	if not consumed:
		return {"ok": false, "error": "CONSUME_FAILED"}
	state = CookerState.MEASURED
	AudioManager.play_ui_tap()
	rice_state_changed.emit()
	return {"ok": true, "state": get_state_label()}


func wash_rice() -> Dictionary:
	if state != CookerState.MEASURED:
		return {"ok": false, "error": "MEASURE_RICE_FIRST"}
	if BusinessFinance != null:
		BusinessFinance.water.record_activity("vegetable_washing", 1)
	state = CookerState.WASHED
	AudioManager.play_ui_tap()
	rice_state_changed.emit()
	return {"ok": true, "state": get_state_label()}


func add_cooking_water() -> Dictionary:
	if state != CookerState.WASHED:
		return {"ok": false, "error": "WASH_RICE_FIRST"}
	var avail_w: int = InventoryManager.get_usable_quantity(&"bottled_water")
	if avail_w < BATCH_WATER_ML:
		return {"ok": false, "error": "INSUFFICIENT_WATER"}
	InventoryManager.consume_fresh_ingredient(&"bottled_water", BATCH_WATER_ML, "rice_cooker_water")
	state = CookerState.WATER_ADDED
	AudioManager.play_ui_tap()
	rice_state_changed.emit()
	return {"ok": true, "state": get_state_label()}


func start_rice_cooker() -> Dictionary:
	if state != CookerState.WATER_ADDED:
		return {"ok": false, "error": "ADD_WATER_FIRST"}
	state = CookerState.COOKING
	cook_elapsed_sec = 0.0
	if BusinessFinance != null:
		BusinessFinance.electricity.set_appliance_on("rice_cooker", true)
	AudioManager.play_cue(&"stove_sizzle", &"SFX")
	rice_state_changed.emit()
	return {"ok": true, "state": get_state_label()}


func advance_cooking(seconds: float) -> void:
	if state != CookerState.COOKING or seconds <= 0.0:
		return
	cook_elapsed_sec += seconds
	if cook_elapsed_sec >= BATCH_COOK_SEC:
		cook_elapsed_sec = BATCH_COOK_SEC
		state = CookerState.READY_TO_SCOOP
		servings_remaining = SERVINGS_PER_BATCH
		total_batches_cooked += 1
		if BusinessFinance != null:
			BusinessFinance.electricity.set_appliance_on("rice_cooker", false)
		AudioManager.play_cue(&"service_bell", &"SFX")
	rice_state_changed.emit()


func pick_up_scoop() -> void:
	scoop_held = true
	AudioManager.play_ui_tap()
	rice_state_changed.emit()


func return_scoop() -> void:
	scoop_held = false
	AudioManager.play_ui_tap()
	rice_state_changed.emit()


## Scoops exact portions of cooked rice into the serving display / plate (strictly finite stock!).
func scoop_serving(portions: int = 1) -> Dictionary:
	if state != CookerState.READY_TO_SCOOP or servings_remaining < portions or portions <= 0:
		return {"ok": false, "error": "NO_COOKED_RICE_AVAILABLE", "remaining": servings_remaining}
	servings_remaining -= portions
	daily_scoops_served += portions
	if OrderManager != null:
		OrderManager.add_cooked_servings_to_display(&"steamed_white_rice", portions, 95)
	if servings_remaining <= 0:
		servings_remaining = 0
		state = CookerState.EMPTY
	AudioManager.play_ui_tap()
	rice_state_changed.emit()
	return {"ok": true, "scooped": portions, "remaining": servings_remaining}


func get_state_label() -> String:
	return String(CookerState.keys()[state])


func serialize_state() -> Dictionary:
	return {
		"state": int(state),
		"cook_elapsed_sec": cook_elapsed_sec,
		"servings_remaining": servings_remaining,
		"daily_scoops_served": daily_scoops_served,
		"total_batches_cooked": total_batches_cooked,
	}


func deserialize_state(raw: Dictionary) -> void:
	state = int(raw.get("state", 0)) as CookerState
	cook_elapsed_sec = maxf(0.0, float(raw.get("cook_elapsed_sec", 0.0)))
	servings_remaining = maxi(0, int(raw.get("servings_remaining", 0)))
	daily_scoops_served = maxi(0, int(raw.get("daily_scoops_served", 0)))
	total_batches_cooked = maxi(0, int(raw.get("total_batches_cooked", 0)))
	rice_state_changed.emit()
