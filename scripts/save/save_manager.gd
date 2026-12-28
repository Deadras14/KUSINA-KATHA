extends Node
## Offline-first local save system with schema versioning, SHA-256 payload integrity validation,
## atomic write-then-rename persistence, and automatic `.bak` fallback recovery.
## Core gameplay requires zero network connectivity; optional cloud sync hooks can wrap `export_bundle()`.

const SAVE_VERSION: int = 9
const SAVE_DIR: String = "user://saves"
const INTEGRITY_SALT: String = "kusina_katha_buhay_karinderya_v1"

var active_slot: int = 1
var current_state: Dictionary = {}


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	current_state = create_default_state()


func create_default_state() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"updated_unix": int(Time.get_unix_time_from_system()),
		"player": {
			"karinderya_name": "Kusina ni Katha",
			"current_day": 1,
			"wallet_centavos": 250000, # ₱2,500 starting puhunan (capital)
		},
		"progression": {
			"highest_unlocked_stage": 1,
			"stage_stars": {}, # {"1": 3, "2": 2}
			"unlocked_recipes": ["adobo_manok_baboy", "sinaing_na_kanin", "tortang_talong", "lumpiang_shanghai"],
			"owned_upgrades": ["stove_lpg_basic", "counter_turo_turo_wood", "kaldero_standard", "kawali_standard"],
			"hired_employees": ["cashier_ate_maya"],
		},
		"inventory": {},
	}


func get_slot_path(slot_index: int) -> String:
	return "%s/save_slot_%d.json" % [SAVE_DIR, maxi(1, slot_index)]


func save_slot(slot_index: int = active_slot) -> bool:
	active_slot = maxi(1, slot_index)
	current_state["save_version"] = SAVE_VERSION
	current_state["updated_unix"] = int(Time.get_unix_time_from_system())
	if EconomyManager != null:
		current_state["player"]["wallet_centavos"] = EconomyManager.wallet_centavos
	if InventoryManager != null:
		current_state["inventory"] = InventoryManager.serialize_state()
	if SupplierMarketManager != null:
		current_state["market"] = SupplierMarketManager.serialize_state()
	if CookingManager != null:
		current_state["cooking"] = CookingManager.serialize_state()
	if OrderManager != null:
		current_state["customers"] = OrderManager.serialize_state()
	if PaymentProcessor != null:
		current_state["payments"] = PaymentProcessor.serialize_state()
	if BusinessFinance != null:
		current_state["business_finance"] = BusinessFinance.serialize_state()
	if RestaurantBuilding != null:
		current_state["building"] = RestaurantBuilding.serialize_state()
	if UtangSukiManager != null:
		current_state["utang_suki"] = UtangSukiManager.serialize_state()
	if RiceServingManager != null:
		current_state["rice_cooker"] = RiceServingManager.serialize_state()
	if DailyRoutine != null:
		current_state["daily_routine"] = DailyRoutine.serialize_state()

	var payload_json: String = JSON.stringify(current_state, "", true)
	var normalized_payload: Variant = JSON.parse_string(payload_json)
	var canonical_for_hash: String = JSON.stringify(normalized_payload, "", true)
	var checksum: String = (canonical_for_hash + INTEGRITY_SALT).sha256_text()
	var envelope: Dictionary = {
		"schema_version": SAVE_VERSION,
		"checksum_sha256": checksum,
		"payload": current_state,
	}
	var final_text: String = JSON.stringify(envelope, "\t", true)

	var target_path: String = get_slot_path(active_slot)
	var tmp_path: String = target_path + ".tmp"
	var bak_path: String = target_path + ".bak"

	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		EventBus.save_completed.emit(active_slot, false)
		return false
	f.store_string(final_text)
	f.flush()
	f.close()

	if FileAccess.file_exists(target_path):
		DirAccess.copy_absolute(target_path, bak_path)
	var err: Error = DirAccess.rename_absolute(tmp_path, target_path)
	var ok: bool = (err == OK)
	EventBus.save_completed.emit(active_slot, ok)
	return ok


func load_slot(slot_index: int = active_slot) -> bool:
	active_slot = maxi(1, slot_index)
	var target_path: String = get_slot_path(active_slot)
	var bak_path: String = target_path + ".bak"

	var loaded: Dictionary = _read_and_validate_file(target_path)
	if loaded.is_empty() and FileAccess.file_exists(bak_path):
		push_warning("SaveManager: Primary save invalid; recovering from .bak backup.")
		loaded = _read_and_validate_file(bak_path)

	if loaded.is_empty():
		return false

	current_state = _migrate_if_needed(loaded)
	if EconomyManager != null and current_state.has("player"):
		EconomyManager.wallet_centavos = int(current_state["player"].get("wallet_centavos", EconomyManager.wallet_centavos))
	if InventoryManager != null and current_state.has("inventory") and current_state["inventory"] is Dictionary:
		InventoryManager.deserialize_state(current_state["inventory"])
	if SupplierMarketManager != null and current_state.has("market") and current_state["market"] is Dictionary:
		SupplierMarketManager.deserialize_state(current_state["market"])
	if CookingManager != null and current_state.has("cooking") and current_state["cooking"] is Dictionary:
		CookingManager.deserialize_state(current_state["cooking"])
	if OrderManager != null and current_state.has("customers") and current_state["customers"] is Dictionary:
		OrderManager.deserialize_state(current_state["customers"])
	if PaymentProcessor != null and current_state.has("payments") and current_state["payments"] is Dictionary:
		PaymentProcessor.deserialize_state(current_state["payments"])
	if BusinessFinance != null and current_state.has("business_finance") and current_state["business_finance"] is Dictionary:
		BusinessFinance.deserialize_state(current_state["business_finance"])
	if RestaurantBuilding != null and current_state.has("building") and current_state["building"] is Dictionary:
		RestaurantBuilding.deserialize_state(current_state["building"])
	if UtangSukiManager != null and current_state.has("utang_suki") and current_state["utang_suki"] is Dictionary:
		UtangSukiManager.deserialize_state(current_state["utang_suki"])
	if RiceServingManager != null and current_state.has("rice_cooker") and current_state["rice_cooker"] is Dictionary:
		RiceServingManager.deserialize_state(current_state["rice_cooker"])
	if DailyRoutine != null and current_state.has("daily_routine") and current_state["daily_routine"] is Dictionary:
		DailyRoutine.deserialize_state(current_state["daily_routine"])
	EventBus.save_loaded.emit(active_slot, int(current_state.get("save_version", SAVE_VERSION)))
	return true


func has_valid_save(slot_index: int = 1) -> bool:
	var p: String = get_slot_path(slot_index)
	if not FileAccess.file_exists(p):
		return false
	return not _read_and_validate_file(p).is_empty()


func _read_and_validate_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return {}
	var envelope: Dictionary = parsed
	if not envelope.has("payload") or not envelope.has("checksum_sha256"):
		return {}
	var payload: Variant = envelope["payload"]
	if not (payload is Dictionary):
		return {}
	var canonical_payload: String = JSON.stringify(payload, "", true)
	var expected_hash: String = (canonical_payload + INTEGRITY_SALT).sha256_text()
	if expected_hash != String(envelope["checksum_sha256"]):
		push_warning("SaveManager: Checksum mismatch in %s" % path)
		return {}
	return payload


func _migrate_if_needed(state: Dictionary) -> Dictionary:
	var ver: int = int(state.get("save_version", 1))
	if ver < SAVE_VERSION:
		state["save_version"] = SAVE_VERSION
	return state
