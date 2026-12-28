class_name CustomerOrderTicket
extends RefCounted
## Active customer order state tracking patience decay, requested ulam/kanin items, and satisfaction.

var ticket_id: String = ""
var customer_id: StringName = &""
var queue_slot: int = 0
var ordered_items: Array[Dictionary] = [] # [{"recipe_id": StringName, "qty": int, "unit_price_centavos": int}]
var total_due_centavos: int = 0
var max_patience_sec: float = 45.0
var remaining_patience_sec: float = 45.0
var dialogue_line: String = ""


func get_patience_ratio() -> float:
	if max_patience_sec <= 0.0:
		return 0.0
	return clampf(remaining_patience_sec / max_patience_sec, 0.0, 1.0)


func compute_satisfaction_score(food_quality_norm: float, exact_change_given: bool) -> float:
	var speed_bonus: float = get_patience_ratio() * 0.35
	var food_weight: float = clampf(food_quality_norm, 0.0, 1.0) * 0.50
	var service_weight: float = 0.15 if exact_change_given else 0.0
	return clampf(speed_bonus + food_weight + service_weight, 0.0, 1.0)
