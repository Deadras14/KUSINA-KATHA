extends Node
## Captures real Godot 4.8 Mobile Renderer screenshots for Phase 2 Visual Testing (Section 16).

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	var main_scene: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_scene)
	await _wait_frames(8)

	var player: PlayerController = main_scene.find_child("Player_Character", true, false) as PlayerController
	var pcam: PlayerCameraController = main_scene.find_child("Player_Camera", true, false) as PlayerCameraController
	var joystick: KusinaVirtualJoystick = main_scene.find_child("Virtual_Joystick", true, false) as KusinaVirtualJoystick
	var mobile_ui: MobileActionController = main_scene.find_child("MobileActionControls", true, false) as MobileActionController

	# 1. Player standing inside restaurant + Mobile Joystick + Third-Person Camera
	player.global_position = Vector3(0.0, 0.02, 2.25)
	player.rotation.y = PI
	pcam.global_position = player.global_position + Vector3(0, pcam.follow_height, 0)
	await _wait_frames(8)
	_save_vp("phase2_01_player_standing_joystick.png")

	# 2. Player walking (Joystick deflected right-forward)
	joystick.simulate_drag_vector(Vector2(0.85, -0.45))
	await _wait_physics_and_render(16)
	_save_vp("phase2_02_player_walking.png")

	# 3. Player running (Run button pressed + Joystick deflected)
	if mobile_ui != null and mobile_ui.btn_run != null:
		mobile_ui.btn_run.button_pressed = true
	InputManager.set_virtual_run(true)
	joystick.simulate_drag_vector(Vector2(-0.8, -0.5))
	await _wait_physics_and_render(16)
	_save_vp("phase2_03_player_running.png")
	InputManager.set_virtual_run(false)
	if mobile_ui != null and mobile_ui.btn_run != null:
		mobile_ui.btn_run.button_pressed = false
	joystick.release_touch()
	await _wait_frames(6)

	# 4. Interaction with Gas Stove (Prompt + Interact button + Feedback Toast)
	player.global_position = Vector3(-1.65, 0.02, -2.45)
	player.rotation.y = PI
	pcam.global_position = player.global_position + Vector3(0, pcam.follow_height, 0)
	await _wait_physics_and_render(6)
	player.interaction_detector.force_refresh()
	player.interaction_manager.attempt_interact()
	await _wait_frames(8)
	_save_vp("phase2_04_stove_interaction.png")

	# 5. Interaction with Refrigerator (Door opened + Feedback Toast)
	player.global_position = Vector3(2.35, 0.02, -2.35)
	player.rotation.y = PI
	pcam.global_position = player.global_position + Vector3(0, pcam.follow_height, 0)
	await _wait_physics_and_render(6)
	player.interaction_detector.force_refresh()
	player.interaction_manager.attempt_interact()
	await _wait_frames(18)
	_save_vp("phase2_05_fridge_interaction.png")

	# 6. Object Pickup (Ingredient Container carried in HandCarryPoint + Drop button)
	player.global_position = Vector3(-3.0, 0.02, -1.65)
	player.rotation.y = -PI * 0.5
	pcam.global_position = player.global_position + Vector3(0, pcam.follow_height, 0)
	await _wait_physics_and_render(6)
	player.interaction_detector.force_refresh()
	player.interaction_manager.attempt_pickup_or_drop()
	await _wait_frames(10)
	_save_vp("phase2_06_object_pickup.png")

	# 7. Object Placement (Dropped safely on floor in front of player)
	player.rotation.y = 0.0
	await _wait_frames(4)
	player.interaction_manager.attempt_pickup_or_drop()
	await _wait_frames(10)
	_save_vp("phase2_07_object_placement.png")

	# 8. Elevated Third-Person Camera Perspective showing full restaurant with player
	player.global_position = Vector3(1.15, 0.02, 2.35)
	player.rotation.y = PI
	pcam.set_camera_zoom(5.2)
	pcam.global_position = player.global_position + Vector3(0, pcam.follow_height, 0)
	await _wait_frames(8)
	_save_vp("phase2_08_camera_restaurant_overview.png")

	print("ALL 8 PHASE 2 REAL GODOT 4.8 SCREENSHOTS CAPTURED!")
	get_tree().quit(0)


func _wait_frames(n: int) -> void:
	for i: int in range(n):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _wait_physics_and_render(n: int) -> void:
	for i: int in range(n):
		await get_tree().physics_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save_vp(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var dest: String = "%s/%s" % [OUT_DIR, filename]
		var err: Error = img.save_png(dest)
		print("Captured %s (err=%d, %dx%d)" % [filename, err, img.get_width(), img.get_height()])
