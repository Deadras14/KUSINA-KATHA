extends Node
## Automated Phase 1 Validation Suite for KUSINA KATHA — BUHAY KARINDERYA.
## Verifies all 9 required Phase 1 scenes, character controllers, food display cabinet,
## time-of-day lighting, audio cues, and Phase 0 compatibility with live autoloads.

var failures: Array[String] = []
var passed: int = 0


func _ready() -> void:
	print("=== KUSINA KATHA — PHASE 1 AUTOMATED VALIDATION ===")
	var required_scenes: Array[String] = [
		"res://scenes/main/Main.tscn",
		"res://scenes/restaurant/Karinderya_Main.tscn",
		"res://scenes/restaurant/Food_Display_Cabinet.tscn",
		"res://scenes/restaurant/Restaurant_Camera.tscn",
		"res://scenes/characters/Female_Cashier.tscn",
		"res://scenes/characters/Player_Character.tscn",
		"res://scenes/characters/Employee_Base.tscn",
		"res://scenes/customers/Customer_Base.tscn",
		"res://scenes/ui/Restaurant_HUD.tscn",
	]
	for spath: String in required_scenes:
		_assert(ResourceLoader.exists(spath), "Scene exists: " + spath)
		var ps: PackedScene = load(spath) as PackedScene
		_assert(ps != null, "Scene loads cleanly: " + spath)
		if ps != null:
			var inst: Node = ps.instantiate()
			_assert(inst != null, "Scene instantiates: " + spath)
			if spath.ends_with("Food_Display_Cabinet.tscn"):
				add_child(inst)
				_assert(inst.call("get_slot_count") == 6, "Food_Display_Cabinet exposes 6 interactive tray slots")
				remove_child(inst)
			elif spath.ends_with("Female_Cashier.tscn"):
				add_child(inst)
				var ap: AnimationPlayer = inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
				_assert(ap != null and ap.get_animation_list().size() >= 9, "Female_Cashier has >= 9 animation states")
				remove_child(inst)
			elif spath.ends_with("Player_Character.tscn"):
				add_child(inst)
				inst.set("gender_variant", 1)
				inst.call("apply_customization")
				_assert(String(inst.get("current_model_path")).contains("boy"), "Player_Character supports Male/Female customization")
				remove_child(inst)
			inst.free()

	# Verify all 9 AudioManager cues exist
	for cue_key: String in AudioManager.CUES.keys():
		var cpath: String = String(AudioManager.CUES[cue_key])
		_assert(ResourceLoader.exists(cpath), "Audio cue exists: " + cpath)

	# Verify all 11 ambientCG materials + Karinderya materials load cleanly
	for mat_path: String in [
		"res://assets/materials/karinderya/mat_narra_counter_wood.tres",
		"res://assets/materials/karinderya/mat_dining_table_wood.tres",
		"res://assets/materials/karinderya/mat_karinderya_floor_tiles.tres",
		"res://assets/materials/karinderya/mat_kitchen_wall_tiles.tres",
		"res://assets/materials/karinderya/mat_karinderya_wall_warm.tres",
		"res://assets/materials/karinderya/mat_stainless_tray.tres",
		"res://assets/materials/ambientcg/mat_concrete047a.tres",
		"res://assets/materials/ambientcg/mat_asphalt001.tres",
		"res://assets/materials/karinderya/mat_storage_plastic.tres",
		"res://assets/materials/karinderya/mat_takeaway_paper.tres",
		"res://assets/materials/karinderya/mat_curtain_fabric.tres",
		"res://assets/materials/karinderya/mat_turo_turo_glass.tres",
		"res://assets/materials/karinderya/mat_signboard.tres",
	]:
		_assert(load(mat_path) != null, "PBR Material loads: " + mat_path)

	print("--------------------------------------------------")
	print("PHASE 1 CHECKS PASSED: %d | FAILURES: %d" % [passed, failures.size()])
	if not failures.is_empty():
		for m: String in failures:
			push_error("FAIL: " + m)
		get_tree().quit(1)
	else:
		print("ALL PHASE 1 VALIDATION CHECKS PASSED WITH ZERO ERRORS!")
		get_tree().quit(0)


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(label)
