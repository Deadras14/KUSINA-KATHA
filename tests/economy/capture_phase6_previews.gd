extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 6 Visual Evidence (6 key screenshots).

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
	EconomyManager.wallet_centavos = 215000

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var reg3d: CashRegister3D = get_tree().get_first_node_in_group(&"cash_register_3d") as CashRegister3D
	var reg_ui: CashRegisterUI = main_inst.get_node_or_null("HUDLayer/Cash_Register_UI") as CashRegisterUI
	var rec_ui: ReceiptUI = main_inst.get_node_or_null("HUDLayer/Receipt_UI") as ReceiptUI
	var acct_ui: DailyAccountingUI = main_inst.get_node_or_null("HUDLayer/Daily_Accounting_UI") as DailyAccountingUI

	var cam: Camera3D = Camera3D.new()
	cam.fov = 46.0
	main_inst.get_node("Karinderya_Main").add_child(cam)
	cam.current = true

	# Create real order matching the prompt example: Chicken Adobo ₱85 + Rice ₱15 + Bottled Water ₱20 = ₱120
	var order1: CustomerOrder = CustomerOrder.new()
	order1.order_id = "ORD-00101"
	order1.customer_id = "CUST-0101"
	order1.customer_name = "Mang Ben (Suki)"
	order1.food_items = [
		{"recipe_id": "chicken_adobo", "recipe_name": "Chicken Adobo", "qty": 1, "unit_price_centavos": 8500},
		{"recipe_id": "steamed_white_rice", "recipe_name": "Steamed White Rice", "qty": 1, "unit_price_centavos": 1500},
		{"recipe_id": "bottled_water", "recipe_name": "Bottled Water", "qty": 1, "unit_price_centavos": 2000},
	]
	order1.total_price_centavos = 12000
	order1.status = CustomerOrder.OrderStatus.SERVED

	# 1. Physical 3D Cash Register on Counter (drawer open, LED showing ₱120.00)
	reg3d.set_display_text("₱120.00")
	reg3d.set_drawer_open(true)
	await get_tree().create_timer(0.32).timeout
	cam.look_at_from_position(Vector3(-1.62, 1.54, 1.18), Vector3(-2.08, 1.14, 0.22), Vector3.UP)
	await _snap("phase6_01_3d_cash_register.png")

	# 2. Cash Register Payment Interface (Customer pays ₱500 for ₱120 order -> ₱380 change due)
	PaymentProcessor.begin_order_payment(order1, "cash", "larger_bill", {"bill_500": 1})
	reg_ui.open_register(order1, "cash")
	await _snap("phase6_02_payment_interface.png")

	# 3. Change Selection (1x ₱200, 1x ₱100, 1x ₱50, 1x ₱20 Bill, 1x ₱10 = ₱380.00 Exact Match!)
	reg_ui.set_selected_change({"bill_200": 1, "bill_100": 1, "bill_50": 1, "bill_20": 1, "coin_10": 1})
	await _snap("phase6_03_change_selection.png")

	# Confirm cash payment & show Receipt!
	var res1: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_50": 1, "bill_20": 1, "coin_10": 1})
	reg_ui.close_register()
	rec_ui.show_receipt(res1.get("receipt", {}))
	await _snap("phase6_04_receipt_generated.png")

	# 5. Simulated QR Payment Interface (Order ₱200)
	rec_ui.visible = false
	var order2: CustomerOrder = CustomerOrder.new()
	order2.order_id = "ORD-00102"
	order2.customer_id = "CUST-0102"
	order2.customer_name = "Ate Liza (Office Worker)"
	order2.food_items = [
		{"recipe_id": "sinigang_na_baboy", "recipe_name": "Sinigang na Baboy", "qty": 1, "unit_price_centavos": 11000},
		{"recipe_id": "lumpiang_shanghai", "recipe_name": "Lumpiang Shanghai", "qty": 1, "unit_price_centavos": 7500},
		{"recipe_id": "steamed_white_rice", "recipe_name": "Steamed White Rice", "qty": 1, "unit_price_centavos": 1500},
	]
	order2.total_price_centavos = 20000
	order2.status = CustomerOrder.OrderStatus.SERVED
	PaymentProcessor.begin_order_payment(order2, "simulated_qr")
	reg_ui.open_register(order2, "simulated_qr")
	await _snap("phase6_05_simulated_qr_payment.png")

	# Confirm QR payment & open Daily Accounting & Reconciliation
	PaymentProcessor.confirm_simulated_digital_payment("simulated_qr")
	reg_ui.close_register()
	acct_ui.open_accounting()
	await _snap("phase6_06_daily_accounting.png")
