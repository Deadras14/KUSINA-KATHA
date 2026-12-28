extends Node
## Global CookingManager autoload orchestrating all 20 Filipino recipes end-to-end:
## Recipe selection -> Inventory reservation -> Washing/Chopping/Meat Prep/Measuring ->
## Gas Stove & Burner Heat -> Vessel Cooking -> Timing/Quality -> Plating -> Save v3.

signal session_updated()
signal dish_completed(result: Dictionary)

var validator: RecipeValidator = RecipeValidator.new()
var prep: IngredientPreparation = IngredientPreparation.new()
var timer: CookingTimer = CookingTimer.new()
var stove: StoveController = null

# Active Cooking Session State
var active_recipe_id: StringName = &""
var active_recipe: Dictionary = {}
var current_step_index: int = 0
var vessel_placed: bool = false
var active_vessel_type: String = ""
var ingredients_in_vessel: bool = false
var pot_covered: bool = false
var stir_count: int = 0
var flip_count: int = 0
var heat_accuracy_samples: Array[float] = []
var sequence_errors: int = 0

# Persistent Statistics & Completed Dishes Ready to Serve
var unlocked_recipes: PackedStringArray = [
	"steamed_white_rice", "garlic_rice", "chicken_adobo", "tortang_talong",
	"fried_chicken", "pork_adobo", "lumpiang_shanghai", "tinolang_manok",
	"sinigang_na_baboy", "pancit_bihon", "chicken_afritada", "pork_menudo",
	"ginisang_ampalaya", "paksiw_na_bangus", "pork_sinigang_vegetables",
	"pinakbet", "chopsuey", "pork_sisig", "bicol_express", "beef_caldereta",
]
var completed_dishes: Array[Dictionary] = []
var best_quality_by_recipe: Dictionary = {}
var total_dishes_cooked: int = 0


func _ready() -> void:
	stove = StoveController.new()
	add_child(stove)


func _process(delta: float) -> void:
	if stove == null:
		return
	stove.tick_stove(delta)
	if not active_recipe.is_empty() and ingredients_in_vessel:
		var burner: BurnerController = stove.get_selected_burner()
		if burner != null and burner.get_heat() > 0:
			var target_heat: int = int(active_recipe.get("target_heat", 3))
			timer.advance(delta, burner.get_heat(), target_heat)
			heat_accuracy_samples.append(burner.temp_sim.get_accuracy_against_target(target_heat))
			session_updated.emit()


func start_recipe(recipe_id: StringName) -> Dictionary:
	var rec: Dictionary = validator.get_recipe(recipe_id)
	if rec.is_empty():
		return {"ok": false, "error": "UNKNOWN_RECIPE"}
	var avail: Dictionary = validator.check_inventory_availability(recipe_id)
	if not bool(avail.get("ok", false)):
		return {"ok": false, "error": "MISSING_INGREDIENTS", "missing": avail.get("missing", [])}
	if not prep.reserve_for_recipe(rec):
		return {"ok": false, "error": "RESERVATION_FAILED"}

	active_recipe_id = recipe_id
	active_recipe = rec
	current_step_index = 0
	vessel_placed = false
	active_vessel_type = ""
	ingredients_in_vessel = false
	pot_covered = false
	stir_count = 0
	flip_count = 0
	heat_accuracy_samples.clear()
	sequence_errors = 0
	timer.reset(float(rec.get("cook_duration_sec", 16.0)))
	session_updated.emit()
	return {"ok": true, "recipe_name": String(rec["recipe_name"])}


func cancel_active_recipe() -> void:
	prep.cancel_unconsumed_reservations()
	active_recipe_id = &""
	active_recipe = {}
	vessel_placed = false
	ingredients_in_vessel = false
	if stove != null:
		stove.set_selected_burner_heat(0)
	session_updated.emit()


