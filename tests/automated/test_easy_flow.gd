extends Node
## Easy Simulation Verification: no extra NPCs in stall, 4-tap guided cooking, one-tap order -> cook -> serve -> pay.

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
	print("=== EASY FLOW VERIFICATION START ===")
	await _run_tests()
	print("=== EASY FLOW SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_tests() -> void:
	var main_inst: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_inst)
	await get_tree().process_frame
	await get_tree().process_frame

	var chars: Node = main_inst.get_node("Karinderya_Main/Characters")
	var extra: Array[String] = []
	for c: Node in chars.get_children():
		if c.name != "Player_Character":
			extra.append(String(c.name))
	_check("1. Stall contains only the Player (no extra cashier/cook/server NPCs)", extra.is_empty(), str(extra))

	var cooking_ui: CookingUI = main_inst.get_node("HUDLayer/Cooking_UI") as CookingUI
	cooking_ui.open_cooking("chicken_adobo")
	_check("2. Manual controls collapsed by default (simple UI)",
		not cooking_ui.cook_btns_grid.visible and not cooking_ui.prep_btns_grid.visible)

	var before: int = OrderManager.get_display_servings(&"chicken_adobo")
	var guided: Button = cooking_ui.btn_guided_next
	var taps: int = 0
	while taps < 8:
		guided.pressed.emit()
		taps += 1
		if CookingManager.active_recipe.is_empty() and taps > 1:
			break
	var after: int = OrderManager.get_display_servings(&"chicken_adobo")
	_check("3. Guided big button cooks Chicken Adobo in 5 taps (Start + 4 steps) into Display (%d -> %d, taps %d)" % [before, after, taps],
		after > before and taps <= 5)
	_check("4. Guided cook result is sellable & well rated (quality modal shown)", cooking_ui.quality_modal.visible)

	var dlg: CustomerDialogueUI = main_inst.get_node("HUDLayer/Customer_Dialogue") as CustomerDialogueUI
	_check("5. Orders panel exposes Cook / Serve / Collect Payment one-tap buttons",
		dlg.btn_cook_order != null and dlg.btn_serve_dish != null and dlg.btn_collect_payment != null)

	main_inst.queue_free()
	await get_tree().process_frame
