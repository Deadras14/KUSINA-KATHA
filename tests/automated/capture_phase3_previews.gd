extends Node
## Captures all 9 required real Godot 4.8 Mobile Renderer screenshots for Phase 3 Visual Evidence (Section 17G).

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d"


func _ready() -> void:
	InventoryManager.clear_all_stock()
	SupplierMarketManager.restock_daily_supplier_inventories()
	EconomyManager.wallet_centavos = 350000 # ₱3,500.00 working capital

	var main_scene: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_scene)
	await _wait_frames(8)

	var market_ui: SupplierMarketUI = main_scene.find_child("Supplier_Market", true, false) as SupplierMarketUI
	var inv_ui: InventoryUI = main_scene.find_child("Inventory_UI", true, false) as InventoryUI
	var hud: Control = main_scene.find_child("Restaurant_HUD", true, false) as Control

	# 1. Supplier Market (Wet Market)
	hud.call("open_market_modal", &"wet_market")
	await _wait_frames(8)
	_save_vp("phase3_01_supplier_market.png")

	# 2. Ingredient Selection (Rice & Grocery supplier with items selected)
	market_ui.select_supplier(&"rice_grocery")
	SupplierMarketManager.set_cart_quantity(&"regular_rice", 3)
	SupplierMarketManager.set_cart_quantity(&"cooking_oil", 2)
	SupplierMarketManager.set_cart_quantity(&"soy_sauce", 1)
	await _wait_frames(8)
	_save_vp("phase3_02_ingredient_selection.png")

	# Checkout dry goods so Dry Storage is stocked for Screenshot #7!
	SupplierMarketManager.checkout_cart(SupplierMarketManager.DeliveryMethod.IMMEDIATE_PICKUP)
	if market_ui.receipt_overlay != null:
		market_ui.receipt_overlay.visible = false

	# 3. Shopping Cart (Wet Market with Chicken, Pork, Tomatoes, Onions)
	market_ui.select_supplier(&"wet_market")
	SupplierMarketManager.set_cart_quantity(&"chicken_thigh", 2)
	SupplierMarketManager.set_cart_quantity(&"pork_belly", 2)
	SupplierMarketManager.set_cart_quantity(&"tomato", 2)
	SupplierMarketManager.set_cart_quantity(&"onion", 1)
	SupplierMarketManager.set_cart_quantity(&"eggplant", 1)
	await _wait_frames(8)
	_save_vp("phase3_03_shopping_cart.png")

	# 4. Purchase Confirmation (Receipt Overlay)
	var receipt: Dictionary = SupplierMarketManager.checkout_cart(SupplierMarketManager.DeliveryMethod.IMMEDIATE_PICKUP)
	market_ui.show_receipt(receipt)
	await _wait_frames(8)
	_save_vp("phase3_04_purchase_confirmation.png")

	# 5. Inventory Screen (All Stock)
	hud.call("open_inventory_modal", &"ALL")
	await _wait_frames(8)
	_save_vp("phase3_05_inventory_screen.png")

	# 6. Refrigerator Storage (4°C)
	inv_ui.select_storage_tab(&"REFRIGERATOR")
	await _wait_frames(8)
	_save_vp("phase3_06_refrigerator_storage.png")

	# 7. Dry Storage (24°C)
	inv_ui.select_storage_tab(&"DRY_STORAGE")
	await _wait_frames(8)
	_save_vp("phase3_07_dry_storage.png")

	# 9. Freshness Indicators (Create Fresh, Use Soon, Near Expiration, and Expired batches clearly visible!)
	InventoryManager.add_purchased_stock(&"tilapia", 1000, 16500, &"DRY_STORAGE")
	InventoryManager.advance_simulation_hours(36.0) # Ages batches across Fresh / Use Soon / Near Expiration / Expired
	InventoryManager.add_purchased_stock(&"carrot", 1000, 11500, &"REFRIGERATOR") # Brand new Fresh
	inv_ui.select_storage_tab(&"ALL")
	if inv_ui.opt_sort != null:
		inv_ui.opt_sort.select(2) # Sort by Freshness (Urgent First)
		inv_ui.refresh_ui()
	await _wait_frames(8)
	_save_vp("phase3_09_freshness_indicators.png")

	main_scene.queue_free()
	await get_tree().process_frame

	# 8. Ingredient 3D Models Showcase (12 distinct reusable Filipino 3D ingredient prefabs!)
	await _capture_3d_ingredients_showcase("phase3_08_ingredient_3d_models.png")

	print("ALL 9 PHASE 3 REAL GODOT 4.8 SCREENSHOTS CAPTURED!")
	get_tree().quit(0)


func _capture_3d_ingredients_showcase(filename: String) -> void:
	var stage: Node3D = Node3D.new()
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var smat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.36, 0.60, 0.88)
	smat.sky_horizon_color = Color(0.98, 0.84, 0.66)
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env_node.environment = env
	stage.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 26, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	stage.add_child(sun)

	var table: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(5.6, 0.14, 2.8)
	table.mesh = bm
	table.position = Vector3(0, -0.07, 0)
	table.set_surface_override_material(0, load("res://assets/materials/karinderya/mat_dining_table_wood.tres"))
	stage.add_child(table)

	var showcase_names: Array[String] = [
		"rice", "pork", "chicken", "tilapia", "shrimp", "egg",
		"tomato", "onion", "eggplant", "cabbage", "cooking_oil", "soy_sauce",
	]
	for i: int in range(showcase_names.size()):
		var row: int = i / 6
		var col: int = i % 6
		var ps: PackedScene = load("res://scenes/food/ingredients/%s.tscn" % showcase_names[i]) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			inst.position = Vector3(-1.75 + float(col) * 0.70, 0.02, -0.45 + float(row) * 0.90)
			stage.add_child(inst)

	var cam: Camera3D = Camera3D.new()
	cam.fov = 40.0
	cam.current = true
	cam.look_at_from_position(Vector3(0, 1.95, 2.85), Vector3(0, 0.15, 0.0), Vector3.UP)
	stage.add_child(cam)

	add_child(stage)
	await _wait_frames(8)
	_save_vp(filename)
	stage.queue_free()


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
