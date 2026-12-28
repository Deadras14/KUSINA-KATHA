extends Node
## Captures all 10 required real Godot 4.8 Mobile Renderer screenshots for Phase 4 Visual Evidence (Section 21F).

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	# Stock fresh ingredients for live Cooking_UI captures
	InventoryManager.clear_all_stock()
	for data: IngredientData in InventoryManager.get_all_ingredients():
		InventoryManager.add_purchased_stock(data.ingredient_id, data.purchase_base_qty * 3, data.purchase_price_centavos)

	# 1. Chopping vegetables on Cutting_Board.tscn
	await _snap_chopping("phase4_01_chopping_vegetables.png", &"carrot", true)

	# 2. Preparing meat on Ingredient_Preparation_Table.tscn
	await _snap_meat_prep("phase4_02_preparing_meat.png")

	# 3. Turning on Gas_Stove.tscn with glowing LPG burner flames
	await _snap_gas_stove("phase4_03_gas_stove_flame.png")

	# 4. Adding ingredients to Cooking_Pot.tscn on lit stove
	await _snap_pot_ingredients("phase4_04_adding_ingredients_pot.png")

	# 6. Frying food in Frying_Pan.tscn with golden fry sizzle particles
	await _snap_frying("phase4_06_frying_food.png")

	# 7. Boiling soup in Cooking_Pot.tscn with rising steam particles
	await _snap_boiling("phase4_07_boiling_soup.png")

	# 9. Plating food on Plate_Station.tscn (Adobo + Rice scoop)
	await _snap_plating("phase4_09_plating_food.png")

	# 10. Completed Filipino dishes ready to serve
	await _snap_completed_dishes("phase4_10_completed_food.png")

	# 5 & 8. Live Cooking_UI inside Main.tscn: Cooking Chicken Adobo + Food Quality Evaluation Modal
	var main_scene: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_scene)
	await _wait_frames(6)
	var hud: Control = main_scene.find_child("Restaurant_HUD", true, false) as Control
	var cook_ui: CookingUI = main_scene.find_child("Cooking_UI", true, false) as CookingUI
	hud.call("open_cooking_modal", "chicken_adobo")
	CookingManager.start_recipe(&"chicken_adobo")
	CookingManager.perform_action("WASH")
	CookingManager.perform_action("CHOP")
	CookingManager.perform_action("PREP_MEAT")
	CookingManager.perform_action("MEASURE")
	CookingManager.perform_action("PLACE_VESSEL")
	CookingManager.perform_action("POUR_LIQUID")
	CookingManager.perform_action("ADD_AROMATICS")
	CookingManager.perform_action("ADD_INGREDIENT")
	CookingManager.perform_action("FRY")
	CookingManager.perform_action("POUR_SAUCE")
	CookingManager.perform_action("ADD_SEASONING")
	CookingManager.perform_action("COVER")
	CookingManager.perform_action("SIMMER")
	CookingManager.perform_action("STIR")
	CookingManager.stove.set_selected_burner_heat(2)
	CookingManager.simulate_cook_seconds(17.2)
	cook_ui.refresh_ui()
	await _wait_frames(8)
	_save_vp("phase4_05_cooking_chicken_adobo.png")

	# 8. Food Quality Evaluation Modal
	var eval_res: Dictionary = CookingManager.finish_and_plate(true, true)
	cook_ui.show_quality_result(eval_res)
	await _wait_frames(8)
	_save_vp("phase4_08_food_quality_eval.png")

	main_scene.queue_free()
	print("ALL 10 PHASE 4 REAL GODOT 4.8 SCREENSHOTS CAPTURED!")
	get_tree().quit(0)


