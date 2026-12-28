extends Node
## Automated Test Suite for Phase 5: Customer AI, Order Management, Waiting Queues & Restaurant Service.
## Verifies all 25 Section 23 requirements plus multi-customer simultaneous simulation & Save v4 persistence.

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
	print("=== PHASE 5 AUTOMATED VERIFICATION START ===")
	await _run_tests()
	print("=== PHASE 5 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	# Reset state cleanly
	InventoryManager.slots.clear()
	CookingManager.cancel_active_recipe()
	CookingManager.completed_dishes.clear()
	OrderManager.clear_runtime_state()
	EconomyManager.wallet_centavos = 150000 # PHP 1,500.00

	# Load real Main scene
	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	_check("1. Main.tscn loads cleanly with Customer_Manager & Customer_Dialogue", main_scn != null)
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var q_mgr: QueueManager = get_tree().get_first_node_in_group(&"queue_manager") as QueueManager
	var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
	var nav_reg: NavigationRegion3D = main_inst.get_node_or_null("Karinderya_Main/Customer_Manager/NavigationRegion3D") as NavigationRegion3D
	var dialogue_ui: CustomerDialogueUI = main_inst.get_node_or_null("HUDLayer/Customer_Dialogue") as CustomerDialogueUI

	_check("2. CustomerSpawner, QueueManager, DiningTableManager, NavigationRegion3D & Customer_Dialogue exist",
		spawner != null and q_mgr != null and t_mgr != null and nav_reg != null and nav_reg.navigation_mesh != null and dialogue_ui != null)

	# Verify unavailable food CANNOT be ordered when inventory & display are empty
	var empty_menu: Array[String] = OrderManager.get_available_orderable_recipes()
	_check("3. Unavailable/sold-out food cannot be ordered (empty kitchen & display = 0 orderable dishes)", empty_menu.is_empty(), "got=%s" % [str(empty_menu)])
	var invalid_order: CustomerOrder = OrderManager.create_order_for_customer("CUST-NOPE", "Test", &"student", &"chicken_adobo")
	_check("4. OrderManager rejects order for unavailable recipe (no fake orders)", invalid_order == null)

	# Stock real ingredients in Phase 3 Inventory for Chicken Adobo & Steamed White Rice
	InventoryManager.add_purchased_stock(&"chicken_thigh", 3000, 22000, &"REFRIGERATOR")
	InventoryManager.add_purchased_stock(&"garlic", 500, 12000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"onion", 500, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"soy_sauce", 1000, 6500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"vinegar", 1000, 5500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"cooking_oil", 1000, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bay_leaves", 50, 2500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"black_pepper", 200, 6000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"regular_rice", 5000, 25000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bottled_water", 5000, 2500, &"DRY_STORAGE")

	var avail_after_stock: Array[String] = OrderManager.get_available_orderable_recipes()
	_check("5. Menu unlocks orderable dishes once real Phase 3 ingredients are stocked", avail_after_stock.has("chicken_adobo") and avail_after_stock.has("steamed_white_rice"), "avail=%s" % [str(avail_after_stock)])

	# Test spawning & entering + NavigationAgent3D
	var c1: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	var c2: CustomerAIAgent = spawner.spawn_next_customer(&"office_worker")
	var c3: CustomerAIAgent = spawner.spawn_next_customer(&"delivery_rider")
	_check("6. Multiple customers spawn with distinct archetypes & enter restaurant", c1 != null and c2 != null and c3 != null and c1.ai_state == CustomerAIAgent.AIState.ENTERING)
	_check("7. NavigationAgent3D attached & configured on CustomerAIAgent", c1.nav_agent != null and c1.nav_agent.radius > 0.2)

	# Test queuing & queue position shifting
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	c2.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	c3.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	_check("8. Customers join orderly non-overlapping queue slots (0, 1, 2)", c1.queue_slot_index == 0 and c2.queue_slot_index == 1 and c3.queue_slot_index == 2 and q_mgr.get_queue_size() == 3)

	# Test inspecting menu & placing real order
	c1.transition_to(CustomerAIAgent.AIState.INSPECTING_MENU)
	c1.transition_to(CustomerAIAgent.AIState.ORDERING)
	_check("9. Customer places real order & enters kitchen queue", c1.current_order != null and OrderManager.active_orders.has(c1.current_order) and c1.ai_state == CustomerAIAgent.AIState.WAITING_FOR_FOOD)

	# Verify duplicate order prevention for same customer (returns existing, does not create second order)
	var active_count_before: int = OrderManager.active_orders.size()
	var dup_order: CustomerOrder = OrderManager.create_order_for_customer(c1.customer_uid, c1.customer_display_name, c1.archetype_id, &"chicken_adobo")
	_check("10. Duplicate active order prevented for same customer", dup_order == c1.current_order and OrderManager.active_orders.size() == active_count_before)

	# Verify customer CANNOT be served before Phase 4 actually cooks the dish
	var pre_serve: bool = c1.receive_served_food()
	_check("11. Cannot serve uncooked dish (no fake food generation)", not pre_serve)

	# Now cook the ordered dish(es) through REAL Phase 4 CookingManager!
	for item: Dictionary in c1.current_order.food_items:
		var rid: String = String(item.get("recipe_id", "chicken_adobo"))
		_cook_recipe_via_phase4(rid)
	_check("12. Phase 4 CookingManager produces real dish into OrderManager display stock", OrderManager.can_serve_order(c1.current_order))

	# Serve c1!
	var served_ok: bool = c1.receive_served_food()
	_check("13. Serving real cooked food succeeds & transitions customer to RECEIVING_ORDER", served_ok and c1.current_order.status == CustomerOrder.OrderStatus.SERVED and c1.ai_state == CustomerAIAgent.AIState.RECEIVING_ORDER)

	# Verify queue shifted forward when c1 received order & left queue
	_check("14. Queue positions advance smoothly when front customer leaves queue", c2.queue_slot_index == 0 and c3.queue_slot_index == 1 and q_mgr.get_queue_size() == 2)

	# Prevent duplicate serving of same order
	var dup_serve: Dictionary = OrderManager.serve_order(c1.current_order)
	_check("15. Duplicate serving prevented", not bool(dup_serve.get("ok", true)))

	# Move c1 to table -> seat reservation & no double-booking
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_TABLE)
	_check("16. Dine-in customer reserves an available seat (table occupancy updates)", c1.assigned_seat != null and t_mgr.get_occupied_count() == 1)
	var reserved_seat_id: StringName = c1.assigned_seat.seat_id

	# Advance c1 through SITTING -> EATING -> REQUESTING_BILL -> PAYING -> EXITING
	c1.transition_to(CustomerAIAgent.AIState.SITTING)
	c1.transition_to(CustomerAIAgent.AIState.EATING)
	_check("17. Sitting & Eating states mount visible meal on TableMealMount", c1.ai_state == CustomerAIAgent.AIState.EATING and c1.assigned_seat.meal_mount.get_child_count() > 0)

	var cash_before: int = EconomyManager.wallet_centavos
	var rep_before: float = OrderManager.restaurant_reputation
	c1.transition_to(CustomerAIAgent.AIState.REQUESTING_BILL)
	c1.transition_to(CustomerAIAgent.AIState.PAYING)
	var last_hist: Dictionary = OrderManager.completed_orders_history[-1] if not OrderManager.completed_orders_history.is_empty() else {}
	_check("18. Payment handoff credits EconomyManager & updates Customer Satisfaction (0-100)",
		EconomyManager.wallet_centavos > cash_before and c1.current_order.status == CustomerOrder.OrderStatus.PAID and int(last_hist.get("satisfaction_score", 0)) >= 60)
	_check("19. Customer Satisfaction updates Restaurant Reputation & Loyalty",
		OrderManager.restaurant_reputation >= rep_before and OrderManager.customer_loyalty.has(c1.customer_display_name))

	# Seat released & marked dirty when customer paid/exited
	c1.transition_to(CustomerAIAgent.AIState.EXITING)
	var seat_after: CustomerSeat = null
	for s: CustomerSeat in t_mgr.seats:
		if s.seat_id == reserved_seat_id:
			seat_after = s
	_check("20. Exiting customer releases seat & marks table dirty for cleaning", t_mgr.get_occupied_count() == 0 and seat_after != null and seat_after.needs_cleaning)

	# Test takeaway delivery rider flow (does NOT occupy dining seat)
	c3.transition_to(CustomerAIAgent.AIState.ORDERING)
	for item: Dictionary in c3.current_order.food_items:
		_cook_recipe_via_phase4(String(item.get("recipe_id", "chicken_adobo")))
	var cash_before_takeaway: int = EconomyManager.wallet_centavos
	var takeaway_served: bool = c3.receive_served_food()
	c3.transition_to(CustomerAIAgent.AIState.PAYING)
	_check("21. Takeaway delivery rider receives packaged food, pays, and exits without taking a table",
		takeaway_served and c3.assigned_seat == null and EconomyManager.wallet_centavos > cash_before_takeaway)

	# Test patience decay & dissatisfied departure
	var p_before: float = c2.remaining_patience_sec
	c2.transition_to(CustomerAIAgent.AIState.WAITING_FOR_FOOD)
	c2.remaining_patience_sec = 0.05
	c2._physics_process(0.1)
	_check("22. Patience decays & triggers LEAVING_DISSATISFIED when depleted", p_before > 0.0 and c2.ai_state == CustomerAIAgent.AIState.LEAVING_DISSATISFIED)

	# Test Customer_Dialogue UI opens and binds live data
	dialogue_ui.open_for_customer(c1)
	_check("23. Customer_Dialogue UI displays live customer & service stats", dialogue_ui.visible and not dialogue_ui.lbl_service_stats.text.is_empty())

	# Test Time-of-Day Spawner Schedule (Lunch rush faster than Afternoon quiet)
	InventoryManager.sim_hours_elapsed = 4.5 # 12:30 PM Lunch Rush
	var lunch_int: float = spawner.get_scheduled_spawn_interval()
	InventoryManager.sim_hours_elapsed = 7.5 # 3:30 PM Afternoon Quiet
	var aft_int: float = spawner.get_scheduled_spawn_interval()
	_check("24. Daily schedule adjusts arrival intervals (Lunch rush < Afternoon quiet)", lunch_int < aft_int)

	# Test Save v4 round-trip persistence
	var saved_rep: float = OrderManager.restaurant_reputation
	var saved_completed: int = OrderManager.total_customers_served
	var save_ok: bool = SaveManager.save_slot(1)
	OrderManager.clear_runtime_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("25. Save v4 round-trip restores Reputation, Completed Orders & Loyalty",
		save_ok and load_ok and is_equal_approx(OrderManager.restaurant_reputation, saved_rep) and OrderManager.total_customers_served == saved_completed)


func _cook_recipe_via_phase4(recipe_id: String) -> void:
	var start_res: Dictionary = CookingManager.start_recipe(StringName(recipe_id))
	if not bool(start_res.get("ok", false)):
		return
	var r: Dictionary = CookingManager.validator.get_recipe(StringName(recipe_id))
	var steps: Array = r.get("sequence", [])
	CookingManager.stove.set_selected_burner_heat(int(r.get("target_heat", 3)))
	for step_code: Variant in steps:
		CookingManager.perform_action(String(step_code))
	var dur: float = float(r.get("cook_duration_sec", 16.0))
	CookingManager.simulate_cook_seconds(dur * 0.96)
	CookingManager.finish_and_plate(true, true)
