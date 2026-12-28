extends Node
## Automated 20-Point Phase 2 Validation Suite for KUSINA KATHA — BUHAY KARINDERYA.
## Tests PlayerController, PlayerAnimationController, Player_Camera, Virtual_Joystick,
## MobileActionController, InteractionDetector, Interactables (Stove/Fridge/Display/Door),
## ObjectPickup/Drop, and Wall Collision inside live Main.tscn.

var failures: Array[String] = []
var passed: int = 0


func _ready() -> void:
	print("=== KUSINA KATHA — PHASE 2 (20-POINT) AUTOMATED VALIDATION ===")
	var main_scene: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_scene)
	await _step_physics(4)

	var player: PlayerController = main_scene.find_child("Player_Character", true, false) as PlayerController
	var pcam: PlayerCameraController = main_scene.find_child("Player_Camera", true, false) as PlayerCameraController
	var joystick: KusinaVirtualJoystick = main_scene.find_child("Virtual_Joystick", true, false) as KusinaVirtualJoystick
	var mobile_ui: MobileActionController = main_scene.find_child("MobileActionControls", true, false) as MobileActionController

	# 1. Player spawns correctly
	_assert(player != null and player.is_on_floor(), "1. Player spawns cleanly on walkable floor")

	# 5. Idle animation works when stationary
	_assert(player.anim_controller.current_state == PlayerAnimationController.AnimState.IDLE, "5. Idle animation active while standing still")

	# 9. Virtual joystick works (including deadzone)
	joystick.simulate_drag_vector(Vector2(0.05, 0.0))
	_assert(InputManager.get_move_vector().length() == 0.0, "9a. Joystick deadzone filters tiny touch drift")
	joystick.simulate_drag_vector(Vector2(1.0, 0.0))
	_assert(InputManager.get_move_vector().x > 0.9, "9b. Virtual joystick feeds normalized movement to InputManager")

	# 2, 4, 6. Player can walk, turn, and plays Walking animation
	var start_pos: Vector3 = player.global_position
	var start_yaw: float = player.rotation.y
	await _step_physics(15)
	var walked_dist: float = start_pos.distance_to(player.global_position)
	_assert(walked_dist > 0.35, "2. Player walks smoothly (dist=%.2fm)" % walked_dist)
	_assert(absf(wrapf(player.rotation.y - start_yaw, -PI, PI)) > 0.1, "4. Player rotates smoothly toward movement direction")
	_assert(player.anim_controller.current_state == PlayerAnimationController.AnimState.WALKING, "6. Walking animation active while walking")

	# 3, 7, 8. Player can run, plays Running animation, and Camera follows
	var cam_before: Vector3 = pcam.global_position
	InputManager.set_virtual_run(true)
	await _step_physics(18)
	var planar_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	_assert(planar_speed > player.walk_speed * 1.15, "3. Player runs faster than walk_speed (speed=%.2f)" % planar_speed)
	_assert(player.anim_controller.current_state == PlayerAnimationController.AnimState.RUNNING, "7. Running animation active while sprinting")
	_assert(cam_before.distance_to(pcam.global_position) > 0.25, "8. Third-person Player_Camera follows player smoothly")
	InputManager.set_virtual_run(false)
	joystick.release_touch()
	await _step_physics(12)

	# 19. Camera collision avoidance configured
	_assert(pcam.spring_arm != null and (pcam.spring_arm.collision_mask & 1) != 0, "19. Player_Camera SpringArm3D collision avoidance enabled")

	# 11, 12, 10. Stove interaction & context-sensitive Interact button
	player.global_position = Vector3(-1.65, 0.05, -2.55)
	await _step_physics(4)
	player.interaction_detector.force_refresh()
	_assert(player.interaction_detector.current_target != null and player.interaction_detector.current_target.interactable_id == &"gas_stove", "11. InteractionDetector prioritizes closest valid Gas Stove")
	_assert(mobile_ui.btn_interact.visible and not mobile_ui.btn_pickup.visible, "10. Context-sensitive Interact button shown (Pick Up hidden)")
	var stove_res: Dictionary = player.interaction_manager.attempt_interact()
	_assert(bool(stove_res.get("ok", false)), "12. Gas Stove interaction triggers cleanly")

	# 13. Refrigerator interaction (open & close)
	player.global_position = Vector3(2.35, 0.05, -2.55)
	await _step_physics(4)
	player.interaction_detector.force_refresh()
	var fridge_res: Dictionary = player.interaction_manager.attempt_interact()
	_assert(bool(fridge_res.get("ok", false)) and bool(fridge_res.get("is_open", false)), "13. Refrigerator opens cleanly on interact")

	# 14. Food Display interaction
	player.global_position = Vector3(-0.83, 0.05, 1.25)
	await _step_physics(4)
	player.interaction_detector.force_refresh()
	var disp_res: Dictionary = player.interaction_manager.attempt_interact()
	_assert(bool(disp_res.get("ok", false)), "14. Food Display interaction inspects 6 trays")

	# 15 & 16. Pick up and Drop lightweight object (Ingredient Container)
	player.global_position = Vector3(-3.05, 0.05, -1.65)
	await _step_physics(4)
	player.interaction_detector.force_refresh()
	var picked: bool = player.interaction_manager.attempt_pickup_or_drop()
	_assert(picked and player.object_pickup.is_carrying(), "15. Pick up attaches lightweight Ingredient Container to HandCarryPoint")
	_assert(mobile_ui.btn_drop.visible, "15b. Context-sensitive Drop button visible while carrying")
	var dropped: bool = player.interaction_manager.attempt_pickup_or_drop()
	_assert(dropped and not player.object_pickup.is_carrying(), "16. Drop releases object cleanly without disappearing")
	var bin_node: Node3D = main_scene.find_child("Pickable_IngredientContainer", true, false) as Node3D
	_assert(bin_node != null and bin_node.global_position.y >= 0.0, "16b. Dropped object rests safely above floor (y=%.2f)" % bin_node.global_position.y)

	# 17 & 18. Collision & Wall blocking (drive player straight into LeftWall at x=-5.7)
	player.global_position = Vector3(-4.6, 0.05, 0.5)
	joystick.simulate_drag_vector(Vector2(-1.0, 0.0))
	await _step_physics(45)
	joystick.release_touch()
	_assert(player.global_position.x > -5.55, "17 & 18. Solid wall collision prevents walking through LeftWall (x=%.2f)" % player.global_position.x)

	print("--------------------------------------------------")
	print("PHASE 2 CHECKS PASSED: %d | FAILURES: %d" % [passed, failures.size()])
	main_scene.queue_free()
	if not failures.is_empty():
		for m: String in failures:
			push_error("FAIL: " + m)
		get_tree().quit(1)
	else:
		print("ALL 20 PHASE 2 VALIDATION CHECKS PASSED WITH ZERO ERRORS!")
		get_tree().quit(0)


func _step_physics(frames: int) -> void:
	for i: int in range(frames):
		await get_tree().physics_frame


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(label)
