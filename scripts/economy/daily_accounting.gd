class_name DailyAccountingManager
extends RefCounted
## Computes real daily financial & cash drawer reconciliation summaries from saved TransactionManager records.
## Never alters actual drawer balances to hide discrepancies; reports exact shortage or overage.

var current_business_day: int = 1
var closed_day_reports: Array[Dictionary] = []


func build_daily_summary(tx_mgr: TransactionManager, drawer: CashDrawerController) -> Dictionary:
	var cash_sales: int = 0
	var digital_sales: int = 0
	var cash_refunds: int = 0
	var digital_refunds: int = 0
	var completed_count: int = 0
	var cancelled_count: int = 0
	var failed_count: int = 0

	for tx: Dictionary in tx_mgr.transactions:
		if int(tx.get("business_day", current_business_day)) != current_business_day:
			continue
		var st: String = String(tx.get("status", ""))
		var amt: int = int(tx.get("amount_due_centavos", 0))
		var is_cash: bool = String(tx.get("payment_method", "cash")) == "cash"
		if st == "COMPLETED":
			completed_count += 1
			if is_cash:
				cash_sales += amt
			else:
				digital_sales += amt
		elif st == "REFUNDED":
			if is_cash:
				cash_refunds += amt
			else:
				digital_refunds += amt
		elif st == "CANCELLED":
			cancelled_count += 1
		elif st == "FAILED":
			failed_count += 1

	var total_sales: int = cash_sales + digital_sales
	var total_refunds: int = cash_refunds + digital_refunds
	var avg_order: int = int(round(float(total_sales) / float(completed_count))) if completed_count > 0 else 0
	var opening_cash: int = drawer.opening_balance_centavos
	var expected_drawer: int = opening_cash + cash_sales - cash_refunds
	var actual_drawer: int = drawer.get_total_centavos()
	var discrepancy: int = actual_drawer - expected_drawer # 0 = balanced, < 0 = shortage, > 0 = overage

	return {
		"business_day": current_business_day,
		"completed_transactions": completed_count,
		"cancelled_transactions": cancelled_count,
		"failed_transactions": failed_count,
		"total_sales_centavos": total_sales,
		"cash_sales_centavos": cash_sales,
		"digital_sales_centavos": digital_sales,
		"cash_refunds_centavos": cash_refunds,
		"total_refunds_centavos": total_refunds,
		"average_order_centavos": avg_order,
		"opening_cash_centavos": opening_cash,
		"expected_drawer_centavos": expected_drawer,
		"actual_drawer_centavos": actual_drawer,
		"discrepancy_centavos": discrepancy,
		"reconciled": discrepancy == 0,
	}


func close_day_with_reconciliation(tx_mgr: TransactionManager, drawer: CashDrawerController, player_counted_centavos: int = -1) -> Dictionary:
	var summary: Dictionary = build_daily_summary(tx_mgr, drawer)
	if player_counted_centavos >= 0:
		summary["player_counted_centavos"] = player_counted_centavos
		summary["count_vs_expected_centavos"] = player_counted_centavos - int(summary["expected_drawer_centavos"])
	closed_day_reports.append(summary)
	current_business_day += 1
	drawer.opening_balance_centavos = drawer.get_total_centavos()
	return summary


func clear_all() -> void:
	current_business_day = 1
	closed_day_reports.clear()


func serialize_state() -> Dictionary:
	return {
		"current_business_day": current_business_day,
		"closed_day_reports": closed_day_reports.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	current_business_day = maxi(1, int(raw.get("current_business_day", 1)))
	closed_day_reports.clear()
	for r: Variant in raw.get("closed_day_reports", []):
		if r is Dictionary:
			closed_day_reports.append(r)
