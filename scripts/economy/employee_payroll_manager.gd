class_name EmployeePayrollManager
extends RefCounted
## Manages hired Karinderya staff wages, attendance, and payroll periods.
## Strictly includes ONLY hired employees (never charges for un-hired roles) and prevents duplicate payroll runs.

var hired_employees: Dictionary = {} # employee_id -> Dictionary
var paid_payroll_periods: Dictionary = {} # period_key -> Dictionary
var payroll_history: Array[Dictionary] = []


func clear_all() -> void:
	hired_employees.clear()
	paid_payroll_periods.clear()
	payroll_history.clear()


func hire_employee(emp_id: String, display_name: String, role: String, daily_wage_centavos: int) -> Dictionary:
	if emp_id.is_empty() or daily_wage_centavos < 0:
		return {"ok": false, "error": "INVALID_EMPLOYEE"}
	hired_employees[emp_id] = {
		"id": emp_id,
		"name": display_name,
		"role": role,
		"status": "ACTIVE",
		"daily_wage_centavos": daily_wage_centavos,
		"days_worked_in_period": 1,
	}
	return {"ok": true, "employee": hired_employees[emp_id]}


func dismiss_employee(emp_id: String) -> bool:
	return hired_employees.erase(emp_id)


func record_daily_attendance(emp_id: String, present: bool = true) -> void:
	if hired_employees.has(emp_id) and present:
		hired_employees[emp_id]["days_worked_in_period"] = int(hired_employees[emp_id].get("days_worked_in_period", 0)) + 1


func get_total_daily_payroll_centavos() -> int:
	var total: int = 0
	for eid: String in hired_employees.keys():
		var e: Dictionary = hired_employees[eid]
		if String(e.get("status", "ACTIVE")) == "ACTIVE":
			total += int(e.get("daily_wage_centavos", 0))
	return total


func get_period_payroll_due_centavos() -> int:
	var total: int = 0
	for eid: String in hired_employees.keys():
		var e: Dictionary = hired_employees[eid]
		if String(e.get("status", "ACTIVE")) == "ACTIVE":
			total += int(e.get("daily_wage_centavos", 0)) * maxi(1, int(e.get("days_worked_in_period", 1)))
	return total


func is_period_paid(period_key: String) -> bool:
	return paid_payroll_periods.has(period_key)


func mark_payroll_paid(period_key: String, amount_centavos: int, paid_on_day: int) -> Dictionary:
	if paid_payroll_periods.has(period_key):
		return {"ok": false, "error": "PAYROLL_ALREADY_PAID_FOR_PERIOD"}
	var rec: Dictionary = {
		"period_key": period_key,
		"amount_centavos": amount_centavos,
		"employee_count": hired_employees.size(),
		"paid_on_day": paid_on_day,
	}
	paid_payroll_periods[period_key] = rec
	payroll_history.append(rec)
	for eid: String in hired_employees.keys():
		hired_employees[eid]["days_worked_in_period"] = 0
	return {"ok": true, "record": rec}


func serialize_state() -> Dictionary:
	return {
		"hired_employees": hired_employees.duplicate(true),
		"paid_payroll_periods": paid_payroll_periods.duplicate(true),
		"payroll_history": payroll_history.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	hired_employees = (raw.get("hired_employees", {}) as Dictionary).duplicate(true)
	paid_payroll_periods = (raw.get("paid_payroll_periods", {}) as Dictionary).duplicate(true)
	payroll_history.clear()
	for r: Variant in raw.get("payroll_history", []):
		if r is Dictionary:
			payroll_history.append(r)