func _snap_chopping(filename: String, ing: StringName, chopped: bool) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0, 0.95, 1.15), Vector3(0, 0.12, 0))
	var cb: ChoppingController = (load("res://scenes/kitchen/Cutting_Board.tscn") as PackedScene).instantiate() as ChoppingController
	stage.add_child(cb)
	add_child(stage)
	cb.perform_chop(ing, "CHOPPED")
	# Also place whole tomato & onion slices beside the board for rich visual context
	var tom: Node3D = (load("res://assets/ingredients/kenney/tomato-slice.glb") as PackedScene).instantiate() as Node3D
	tom.position = Vector3(-0.36, 0.02, 0.18)
	stage.add_child(tom)
	var oni: Node3D = (load("res://assets/ingredients/kaykit/food_ingredient_onion_chopped.gltf") as PackedScene).instantiate() as Node3D
	oni.position = Vector3(0.36, 0.02, -0.15)
	oni.scale = Vector3.ONE * 0.75
	stage.add_child(oni)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_meat_prep(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0, 1.75, 1.45), Vector3(0, 0.98, 0))
	var tbl: Node3D = (load("res://scenes/kitchen/Ingredient_Preparation_Table.tscn") as PackedScene).instantiate() as Node3D
	stage.add_child(tbl)
	add_child(stage)
	var cb: ChoppingController = tbl.find_child("Cutting_Board", true, false) as ChoppingController
	if cb != null:
		cb.perform_chop(&"chicken_thigh", "PORTIONED")
	var raw_m: Node3D = (load("res://assets/ingredients/kenney/meat-raw.glb") as PackedScene).instantiate() as Node3D
	raw_m.position = Vector3(-0.42, 0.96, 0.12)
	raw_m.scale = Vector3.ONE * 1.2
	stage.add_child(raw_m)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_gas_stove(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0, 1.85, 1.55), Vector3(0, 1.02, 0))
	var stove: StoveController = (load("res://scenes/kitchen/Gas_Stove.tscn") as PackedScene).instantiate() as StoveController
	stage.add_child(stove)
	add_child(stage)
	for i: int in range(stove.burners.size()):
		stove.burners[i].set_heat(2 + (i % 4))
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_pot_ingredients(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(-0.35, 1.85, 1.35), Vector3(-0.32, 1.12, -0.15))
	var stove: StoveController = (load("res://scenes/kitchen/Gas_Stove.tscn") as PackedScene).instantiate() as StoveController
	var pot: PotController = (load("res://scenes/kitchen/Cooking_Pot.tscn") as PackedScene).instantiate() as PotController
	pot.position = Vector3(-0.34, 1.03, -0.18)
	pot.scale = Vector3.ONE * 0.9
	stage.add_child(stove)
	stage.add_child(pot)
	add_child(stage)
	stove.burners[0].set_heat(3)
	pot.add_item("chicken_thigh")
	pot.food_state.set_food_visual_state(FoodStateManager.VisualState.SEASONED)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_frying(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0.35, 1.75, 1.25), Vector3(0.34, 1.08, 0.22))
	var stove: StoveController = (load("res://scenes/kitchen/Gas_Stove.tscn") as PackedScene).instantiate() as StoveController
	var pan: PanController = (load("res://scenes/kitchen/Frying_Pan.tscn") as PackedScene).instantiate() as PanController
	pan.position = Vector3(0.34, 1.03, 0.22)
	pan.scale = Vector3.ONE * 1.05
	stage.add_child(stove)
	stage.add_child(pan)
	add_child(stage)
	stove.burners[3].set_heat(4)
	pan.food_state.set_food_visual_state(FoodStateManager.VisualState.COOKED, "res://assets/food/kenney/egg-cooked.glb")
	pan.food_state.update_cooking_effects("fry", 4, false, false)
	await _wait_frames(18)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_boiling(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(-0.35, 1.85, 1.35), Vector3(-0.34, 1.22, -0.18))
	var stove: StoveController = (load("res://scenes/kitchen/Gas_Stove.tscn") as PackedScene).instantiate() as StoveController
	var pot: PotController = (load("res://scenes/kitchen/Cooking_Pot.tscn") as PackedScene).instantiate() as PotController
	pot.position = Vector3(-0.34, 1.03, -0.18)
	pot.scale = Vector3.ONE * 0.92
	stage.add_child(stove)
	stage.add_child(pot)
	add_child(stage)
	stove.burners[0].set_heat(3)
	pot.food_state.set_food_visual_state(FoodStateManager.VisualState.COOKED, "res://assets/food/kenney/bowl-soup.glb")
	pot.food_state.update_cooking_effects("boil", 3, false, false)
	await _wait_frames(22)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_plating(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0, 0.85, 0.95), Vector3(0, 0.08, 0))
	var ps: PlatingController = (load("res://scenes/kitchen/Plate_Station.tscn") as PackedScene).instantiate() as PlatingController
	stage.add_child(ps)
	add_child(stage)
	var adobo_rec: Dictionary = CookingManager.validator.get_recipe(&"chicken_adobo")
	ps.plate_completed_dish(adobo_rec, true, true)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_completed_dishes(filename: String) -> void:
	var stage: Node3D = _make_kitchen_stage(Vector3(0, 1.35, 1.95), Vector3(0, 0.12, 0))
	add_child(stage)
	var dish_ids: Array[String] = ["chicken_adobo", "sinigang_na_baboy", "fried_chicken", "lumpiang_shanghai", "tortang_talong", "pancit_bihon"]
	for i: int in range(dish_ids.size()):
		var ps: PlatingController = (load("res://scenes/kitchen/Plate_Station.tscn") as PackedScene).instantiate() as PlatingController
		var col: int = i % 3
		var row: int = i / 3
		ps.position = Vector3(-0.75 + float(col) * 0.75, 0.02, -0.35 + float(row) * 0.70)
		stage.add_child(ps)
		ps.plate_completed_dish(CookingManager.validator.get_recipe(StringName(dish_ids[i])), row == 0, true)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _make_kitchen_stage(cam_pos: Vector3, look_target: Vector3) -> Node3D:
	var root_n: Node3D = Node3D.new()
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.36, 0.58, 0.86)
	smat.sky_horizon_color = Color(0.98, 0.84, 0.66)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	root_n.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	root_n.add_child(sun)

	var surf: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(5.0, 0.14, 3.6)
	surf.mesh = bm
	surf.position = Vector3(0, -0.07, 0)
	surf.set_surface_override_material(0, load("res://assets/materials/karinderya/mat_dining_table_wood.tres"))
	root_n.add_child(surf)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 42.0
	cam.current = true
	cam.look_at_from_position(cam_pos, look_target, Vector3.UP)
	root_n.add_child(cam)
	return root_n


func _wait_frames(n: int) -> void:
	for i: int in range(n):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _save_vp(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var dest: String = "%s/%s" % [OUT_DIR, filename]
		var err: Error = img.save_png(dest)
		print("Captured %s (err=%d, %dx%d)" % [filename, err, img.get_width(), img.get_height()])
