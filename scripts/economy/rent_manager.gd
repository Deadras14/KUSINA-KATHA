class_name RentManager
extends RefCounted
## Manages Karinderya monthly stall rent, unique billing periods (never double-charged),
## daily rent accrual allocation for P&L, grace period warnings, and payment history.

var monthly_rent_centavos: int = 1050000 # ₱10,500/month
var cycle_days: int = 30
var grace_days: int = 5
var paid_months: Dictionary = {} # month_index (String) -> Dictionary
var payment_history: Array[Dictionary] = []


func load_defaults(rates: Dictionary) -> void:
	monthly_rent_centavos = int(rates.get("monthly_rent_centavos", 1050000))
	cycle_days = maxi(1, int(rates.get("rent_cycle_days", 30)))
	grace_days = maxi(1, int(rates.get("rent_grace_days", 5)))
	paid_months.clear()
	payment_history.clear()


func get_month_for_day(business_day: int) -> int:
	return ((maxi(1, business_day) - 1) / cycle_days) + 1


func get_effective_monthly_rent(difficulty_mult: float = 1.0) -> int:
	return int(round(float(monthly_rent_centavos) * difficulty_mult))


func get_daily_rent_allocation_centavos(difficulty_mult: float = 1.0) -> int:
	return int(round(float(get_effective_monthly_rent(difficulty_mult)) / float(cycle_days)))


func is_month_paid(month_index: int) -> bool:
	return paid_months.has(str(month_index))


func get_outstanding_rent_centavos(business_day: int, difficulty_mult: float = 1.0) -> int:
	var cur_month: int = get_month_for_day(business_day)
	var owed: int = 0
	for m: int in range(1, cur_month + 1):
		if not is_month_paid(m):
			owed += get_effective_monthly_rent(difficulty_mult)
	return owed


func get_next_due_day(business_day: int) -> int:
	var cur_month: int = get_month_for_day(business_day)
	return cur_month * cycle_days


func mark_month_paid(month_index: int, amount_centavos: int, paid_on_day: int) -> Dictionary:
	var key: String = str(month_index)
	if paid_months.has(key):
		return {"ok": false, "error": "RENT_ALREADY_PAID_FOR_PERIOD"}
	var rec: Dictionary = {
		"month_index": month_index,
		"amount_centavos": amount_centavos,
		"paid_on_day": paid_on_day,
	}
	paid_months[key] = rec
	payment_history.append(rec)
	return {"ok": true, "record": rec}


func serialize_state() -> Dictionary:
	return {
		"monthly_rent_centavos": monthly_rent_centavos,
		"paid_months": paid_months.duplicate(true),
		"payment_history": payment_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	monthly_rent_centavos = maxi(0, int(raw.get("monthly_rent_centavos", 1050000)))
	paid_months = (raw.get("paid_months", {}) as Dictionary).duplicate(true)
	payment_history.clear()
	for r: Variant in raw.get("payment_history", []):
		if r is Dictionary:
			payment_history.append(r)
