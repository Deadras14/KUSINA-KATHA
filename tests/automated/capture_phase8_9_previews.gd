extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 8.9 Visual Evidence (5 key screenshots).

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
	var ops_ui: KarinderyaDailyOpsUI = main_inst.get_node_or_null("HUDLayer/Karinderya_Daily_Ops_UI") as KarinderyaDailyOpsUI
	var custom_ui: CharacterCustomizationUI = main_inst.get_node_or_null("HUDLayer/Character_Customization_UI") as CharacterCustomizationUI
	var cam: Camera3D = Camera3D.new()
	cam.fov = 52.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true

	# 1. Restored Mint.gg Anime Human Player & Customers inside 3D Karinderya (zero bunnies!)
	var c1: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	var c2: CustomerAIAgent = spawner.spawn_next_customer(&"office_worker")
	c1.global_position = Vector3(-0.15, 0.02, 1.35)
	c1.rotation.y = PI
	c2.global_position = Vector3(1.15, 0.02, 2.25)
	c2.rotation.y = PI
	cam.look_at_from_position(Vector3(-3.4, 2.55, 4.15), Vector3(0.1, 0.95, 0.4), Vector3.UP)
	await _snap("phase8_9_01_mint_anime_humans_restored.png")

	# 2. "Itsura mo" 3D Customization showing actual Mint.gg Anime Human Player!
	custom_ui.open_customization()
	await get_tree().process_frame
	await get_tree().process_frame
	await _snap("phase8_9_02_itsura_mint_human_preview.png")
	custom_ui.visible = false

	# 3. Rice Cooker & Scooping UI (10 cooked portions ready to scoop)
	RiceServingManager.measure_raw_rice()
	RiceServingManager.wash_rice()
	RiceServingManager.add_cooking_water()
	RiceServingManager.start_rice_cooker()
	RiceServingManager.advance_cooking(10.5)
	RiceServingManager.scoop_serving(2)
	ops_ui.open_ops("Rice Cooker")
	await _snap("phase8_9_03_rice_cooker_scooping.png")

	# 4. Optional Pet "Bantay" safely in dining/patio corner
	ops_ui.visible = false
	cam.look_at_from_position(Vector3(1.9, 1.35, 4.25), Vector3(3.4, 0.28, 3.2), Vector3.UP)
	await _snap("phase8_9_04_pet_bantay_safe_zone.png")

	# 5. Story, Streaks & End-of-Day Business Receipt Summary
	ops_ui.open_ops("Story & EOD Summary")
	await _snap("phase8_9_05_story_streaks_eod_summary.png")
