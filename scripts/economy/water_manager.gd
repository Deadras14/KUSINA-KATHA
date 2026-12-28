class_name WaterManager
extends RefCounted
## Tracks actual Karinderya water usage linked strictly to performed washing & cleaning activities.
## 1 cubic meter (m³) = 1,000 liters.

var tariff_centavos_per_m3: int = 4500 # ₱45.00 / m³ default
var action_liters: Dictionary = {}
var daily_liters: float = 0.0
var period_liters: float = 0.0
var total_liters: float = 0.0
var water_supply_active: bool = true
var usage_log: Array[Dictionary] = []


func load_defaults(rates: Dictionary) -> void:
	tariff_centavos_per_m3 = int(rates.get("water_tariff_centavos_per_cubic_meter", 4500))
	action_liters = (rates.get("water_actions_liters", {
		"handwashing": 2.5,
		"vegetable_washing": 8.0,
		"meat_washing": 10.0,
		"dishwashing": 15.0,
		"floor_cleaning": 20.0,
		"general_cleaning": 12.0,
	}) as Dictionary).duplicate(true)
	daily_liters = 0.0
	period_liters = 0.0
	total_liters = 0.0
	water_supply_active = true
	usage_log.clear()


func record_activity(action_id: String, count: int = 1) -> Dictionary:
	if not water_supply_active:
		return {"ok": false, "error": "WATER_SUPPLY_SUSPENDED", "liters_used": 0.0}
	if count <= 0 or not action_liters.has(action_id):
		return {"ok": false, "error": "UNKNOWN_WATER_ACTION", "liters_used": 0.0}
	var liters: float = float(action_liters[action_id]) * float(count)
	daily_liters += liters
	period_liters += liters
	total_liters += liters
	usage_log.append({"action": action_id, "liters": liters})
	return {"ok": true, "liters_used": liters}


func calculate_cost_centavos(liters: float, difficulty_mult: float = 1.0) -> int:
	if liters <= 0.0:
		return 0
	var cubic_meters: float = liters / 1000.0
	return int(round(cubic_meters * float(tariff_centavos_per_m3) * difficulty_mult))


func get_daily_cost_centavos(difficulty_mult: float = 1.0) -> int:
	return calculate_cost_centavos(daily_liters, difficulty_mult)


func get_period_cost_centavos(difficulty_mult: float = 1.0) -> int:
	return calculate_cost_centavos(period_liters, difficulty_mult)


func reset_daily_meter() -> void:
	daily_liters = 0.0


func serialize_state() -> Dictionary:
	return {
		"daily_liters": daily_liters,
		"period_liters": period_liters,
		"total_liters": total_liters,
		"water_supply_active": water_supply_active,
	}


func deserialize_state(raw: Dictionary) -> void:
	daily_liters = maxf(0.0, float(raw.get("daily_liters", 0.0)))
	period_liters = maxf(0.0, float(raw.get("period_liters", 0.0)))
	total_liters = maxf(0.0, float(raw.get("total_liters", 0.0)))
	water_supply_active = bool(raw.get("water_supply_active", true))
