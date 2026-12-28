extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 8.5 Visual Evidence (All 13 required screenshots).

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


func _capture_all() -> void:
	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	var cooking_ui: CookingUI = main_inst.get_node_or_null("HUDLayer/Cooking_UI") as CookingUI
	var dialogue_ui: CustomerDialogueUI = main_inst.get_node_or_null("HUDLayer/Customer_Dialogue") as CustomerDialogueUI
	var dbg_hud: DeveloperDebugHUD = main_inst.get_node_or_null("HUDLayer/Developer_Debug_HUD") as DeveloperDebugHUD

	var cam: Camera3D = Camera3D.new()
	cam.fov = 52.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true

	# 1. Restaurant at launch
	cam.look_at_from_position(Vector3(-3.6, 2.9, 4.2), Vector3(0.2, 0.9, 0.8), Vector3.UP)
	await _snap("phase8_5_01_launch.png")

	# 2. Customer outside the stall
	var c1: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	c1.global_position = Vector3(0.0, 0.02, 6.0)
	c1.rotation.y = PI
	c1.play_customer_state(&"Walking")
	cam.look_at_from_position(Vector3(2.4, 2.1, 7.6), Vector3(0.0, 0.9, 5.2), Vector3.UP)
	await _snap("phase8_5_02_customer_outside.png")

	# 3. Customer entering through the entrance
	for _t: int in range(38):
		c1._physics_process(0.05)
	cam.look_at_from_position(Vector3(2.5, 2.1, 6.2), Vector3(0.0, 0.9, 4.1), Vector3.UP)
	await _snap("phase8_5_03_customer_entering.png")

	# 4. Customer approaching the cashier (and walking)
	for _t: int in range(42):
		c1._physics_process(0.05)
	cam.look_at_from_position(Vector3(2.6, 2.0, 3.6), Vector3(0.0, 0.9, 1.4), Vector3.UP)
	await _snap("phase8_5_04_customer_approaching_cashier.png")

	# Let customer finish arriving & placing real order
	for _t: int in range(180):
		c1._physics_process(0.05)
		if c1.current_order != null:
			break

	# 5. Customer order interface
	dialogue_ui.open_for_customer(c1)
	await _snap("phase8_5_05_order_interface.png")

	# 6. Cooking interface
	dialogue_ui.close_dialogue()
	cooking_ui.open_cooking("chicken_adobo")
	await _snap("phase8_5_06_cooking_interface.png")

	# 7. Cooking in progress
	(cooking_ui.get_node("%BtnStartRecipe") as Button).pressed.emit()
	for bp: String in ["%BtnWashIng", "%BtnChopVeg", "%BtnPrepMeat", "%BtnMeasure", "%BtnPlaceVessel", "%BtnPourLiquid", "%BtnAddIng", "%BtnStir", "%BtnCookAction"]:
		(cooking_ui.get_node(bp) as Button).pressed.emit()
	await _snap("phase8_5_07_cooking_in_progress.png")

	# 8. Completed dish (Quality modal)
	CookingManager.simulate_cook_seconds(12.0)
	(cooking_ui.get_node("%BtnPlateDish") as Button).pressed.emit()
	await _snap("phase8_5_08_completed_dish.png")

	# Cook rice if needed so order is 100% servable
	for it: Dictionary in c1.current_order.food_items:
		var rid: String = String(it["recipe_id"])
		if OrderManager.get_display_servings(StringName(rid)) <= 0:
			CookingManager.start_recipe(StringName(rid))
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			CookingManager.stove.set_selected_burner_heat(int(rec.get("target_heat", 3)))
			for st: Variant in rec.get("sequence", []):
				CookingManager.perform_action(String(st))
			CookingManager.simulate_cook_seconds(float(rec.get("cook_duration_sec", 12.0)) * 0.96)
			CookingManager.finish_and_plate(true, true)

	# 9. Customer receiving food
	cooking_ui.close_cooking()
	c1.receive_served_food()
	cam.look_at_from_position(Vector3(1.9, 1.75, 2.55), Vector3(c1.global_position.x, 0.9, c1.global_position.z), Vector3.UP)
	await _snap("phase8_5_09_customer_receiving_food.png")

	# 10. Player walking (real 43-bone skeletal chef mid-stride!)
	player.global_position = Vector3(-1.0, 0.02, -1.4)
	player.rotation.y = 0.7
	player.anim_controller.update_locomotion(0.05, 3.0, player.walk_speed, false, 0.0, false)
	await get_tree().create_timer(0.18).timeout
	cam.look_at_from_position(Vector3(0.45, 1.55, -0.15), Vector3(-1.0, 0.85, -1.4), Vector3.UP)
	await _snap("phase8_5_10_player_walking.png")

	# 11. Customer walking (second customer mid-stride with skeletal Walk clip)
	var c2: CustomerAIAgent = spawner.spawn_next_customer(&"office_worker")
	c2.global_position = Vector3(-0.6, 0.02, 2.6)
	c2.rotation.y = PI
	c2.play_customer_state(&"Walking")
	await get_tree().create_timer(0.18).timeout
	cam.look_at_from_position(Vector3(1.15, 1.55, 3.85), Vector3(-0.6, 0.85, 2.6), Vector3.UP)
	await _snap("phase8_5_11_customer_walking.png")

	# 12. Customer sitting & eating (real skeletal Sitting_Eating clip!)
	c1.transition_to(CustomerAIAgent.AIState.WALKING_TO_TABLE)
	c1.transition_to(CustomerAIAgent.AIState.SITTING)
	c1.transition_to(CustomerAIAgent.AIState.EATING)
	await get_tree().create_timer(0.18).timeout
	cam.look_at_from_position(Vector3(1.6, 1.55, 2.75), Vector3(2.95, 0.85, 1.45), Vector3.UP)
	await _snap("phase8_5_12_customer_sitting_eating.png")

	# 13. Developer Debug HUD (F3 overlay showing live Player, Cooking, Orders, Customer AI telemetry)
	dbg_hud.visible = true
	dbg_hud._process(0.016)
	cam.look_at_from_position(Vector3(-3.6, 2.9, 4.2), Vector3(0.2, 0.9, 0.8), Vector3.UP)
	await _snap("phase8_5_13_developer_debug_hud.png")
