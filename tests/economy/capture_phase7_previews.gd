extends Node
## Real Godot 4.8 GPU Screenshot Capture for Phase 7 Visual Evidence (5 key business screens).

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
	BusinessFinance.reset_business_finance()
	EconomyManager.wallet_centavos = 1450000 # ₱14,500.00

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var biz_ui: BusinessManagementUI = main_inst.get_node_or_null("HUDLayer/Business_Management_UI") as BusinessManagementUI

	# Populate genuine realistic business day activity (appliances, water, LPG, hired staff, real sales & bills)
	BusinessFinance.advance_business_hours(9.5)
	BusinessFinance.water.record_activity("vegetable_washing", 6)
	BusinessFinance.water.record_activity("dishwashing", 10)
	BusinessFinance.water.record_activity("floor_cleaning", 2)
	BusinessFinance.payroll.hire_employee("emp_cook", "Ate Rosa", "Head Cook", 65000)
	BusinessFinance.maintenance.apply_wear("gas_stove", 28.0, 1.0)
	BusinessFinance.maintenance.apply_wear("refrigerator", 18.0, 1.0)
	BusinessFinance.daily_cogs_centavos = 92000

	# Record real completed Phase 6 customer sales
	var o1: CustomerOrder = CustomerOrder.new()
	o1.order_id = "ORD-00201"
	o1.customer_name = "Lunch Rush Group"
	o1.food_items = [{"recipe_id": "chicken_adobo", "recipe_name": "Chicken Adobo + Rice", "qty": 12, "unit_price_centavos": 10000}]
	o1.total_price_centavos = 120000
	PaymentProcessor.begin_order_payment(o1, "cash", "exact", {"bill_1000": 1, "bill_200": 1})
	PaymentProcessor.confirm_cash_payment({})

	var o2: CustomerOrder = CustomerOrder.new()
	o2.order_id = "ORD-00202"
	o2.customer_name = "Office Catering (QR)"
	o2.food_items = [{"recipe_id": "sinigang_na_baboy", "recipe_name": "Sinigang na Baboy", "qty": 15, "unit_price_centavos": 12000}]
	o2.total_price_centavos = 180000
	PaymentProcessor.begin_order_payment(o2, "simulated_qr")
	PaymentProcessor.confirm_simulated_digital_payment("simulated_qr")

	BusinessFinance.generate_period_utility_and_rent_bills("M01")

	# 1. Business Overview Dashboard
	biz_ui.open_dashboard("Overview")
	await _snap("phase7_01_business_overview.png")

	# 2. Electricity & Appliance Management
	biz_ui.open_dashboard("Electricity")
	await _snap("phase7_02_electricity_appliances.png")

	# 3. LPG & Water Management (LPG tab)
	biz_ui.open_dashboard("LPG")
	await _snap("phase7_03_lpg_management.png")

	# 4. Maintenance & Repairs
	biz_ui.open_dashboard("Maintenance")
	await _snap("phase7_04_maintenance_repairs.png")

	# 5. Profit & Loss & Outstanding Bills
	biz_ui.open_dashboard("P&L & Bills")
	await _snap("phase7_05_profit_loss_bills.png")
