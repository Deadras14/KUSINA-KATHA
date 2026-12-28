extends Node
## Automated Test Suite for Phase 6: Philippine Peso Cash Register, Payments, Change Calculation & Financial Transactions.
## Runs all 10 mandatory Section 17 tests PLUS full end-to-end gameplay loop & Cash Register 3D / UI integration.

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
	print("=== PHASE 6 AUTOMATED VERIFICATION START ===")
	await _run_tests()
	print("=== PHASE 6 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _make_order(oid: String, total_centavos: int, cname: String = "Ate Nena") -> CustomerOrder:
	var o: CustomerOrder = CustomerOrder.new()
	o.order_id = oid
	o.customer_id = "CUST-" + oid
	o.customer_name = cname
	o.food_items = [{"recipe_id": "chicken_adobo", "recipe_name": "Chicken Adobo + Rice", "qty": 1, "unit_price_centavos": total_centavos}]
	o.total_price_centavos = total_centavos
	o.status = CustomerOrder.OrderStatus.SERVED
	return o


func _run_tests() -> void:
	InventoryManager.slots.clear()
	CookingManager.cancel_active_recipe()
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	EconomyManager.wallet_centavos = 200000

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var reg3d: CashRegister3D = get_tree().get_first_node_in_group(&"cash_register_3d") as CashRegister3D
	var reg_ui: CashRegisterUI = main_inst.get_node_or_null("HUDLayer/Cash_Register_UI") as CashRegisterUI
	var rec_ui: ReceiptUI = main_inst.get_node_or_null("HUDLayer/Receipt_UI") as ReceiptUI
	var acct_ui: DailyAccountingUI = main_inst.get_node_or_null("HUDLayer/Daily_Accounting_UI") as DailyAccountingUI
	_check("0. 3D Cash_Register, Cash_Register_UI, Receipt_UI & Daily_Accounting_UI instantiate cleanly",
		reg3d != null and reg_ui != null and rec_ui != null and acct_ui != null)

	# TEST 1 — Exact payment: Order ₱120, Received ₱120, Change ₱0
	var drawer_start: int = PaymentProcessor.drawer.get_total_centavos()
	var o1: CustomerOrder = _make_order("P6-001", 12000)
	PaymentProcessor.begin_order_payment(o1, "cash", "exact", {"bill_100": 1, "bill_20": 1})
	var r1: Dictionary = PaymentProcessor.confirm_cash_payment({})
	_check("Test 1 — Exact payment (₱120 due, ₱120 received, ₱0 change)",
		bool(r1.get("ok", false)) and PaymentProcessor.drawer.get_total_centavos() == drawer_start + 12000)

	# TEST 2 — Simple change: Order ₱120, Received ₱500, Change ₱380
	var d_before_2: int = PaymentProcessor.drawer.get_total_centavos()
	var o2: CustomerOrder = _make_order("P6-002", 12000)
	PaymentProcessor.begin_order_payment(o2, "cash", "larger_bill", {"bill_500": 1})
	var r2: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_50": 1, "bill_20": 1, "coin_10": 1})
	_check("Test 2 — Simple change (₱120 due, ₱500 received, ₱380 change)",
		bool(r2.get("ok", false)) and PaymentProcessor.drawer.get_total_centavos() == d_before_2 + 12000 and int(r2["transaction"]["change_returned_centavos"]) == 38000)

	# TEST 3 — Incorrect (short) change: Order ₱135, Received ₱500, Selected ₱350 -> rejected, shortage ₱15
	var d_before_3: int = PaymentProcessor.drawer.get_total_centavos()
	var o3: CustomerOrder = _make_order("P6-003", 13500)
	PaymentProcessor.begin_order_payment(o3, "cash", "larger_bill", {"bill_500": 1})
	var r3: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_50": 1})
	_check("Test 3 — Incorrect short change rejected with ₱15.00 shortage & drawer unchanged",
		not bool(r3.get("ok", true)) and String(r3.get("error", "")) == "CHANGE_SHORT" and int(r3.get("difference_centavos", 0)) == -1500 and PaymentProcessor.drawer.get_total_centavos() == d_before_3)

	# TEST 4 — Excessive change: Order ₱135, Received ₱500, Selected ₱380 -> rejected, excess ₱15
	var r4: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_50": 1, "bill_20": 1, "coin_10": 1})
	_check("Test 4 — Excessive change rejected with ₱15.00 excess & drawer unchanged",
		not bool(r4.get("ok", true)) and String(r4.get("error", "")) == "CHANGE_EXCESS" and int(r4.get("difference_centavos", 0)) == 1500 and PaymentProcessor.drawer.get_total_centavos() == d_before_3)
	PaymentProcessor.cancel_active_payment()

	# TEST 5 — Insufficient payment: Order ₱150, Received ₱100 -> rejected
	var o5: CustomerOrder = _make_order("P6-005", 15000)
	PaymentProcessor.begin_order_payment(o5, "cash", "exact", {"bill_100": 1})
	var r5: Dictionary = PaymentProcessor.confirm_cash_payment({})
	_check("Test 5 — Insufficient payment (₱100 for ₱150 order) rejected",
		not bool(r5.get("ok", true)) and String(r5.get("error", "")) == "INSUFFICIENT_PAYMENT")
	PaymentProcessor.cancel_active_payment()

	# TEST 6 — Insufficient drawer denominations: Required ₱365, drawer lacks ₱200 bill selected
	var d_before_6: int = PaymentProcessor.drawer.get_total_centavos()
	PaymentProcessor.drawer.counts_by_id["bill_200"] = 0
	var d_zeroed: int = PaymentProcessor.drawer.get_total_centavos()
	var o6: CustomerOrder = _make_order("P6-006", 13500)
	PaymentProcessor.begin_order_payment(o6, "cash", "larger_bill", {"bill_500": 1})
	var r6: Dictionary = PaymentProcessor.confirm_cash_payment({"bill_200": 1, "bill_100": 1, "bill_50": 1, "coin_10": 1, "coin_5": 1})
	_check("Test 6 — Unavailable drawer denomination rejected without altering drawer",
		not bool(r6.get("ok", true)) and String(r6.get("error", "")) == "INSUFFICIENT_DRAWER_DENOMINATION" and PaymentProcessor.drawer.get_total_centavos() == d_zeroed)
	PaymentProcessor.cancel_active_payment()
	PaymentProcessor.drawer.reset_to_opening_float()
	PaymentProcessor.ledger.clear_all()
	PaymentProcessor.receipts.clear_all()

	# TEST 7 — Simulated QR Digital Payment: Order ₱200 -> Revenue updated, physical drawer UNCHANGED
	var d_before_7: int = PaymentProcessor.drawer.get_total_centavos()
	var w_before_7: int = EconomyManager.wallet_centavos
	var o7: CustomerOrder = _make_order("P6-007", 20000)
	PaymentProcessor.begin_order_payment(o7, "simulated_qr")
	var r7: Dictionary = PaymentProcessor.confirm_simulated_digital_payment("simulated_qr")
	_check("Test 7 — Simulated QR payment updates revenue while physical cash drawer stays unchanged",
		bool(r7.get("ok", false)) and EconomyManager.wallet_centavos == w_before_7 + 20000 and PaymentProcessor.drawer.get_total_centavos() == d_before_7)

	# TEST 8 — Cancelled payment: No successful sale recorded, no permanent cash changes
	var completed_before_8: int = PaymentProcessor.ledger.get_transactions_by_status("COMPLETED").size()
	var d_before_8: int = PaymentProcessor.drawer.get_total_centavos()
	var o8: CustomerOrder = _make_order("P6-008", 11000)
	PaymentProcessor.begin_order_payment(o8, "cash", "larger_bill", {"bill_200": 1})
	PaymentProcessor.cancel_active_payment()
	_check("Test 8 — Cancelled payment records no completed sale & makes no drawer change",
		PaymentProcessor.ledger.get_transactions_by_status("COMPLETED").size() == completed_before_8 and PaymentProcessor.drawer.get_total_centavos() == d_before_8)

	# TEST 9 — Duplicate confirmation protection
	var o9: CustomerOrder = _make_order("P6-009", 10000)
	PaymentProcessor.begin_order_payment(o9, "cash", "exact", {"bill_100": 1})
	var r9a: Dictionary = PaymentProcessor.confirm_cash_payment({})
	var r9b: Dictionary = PaymentProcessor.begin_order_payment(o9, "cash", "exact", {"bill_100": 1})
	_check("Test 9 — Duplicate payment/confirmation blocked for already-paid order",
		bool(r9a.get("ok", false)) and not bool(r9b.get("ok", true)) and String(r9b.get("error", "")) == "ORDER_ALREADY_PAID")

	# TEST 10 — Save v5 & Load round-trip persistence
	var expected_drawer_bal: int = PaymentProcessor.drawer.get_total_centavos()
	var expected_tx_count: int = PaymentProcessor.ledger.transactions.size()
	var expected_rec_count: int = PaymentProcessor.receipts.receipts.size()
	var save_ok: bool = SaveManager.save_slot(1)
	PaymentProcessor.reset_all_financial_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("Test 10 — Save v5 & Load restores cash drawer, transaction ledger & receipts",
		save_ok and load_ok and PaymentProcessor.drawer.get_total_centavos() == expected_drawer_bal and PaymentProcessor.ledger.transactions.size() == expected_tx_count and PaymentProcessor.receipts.receipts.size() == expected_rec_count)

	# TEST 11 — Full End-to-End Gameplay Loop (Phase 3 Stock -> Phase 5 Customer Order -> Phase 4 Cook -> Serve -> Phase 6 Cash Register -> Receipt -> Accounting)
	InventoryManager.add_purchased_stock(&"chicken_thigh", 2000, 22000, &"REFRIGERATOR")
	InventoryManager.add_purchased_stock(&"garlic", 500, 12000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"onion", 500, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"soy_sauce", 1000, 6500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"vinegar", 1000, 5500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"cooking_oil", 1000, 11000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bay_leaves", 50, 2500, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"black_pepper", 200, 6000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"regular_rice", 3000, 25000, &"DRY_STORAGE")
	InventoryManager.add_purchased_stock(&"bottled_water", 3000, 2500, &"DRY_STORAGE")

	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var cust: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	cust.transition_to(CustomerAIAgent.AIState.ORDERING)
	for it: Dictionary in cust.current_order.food_items:
		var rid: String = String(it["recipe_id"])
		CookingManager.start_recipe(StringName(rid))
		var rdata: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
		CookingManager.stove.set_selected_burner_heat(int(rdata.get("target_heat", 3)))
		for st: Variant in rdata.get("sequence", []):
			CookingManager.perform_action(String(st))
		CookingManager.simulate_cook_seconds(float(rdata.get("cook_duration_sec", 16.0)) * 0.96)
		CookingManager.finish_and_plate(true, true)

	var served_ok: bool = cust.receive_served_food()
	PaymentProcessor.begin_order_payment(cust.current_order, "cash", "larger_bill", {"bill_200": 1})
	var req_chg: int = 20000 - cust.current_order.total_price_centavos
	var hint_pkt: Dictionary = ChangeCalculator.suggest_change_hint(PaymentProcessor.currency, req_chg, PaymentProcessor.drawer.preview_after_tender({"bill_200": 1}))
	var pay_res: Dictionary = PaymentProcessor.confirm_cash_payment(hint_pkt)
	var summary: Dictionary = PaymentProcessor.accounting.build_daily_summary(PaymentProcessor.ledger, PaymentProcessor.drawer)
	_check("Test 11 — End-to-End Loop: Order -> Cook -> Serve -> Register Change -> Receipt -> Reconciled Accounting",
		served_ok and bool(pay_res.get("ok", false)) and cust.current_order.status == CustomerOrder.OrderStatus.PAID and bool(summary.get("reconciled", false)))