func perform_action(action_code: String) -> Dictionary:
	if active_recipe.is_empty():
		return {"ok": false, "error": "NO_ACTIVE_RECIPE"}

	var expected: String = get_expected_next_step()
	if not expected.is_empty() and expected != action_code and action_code not in ["HEAT_UP", "HEAT_DOWN", "BURNER_OFF"]:
		sequence_errors += 1

	match action_code:
		"WASH":
			if BusinessFinance != null:
				BusinessFinance.water.record_activity("vegetable_washing", 1)
			prep.prepare_all_of_kind("WASH")
			AudioManager.play_ui_tap()
		"CHOP":
			prep.prepare_all_of_kind("CHOP")
			AudioManager.play_ui_tap()
		"PREP_MEAT":
			prep.prepare_all_of_kind("PREP_MEAT")
			AudioManager.play_ui_tap()
		"MEASURE":
			prep.prepare_all_of_kind("MEASURE")
			AudioManager.play_ui_tap()
		"PLACE_VESSEL":
			vessel_placed = true
			active_vessel_type = String(active_recipe.get("vessel", "POT"))
			var b: BurnerController = stove.get_selected_burner()
			if b != null:
				b.vessel_placed = true
				b.active_vessel_type = active_vessel_type
				if b.get_heat() == 0:
					stove.set_selected_burner_heat(int(active_recipe.get("target_heat", 3)))
			AudioManager.play_ui_tap()
		"POUR_LIQUID", "POUR_SAUCE", "ADD_AROMATICS", "ADD_SEASONING", "ADD_INGREDIENT":
			if not vessel_placed:
				return {"ok": false, "error": "PLACE_VESSEL_FIRST"}
			if not ingredients_in_vessel:
				if not prep.consume_reserved_into_vessel():
					return {"ok": false, "error": "INVENTORY_CONSUMPTION_FAILED"}
				ingredients_in_vessel = true
			AudioManager.play_cue(&"stove_sizzle", &"SFX")
		"COVER":
			pot_covered = true
			AudioManager.play_ui_tap()
		"UNCOVER":
			pot_covered = false
			AudioManager.play_ui_tap()
		"STIR":
			stir_count += 1
			AudioManager.play_cue(&"stove_sizzle", &"SFX")
		"FLIP":
			flip_count += 1
			AudioManager.play_cue(&"stove_sizzle", &"SFX")
		"FRY", "BOIL", "SIMMER":
			if not ingredients_in_vessel:
				return {"ok": false, "error": "ADD_INGREDIENTS_FIRST"}
			var b: BurnerController = stove.get_selected_burner()
			if b != null and b.get_heat() == 0:
				stove.set_selected_burner_heat(int(active_recipe.get("target_heat", 3)))
			AudioManager.play_cue(&"stove_sizzle", &"SFX")
		"BURNER_OFF":
			stove.set_selected_burner_heat(0)
			AudioManager.play_ui_tap()

	var seq: Array = active_recipe.get("sequence", [])
	if current_step_index < seq.size() and String(seq[current_step_index]) == action_code:
		current_step_index += 1

	session_updated.emit()
	return {"ok": true, "action": action_code, "next_step": get_expected_next_step()}


## Deterministic simulation step helper (also used by automated testing and fast-forward cooking).
func simulate_cook_seconds(seconds: float) -> CookingTimer.DoneState:
	if active_recipe.is_empty() or not ingredients_in_vessel:
		return timer.get_done_state()
	var step: float = 0.25
	var rem: float = seconds
	var target_heat: int = int(active_recipe.get("target_heat", 3))
	while rem > 0.0:
		var dt: float = minf(step, rem)
		stove.tick_stove(dt)
		var b: BurnerController = stove.get_selected_burner()
		if b != null and b.get_heat() > 0:
			timer.advance(dt, b.get_heat(), target_heat)
			heat_accuracy_samples.append(b.temp_sim.get_accuracy_against_target(target_heat))
		rem -= dt
	session_updated.emit()
	return timer.get_done_state()


func finish_and_plate(include_rice: bool = true, include_sauce_garnish: bool = true) -> Dictionary:
	if active_recipe.is_empty():
		return {"ok": false, "error": "NO_ACTIVE_RECIPE"}

	var done_state: CookingTimer.DoneState = timer.get_done_state()
	var avg_heat: float = 0.85
	if not heat_accuracy_samples.is_empty():
		var sum_h: float = 0.0
		for v: float in heat_accuracy_samples:
			sum_h += v
		avg_heat = sum_h / float(heat_accuracy_samples.size())

	var seq_norm: float = clampf(1.0 - (float(sequence_errors) * 0.12), 0.3, 1.0)
	var timing_norm: float = 1.0 if done_state == CookingTimer.DoneState.PROPERLY_COOKED else (0.55 if done_state == CookingTimer.DoneState.OVERCOOKED else 0.20)
	var needs_rice: bool = bool(active_recipe.get("requires_rice_on_plate", false))
	var plating_norm: float = 0.70 + (0.15 if (not needs_rice or include_rice) else 0.0) + (0.15 if include_sauce_garnish else 0.0)

	var eval: Dictionary = CookingQuality.evaluate_dish({
		"done_state": int(done_state),
		"freshness_norm": prep.get_average_freshness(),
		"quantity_norm": 1.0 if ingredients_in_vessel else 0.0,
		"prep_norm": prep.get_prep_accuracy(),
		"sequence_norm": seq_norm,
		"heat_norm": avg_heat,
		"timing_norm": timing_norm,
		"plating_norm": plating_norm,
	})

	var result: Dictionary = {
		"ok": true,
		"recipe_id": String(active_recipe_id),
		"recipe_name": String(active_recipe["recipe_name"]),
		"servings": int(active_recipe.get("servings", 6)),
		"done_state": timer.get_state_label(),
		"score": int(eval["score"]),
		"grade": String(eval["grade"]),
		"sellable": bool(eval["sellable"]),
		"breakdown": eval["breakdown"],
		"selling_price_centavos": int(active_recipe.get("selling_price_centavos", 7500)),
	}

	if bool(result["sellable"]):
		completed_dishes.append(result)
		total_dishes_cooked += 1
		var prev_best: int = int(best_quality_by_recipe.get(String(active_recipe_id), 0))
		best_quality_by_recipe[String(active_recipe_id)] = maxi(prev_best, int(result["score"]))
	else:
		# Track burned/undercooked dish as food waste
		InventoryManager.total_spoiled_waste_centavos += 4500

	stove.set_selected_burner_heat(0)
	active_recipe_id = &""
	active_recipe = {}
	vessel_placed = false
	ingredients_in_vessel = false
	AudioManager.play_cue(&"service_bell", &"SFX")
	dish_completed.emit(result)
	session_updated.emit()
	return result


