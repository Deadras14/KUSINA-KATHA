class_name CookingQuality
extends RefCounted
## Evaluates 0-100 Filipino dish quality across freshness, quantities, prep, sequence, heat, timing, and plating.

static func evaluate_dish(metrics: Dictionary) -> Dictionary:
	var done_state: int = int(metrics.get("done_state", CookingTimer.DoneState.PROPERLY_COOKED))
	var freshness_norm: float = clampf(float(metrics.get("freshness_norm", 1.0)), 0.0, 1.0)
	var quantity_norm: float = clampf(float(metrics.get("quantity_norm", 1.0)), 0.0, 1.0)
	var prep_norm: float = clampf(float(metrics.get("prep_norm", 1.0)), 0.0, 1.0)
	var sequence_norm: float = clampf(float(metrics.get("sequence_norm", 1.0)), 0.0, 1.0)
	var heat_norm: float = clampf(float(metrics.get("heat_norm", 1.0)), 0.0, 1.0)
	var timing_norm: float = clampf(float(metrics.get("timing_norm", 1.0)), 0.0, 1.0)
	var plating_norm: float = clampf(float(metrics.get("plating_norm", 1.0)), 0.0, 1.0)

	var score: float = (
		(freshness_norm * 15.0)
		+ (quantity_norm * 15.0)
		+ (prep_norm * 15.0)
		+ (sequence_norm * 15.0)
		+ (heat_norm * 15.0)
		+ (timing_norm * 15.0)
		+ (plating_norm * 10.0)
	)

	var sellable: bool = true
	if done_state == CookingTimer.DoneState.BURNED:
		score = minf(score, 22.0)
		sellable = false
	elif done_state == CookingTimer.DoneState.RAW or done_state == CookingTimer.DoneState.UNDERCOOKED:
		score = minf(score, 35.0)
		sellable = false
	elif done_state == CookingTimer.DoneState.OVERCOOKED:
		score = minf(score, 62.0)

	var final_score: int = clampi(int(round(score)), 0, 100)
	var grade: String = "Poor"
	if final_score >= 92:
		grade = "Perfect"
	elif final_score >= 78:
		grade = "Excellent"
	elif final_score >= 60:
		grade = "Good"
	elif final_score >= 40:
		grade = "Average"

	return {
		"score": final_score,
		"grade": grade,
		"sellable": sellable,
		"breakdown": {
			"freshness": int(round(freshness_norm * 15.0)),
			"quantities": int(round(quantity_norm * 15.0)),
			"preparation": int(round(prep_norm * 15.0)),
			"sequence": int(round(sequence_norm * 15.0)),
			"heat": int(round(heat_norm * 15.0)),
			"timing": int(round(timing_norm * 15.0)),
			"plating": int(round(plating_norm * 10.0)),
		},
	}
