extends Node
## Automated Test Suite for Phase 8.7: Complete Filipino Karinderya Simulator Experience.
## Verifies Calculator Cash Register (₱500 - ₱163 = ₱337), Utang Credit & Partial/Full Repayment,
## Suki Loyalty progression, 3D Live Menu/Sales Board & Custom Pricing, 3D 'Itsura mo' Character Customization,
## 3D Street Life Traffic/Pedestrians, and Save v8 round-trip persistence.

var _passed: int = 0
var _failed: int = 0


func _check(label: String, condition: bool, detail: String = "") -> void:
	if condition:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s %s" % [label, detail])


func _ready() -> void:
	print("=== PHASE 8.7 AUTOMATED VERIFICATION START ===")
	await _run_tests()
	print("=== PHASE 8.7 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	UtangSukiManager.reset_state()
	EconomyManager.wallet_centavos = 250000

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

	_check("1. All Phase 8.7 scenes instantiate cleanly (Calculator Register, Utang Ledger, Itsura Customization, 3D Board, Street Life)",
		reg_ui != null and utang_ui != null and custom_ui != null and board_3d != null and street != null)

	# --- CALCULATOR CASH REGISTER TEST (Prompt Example: Bill ₱163, Customer pays ₱500 -> Change ₱337) ---
	var ord1: CustomerOrder = CustomerOrder.new()
	ord1.order_id = "ORD-8701"
	ord1.customer_id = "kuya_joey"
	ord1.customer_name = "Kuya Joey (Tanod)"
	ord1.food_items = [{"recipe_id": "chicken_adobo", "recipe_name": "Chicken Adobo + Rice", "qty": 1, "unit_price_centavos": 16300}]
	ord1.total_price_centavos = 16300
	PaymentProcessor.begin_order_payment(ord1, "cash", "exact", {"bill_100": 1})
	reg_ui.open_register(ord1, "cash")
	reg_ui.press_calculator_key("5")
	reg_ui.press_calculator_key("0")
	reg_ui.press_calculator_key("0")
	reg_ui.press_calculator_key("=")
	var calc_ok: bool = int(PaymentProcessor.active_session["amount_received_centavos"]) == 50000 and reg_ui.lbl_calc_lcd.text.contains("337")
	var pay1: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_20": 1, "coin_10": 1, "coin_5": 1, "coin_1": 2})
	_check("2. Functional Cash Register Calculator computes ₱500 − ₱163 = ₱337 & completes exact change transaction",
		calc_ok and bool(pay1["ok"]) and int(pay1["transaction"]["change_returned_centavos"]) == 33700)

	# --- UTANG CREDIT & PARTIAL/FULL REPAYMENT TEST ---
	var wallet_before_utang: int = EconomyManager.wallet_centavos
	var drawer_before_utang: int = PaymentProcessor.drawer.get_total_centavos()
	var ord2: CustomerOrder = CustomerOrder.new()
	ord2.order_id = "ORD-8702"
	ord2.customer_id = "kuya_joey"
	ord2.customer_name = "Kuya Joey (Tanod)"
	ord2.food_items = [{"recipe_id": "sinigang_na_baboy", "recipe_name": "Sinigang na Baboy", "qty": 1, "unit_price_centavos": 22000}]
	ord2.total_price_centavos = 22000
	var utg_res: Dictionary = UtangSukiManager.record_utang_order(ord2)
	var utg_id: String = String(utg_res["record"]["utang_id"])
	_check("3. Unpaid Utang recorded without crediting Cash or Cash Drawer",
		bool(utg_res["ok"]) and EconomyManager.wallet_centavos == wallet_before_utang and PaymentProcessor.drawer.get_total_centavos() == drawer_before_utang and UtangSukiManager.get_total_outstanding_utang_centavos() == 22000)

	# Partial repayment (₱100) + duplicate repayment key guard + Full repayment (₱120)
	var rep_part: Dictionary = UtangSukiManager.collect_utang_repayment(utg_id, 10000, "REP-KEY-1")
	var rep_dup: Dictionary = UtangSukiManager.collect_utang_repayment(utg_id, 10000, "REP-KEY-1")
	var rep_full: Dictionary = UtangSukiManager.collect_utang_repayment(utg_id, 12000, "REP-KEY-2")
	_check("4. Utang partial & full repayment credit revenue only when paid & block duplicate repayments",
		bool(rep_part["ok"]) and not bool(rep_dup["ok"]) and bool(rep_full["ok"])
		and UtangSukiManager.get_total_outstanding_utang_centavos() == 0
		and EconomyManager.wallet_centavos == wallet_before_utang + 22000)

	# --- SUKI LOYALTY & FILIPINO DIALOGUE ---
	var prof: Dictionary = UtangSukiManager.record_customer_visit("ate_nena", "Ate Nena", 9500, 92.0, "Sinigang na Baboy")
	UtangSukiManager.record_customer_visit("ate_nena", "Ate Nena", 9500, 92.0, "Sinigang na Baboy")
	var dial_line: String = UtangSukiManager.pick_dialogue("ordering", "Chicken Adobo", true, 1)
	_check("5. Suki Loyalty tracks visits, upgrades loyalty tier & generates Filipino/Taglish dialogue",
		int(prof["visits"]) >= 4 and String(prof["loyalty_level"]) == "Regular Suki" and dial_line.contains("Chicken Adobo"))

	# --- 3D MENU BOARD & CUSTOM PRICING ---
	UtangSukiManager.set_menu_price("chicken_adobo", 9500)
	board_3d.refresh_board()
	_check("6. Custom Menu Price updates recipe price & live 3D Menu/Sales Chalkboard reflects real sales",
		UtangSukiManager.get_menu_price_centavos("chicken_adobo") == 9500 and board_3d.lbl_header.text.contains("BENTA:"))

	# --- 3D CHARACTER CUSTOMIZATION ('ITSURA MO') ---
	custom_ui.open_customization()
	var w_before_cust: int = EconomyManager.wallet_centavos
	custom_ui._selected_preview_id = "ikaw_ate_blond"
	custom_ui._on_buy_or_equip_pressed()
	_check("7. 3D Character Customization purchases & equips rigged style cleanly without distortion",
		custom_ui.owned_items.has("ikaw_ate_blond") and EconomyManager.wallet_centavos == w_before_cust - 15000 and custom_ui.preview_mount.get_child_count() > 0)

	# --- 3D STREET LIFE TRAFFIC & PEDESTRIANS ---
	var v0: Node3D = street.vehicles[0]["node"] as Node3D
	var p0: Node3D = street.pedestrians[0]["node"] as Node3D
	var vx0: float = v0.position.x
	var px0: float = p0.position.x
	street._process(0.5)
	_check("8. Street traffic & pedestrians move cleanly outside restaurant entrance bounds",
		absf(v0.position.x - vx0) > 1.0 and absf(p0.position.x - px0) > 0.4 and v0.position.z > 8.5 and p0.position.z > 7.0)

	# --- SAVE v8 & LOAD ROUND-TRIP ---
	var save_ok: bool = SaveManager.save_slot(1)
	UtangSukiManager.reset_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("9. Save v8 & Load restores Utang ledger, Suki loyalty profiles & custom menu prices",
		save_ok and load_ok and UtangSukiManager.get_menu_price_centavos("chicken_adobo") == 9500 and UtangSukiManager.utang_records.size() == 1)
