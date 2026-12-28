class_name LPGManager
extends RefCounted
## Connects directly to Phase 4 CookingManager.stove (11kg Gasul LPG cylinder).
## Tracks actual burner LPG usage, remaining cooking time estimate, refill cost & purchase history.

const MAX_LPG_GRAMS: float = 11000.0

var refill_cost_centavos: int = 95000 # ₱950.00
var refill_history: Array[Dictionary] = []
var daily_consumed_grams: float = 0.0


func load_defaults(rates: Dictionary) -> void:
	refill_cost_centavos = int(rates.get("lpg_refill_11kg_centavos", 95000))
	refill_history.clear()
	daily_consumed_grams = 0.0


func get_remaining_grams() -> float:
	if CookingManager != null and CookingManager.stove != null:
		return CookingManager.stove.lpg_grams_remaining
	return MAX_LPG_GRAMS


func get_total_consumed_grams() -> float:
	if CookingManager != null and CookingManager.stove != null:
		return CookingManager.stove.total_lpg_consumed_grams
	return 0.0


func get_ratio() -> float:
	return clampf(get_remaining_grams() / MAX_LPG_GRAMS, 0.0, 1.0)


func is_low() -> bool:
	return get_ratio() <= 0.20


func get_estimated_remaining_minutes() -> float:
	# Medium flame consumes ~3.5 g/s in game-balanced cooking time -> estimate minutes left
	return get_remaining_grams() / (3.5 * 60.0)


func get_daily_lpg_expense_centavos() -> int:
	# Pro-rated cost of LPG consumed today based on 11kg tank refill price
	return int(round((daily_consumed_grams / MAX_LPG_GRAMS) * float(refill_cost_centavos)))


func record_refill(business_day: int) -> Dictionary:
	if CookingManager == null or CookingManager.stove == null:
		return {"ok": false, "error": "NO_STOVE"}
	if not EconomyManager.record_expense(&"lpg", refill_cost_centavos):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}
	CookingManager.stove.lpg_grams_remaining = MAX_LPG_GRAMS
	CookingManager.stove.lpg_level_changed.emit(MAX_LPG_GRAMS, MAX_LPG_GRAMS)
	var rec: Dictionary = {
		"day": business_day,
		"cost_centavos": refill_cost_centavos,
		"grams_refilled": MAX_LPG_GRAMS,
	}
	refill_history.append(rec)
	return {"ok": true, "record": rec}


func serialize_state() -> Dictionary:
	return {
		"remaining_grams": get_remaining_grams(),
		"daily_consumed_grams": daily_consumed_grams,
		"refill_history": refill_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	if CookingManager != null and CookingManager.stove != null and raw.has("remaining_grams"):
		CookingManager.stove.lpg_grams_remaining = clampf(float(raw["remaining_grams"]), 0.0, MAX_LPG_GRAMS)
	daily_consumed_grams = maxf(0.0, float(raw.get("daily_consumed_grams", 0.0)))
	refill_history.clear()
	for r: Variant in raw.get("refill_history", []):
		if r is Dictionary:
			refill_history.append(r)