func get_expected_next_step() -> String:
	var seq: Array = active_recipe.get("sequence", [])
	if current_step_index >= 0 and current_step_index < seq.size():
		return String(seq[current_step_index])
	return ""


## Guided 4-stage helper so players can cook effortlessly without memorizing 12 separate buttons.
## Stage 0: No active recipe
## Stage 1: Prep ingredients (Wash + Chop + Portion + Measure)
## Stage 2: Put vessel on stove, set ideal heat & add ingredients
## Stage 3: Cook & stir until Properly Cooked
## Stage 4: Ready to Plate & Serve
func get_guided_stage() -> int:
	if active_recipe.is_empty():
		return 0
	if prep.get_prep_accuracy() < 0.99 and not ingredients_in_vessel:
		return 1
	if not vessel_placed or not ingredients_in_vessel:
		return 2
	if timer.get_done_state() == CookingTimer.DoneState.RAW or timer.get_done_state() == CookingTimer.DoneState.UNDERCOOKED:
		return 3
	return 4


func perform_guided_step() -> Dictionary:
	var stage: int = get_guided_stage()
	match stage:
		1:
			for act: String in ["WASH", "CHOP", "PREP_MEAT", "MEASURE"]:
				perform_action(act)
			sequence_errors = 0
			return {"ok": true, "stage": 1, "message": "All ingredients washed, chopped & measured!"}
		2:
			if not vessel_placed:
				perform_action("PLACE_VESSEL")
			var target_heat: int = int(active_recipe.get("target_heat", 3))
			stove.set_selected_burner_heat(target_heat)
			var res: Dictionary = perform_action("ADD_INGREDIENT")
			if not bool(res.get("ok", false)):
				return res
			var method_code: String = String(active_recipe.get("cooking_method", "simmer")).to_upper()
			if method_code not in ["FRY", "BOIL", "SIMMER"]:
				method_code = "SIMMER"
			perform_action(method_code)
			sequence_errors = 0
			return {"ok": true, "stage": 2, "message": "Pot on stove at ideal heat — sizzling!"}
		3:
			var target_heat: int = int(active_recipe.get("target_heat", 3))
			stove.set_selected_burner_heat(target_heat)
			perform_action("STIR")
			sequence_errors = 0
			var remaining: float = maxf(0.5, (timer.target_duration_sec * 0.95) - timer.elapsed_sec)
			simulate_cook_seconds(remaining)
			return {"ok": true, "stage": 3, "message": "Perfectly cooked! Tap Plate & Serve."}
		4:
			return finish_and_plate(true, true)
		_:
			return {"ok": false, "error": "NO_ACTIVE_RECIPE"}


func serialize_state() -> Dictionary:
	return {
		"lpg_grams_remaining": stove.lpg_grams_remaining if stove != null else StoveController.MAX_LPG_GRAMS,
		"total_lpg_consumed_grams": stove.total_lpg_consumed_grams if stove != null else 0.0,
		"total_dishes_cooked": total_dishes_cooked,
		"best_quality_by_recipe": best_quality_by_recipe.duplicate(true),
		"completed_dishes": completed_dishes.duplicate(true),
		"unlocked_recipes": Array(unlocked_recipes),
	}


func deserialize_state(raw: Dictionary) -> void:
	if stove != null:
		stove.lpg_grams_remaining = float(raw.get("lpg_grams_remaining", StoveController.MAX_LPG_GRAMS))
		stove.total_lpg_consumed_grams = float(raw.get("total_lpg_consumed_grams", 0.0))
	total_dishes_cooked = int(raw.get("total_dishes_cooked", 0))
	best_quality_by_recipe = (raw.get("best_quality_by_recipe", {}) as Dictionary).duplicate(true)
	completed_dishes.clear()
	for d: Variant in raw.get("completed_dishes", []):
		if d is Dictionary:
			completed_dishes.append(d)
	session_updated.emit()
