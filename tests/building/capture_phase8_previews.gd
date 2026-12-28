extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 8 Visual Evidence (Before/After, Build Mode, Catalog, Preview, Expansions).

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
	RestaurantBuilding.reset_building_state()
	EconomyManager.wallet_centavos = 3850000 # ₱38,500.00

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var build_ui: BuildModeUI = main_inst.get_node_or_null("HUDLayer/Build_Mode_UI") as BuildModeUI
	var cam: Camera3D = Camera3D.new()
	cam.fov = 52.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(-3.8, 3.1, 4.3), Vector3(0.4, 0.9, 1.4), Vector3.UP)

	# 1. Restaurant BEFORE Customization
	await _snap("phase8_01_before_customization.png")

	# 2. Build Mode — Furniture Catalog
	build_ui.open_build_mode("Furniture Catalog")
	await _snap("phase8_02_build_mode_catalog.png")

	# 3. 3D Green Valid Placement Preview (Table preview on floor with Build Mode closed for crisp 3D shot)
	build_ui.close_build_mode()
	RestaurantBuilding.show_placement_preview("table_round_decorated", Vector3(1.25, 0.0, 2.75), 45.0)
	await _snap("phase8_03_placement_preview.png")

	# 4. Restaurant Expansions Screen (with Dining Expansion unlocked)
	RestaurantBuilding.clear_placement_preview()
	RestaurantBuilding.purchase_expansion("expansion_dining")
	build_ui.open_build_mode("Expansions")
	await _snap("phase8_04_expansions_screen.png")

	# 5. Restaurant AFTER Customization (New Warm Wood Floor, Wood Wall Panels, Stainless Counter + Newly Placed Tables, Booth, Plants & Lamp!)
	build_ui.close_build_mode()
	RestaurantBuilding.apply_surface_material("floors", "floor_warm_wood", true)
	RestaurantBuilding.apply_surface_material("walls", "wall_wood_panel", true)
	RestaurantBuilding.apply_surface_material("counters", "counter_stainless", true)
	RestaurantBuilding.purchase_and_place("table_round_decorated", Vector3(1.25, 0.0, 2.75), 0.0, true)
	RestaurantBuilding.purchase_and_place("dining_booth_sofa", Vector3(-2.0, 0.0, 2.75), 90.0, true)
	RestaurantBuilding.purchase_and_place("potted_plant_1", Vector3(4.25, 0.0, 3.0), 0.0, true)
	RestaurantBuilding.purchase_and_place("potted_plant_2", Vector3(-4.25, 0.0, 3.25), 0.0, true)
	RestaurantBuilding.purchase_and_place("menu_stand", Vector3(2.25, 0.0, 1.25), 0.0, true)
	await _snap("phase8_05_after_customization.png")
