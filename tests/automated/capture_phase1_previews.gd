extends Node
## Captures all 9 required real Godot 4.8 Mobile Renderer screenshots for Phase 1 Visual Evidence (Section 18F).

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	# 1-5: Real Karinderya_Main angles (Interior, Exterior, Kitchen, Glass Food Display, Female Cashier)
	var karinderya: Node = (load("res://scenes/restaurant/Karinderya_Main.tscn") as PackedScene).instantiate()
	add_child(karinderya)
	var cam_rig: Node = karinderya.find_child("Restaurant_Camera", true, false)

	await _snap_preset(cam_rig, &"interior_wide", "phase1_01_interior.png")
	await _snap_preset(cam_rig, &"exterior", "phase1_02_exterior.png")
	await _snap_preset(cam_rig, &"kitchen", "phase1_03_kitchen.png")
	await _snap_preset(cam_rig, &"display", "phase1_04_food_display.png")
	await _snap_preset(cam_rig, &"cashier", "phase1_05_female_cashier.png")
	karinderya.queue_free()
	await get_tree().process_frame

	# 6: Customer Character Variations (6 diverse Customer_Base instances)
	await _snap_customer_variations("phase1_06_customers.png")

	# 7: Player Character (Female + Male variations side-by-side)
	await _snap_player_variations("phase1_07_player_character.png")

	# 8: PBR Material Examples (11 ambientCG + Glass)
	await _snap_standalone("res://scenes/objects/pbr_material_gallery.tscn", "phase1_08_pbr_materials.png")

	# 9: Main HUD (Full Main.tscn with Restaurant_HUD overlay)
	await _snap_standalone("res://scenes/main/Main.tscn", "phase1_09_main_hud.png")

	print("ALL 9 PHASE 1 REAL GODOT 4.8 SCREENSHOTS CAPTURED!")
	get_tree().quit(0)


func _snap_preset(cam_rig: Node, preset: StringName, filename: String) -> void:
	if cam_rig != null and cam_rig.has_method("apply_preset_immediate"):
		cam_rig.call("apply_preset_immediate", preset)
	for i: int in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_vp(filename)


func _snap_standalone(scene_path: String, filename: String) -> void:
	var inst: Node = (load(scene_path) as PackedScene).instantiate()
	add_child(inst)
	for i: int in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_vp(filename)
	inst.queue_free()
	await get_tree().process_frame


func _snap_customer_variations(filename: String) -> void:
	var stage: Node3D = _build_studio_stage(Vector3(0, 1.45, 5.15), Vector3(0, 0.95, 0))
	add_child(stage)
	var cust_scene: PackedScene = load("res://scenes/customers/Customer_Base.tscn") as PackedScene
	var presets: Array[String] = ["AdultFemale", "AdultMale", "ElderlyMale", "ElderlyFemale", "YoungCustomer", "OfficeMale"]
	for i: int in range(presets.size()):
		var c: Node3D = cust_scene.instantiate() as Node3D
		c.set("archetype_preset", presets[i])
		c.position = Vector3(-2.5 + float(i) * 1.0, 0.0, 0.0)
		stage.add_child(c)
	for i: int in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _snap_player_variations(filename: String) -> void:
	var stage: Node3D = _build_studio_stage(Vector3(0, 1.45, 3.35), Vector3(0, 0.95, 0))
	add_child(stage)
	var player_scene: PackedScene = load("res://scenes/characters/Player_Character.tscn") as PackedScene

	var pf: Node3D = player_scene.instantiate() as Node3D
	pf.set("gender_variant", 0)
	pf.set("apron_color", Color(0.84, 0.36, 0.16, 1.0))
	pf.position = Vector3(-0.75, 0.0, 0.0)
	stage.add_child(pf)

	var pm: Node3D = player_scene.instantiate() as Node3D
	pm.set("gender_variant", 1)
	pm.set("apron_color", Color(0.18, 0.55, 0.34, 1.0))
	pm.position = Vector3(0.75, 0.0, 0.0)
	stage.add_child(pm)

	for i: int in range(8):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save_vp(filename)
	stage.queue_free()
	await get_tree().process_frame


func _build_studio_stage(cam_pos: Vector3, look_target: Vector3) -> Node3D:
	var root_n: Node3D = Node3D.new()
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.35, 0.58, 0.88)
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
	sun.rotation_degrees = Vector3(-40, 28, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	root_n.add_child(sun)

	var floor_m: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(12, 0.12, 5)
	floor_m.mesh = bm
	floor_m.position = Vector3(0, -0.06, 0)
	floor_m.set_surface_override_material(0, load("res://assets/materials/karinderya/mat_karinderya_floor_tiles.tres"))
	root_n.add_child(floor_m)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 44.0
	cam.current = true
	cam.look_at_from_position(cam_pos, look_target, Vector3.UP)
	root_n.add_child(cam)
	return root_n


func _save_vp(filename: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		var dest: String = "%s/%s" % [OUT_DIR, filename]
		var err: Error = img.save_png(dest)
		print("Captured %s (err=%d, %dx%d)" % [filename, err, img.get_width(), img.get_height()])
