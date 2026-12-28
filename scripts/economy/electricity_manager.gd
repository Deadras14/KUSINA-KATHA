class_name ElectricityManager
extends RefCounted
## Simulates Karinderya appliance electricity usage using exact kWh formula:
## Energy (kWh) = Power (W) * Operating Hours / 1000
## Cost (centavos) = round(Energy_kWh * tariff_centavos_per_kwh * difficulty_multiplier)

var appliances: Dictionary = {} # id -> Dictionary
var tariff_centavos_per_kwh: int = 1200 # ₱12.00 / kWh default
var daily_kwh: float = 0.0
var period_kwh: float = 0.0
var total_kwh: float = 0.0
var billed_periods: Dictionary = {} # period_key -> bool


func load_defaults(rates: Dictionary, appliance_cfg: Dictionary) -> void:
	tariff_centavos_per_kwh = int(rates.get("electricity_tariff_centavos_per_kwh", 1200))
	appliances.clear()
	for a: Variant in appliance_cfg.get("appliances", []):
		if a is Dictionary:
			var copy: Dictionary = (a as Dictionary).duplicate(true)
			copy["is_on"] = bool(copy.get("default_on", false))
			copy["upgraded"] = false
			copy["operating_hours"] = 0.0
			copy["kwh_used"] = 0.0
			appliances[String(copy["id"])] = copy
	daily_kwh = 0.0
	period_kwh = 0.0
	total_kwh = 0.0
	billed_periods.clear()


func set_appliance_on(appliance_id: String, enabled: bool) -> bool:
	if not appliances.has(appliance_id):
		return false
	appliances[appliance_id]["is_on"] = enabled
	return true


func is_appliance_on(appliance_id: String) -> bool:
	return bool(appliances.get(appliance_id, {}).get("is_on", false))


func get_active_watts(appliance_id: String) -> float:
	var a: Dictionary = appliances.get(appliance_id, {})
	if a.is_empty() or not bool(a.get("is_on", false)):
		return 0.0
	return float(a.get("upgrade_watts", a.get("watts", 0.0))) if bool(a.get("upgraded", false)) else float(a.get("watts", 0.0))


func advance_sim_hours(hours: float) -> float:
	if hours <= 0.0:
		return 0.0
	var kwh_added: float = 0.0
	for aid: String in appliances.keys():
		var w: float = get_active_watts(aid)
		if w <= 0.0:
			continue
		var kwh: float = (w * hours) / 1000.0
		appliances[aid]["operating_hours"] = float(appliances[aid].get("operating_hours", 0.0)) + hours
		appliances[aid]["kwh_used"] = float(appliances[aid].get("kwh_used", 0.0)) + kwh
		kwh_added += kwh
	daily_kwh += kwh_added
	period_kwh += kwh_added
	total_kwh += kwh_added
	return kwh_added


func calculate_cost_centavos(kwh: float, difficulty_mult: float = 1.0) -> int:
	if kwh <= 0.0:
		return 0
	return int(round(kwh * float(tariff_centavos_per_kwh) * difficulty_mult))


func get_daily_cost_centavos(difficulty_mult: float = 1.0) -> int:
	return calculate_cost_centavos(daily_kwh, difficulty_mult)


func get_period_cost_centavos(difficulty_mult: float = 1.0) -> int:
	return calculate_cost_centavos(period_kwh, difficulty_mult)


func upgrade_appliance(appliance_id: String) -> Dictionary:
	if not appliances.has(appliance_id):
		return {"ok": false, "error": "UNKNOWN_APPLIANCE"}
	var a: Dictionary = appliances[appliance_id]
	if bool(a.get("upgraded", false)):
		return {"ok": false, "error": "ALREADY_UPGRADED"}
	var cost: int = int(a.get("upgrade_cost_centavos", 100000))
	return {"ok": true, "cost_centavos": cost, "name": String(a.get("upgrade_name", a["name"]))}


func mark_appliance_upgraded(appliance_id: String) -> void:
	if appliances.has(appliance_id):
		appliances[appliance_id]["upgraded"] = true


func reset_daily_meter() -> void:
	daily_kwh = 0.0


func serialize_state() -> Dictionary:
	return {
		"appliances": appliances.duplicate(true),
		"daily_kwh": daily_kwh,
		"period_kwh": period_kwh,
		"total_kwh": total_kwh,
		"billed_periods": billed_periods.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	if raw.has("appliances") and raw["appliances"] is Dictionary:
		appliances = (raw["appliances"] as Dictionary).duplicate(true)
	daily_kwh = maxf(0.0, float(raw.get("daily_kwh", 0.0)))
	period_kwh = maxf(0.0, float(raw.get("period_kwh", 0.0)))
	total_kwh = maxf(0.0, float(raw.get("total_kwh", 0.0)))
	billed_periods = (raw.get("billed_periods", {}) as Dictionary).duplicate(true)
