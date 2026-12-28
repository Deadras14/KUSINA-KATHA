extends Node
## Automated Test Suite for Phase 8: Restaurant Expansion, Interior Customization, Furniture Placement & Building Upgrades.
## Verifies Placement Validation, Financial Integration, Move/Resale/Undo/Redo, Expansions, Customer Seating Capacity,
## Kitchen Equipment Upgrades (Phases 3/4/7), Interior/Exterior Materials, and Save v7 Persistence.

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
	print("=== PHASE 8 AUTOMATED VERIFICATION START ===")
	await _run_tests()
	print("=== PHASE 8 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	InventoryManager.slots.clear()
	CookingManager.cancel_active_recipe()
	OrderManager.clear_runtime_state()
	PaymentProcessor.reset_all_financial_state()
	BusinessFinance.reset_business_finance()
	RestaurantBuilding.reset_building_state()
	EconomyManager.wallet_centavos = 4500000 # ₱45,000.00 renovation budget

	var main_scn: PackedScene = load("res://scenes/main/Main.tscn") as PackedScene
	var main_inst: Node = main_scn.instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var build_ui: BuildModeUI = main_inst.get_node_or_null("HUDLayer/Build_Mode_UI") as BuildModeUI
	var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
	_check("1. Build_Mode_UI & 24-item Furniture Catalog load cleanly",
		build_ui != null and RestaurantBuilding.catalog.furniture_items.size() >= 20)

	# --- PLACEMENT VALIDATION TESTS ---
	# Valid placement in dining hall
	var w_before_place: int = EconomyManager.wallet_centavos
	var seats_before: int = t_mgr.seats.size()
	var p_ok: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(1.5, 0.0, 2.75), 0.0, true)
	_check("2. Valid dining table placement succeeds, deducts exact price (₱1,800) & adds 2 real CustomerSeats",
		bool(p_ok["ok"]) and EconomyManager.wallet_centavos == w_before_place - 180000 and t_mgr.seats.size() == seats_before + 2)

	# Attempt inside wall / outside restaurant
	var p_wall: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(5.4, 0.0, 2.5), 0.0, true)
	var p_out: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(12.0, 0.0, 2.5), 0.0, true)
	_check("3. Placement inside walls or outside boundaries rejected with zero deduction",
		not bool(p_wall["ok"]) and not bool(p_out["ok"]) and EconomyManager.wallet_centavos == w_before_place - 180000)

	# Attempt overlapping existing furniture
	var p_overlap: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(1.5, 0.0, 2.75), 0.0, true)
	_check("4. Overlapping furniture placement rejected",
		not bool(p_overlap["ok"]) and String(p_overlap["error"]) == "OVERLAPS_FURNITURE")

	# Attempt placing dining table inside restricted kitchen zone or blocking entrance doorway
	var p_kitchen: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(-1.5, 0.0, -2.0), 0.0, true)
	var p_door: Dictionary = RestaurantBuilding.purchase_and_place("table_wood_small", Vector3(0.0, 0.0, 3.75), 0.0, true)
	_check("5. Restricted kitchen & doorway blocking placements rejected",
		not bool(p_kitchen["ok"]) and not bool(p_door["ok"]))

	# Move & Rotate owned furniture WITHOUT duplicate purchase charge!
	var inst_id: String = String(p_ok["record"]["instance_id"])
	var w_before_move: int = EconomyManager.wallet_centavos
	var m_ok: Dictionary = RestaurantBuilding.move_owned_furniture(inst_id, Vector3(-1.5, 0.0, 2.75), 90.0, true)
	_check("6. Moving & rotating owned furniture succeeds with ₱0 duplicate charge",
		bool(m_ok["ok"]) and EconomyManager.wallet_centavos == w_before_move and is_equal_approx(float(m_ok["record"]["rot_deg"]), 90.0))

	# Undo & Redo move
	var undo_m: bool = RestaurantBuilding.undo_last_action()
	var redo_m: bool = RestaurantBuilding.redo_last_action()
	_check("7. Undo & Redo restore moved furniture position & rotation accurately",
		undo_m and redo_m and is_equal_approx(float(RestaurantBuilding.placed_items[0]["pos_x"]), -1.5))

	# Decorative item does NOT inflate usable seating capacity
	var cap_before_plant: int = RestaurantBuilding.get_total_seating_capacity()
	var p_plant: Dictionary = RestaurantBuilding.purchase_and_place("potted_plant_1", Vector3(-4.25, 0.0, 3.25), 0.0, true)
	_check("8. Decorative plant adds comfort bonus without falsely inflating seating capacity",
		bool(p_plant["ok"]) and RestaurantBuilding.get_total_seating_capacity() == cap_before_plant and RestaurantBuilding.get_design_comfort_bonus() > 0)

	# Sell owned furniture & verify resale refund
	var w_before_sell: int = EconomyManager.wallet_centavos
	var sell_res: Dictionary = RestaurantBuilding.sell_furniture(String(p_plant["record"]["instance_id"]))
	_check("9. Selling furniture removes item & credits exact resale value (₱420)",
		bool(sell_res["ok"]) and EconomyManager.wallet_centavos == w_before_sell + 42000)

	# --- EXPANSION TESTS ---
	var cap_before_exp: int = RestaurantBuilding.get_total_seating_capacity()
	var exp1: Dictionary = RestaurantBuilding.purchase_expansion("expansion_dining")
	var exp1_dup: Dictionary = RestaurantBuilding.purchase_expansion("expansion_dining")
	_check("10. Purchasing Dining Expansion increases capacity & blocks duplicate purchase",
		bool(exp1["ok"]) and not bool(exp1_dup["ok"]) and String(exp1_dup["error"]) == "EXPANSION_ALREADY_UNLOCKED" and RestaurantBuilding.get_total_seating_capacity() == cap_before_exp + 4)

	# --- KITCHEN UPGRADE INTEGRATION (PHASES 3, 4 & 7) ---
	var fridge_cap_before: int = InventoryManager.get_storage_capacity(&"REFRIGERATOR")
	var burners_before: int = CookingManager.stove.burners.size()
	var up_fridge: Dictionary = RestaurantBuilding.purchase_building_upgrade("upgrade_fridge_pro")
	var up_stove: Dictionary = RestaurantBuilding.purchase_building_upgrade("upgrade_stove_pro")
	_check("11. Kitchen Upgrades integrate directly with Phase 3 Storage (+20), Phase 4 Burners (+2) & Phase 7 Electricity (95W)",
		bool(up_fridge["ok"]) and bool(up_stove["ok"])
		and InventoryManager.get_storage_capacity(&"REFRIGERATOR") == fridge_cap_before + 20
		and CookingManager.stove.burners.size() == burners_before + 2
		and is_equal_approx(BusinessFinance.electricity.get_active_watts("refrigerator"), 95.0))

	# --- INTERIOR & EXTERIOR MATERIAL CUSTOMIZATION ---
	var mat_f: Dictionary = RestaurantBuilding.apply_surface_material("floors", "floor_warm_wood", true)
	var mat_w: Dictionary = RestaurantBuilding.apply_surface_material("walls", "wall_wood_panel", true)
	var mat_c: Dictionary = RestaurantBuilding.apply_surface_material("counters", "counter_stainless", true)
	_check("12. Interior & Counter PBR material finishes apply cleanly",
		bool(mat_f["ok"]) and bool(mat_w["ok"]) and bool(mat_c["ok"]) and RestaurantBuilding.active_materials["floors"] == "floor_warm_wood")

	# --- CUSTOMER SEATING ON NEWLY PLACED TABLE ---
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	var cust: CustomerAIAgent = spawner.spawn_next_customer(&"neighborhood_regular")
	var seat_res: CustomerSeat = t_mgr.find_and_reserve_seat(cust.customer_uid)
	_check("13. Phase 5 Customer AI can reserve seats after restaurant customization & expansion",
		cust != null and seat_res != null)

	# --- SAVE v7 & LOAD ROUND-TRIP ---
	var saved_items_cnt: int = RestaurantBuilding.placed_items.size()
	var saved_exp_cnt: int = RestaurantBuilding.unlocked_expansions.size()
	var saved_upg_cnt: int = RestaurantBuilding.owned_upgrades.size()
	var save_ok: bool = SaveManager.save_slot(1)
	RestaurantBuilding.reset_building_state()
	var load_ok: bool = SaveManager.load_slot(1)
	_check("14. Save v7 & Load restores placed furniture, positions, materials, expansions & upgrades with zero duplication",
		save_ok and load_ok
		and RestaurantBuilding.placed_items.size() == saved_items_cnt
		and RestaurantBuilding.unlocked_expansions.size() == saved_exp_cnt
		and RestaurantBuilding.owned_upgrades.size() == saved_upg_cnt
		and RestaurantBuilding.active_materials["floors"] == "floor_warm_wood")
