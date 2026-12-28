extends Node
## Automated Phase 0 Foundation Validation Suite (runs with full Godot 4.8 autoloads active).
## Execute via: Godot --headless --path /Users/emerson/kusina-katha res://tests/automated/test_runner.tscn

var failures: Array[String] = []
var checks_passed: int = 0


func _ready() -> void:
	print("=== KUSINA KATHA — PHASE 0 LIVE AUTOLOAD VALIDATION ===")
	_test_autoloads_ready()
	_test_peso_payment_system()
	_test_daily_ledger_and_inventory()
	_test_progression_300_stages()
	_test_offline_save_and_recovery()
	_test_resources_and_catalog_integrity()
	_test_scenes_load_cleanly()

	print("--------------------------------------------------")
	print("PASSED CHECKS: %d | FAILURES: %d" % [checks_passed, failures.size()])
	if not failures.is_empty():
		for msg: String in failures:
			push_error("FAIL: " + msg)
		get_tree().quit(1)
	else:
		print("ALL PHASE 0 VALIDATION CHECKS PASSED WITH ZERO ERRORS!")
		get_tree().quit(0)


func _assert(cond: bool, label: String) -> void:
	if cond:
		checks_passed += 1
	else:
		failures.append(label)


func _test_autoloads_ready() -> void:
	_assert(EventBus != null, "EventBus autoload active")
	_assert(GameConfig != null, "GameConfig autoload active")
	_assert(AssetRegistry != null, "AssetRegistry autoload active")
	_assert(SaveManager != null, "SaveManager autoload active")
	_assert(AudioManager != null, "AudioManager autoload active")
	_assert(EconomyManager != null, "EconomyManager autoload active")
	_assert(ProgressionManager != null, "ProgressionManager autoload active")
	_assert(UIRouter != null, "UIRouter autoload active")
	_assert(AssetRegistry.recipes.size() == 15, "AssetRegistry loaded 15 Filipino recipes (actual=%d)" % AssetRegistry.recipes.size())
	_assert(AssetRegistry.customer_profiles.size() == 23, "AssetRegistry loaded 23 customer profiles")
	_assert(AssetRegistry.employee_profiles.size() == 10, "AssetRegistry loaded 10 employee profiles")
	_assert(AssetRegistry.materials.size() >= 17, "AssetRegistry loaded >= 17 PBR materials")
	_assert(ResourceLoader.exists("res://assets/animations/quaternius_restaurant_anims.tres"), "Shared 30-clip AnimationLibrary exists")


func _test_peso_payment_system() -> void:
	_assert(PesoMoney.format_php(125050, true) == "₱1,250.50", "PesoMoney formats ₱1,250.50")
	_assert(PesoMoney.format_php(9000, false) == "₱90", "PesoMoney formats ₱90")
	var drawer: CashDrawerState = CashDrawerState.new()
	_assert(drawer.get_total_drawer_centavos() == 150000, "Opening kaha float == ₱1,500.00")
	var receipt: Dictionary = drawer.settle_cash_transaction("ORD-001", 9000, {50000: 1}, ["Adobo", "Kanin"])
	_assert(bool(receipt.get("ok", false)), "CashDrawer settles ₱500 tender for ₱90 order")
	_assert(int(receipt.get("change_centavos", -1)) == 41000, "Exact change == ₱410.00")
	_assert(drawer.get_total_drawer_centavos() == 159000, "Drawer balance == ₱1,590.00")


func _test_daily_ledger_and_inventory() -> void:
	var ledger: DailyLedger = DailyLedger.new()
	ledger.gross_food_revenue_centavos = 185000
	ledger.ingredient_purchases_centavos = 52000
	var summary: Dictionary = ledger.to_summary_dict()
	_assert(int(summary["net_profit_centavos"]) == 57500, "DailyLedger net profit == ₱575.00")

	var inv: InventoryStore = InventoryStore.new()
	inv.add_stock(&"pork_belly", 2.0, 1, 3)
	_assert(inv.consume_stock(&"pork_belly", 0.75, 1), "Inventory consumes 0.75 kg")
	_assert(is_equal_approx(inv.get_available_quantity(&"pork_belly", 1), 1.25), "Inventory remaining 1.25 kg")
	_assert(is_equal_approx(inv.get_available_quantity(&"pork_belly", 10), 0.0), "Expired stock excluded")


func _test_progression_300_stages() -> void:
	var s1: StageDefinitionResource = ProgressionManager.stage_generator.get_stage_definition(1)
	var s150: StageDefinitionResource = ProgressionManager.stage_generator.get_stage_definition(150)
	var s151: StageDefinitionResource = ProgressionManager.stage_generator.get_stage_definition(151)
	var s300: StageDefinitionResource = ProgressionManager.stage_generator.get_stage_definition(300)
	_assert(s1.arc_index == 1 and s150.arc_index == 1, "Arc 1 covers Stages 1-150")
	_assert(s151.arc_index == 2 and s300.arc_index == 2, "Arc 2 covers Stages 151-300")
	_assert(s1.evaluate_stars(80000, 8, 0.90, 0.92) == 3, "Stage 1 awards 3 stars")


func _test_offline_save_and_recovery() -> void:
	EconomyManager.wallet_centavos = 333300
	_assert(SaveManager.save_slot(9), "SaveManager saves slot 9")
	# Save again so .bak exists, then corrupt primary to verify .bak recovery
	EconomyManager.wallet_centavos = 444400
	_assert(SaveManager.save_slot(9), "SaveManager creates rotating .bak")
	var p: String = SaveManager.get_slot_path(9)
	var f: FileAccess = FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{\"corrupted\": true}")
	f.close()
	_assert(SaveManager.load_slot(9), "SaveManager recovers from .bak after corruption")
	_assert(int(SaveManager.current_state["player"]["wallet_centavos"]) == 333300, "Recovered exact backup wallet balance")
	DirAccess.remove_absolute(p)
	if FileAccess.file_exists(p + ".bak"):
		DirAccess.remove_absolute(p + ".bak")


func _test_resources_and_catalog_integrity() -> void:
	var catalogs: Array[String] = [
		"res://data/ingredients/ingredient_asset_catalog.json",
		"res://data/menus/food_visual_catalog.json",
		"res://data/economy/equipment_asset_catalog.json",
		"res://data/economy/restaurant_environment_catalog.json",
	]
	var verified_paths: int = 0
	for cpath: String in catalogs:
		var dict: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cpath))
		for k: String in dict.keys():
			var entry: Dictionary = dict[k]
			for field: String in ["model_path", "icon_path", "material_path"]:
				var rpath: String = String(entry.get(field, ""))
				if not rpath.is_empty():
					_assert(ResourceLoader.exists(rpath), "Exists: " + rpath)
					verified_paths += 1
	print("Verified %d cataloged resource paths." % verified_paths)


func _test_scenes_load_cleanly() -> void:
	for spath: String in [
		"res://scenes/main/main_bootstrap.tscn",
		"res://scenes/restaurant/karinderya_interior.tscn",
		"res://scenes/ui/Restaurant_HUD.tscn",
		"res://scenes/objects/pbr_material_gallery.tscn",
		"res://scenes/characters/character_showcase.tscn",
		"res://scenes/menus/main_menu_shell.tscn",
	]:
		var ps: PackedScene = load(spath) as PackedScene
		_assert(ps != null, "Scene loads: " + spath)
		if ps != null:
			var inst: Node = ps.instantiate()
			_assert(inst != null, "Scene instantiates: " + spath)
			inst.free()
