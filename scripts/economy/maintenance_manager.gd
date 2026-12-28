class_name MaintenanceManager
extends RefCounted
## Tracks Karinderya equipment condition (0..100%), usage-based wear, repair costs,
## and gameplay impact (e.g. broken refrigerator or stove).

var equipment: Dictionary = {} # id -> Dictionary
var repair_history: Array[Dictionary] = []


func load_defaults(cfg: Dictionary) -> void:
	equipment.clear()
	repair_history.clear()
	for eq: Variant in cfg.get("equipment", []):
		if eq is Dictionary:
			equipment[String(eq["id"])] = (eq as Dictionary).duplicate(true)


func apply_wear(equipment_id: String, amount: float, difficulty_mult: float = 1.0) -> void:
	if not equipment.has(equipment_id) or amount <= 0.0:
		return
	var cur: float = float(equipment[equipment_id].get("condition", 100.0))
	equipment[equipment_id]["condition"] = clampf(cur - (amount * difficulty_mult), 0.0, 100.0)


func apply_daily_wear(difficulty_mult: float = 1.0) -> void:
	for eid: String in equipment.keys():
		var wear: float = float(equipment[eid].get("wear_per_day", 0.0))
		if wear > 0.0:
			apply_wear(eid, wear, difficulty_mult)


func get_condition(equipment_id: String) -> float:
	return float(equipment.get(equipment_id, {}).get("condition", 100.0))


func is_broken(equipment_id: String) -> bool:
	return get_condition(equipment_id) <= 5.0


func get_condition_label(equipment_id: String) -> String:
	var c: float = get_condition(equipment_id)
	if c >= 85.0: return "Excellent"
	if c >= 65.0: return "Good"
	if c >= 40.0: return "Needs Maintenance"
	if c > 5.0: return "Poor"
	return "Broken"


func get_repair_cost_centavos(equipment_id: String) -> int:
	if not equipment.has(equipment_id):
		return 0
	var c: float = get_condition(equipment_id)
	if c >= 99.5:
		return 0
	var missing_ratio: float = (100.0 - c) / 100.0
	var full_cost: int = int(equipment[equipment_id].get("full_repair_cost_centavos", 80000))
	return maxi(1000, int(round(missing_ratio * float(full_cost))))


func repair_equipment(equipment_id: String, business_day: int) -> Dictionary:
	if not equipment.has(equipment_id):
		return {"ok": false, "error": "UNKNOWN_EQUIPMENT"}
	var cost: int = get_repair_cost_centavos(equipment_id)
	if cost <= 0:
		return {"ok": false, "error": "ALREADY_EXCELLENT"}
	if not EconomyManager.record_expense(&"maintenance", cost):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}
	equipment[equipment_id]["condition"] = 100.0
	var rec: Dictionary = {"equipment_id": equipment_id, "name": String(equipment[equipment_id]["name"]), "cost_centavos": cost, "day": business_day}
	repair_history.append(rec)
	return {"ok": true, "record": rec}


func serialize_state() -> Dictionary:
	return {
		"equipment": equipment.duplicate(true),
		"repair_history": repair_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	if raw.has("equipment") and raw["equipment"] is Dictionary:
		equipment = (raw["equipment"] as Dictionary).duplicate(true)
	repair_history.clear()
	for r: Variant in raw.get("repair_history", []):
		if r is Dictionary:
			repair_history.append(r)
