extends Node
## Coordinates player Peso wallet, physical cash drawer (kaha), and daily profit/loss ledger.

var wallet_centavos: int = 250000 # ₱2,500 initial puhunan
var cash_drawer: CashDrawerState = CashDrawerState.new()
var active_ledger: DailyLedger = DailyLedger.new()


func add_revenue(amount_centavos: int, reason: String = "food_sale") -> void:
	wallet_centavos += amount_centavos
	active_ledger.gross_food_revenue_centavos += amount_centavos
	EventBus.wallet_balance_changed.emit(wallet_centavos, amount_centavos, reason)


func record_expense(category: StringName, amount_centavos: int) -> bool:
	if amount_centavos < 0 or wallet_centavos < amount_centavos:
		return false
	wallet_centavos -= amount_centavos
	match category:
		&"ingredients":
			active_ledger.ingredient_purchases_centavos += amount_centavos
		&"electricity":
			active_ledger.electricity_centavos += amount_centavos
		&"lpg":
			active_ledger.lpg_gas_centavos += amount_centavos
		&"water":
			active_ledger.water_centavos += amount_centavos
		&"rent":
			active_ledger.stall_rent_centavos += amount_centavos
		&"salaries":
			active_ledger.employee_salaries_centavos += amount_centavos
		&"maintenance":
			active_ledger.maintenance_centavos += amount_centavos
	EventBus.expense_recorded.emit(category, amount_centavos)
	EventBus.wallet_balance_changed.emit(wallet_centavos, -amount_centavos, String(category))
	return true


func close_business_day() -> Dictionary:
	var summary: Dictionary = active_ledger.to_summary_dict()
	EventBus.daily_report_generated.emit(active_ledger.day_number, summary)
	var next_day: int = active_ledger.day_number + 1
	active_ledger = DailyLedger.new()
	active_ledger.day_number = next_day
	return summary
