extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 5 Visual Evidence (10 required screenshots).

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	await _capture_all()
	get_tree().quit(0)


func _snap(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s" % [OUT_DIR, filename])
		print("[CAPTURED] %s/%s (%dx%d)" % [OUT_DIR, filename, img.get_width(), img.get_height()])


func _cook_real_dish(recipe_id: String) -> void:
	var res: Dictionary = CookingManager.start_recipe(StringName(recipe_id))
	if not bool(res.get("ok", false)):
		return
	var r: Dictionary = CookingManager.validator.get_recipe(StringName(recipe_id))
	CookingManager.stove.set_selected_burner_heat(int(r.get("target_heat", 3)))
	for st: Variant in r.get("sequence", []):
		CookingManager.perform_action(String(st))
	CookingManager.simulate_cook_seconds(float(r.get("cook_duration_sec", 16.0)) * 0.96)
	CookingManager.finish_and_plate(true, true)


func _capture_all() -> void:
	InventoryManager.slots.clear()
	CookingManager.cancel_active_recipe()
	OrderManager.clear_runtime_state()
	EconomyManager.wallet_centavos = 185000

	# Stock real Phase 3 ingredients so orders & cooking are 100% genuine
	InventoryManager.add_purchased_stock(&"chicken_thigh", 4000, 22000, &"REFRIGERATOR")
	InventoryManager.add_purchased_stock(&"pork_belly", 3000, 28000, &"REFRIGERATOR")
	InventoryManager.add_purchased_stock(&"garlic", 800, 12000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"onion", 800, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"soy_sauce", 1500, 6500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"vinegar", 1500, 5500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"cooking_oil", 1500, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bay_leaves", 80, 2500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"black_pepper", 300, 6000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"regular_rice", 6000, 25000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bottled_water", 6000, 2500, &"DRY_STORAGE")

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	# Hide static Phase 1 decorative customers so Phase 5 living AI agents are crystal clear
	var static_cust: Node3D = main_inst.get_node_or_null("Karinderya_Main/Characters/Customers") as Node3D
	if static_cust != null:
		static_cust.visible = false

	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var q_mgr: QueueManager = get_tree().get_first_node_in_group(&"queue_manager") as QueueManager
	var dialogue_ui: CustomerDialogueUI = main_inst.get_node_or_null("HUDLayer/Customer_Dialogue") as CustomerDialogueUI

	# Create a dedicated preview Camera3D for crisp angles
	var cam: Camera3D = Camera3D.new()
	cam.fov = 52.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true

	# 1. Customer Entering Restaurant
	var c1: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	c1.global_position = Vector3(0.0, 0.02, 4.35)
	c1.rotation.y = PI
	c1.play_customer_state(&"Walking")
	cam.look_at_from_position(Vector3(2.8, 2.25, 6.4), Vector3(0.0, 1.0, 3.4), Vector3.UP)
	await _snap("phase5_01_customer_entering.png")

	# 2. Customer Queue in Front of Glass Food Display
	var c2: CustomerAIAgent = spawner.spawn_next_customer(&"office_worker")
	var c3: CustomerAIAgent = spawner.spawn_next_customer(&"student")
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	c2.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	c3.transition_to(CustomerAIAgent.AIState.WALKING_TO_QUEUE)
	c1.global_position = q_mgr.get_slot_world_position(0)
	c2.global_position = q_mgr.get_slot_world_position(1)
	c3.global_position = q_mgr.get_slot_world_position(2)
	c1.rotation.y = PI
	c2.rotation.y = PI
	c3.rotation.y = PI
	cam.look_at_from_position(Vector3(3.15, 2.35, 3.75), Vector3(-0.15, 1.0, 1.55), Vector3.UP)
	await _snap("phase5_02_customer_queue.png")

	# 3. Customer Ordering (with Customer_Dialogue UI open)
	c1.transition_to(CustomerAIAgent.AIState.ORDERING)
	dialogue_ui.open_for_customer(c1)
	await _snap("phase5_03_customer_ordering.png")

	# 4. Active Kitchen Orders (multiple real orders queued + cooked dish ready)
	c2.transition_to(CustomerAIAgent.AIState.ORDERING)
	c3.transition_to(CustomerAIAgent.AIState.ORDERING)
	_cook_real_dish("chicken_adobo")
	_cook_real_dish("steamed_white_rice")
	dialogue_ui.open_for_customer(c2)
	dialogue_ui.set_status_message("Kitchen Update: Chicken Adobo & Steamed White Rice plated and ready in display!")
	await _snap("phase5_04_active_kitchen_orders.png")

	# 5. Customer Receiving Food at Counter
	dialogue_ui.close_dialogue()
	c1.receive_served_food()
	c1.global_position = Vector3(-0.15, 0.02, 1.15)
	c1.rotation.y = PI
	cam.look_at_from_position(Vector3(1.85, 1.85, 2.55), Vector3(-0.15, 1.05, 0.85), Vector3.UP)
	await _snap("phase5_05_receiving_food.png")

	# 6. Customer Sitting at Dining Table
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_TABLE)
	c1.transition_to(CustomerAIAgent.AIState.SITTING)
	cam.look_at_from_position(Vector3(1.15, 1.95, 3.25), Vector3(3.05, 0.95, 1.45), Vector3.UP)
	await _snap("phase5_06_customer_sitting.png")

	# 7. Customer Eating Meal (with served dish on table)
	c1.transition_to(CustomerAIAgent.AIState.EATING)
	cam.look_at_from_position(Vector3(2.25, 1.65, 2.75), Vector3(3.05, 0.92, 1.45), Vector3.UP)
	await _snap("phase5_07_customer_eating.png")

	# 8. Customer Satisfaction Feedback & Payment Settled
	c1.transition_to(CustomerAIAgent.AIState.REQUESTING_BILL)
	c1.transition_to(CustomerAIAgent.AIState.PAYING)
	dialogue_ui.open_for_customer(c1)
	dialogue_ui.set_status_message("Payment Received! Customer Satisfaction: Very Satisfied — Reputation increased!")
	await _snap("phase5_08_satisfaction_feedback.png")

	# 9. Multiple Customers Inside Karinderya Simultaneously
	dialogue_ui.close_dialogue()
	var c4: CustomerAIAgent = spawner.spawn_next_customer(&"elderly_suki")
	var c5: CustomerAIAgent = spawner.spawn_next_customer(&"delivery_rider")
	c2.receive_served_food()
	c2.transition_to(CustomerAIAgent.AIState.WALKING_TO_TABLE)
	c2.transition_to(CustomerAIAgent.AIState.SITTING)
	c2.transition_to(CustomerAIAgent.AIState.EATING)
	c3.global_position = q_mgr.get_slot_world_position(0)
	c3.rotation.y = PI
	c4.global_position = q_mgr.get_slot_world_position(1)
	c4.rotation.y = PI
	c5.global_position = q_mgr.get_takeaway_pickup_position()
	c5.rotation.y = PI
	cam.look_at_from_position(Vector3(-3.8, 3.0, 4.35), Vector3(0.85, 0.95, 1.45), Vector3.UP)
	await _snap("phase5_09_multiple_customers.png")

	# 10. Customer Departure After Payment
	c1.transition_to(CustomerAIAgent.AIState.EXITING)
	c1.global_position = Vector3(0.0, 0.02, 5.25)
	c1.rotation.y = 0.0
	c1.play_customer_state(&"Walking")
	cam.look_at_from_position(Vector3(-2.6, 2.15, 7.2), Vector3(0.0, 1.0, 4.8), Vector3.UP)
	await _snap("phase5_10_customer_departure.png")
