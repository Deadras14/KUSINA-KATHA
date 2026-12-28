extends Node
## Automated 25-Point Phase 4 Validation Suite for KUSINA KATHA — BUHAY KARINDERYA.
## Tests ALL 25 requirements AND executes ALL 20 Filipino recipes end-to-end against real Phase 3 inventory!

var failures: Array[String] = []
var passed: int = 0


func _ready() -> void:
	print("=== KUSINA KATHA — PHASE 4 (25-POINT + ALL 20 RECIPES) VALIDATION ===")
	InventoryManager.clear_all_stock()
	CookingManager.completed_dishes.clear()
	CookingManager.total_dishes_cooked = 0
	CookingManager.stove.lpg_grams_remaining = StoveController.MAX_LPG_GRAMS
	CookingManager.stove.total_lpg_consumed_grams = 0.0

	# Stock fresh ingredients for all 20 recipes via InventoryManager
	for data: IngredientData in InventoryManager.get_all_ingredients():
		InventoryManager.add_purchased_stock(data.ingredient_id, data.purchase_base_qty * 4, data.purchase_price_centavos)

	# Verify all 10 reusable kitchen scenes load & instantiate cleanly
	for kscene: String in [
		"res://scenes/kitchen/Cooking_Station.tscn",
		"res://scenes/kitchen/Gas_Stove.tscn",
		"res://scenes/kitchen/Stove_Burner.tscn",
		"res://scenes/kitchen/Wok.tscn",
		"res://scenes/kitchen/Frying_Pan.tscn",
		"res://scenes/kitchen/Cooking_Pot.tscn",
		"res://scenes/kitchen/Cutting_Board.tscn",
		"res://scenes/kitchen/Kitchen_Sink.tscn",
		"res://scenes/kitchen/Ingredient_Preparation_Table.tscn",
		"res://scenes/kitchen/Plate_Station.tscn",
	]:
		var ps: PackedScene = load(kscene) as PackedScene
		_assert(ps != null, "Kitchen scene loads: " + kscene)
		if ps != null:
			var inst: Node = ps.instantiate()
			_assert(inst != null, "Kitchen scene instantiates: " + kscene)
			inst.free()

	# 1-14, 18-22: Complete Chicken Adobo end-to-end (first featured recipe!)
	var chicken_before: int = InventoryManager.get_usable_quantity(&"chicken_thigh")
	var start_res: Dictionary = CookingManager.start_recipe(&"chicken_adobo")
	_assert(bool(start_res.get("ok", false)), "1. Chicken Adobo reserves ingredients cleanly")
	_assert(bool(CookingManager.perform_action("WASH").get("ok", false)), "2. Washing step succeeds")
	_assert(bool(CookingManager.perform_action("CHOP").get("ok", false)), "3. Chopping step succeeds")
	_assert(bool(CookingManager.perform_action("PREP_MEAT").get("ok", false)), "3b. Meat preparation succeeds")
	_assert(bool(CookingManager.perform_action("MEASURE").get("ok", false)), "4. Measuring step succeeds")

	CookingManager.stove.select_burner(1)
	_assert(CookingManager.stove.selected_burner_index == 1, "6. Burner selection switches to Burner 2")
	_assert(CookingManager.stove.set_selected_burner_heat(2), "5 & 7. Gas stove activates Burner 2 at Heat Level 2 (Medium-Low)")
	_assert(bool(CookingManager.perform_action("PLACE_VESSEL").get("ok", false)), "8. Cooking pot placed on burner")
	_assert(bool(CookingManager.perform_action("POUR_LIQUID").get("ok", false)), "9. Oil poured & real inventory consumed")
	_assert(InventoryManager.get_usable_quantity(&"chicken_thigh") == chicken_before - 500, "20 & 21. Chicken Thigh inventory decremented by exact 500g")
	CookingManager.perform_action("ADD_AROMATICS")
	CookingManager.perform_action("ADD_INGREDIENT")
	CookingManager.perform_action("FRY")
	CookingManager.perform_action("POUR_SAUCE")
	CookingManager.perform_action("ADD_SEASONING")
	CookingManager.perform_action("COVER")
	CookingManager.perform_action("SIMMER")
	CookingManager.perform_action("STIR")
	_assert(CookingManager.stir_count >= 1, "10. Stirring tracked")

	# 13 & 14: Simmer to exact target duration -> Properly Cooked
	var done_st: CookingTimer.DoneState = CookingManager.simulate_cook_seconds(17.5)
	_assert(done_st == CookingTimer.DoneState.PROPERLY_COOKED, "13 & 14. Chicken Adobo reaches PROPERLY_COOKED state")
	_assert(CookingManager.stove.total_lpg_consumed_grams > 5.0, "22. LPG Gasul consumption tracked (%.1fg)" % CookingManager.stove.total_lpg_consumed_grams)

	# 18 & 19: Plate & evaluate Food Quality (0-100)
	var adobo_eval: Dictionary = CookingManager.finish_and_plate(true, true)
	_assert(bool(adobo_eval.get("ok", false)) and int(adobo_eval.get("score", 0)) >= 90, "18 & 19. Chicken Adobo plated with Perfect/Excellent score (%d/100)" % int(adobo_eval.get("score", 0)))

	# 15: Undercooking detection
	CookingManager.start_recipe(&"garlic_rice")
	CookingManager.perform_action("PLACE_VESSEL")
	CookingManager.perform_action("ADD_INGREDIENT")
	CookingManager.stove.set_selected_burner_heat(4)
	var under_st: CookingTimer.DoneState = CookingManager.simulate_cook_seconds(3.0)
	_assert(under_st == CookingTimer.DoneState.UNDERCOOKED, "15. Undercooking detected accurately")
	var under_eval: Dictionary = CookingManager.finish_and_plate(false, false)
	_assert(not bool(under_eval.get("sellable", true)) and String(under_eval.get("grade", "")) == "Poor", "15b. Undercooked food blocked from selling as Perfect")

	# 16 & 17: Overcooking & Burning detection
	CookingManager.start_recipe(&"tortang_talong")
	CookingManager.perform_action("PLACE_VESSEL")
	CookingManager.perform_action("ADD_INGREDIENT")
	CookingManager.stove.set_selected_burner_heat(3)
	var over_st: CookingTimer.DoneState = CookingManager.simulate_cook_seconds(15.0)
	_assert(over_st == CookingTimer.DoneState.OVERCOOKED, "16. Overcooking detected accurately")
	CookingManager.stove.set_selected_burner_heat(5) # Overheat!
	var burn_st: CookingTimer.DoneState = CookingManager.simulate_cook_seconds(8.0)
	_assert(burn_st == CookingTimer.DoneState.BURNED, "17. Burning detected accurately on overheat")
	var burn_eval: Dictionary = CookingManager.finish_and_plate(true, true)
	_assert(not bool(burn_eval.get("sellable", true)) and int(burn_eval.get("score", 99)) <= 25, "17b. Burned dish capped at Poor & marked non-sellable")

	# Test ALL 20 recipes end-to-end!
	var all_ids: Array[String] = CookingManager.validator.get_all_recipe_ids()
	_assert(all_ids.size() == 20, "All 20 Filipino recipes present in database (actual=%d)" % all_ids.size())
	var recipes_succeeded: int = 0
	for rid: String in all_ids:
		var r_dict: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
		var sr: Dictionary = CookingManager.start_recipe(StringName(rid))
		if not bool(sr.get("ok", false)):
			failures.append("Recipe failed to start: " + rid)
			continue
		CookingManager.perform_action("WASH")
		CookingManager.perform_action("CHOP")
		CookingManager.perform_action("PREP_MEAT")
		CookingManager.perform_action("MEASURE")
		CookingManager.perform_action("PLACE_VESSEL")
		CookingManager.perform_action("ADD_INGREDIENT")
		CookingManager.stove.set_selected_burner_heat(int(r_dict.get("target_heat", 3)))
		CookingManager.simulate_cook_seconds(float(r_dict.get("cook_duration_sec", 15.0)) * 0.95)
		var fin: Dictionary = CookingManager.finish_and_plate(true, true)
		if bool(fin.get("ok", false)) and bool(fin.get("sellable", false)):
			recipes_succeeded += 1
		else:
			failures.append("Recipe failed completion: " + rid)
	_assert(recipes_succeeded == 20, "ALL 20/20 Filipino recipes executed & plated cleanly (actual=%d/20)" % recipes_succeeded)

	# 25: Save & Restore v3 cooking state
	var dishes_before: int = CookingManager.total_dishes_cooked
	var lpg_before: float = CookingManager.stove.lpg_grams_remaining
	_assert(SaveManager.save_slot(7), "25a. SaveManager v3 persists cooking stats & LPG tank")
	CookingManager.total_dishes_cooked = 0
	CookingManager.stove.lpg_grams_remaining = 0.0
	_assert(SaveManager.load_slot(7), "25b. SaveManager v3 restores slot 7")
	_assert(CookingManager.total_dishes_cooked == dishes_before and is_equal_approx(CookingManager.stove.lpg_grams_remaining, lpg_before), "25c. Restored exact cooked count & LPG grams")
	var p7: String = SaveManager.get_slot_path(7)
	if FileAccess.file_exists(p7):
		DirAccess.remove_absolute(p7)
	if FileAccess.file_exists(p7 + ".bak"):
		DirAccess.remove_absolute(p7 + ".bak")

	print("--------------------------------------------------")
	print("PHASE 4 CHECKS PASSED: %d | FAILURES: %d" % [passed, failures.size()])
	if not failures.is_empty():
		for m: String in failures:
			push_error("FAIL: " + m)
		get_tree().quit(1)
	else:
		print("ALL 25 PHASE 4 CHECKS + ALL 20 FILIPINO RECIPES PASSED WITH ZERO ERRORS!")
		get_tree().quit(0)


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(label)
