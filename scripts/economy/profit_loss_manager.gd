class_name ProfitLossManager
extends RefCounted
## Computes Daily, Weekly, and Monthly Profit & Loss (P&L) statements strictly from real in-game records.
## Separates Revenue (Cash + Digital), Cost of Goods Sold (consumed ingredients — never double-counted with stock purchases),
## Operating Expenses (Electricity, Water, LPG, Rent allocation, Payroll, Maintenance, Supplies), and Net Operating Profit.

var daily_reports: Array[Dictionary] = []


func build_daily_report(
	business_day: int,
	cash_sales_centavos: int,
	digital_sales_centavos: int,
	cogs_consumed_centavos: int,
	electricity_centavos: int,
	water_centavos: int,
	lpg_centavos: int,
	rent_allocation_centavos: int,
	payroll_centavos: int,
	maintenance_centavos: int,
	supplies_centavos: int
) -> Dictionary:
	var revenue: int = cash_sales_centavos + digital_sales_centavos
	var gross_profit: int = revenue - cogs_consumed_centavos
	var total_opex: int = electricity_centavos + water_centavos + lpg_centavos + rent_allocation_centavos + payroll_centavos + maintenance_centavos + supplies_centavos
	var net_profit: int = gross_profit - total_opex

	var expense_map: Dictionary = {
		"Electricity": electricity_centavos,
		"Water": water_centavos,
		"LPG": lpg_centavos,
		"Rent Allocation": rent_allocation_centavos,
		"Payroll": payroll_centavos,
		"Maintenance": maintenance_centavos,
		"Supplies": supplies_centavos,
	}
	var highest_cat: String = "None"
	var highest_val: int = 0
	for k: String in expense_map.keys():
		if int(expense_map[k]) > highest_val:
			highest_val = int(expense_map[k])
			highest_cat = k

	return {
		"period_type": "DAILY",
		"business_day": business_day,
		"cash_sales_centavos": cash_sales_centavos,
		"digital_sales_centavos": digital_sales_centavos,
		"revenue_centavos": revenue,
		"cogs_centavos": cogs_consumed_centavos,
		"gross_profit_centavos": gross_profit,
		"electricity_centavos": electricity_centavos,
		"water_centavos": water_centavos,
		"lpg_centavos": lpg_centavos,
		"rent_allocation_centavos": rent_allocation_centavos,
		"payroll_centavos": payroll_centavos,
		"maintenance_centavos": maintenance_centavos,
		"supplies_centavos": supplies_centavos,
		"total_opex_centavos": total_opex,
		"net_profit_centavos": net_profit,
		"profitable": net_profit >= 0,
		"highest_expense_category": highest_cat,
	}


func archive_daily_report(report: Dictionary) -> void:
	# Replace if same day already archived (prevents duplicate daily reports)
	var day_num: int = int(report.get("business_day", 1))
	for i: int in range(daily_reports.size()):
		if int(daily_reports[i].get("business_day", -1)) == day_num:
			daily_reports[i] = report.duplicate(true)
			return
	daily_reports.append(report.duplicate(true))


func build_rollup_report(period_type: String, last_n_days: int, current_live_daily: Dictionary = {}) -> Dictionary:
	var combined: Array[Dictionary] = daily_reports.duplicate()
	if not current_live_daily.is_empty():
		var cur_d: int = int(current_live_daily.get("business_day", -1))
		var already: bool = false
		for r: Dictionary in combined:
			if int(r.get("business_day", -2)) == cur_d:
				already = true
				break
		if not already:
			combined.append(current_live_daily)

	var start_idx: int = maxi(0, combined.size() - last_n_days)
	var rev: int = 0
	var cogs: int = 0
	var opex: int = 0
	var elec: int = 0
	var wat: int = 0
	var lpg: int = 0
	var rent: int = 0
	var pay: int = 0
	var maint: int = 0
	var supp: int = 0
	for i: int in range(start_idx, combined.size()):
		var r: Dictionary = combined[i]
		rev += int(r.get("revenue_centavos", 0))
		cogs += int(r.get("cogs_centavos", 0))
		opex += int(r.get("total_opex_centavos", 0))
		elec += int(r.get("electricity_centavos", 0))
		wat += int(r.get("water_centavos", 0))
		lpg += int(r.get("lpg_centavos", 0))
		rent += int(r.get("rent_allocation_centavos", 0))
		pay += int(r.get("payroll_centavos", 0))
		maint += int(r.get("maintenance_centavos", 0))
		supp += int(r.get("supplies_centavos", 0))

	var gross: int = rev - cogs
	var net: int = gross - opex
	return {
		"period_type": period_type,
		"days_included": combined.size() - start_idx,
		"revenue_centavos": rev,
		"cogs_centavos": cogs,
		"gross_profit_centavos": gross,
		"electricity_centavos": elec,
		"water_centavos": wat,
		"lpg_centavos": lpg,
		"rent_allocation_centavos": rent,
		"payroll_centavos": pay,
		"maintenance_centavos": maint,
		"supplies_centavos": supp,
		"total_opex_centavos": opex,
		"net_profit_centavos": net,
		"profitable": net >= 0,
	}


func clear_all() -> void:
	daily_reports.clear()


func serialize_state() -> Dictionary:
	return {"daily_reports": daily_reports.duplicate(true)}


func deserialize_state(raw: Dictionary) -> void:
	daily_reports.clear()
	for r: Variant in raw.get("daily_reports", []):
		if r is Dictionary:
			daily_reports.append(r)
