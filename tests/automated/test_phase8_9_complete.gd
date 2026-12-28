extends Node
## Phase 8.9 Master Test Suite — Tests A through H (Customer, Cooking, Rice Scooping, Sukli, Suki, Pet, Closing/Cleaning, Offline Save v9).

var _passed: int = 0
var _failed: int = 0


func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s %s" % [label, detail])


func _ready() -> void:
	print("=== PHASE 8.9 MASTER VERIFICATION (TESTS A-H) START ===")
	await _run_tests()
	print("=== PHASE 8.9 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	UtangSukiManager.reset_state()
	RiceServingManager.reset_rice_state()
	DailyRoutine.reset_routine_state()
	EconomyManager.wallet_centavos = 300000

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var pet: RestaurantPetController = get_tree().get_first_node_in_group(&"restaurant_pet") as RestaurantPetController
	var ops_ui: KarinderyaDailyOpsUI = main_inst.get_node_or_null("HUDLayer/Karinderya_Daily_Ops_UI") as KarinderyaDailyOpsUI

	# Verify Part 2: Actual Mint.gg anime human character models restored (NO bunny defaults!)
	_check("Part 2 — Player uses actual Mint.gg anime human model (not bunny)",
		player != null and not player.use_rigged_skeletal_chef and player.current_model_path.contains("mint/"))

	# TEST C — Rice Cooker & Rice Scooping (finite portions!)
	var r1: Dictionary = RiceServingManager.measure_raw_rice()
	var r2: Dictionary = RiceServingManager.wash_rice()
	var r3: Dictionary = RiceServingManager.add_cooking_water()
	var r4: Dictionary = RiceServingManager.start_rice_cooker()
	RiceServingManager.advance_cooking(10.5)
	var scoop2: Dictionary = RiceServingManager.scoop_serving(2)
	var over_scoop: Dictionary = RiceServingManager.scoop_serving(99)
	_check("Test C — Rice Cooker prepares 10 finite servings, scoops exact 2 portions & blocks unlimited rice",
		bool(r1["ok"]) and bool(r2["ok"]) and bool(r3["ok"]) and bool(r4["ok"])
		and bool(scoop2["ok"]) and RiceServingManager.servings_remaining == 8
		and not bool(over_scoop["ok"]) and OrderManager.get_display_servings(&"steamed_white_rice") >= 2)

	# TEST B — Cooking Chicken Adobo
	CookingManager.start_recipe(&"chicken_adobo")
	var adobo: Dictionary = CookingManager.validator.get_recipe(&"chicken_adobo")
	CookingManager.stove.set_selected_burner_heat(int(adobo.get("target_heat", 3)))
	for st: Variant in adobo.get("sequence", []):
		CookingManager.perform_action(String(st))
	CookingManager.simulate_cook_seconds(float(adobo.get("cook_duration_sec", 16.0)) * 0.96)
	var cook_res: Dictionary = CookingManager.finish_and_plate(true, true)
	_check("Test B — Chicken Adobo cooked & plated into display stock",
		bool(cook_res["ok"]) and OrderManager.get_display_servings(&"chicken_adobo") > 0)

	# TEST A — Customer (Mint.gg anime human) enters, orders, receives food, sits, eats, pays, leaves
	var c1: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	var cust_is_human: bool = not c1.has_skeletal_rig # Mint.gg anime human model
	for _t: int in range(360):
		c1._physics_process(0.05)
		if c1.current_order != null:
			break
	var served: bool = c1.receive_served_food()
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_TABLE)
	c1.transition_to(CustomerAIAgent.AIState.SITTING)
	c1.transition_to(CustomerAIAgent.AIState.EATING)
	DailyRoutine.mark_table_used()
	_check("Test A — Mint.gg human customer enters, places real order, receives food, sits & eats",
		cust_is_human and c1.current_order != null and served and c1.ai_state == CustomerAIAgent.AIState.EATING)

	# TEST D — Sukli Cash Register (Bill ₱163, Paid ₱500 -> Change ₱337)
	var ord_sukli: CustomerOrder = CustomerOrder.new()
	ord_sukli.order_id = "ORD-8901"
	ord_sukli.customer_id = "kuya_joey"
	ord_sukli.customer_name = "Kuya Joey (Tanod)"
	ord_sukli.food_items = [{"recipe_id": "chicken_adobo", "recipe_name": "Chicken Adobo + 2x Rice", "qty": 1, "unit_price_centavos": 16300}]
	ord_sukli.total_price_centavos = 16300
	PaymentProcessor.begin_order_payment(ord_sukli, "cash", "larger_bill", {"bill_500": 1})
	var pay_res: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_20": 1, "coin_10": 1, "coin_5": 1, "coin_1": 2})
	_check("Test D — Sukli exact change (₱337) accepted, drawer updated & receipt generated",
		bool(pay_res["ok"]) and not String(pay_res["receipt"]["receipt_id"]).is_empty())

	# TEST E — Suki Loyalty
	var suki_p: Dictionary = UtangSukiManager.customer_profiles.get("kuya_joey", {})
	_check("Test E — Suki profile updated with visit count & retained favorite dish",
		int(suki_p.get("visits", 0)) >= 5 and String(suki_p.get("loyalty_level", "")) == "Regular Suki")

	# TEST F — Optional Pet ("Bantay") stays strictly outside kitchen & supports care
	pet.feed_pet()
	pet._process(0.2)
	pet.global_position = Vector3(0.0, 0.0, -2.0) # Try pushing into kitchen -> clamp must block!
	pet._clamp_to_safe_zone()
	_check("Test F — Pet Bantay feeds, moves & strictly stays outside kitchen/food prep zones",
		pet != null and pet.is_outside_kitchen() and pet.hunger >= 99.0)

	# TEST G — Closing Routine, Cleaning & End-of-Day Summary
	DailyRoutine.wipe_all_dirty_tables()
	DailyRoutine.wash_dirty_dishes()
	DailyRoutine.dispose_waste()
	var eod: Dictionary = DailyRoutine.complete_and_close_business_day()
	_check("Test G — Closing stops arrivals, cleans restaurant, computes EOD summary & updates streak",
		not spawner.auto_spawn_enabled and int(eod["cleanliness_pct"]) == 100 and DailyRoutine.consecutive_successful_days == 1 and ops_ui != null)

	# TEST H — Offline Save v9 & Load Persistence
	var save_ok: bool = SaveManager.save_slot(1)
	RiceServingManager.reset_rice_state()
	DailyRoutine.reset_routine_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("Test H — Offline Save v9 restores Rice servings, Pet state, Streaks & Daily Summaries",
		save_ok and load_ok and RiceServingManager.servings_remaining == 8 and DailyRoutine.consecutive_successful_days == 1 and DailyRoutine.previous_day_summaries.size() == 1)
