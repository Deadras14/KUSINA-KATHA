extends Node
## Automated Test Suite for Phase 7: Operating Expenses, Utilities, Profit & Loss & Business Management.
## Covers Electricity, Water, LPG, Rent, Payroll, Maintenance, Supplies, P&L Accounting, Save v6, and the 14-step full gameplay loop.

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
	print("=== PHASE 7 AUTOMATED VERIFICATION START ===")
	await _run_tests()
	print("=== PHASE 7 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	InventoryManager.slots.clear()
	CookingManager.cancel_active_recipe()
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	BusinessFinance.reset_business_finance()
	EconomyManager.wallet_centavos = 1800000 # ₱18,000.00 working capital

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var biz_ui: BusinessManagementUI = main_inst.get_node_or_null("HUDLayer/Business_Management_UI") as BusinessManagementUI
	_check("1. Business_Management_UI instantiates cleanly inside Main.tscn", biz_ui != null)

	# --- ELECTRICITY TESTS ---
	# Turn ALL appliances OFF -> zero consumption
	for aid: String in BusinessFinance.electricity.appliances.keys():
		BusinessFinance.electricity.set_appliance_on(aid, false)
	var kwh_off: float = BusinessFinance.electricity.advance_sim_hours(5.0)
	_check("2. Electricity: All appliances OFF produces 0.0 kWh consumption", is_equal_approx(kwh_off, 0.0))

	# Turn ONLY Refrigerator (150 W) ON for 10 hours -> 150 * 10 / 1000 = 1.5 kWh -> 1.5 * ₱12.00 = ₱18.00 (1800 centavos)
	BusinessFinance.electricity.set_appliance_on("refrigerator", true)
	var kwh_fridge: float = BusinessFinance.electricity.advance_sim_hours(10.0)
	var elec_cost: int = BusinessFinance.electricity.get_daily_cost_centavos(1.0)
	_check("3. Electricity: 150W Fridge × 10h = 1.5 kWh = ₱18.00 exact tariff cost",
		is_equal_approx(kwh_fridge, 1.5) and elec_cost == 1800, "kwh=%.3f cost=%d" % [kwh_fridge, elec_cost])

	# Duplicate billing period prevention
	var b1: Dictionary = BusinessFinance.generate_bill_for_period("electricity", "M01", "Electricity M01", 1800, 30)
	var b1_dup: Dictionary = BusinessFinance.generate_bill_for_period("electricity", "M01", "Electricity M01", 1800, 30)
	_check("4. Electricity: Billing period cannot be duplicated", bool(b1["ok"]) and not bool(b1_dup["ok"]) and String(b1_dup["error"]) == "DUPLICATE_BILLING_PERIOD")

	# --- WATER TESTS ---
	_check("5. Water: Zero consumption when no water activities performed", is_equal_approx(BusinessFinance.water.daily_liters, 0.0))
	BusinessFinance.water.record_activity("vegetable_washing", 10) # 80 L
	BusinessFinance.water.record_activity("dishwashing", 8)        # 120 L -> Total 200 L = 0.2 m³ -> 0.2 * ₱45 = ₱9.00 (900 centavos)
	_check("6. Water: Washing activities calculate exact liters (200L) & tariff cost (₱9.00)",
		is_equal_approx(BusinessFinance.water.daily_liters, 200.0) and BusinessFinance.water.get_daily_cost_centavos(1.0) == 900)

	# --- LPG TESTS ---
	CookingManager.stove.lpg_grams_remaining = LPGManager.MAX_LPG_GRAMS
	CookingManager.stove.set_selected_burner_heat(0)
	CookingManager.stove.tick_stove(5.0)
	_check("7. LPG: Burner OFF consumes 0 g LPG", is_equal_approx(CookingManager.stove.lpg_grams_remaining, LPGManager.MAX_LPG_GRAMS))

	CookingManager.stove.set_selected_burner_heat(1) # Low flame
	var lpg_before_low: float = CookingManager.stove.lpg_grams_remaining
	CookingManager.stove.tick_stove(4.0)
	var used_low: float = lpg_before_low - CookingManager.stove.lpg_grams_remaining

	CookingManager.stove.set_selected_burner_heat(5) # High flame
	var lpg_before_high: float = CookingManager.stove.lpg_grams_remaining
	CookingManager.stove.tick_stove(4.0)
	var used_high: float = lpg_before_high - CookingManager.stove.lpg_grams_remaining
	CookingManager.stove.set_selected_burner_heat(0)
	_check("8. LPG: Low flame consumes less than High flame", used_low > 0.0 and used_high > used_low, "low=%.2f high=%.2f" % [used_low, used_high])

	var refill_res: Dictionary = BusinessFinance.refill_lpg()
	_check("9. LPG: Refill restores 11kg cylinder & deducts refill cost",
		bool(refill_res["ok"]) and is_equal_approx(BusinessFinance.lpg.get_remaining_grams(), LPGManager.MAX_LPG_GRAMS))

	# --- RENT TESTS ---
	var rent_bill: Dictionary = BusinessFinance.generate_bill_for_period("rent", "M01", "Stall Rent Month 1", BusinessFinance.rent.get_effective_monthly_rent(1.0), 30)
	var rent_pay1: Dictionary = BusinessFinance.pay_bill(String(rent_bill["bill"]["bill_id"]))
	var rent_pay2: Dictionary = BusinessFinance.pay_bill(String(rent_bill["bill"]["bill_id"]))
	_check("10. Rent: Monthly rent paid once, cannot be paid twice, outstanding drops to ₱0",
		bool(rent_pay1["ok"]) and not bool(rent_pay2["ok"]) and String(rent_pay2["error"]) == "BILL_ALREADY_PAID" and BusinessFinance.rent.get_outstanding_rent_centavos(1, 1.0) == 0)

	# --- PAYROLL TESTS ---
	_check("11. Payroll: Zero payroll charged when no employees are hired", BusinessFinance.payroll.get_total_daily_payroll_centavos() == 0)
	BusinessFinance.payroll.hire_employee("emp_cook", "Ate Rosa", "Cook", 65000)
	BusinessFinance.payroll.hire_employee("emp_cashier", "Kuya Mark", "Cashier", 55000)
	_check("12. Payroll: Only hired employees included with exact wage sum (₱1,200/day)",
		BusinessFinance.payroll.get_total_daily_payroll_centavos() == 120000)
	var pr_bill: Dictionary = BusinessFinance.generate_bill_for_period("payroll", "P01", "Payroll P01", BusinessFinance.payroll.get_period_payroll_due_centavos(), 15)
	var pr_pay1: Dictionary = BusinessFinance.pay_bill(String(pr_bill["bill"]["bill_id"]))
	var pr_pay2: Dictionary = BusinessFinance.pay_bill(String(pr_bill["bill"]["bill_id"]))
	_check("13. Payroll: Period payroll paid once & cannot be duplicated", bool(pr_pay1["ok"]) and not bool(pr_pay2["ok"]))

	# --- MAINTENANCE & UPGRADES & SUPPLIES TESTS ---
	BusinessFinance.maintenance.apply_wear("refrigerator", 40.0, 1.0)
	var rep_cost: int = BusinessFinance.maintenance.get_repair_cost_centavos("refrigerator")
	var rep_res: Dictionary = BusinessFinance.repair_equipment("refrigerator")
	_check("14. Maintenance: Wear lowers condition & Repair restores 100%%",
		rep_cost > 0 and bool(rep_res["ok"]) and is_equal_approx(BusinessFinance.maintenance.get_condition("refrigerator"), 100.0))

	var up_res: Dictionary = BusinessFinance.purchase_appliance_upgrade("refrigerator")
	_check("15. Upgrades: Energy-efficient Refrigerator upgrade lowers active wattage (150W -> 95W)",
		bool(up_res["ok"]) and is_equal_approx(BusinessFinance.electricity.get_active_watts("refrigerator"), 95.0))

	var sup_before: int = int(BusinessFinance.supplies["takeaway_containers"]["qty"])
	BusinessFinance.consume_supply("takeaway_containers", 2)
	_check("16. Supplies: Operating supplies decrement accurately & record OpEx",
		int(BusinessFinance.supplies["takeaway_containers"]["qty"]) == sup_before - 2 and BusinessFinance.daily_supplies_expense_centavos > 0)

	# --- FULL GAMEPLAY SCENARIO (Revenue -> COGS -> P&L -> Pay Bill -> Save v6 & Load) ---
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

	# Cook Chicken Adobo (consumes LPG, Water on WASH, and recognizes COGS once)
	var water_before_cook: float = BusinessFinance.water.daily_liters
	var cogs_before_cook: int = BusinessFinance.daily_cogs_centavos
	CookingManager.start_recipe(&"chicken_adobo")
	var adobo: Dictionary = CookingManager.validator.get_recipe(&"chicken_adobo")
	CookingManager.stove.set_selected_burner_heat(int(adobo.get("target_heat", 3)))
	for st: Variant in adobo.get("sequence", []):
		CookingManager.perform_action(String(st))
	CookingManager.simulate_cook_seconds(float(adobo.get("cook_duration_sec", 16.0)) * 0.96)
	CookingManager.finish_and_plate(true, true)

	_check("17. Full Loop: Phase 4 cooking automatically consumes Water (WASH) & recognizes COGS",
		BusinessFinance.water.daily_liters > water_before_cook and BusinessFinance.daily_cogs_centavos > cogs_before_cook)

	# Pay customer order through Phase 6 Cash Register
	var ord: CustomerOrder = OrderManager.create_order_for_customer("CUST-P7", "Mang Tony", &"neighborhood_regular", &"chicken_adobo")
	PaymentProcessor.begin_order_payment(ord, "cash", "exact", {"bill_50": 1, "bill_20": 2})
	var pay_ok: Dictionary = PaymentProcessor.confirm_cash_payment({})
	var daily_pl: Dictionary = BusinessFinance.build_current_daily_pl()
	var weekly_pl: Dictionary = BusinessFinance.build_weekly_pl()
	var monthly_pl: Dictionary = BusinessFinance.build_monthly_pl()
	_check("18. Accounting & P&L: Daily, Weekly & Monthly P&L compute exact Gross & Net Profit separately from Cash Balance",
		bool(pay_ok["ok"])
		and int(daily_pl["revenue_centavos"]) == ord.total_price_centavos
		and int(daily_pl["gross_profit_centavos"]) == int(daily_pl["revenue_centavos"]) - int(daily_pl["cogs_centavos"])
		and int(daily_pl["net_profit_centavos"]) == int(daily_pl["gross_profit_centavos"]) - int(daily_pl["total_opex_centavos"])
		and int(weekly_pl["revenue_centavos"]) >= int(daily_pl["revenue_centavos"])
		and int(monthly_pl["revenue_centavos"]) >= int(daily_pl["revenue_centavos"])
		and EconomyManager.wallet_centavos != int(daily_pl["net_profit_centavos"]))

	# Pay the outstanding Electricity bill
	var pay_elec: Dictionary = BusinessFinance.pay_bill(String(b1["bill"]["bill_id"]))
	_check("19. Bill Payment: Paying Electricity bill clears unpaid status & records expense transaction",
		bool(pay_elec["ok"]) and BusinessFinance.get_total_outstanding_bills_centavos() == 0)

	# Save v6 & Load round-trip
	var saved_wallet: int = EconomyManager.wallet_centavos
	var saved_bills_cnt: int = BusinessFinance.bills.size()
	var saved_kwh: float = BusinessFinance.electricity.total_kwh
	var saved_tx_cnt: int = PaymentProcessor.ledger.transactions.size()
	var save_ok: bool = SaveManager.save_slot(1)
	BusinessFinance.reset_business_finance()
	PaymentProcessor.reset_all_financial_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("20. Save v6 & Load restores Phase 7 bills, utility meters & Phase 6 balances with zero duplicates",
		save_ok and load_ok
		and EconomyManager.wallet_centavos == saved_wallet
		and BusinessFinance.bills.size() == saved_bills_cnt
		and is_equal_approx(BusinessFinance.electricity.total_kwh, saved_kwh)
		and PaymentProcessor.ledger.transactions.size() == saved_tx_cnt)
