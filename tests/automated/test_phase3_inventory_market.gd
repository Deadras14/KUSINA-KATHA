extends Node
## Automated 20-Point Phase 3 Validation Suite for KUSINA KATHA — BUHAY KARINDERYA.
## Verifies 71-ingredient DB, 4 Suppliers, Cart, Peso Checkout, Insufficient Funds, Delivery,
## Stacking, Physical Storage Open, Move Storage, Freshness Aging, Expiration Blocking,
## Spoilage Discard/Waste, Save/Restore v2, and 20 3D Ingredient Prefabs.

var failures: Array[String] = []
var passed: int = 0


func _ready() -> void:
	print("=== KUSINA KATHA — PHASE 3 (20-POINT) AUTOMATED VALIDATION ===")
	InventoryManager.clear_all_stock()
	SupplierMarketManager.restock_daily_supplier_inventories()
	SupplierMarketManager.transaction_history.clear()
	SupplierMarketManager.pending_deliveries.clear()
	EconomyManager.wallet_centavos = 250000 # ₱2,500.00

	var main_scene: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_scene)
	await get_tree().process_frame
	await get_tree().process_frame

	var market_ui: SupplierMarketUI = main_scene.find_child("Supplier_Market", true, false) as SupplierMarketUI
	var inv_ui: InventoryUI = main_scene.find_child("Inventory_UI", true, false) as InventoryUI
	var hud: Control = main_scene.find_child("Restaurant_HUD", true, false) as Control

	# 1 & 2. Supplier market opens & 71-ingredient database loaded
	_assert(InventoryManager.ingredient_db.size() == 71, "2a. 71 Filipino ingredients loaded (actual=%d)" % InventoryManager.ingredient_db.size())
	hud.call("open_market_modal", &"wet_market")
	_assert(market_ui.visible, "1. Supplier Market UI opens cleanly")
	_assert(SupplierMarketManager.get_supplier_catalog(&"wet_market", 300).size() >= 25, "2b. Wet Market catalog populated")
	_assert(SupplierMarketManager.get_supplier_catalog(&"wholesale", 300).size() >= 15, "2c. Wholesale supplier catalog populated")

	# 3 & 4. Ingredient quantity selection & cart total calculation
	SupplierMarketManager.set_active_supplier(&"wet_market")
	_assert(SupplierMarketManager.set_cart_quantity(&"chicken_thigh", 2), "3a. Select 2 kg Chicken Thigh")
	_assert(SupplierMarketManager.set_cart_quantity(&"pork_belly", 2), "3b. Select 2 kg Pork Belly")
	_assert(SupplierMarketManager.set_cart_quantity(&"tomato", 1), "3c. Select 1 kg Tomato")
	var expected_total: int = (22000 * 2) + (36500 * 2) + 9500 # ₱1,265.00
	_assert(SupplierMarketManager.get_cart_total_centavos() == expected_total, "4. Shopping cart total exact == ₱1,265.00 (actual=%d)" % SupplierMarketManager.get_cart_total_centavos())

	# 5 & 6. Purchase updates cash & inventory (Immediate Pickup)
	var receipt: Dictionary = SupplierMarketManager.checkout_cart(SupplierMarketManager.DeliveryMethod.IMMEDIATE_PICKUP)
	_assert(bool(receipt.get("ok", false)), "5a. Checkout succeeds with receipt %s" % String(receipt.get("receipt_no", "")))
	_assert(EconomyManager.wallet_centavos == 250000 - expected_total, "5b. Cash balance decremented accurately to ₱1,235.00")
	_assert(InventoryManager.get_usable_quantity(&"pork_belly") == 2000, "6. Inventory received 2000g (2.00 kg) Pork Belly")

	# 7. Insufficient funds prevents purchase
	SupplierMarketManager.set_active_supplier(&"wholesale")
	SupplierMarketManager.set_cart_quantity(&"beef_brisket", 10) # 10 kg * ~₱369.60 = ~₱3,696 > ₱1,235
	var fail_res: Dictionary = SupplierMarketManager.checkout_cart(SupplierMarketManager.DeliveryMethod.IMMEDIATE_PICKUP)
	_assert(not bool(fail_res.get("ok", true)) and String(fail_res.get("error", "")) == "INSUFFICIENT_FUNDS", "7. Insufficient funds blocks checkout cleanly")
	SupplierMarketManager.cart.clear()

	# 8. Scheduled Delivery workflow adds ingredients when ETA reached
	SupplierMarketManager.set_active_supplier(&"rice_grocery")
	SupplierMarketManager.set_cart_quantity(&"regular_rice", 3) # 3 kg = ₱156 + ₱60 delivery = ₱216
	var sched_res: Dictionary = SupplierMarketManager.checkout_cart(SupplierMarketManager.DeliveryMethod.SCHEDULED_DELIVERY)
	_assert(bool(sched_res.get("ok", false)) and InventoryManager.get_usable_quantity(&"regular_rice") == 0, "8a. Scheduled delivery queued (not yet in stock)")
	InventoryManager.advance_simulation_hours(2.5)
	var delivered: int = SupplierMarketManager.process_due_deliveries()
	_assert(delivered == 1 and InventoryManager.get_usable_quantity(&"regular_rice") == 3000, "8b. Scheduled delivery received 3000g Regular Rice after 2.5 sim hrs")

	# 9 & 10. Stacking & Inventory UI
	InventoryManager.add_purchased_stock(&"pork_belly", 1000, 36500, &"REFRIGERATOR")
	_assert(InventoryManager.get_usable_quantity(&"pork_belly") == 3000, "10. Fresh Pork Belly stacks cleanly to 3000g")
	hud.call("open_inventory_modal", &"ALL")
	_assert(inv_ui.visible, "9. Inventory UI opens and displays stock")

	# 11 & 12. Physical Refrigerator & Dry Storage open + Moving between storage locations
	var fridge_inter: Interactable = main_scene.find_child("Interactable_Refrigerator", true, false) as Interactable
	fridge_inter.trigger_interact(main_scene.find_child("Player_Character", true, false) as Node3D)
	_assert(inv_ui.visible and inv_ui.active_storage_tab == &"REFRIGERATOR", "11. Physical Refrigerator opens Inventory_UI filtered to REFRIGERATOR")
	var pork_slots: Array[InventorySlot] = InventoryManager.query_slots(&"REFRIGERATOR", &"meat")
	_assert(not pork_slots.is_empty(), "12a. Refrigerator contains meat slot")
	var moved_slot_id: String = pork_slots[0].slot_id
	_assert(InventoryManager.move_slot_to_storage(moved_slot_id, &"FREEZER"), "12b. Ingredient moved cleanly from Refrigerator to Freezer")

	# 13, 14, 15. Freshness aging, Expiration blocking, and Spoilage Discard/Waste
	InventoryManager.add_purchased_stock(&"tilapia", 1000, 16500, &"DRY_STORAGE") # Improper storage!
	InventoryManager.advance_simulation_hours(24.0) # Accelerates spoilage 2.5x -> Expired!
	var tilapia_slots: Array[InventorySlot] = InventoryManager.query_slots(&"DRY_STORAGE", &"seafood")
	_assert(not tilapia_slots.is_empty() and tilapia_slots[0].get_freshness_state() == InventorySlot.FreshnessState.EXPIRED, "13 & 14a. Improperly stored Tilapia ages to EXPIRED")
	_assert(not InventoryManager.consume_fresh_ingredient(&"tilapia", 500), "14b. Expired ingredient blocked from normal cooking consumption")
	var waste: int = InventoryManager.discard_slot(tilapia_slots[0].slot_id)
	_assert(waste == 16500 and InventoryManager.total_spoiled_waste_centavos == 16500, "15. Discarding spoiled stock tracks ₱165.00 waste expense")

	# 16 & 17. Save & Restore Inventory v2 offline
	var cash_before: int = EconomyManager.wallet_centavos
	var rice_before: int = InventoryManager.get_usable_quantity(&"regular_rice")
	_assert(SaveManager.save_slot(8), "16. SaveManager v2 persists inventory, cash, freshness, and transactions")
	InventoryManager.clear_all_stock()
	EconomyManager.wallet_centavos = 0
	_assert(SaveManager.load_slot(8), "17a. SaveManager v2 restores slot 8 cleanly")
	_assert(EconomyManager.wallet_centavos == cash_before and InventoryManager.get_usable_quantity(&"regular_rice") == rice_before, "17b. Restored exact cash & 3000g Regular Rice after reopen")
	var p8: String = SaveManager.get_slot_path(8)
	if FileAccess.file_exists(p8):
		DirAccess.remove_absolute(p8)
	if FileAccess.file_exists(p8 + ".bak"):
		DirAccess.remove_absolute(p8 + ".bak")

	# 18 & 19. Verify all 20 reusable 3D ingredient prefabs load cleanly
	var prefab_dir: DirAccess = DirAccess.open("res://scenes/food/ingredients")
	var prefab_count: int = 0
	if prefab_dir != null:
		prefab_dir.list_dir_begin()
		var fname: String = prefab_dir.get_next()
		while not fname.is_empty():
			if fname.ends_with(".tscn"):
				var ps: PackedScene = load("res://scenes/food/ingredients/" + fname) as PackedScene
				_assert(ps != null, "19. 3D Ingredient prefab loads: " + fname)
				prefab_count += 1
			fname = prefab_dir.get_next()
		prefab_dir.list_dir_end()
	_assert(prefab_count == 20, "18. All 20 reusable 3D ingredient prefabs verified (actual=%d)" % prefab_count)

	print("--------------------------------------------------")
	print("PHASE 3 CHECKS PASSED: %d | FAILURES: %d" % [passed, failures.size()])
	main_scene.queue_free()
	if not failures.is_empty():
		for msg: String in failures:
			push_error("FAIL: " + msg)
		get_tree().quit(1)
	else:
		print("ALL 20 PHASE 3 VALIDATION CHECKS PASSED WITH ZERO ERRORS!")
		get_tree().quit(0)


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(label)
