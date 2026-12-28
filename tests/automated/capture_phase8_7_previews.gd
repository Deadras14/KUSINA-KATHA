extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 8.7 Visual Evidence (5 key screenshots).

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
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	UtangSukiManager.reset_state()
	EconomyManager.wallet_centavos = 325000

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var reg_ui: CashRegisterUI = main_inst.get_node_or_null("HUDLayer/Cash_Register_UI") as CashRegisterUI
	var utang_ui: UtangLedgerUI = main_inst.get_node_or_null("HUDLayer/Utang_Ledger_UI") as UtangLedgerUI
	var custom_ui: CharacterCustomizationUI = main_inst.get_node_or_null("HUDLayer/Character_Customization_UI") as CharacterCustomizationUI
	var board_3d: MenuSalesBoard3D = get_tree().get_first_node_in_group(&"menu_sales_board_3d") as MenuSalesBoard3D
	var street: StreetTrafficController = get_tree().get_first_node_in_group(&"street_traffic") as StreetTrafficController

	var cam: Camera3D = Camera3D.new()
	cam.fov = 52.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true

	# 1. Calculator Cash Register & Sukli ₱337 (Bill ₱163, Paid ₱500)
	var o1: CustomerOrder = CustomerOrder.new()
	o1.order_id = "ORD-8701"
	o1.customer_id = "kuya_joey"
	o1.customer_name = "Kuya Joey (Tanod)"
	o1.food_items = [
		{"recipe_id": "sinigang_na_baboy", "recipe_name": "Sinigang na Baboy", "qty": 1, "unit_price_centavos": 8000},
		{"recipe_id": "lumpiang_shanghai", "recipe_name": "Lumpia + Kanin", "qty": 1, "unit_price_centavos": 8300},
	]
	o1.total_price_centavos = 16300
	PaymentProcessor.begin_order_payment(o1, "cash", "larger_bill", {"bill_500": 1})
	reg_ui.open_register(o1, "cash")
	reg_ui.press_calculator_key("5")
	reg_ui.press_calculator_key("0")
	reg_ui.press_calculator_key("0")
	reg_ui.press_calculator_key("=")
	reg_ui.set_selected_change({"bill_200": 1, "bill_100": 1, "bill_20": 1, "coin_10": 1, "coin_5": 1, "coin_1": 2})
	await _snap("phase8_7_01_calculator_register_sukli.png")

	# Confirm payment + record a second order as Utang
	PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_20": 1, "coin_10": 1, "coin_5": 1, "coin_1": 2})
	reg_ui.close_register()
	var o2: CustomerOrder = CustomerOrder.new()
	o2.order_id = "ORD-8702"
	o2.customer_id = "kuya_joey"
	o2.customer_name = "Kuya Joey (Tanod)"
	o2.total_price_centavos = 22000
	UtangSukiManager.record_utang_order(o2)

	# 2. Listahan ng Utang, Suki Loyalty & Live Menu Prices UI
	utang_ui.open_ledger()
	await _snap("phase8_7_02_utang_suki_ledger.png")

	# 3. 3D Live Menu & Daily Sales Chalkboard inside Karinderya
	utang_ui.visible = false
	board_3d.refresh_board()
	cam.look_at_from_position(Vector3(2.8, 2.15, 1.45), Vector3(5.55, 2.15, 1.45), Vector3.UP)
	await _snap("phase8_7_03_3d_menu_sales_board.png")

	# 4. "Itsura mo" 3D Character Customization UI
	custom_ui.open_customization()
	await get_tree().process_frame
	await get_tree().process_frame
	await _snap("phase8_7_04_itsura_3d_customization.png")

	# 5. 3D Filipino Neighborhood Street Life (Passing Vehicles & Sidewalk Pedestrians)
	custom_ui.visible = false
	street.vehicles[0]["node"].position.x = -1.5
	street.vehicles[1]["node"].position.x = 3.2
	street.pedestrians[0]["node"].position.x = -2.2
	street.pedestrians[1]["node"].position.x = 2.4
	cam.look_at_from_position(Vector3(-6.2, 4.6, 15.8), Vector3(0.0, 1.1, 7.2), Vector3.UP)
	await _snap("phase8_7_05_street_life_neighborhood.png")
