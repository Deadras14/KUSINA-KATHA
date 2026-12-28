class_name DailyLedger
extends Resource
## Business simulation daily financial statement in integer centavos.
## Tracks karinderya revenue against operating expenses: Electricity, LPG, Water, Rent, Salaries, Ingredients, Maintenance.

@export var day_number: int = 1
@export var gross_food_revenue_centavos: int = 0
@export var beverage_revenue_centavos: int = 0
@export var tips_or_bonus_centavos: int = 0

@export var ingredient_purchases_centavos: int = 0
@export var electricity_centavos: int = 18000     # ₱180/day baseline (fridge, lights, fan)
@export var lpg_gas_centavos: int = 14500         # ₱145/day baseline (11kg LPG tank amortized)
@export var water_centavos: int = 5500            # ₱55/day baseline (washing & cooking)
@export var stall_rent_centavos: int = 35000      # ₱350/day neighborhood stall rent
@export var employee_salaries_centavos: int = 0
@export var maintenance_centavos: int = 2500      # ₱25/day equipment wear


func get_total_revenue_centavos() -> int:
	return gross_food_revenue_centavos + beverage_revenue_centavos + tips_or_bonus_centavos


func get_total_expenses_centavos() -> int:
	return (
		ingredient_purchases_centavos
		+ electricity_centavos
		+ lpg_gas_centavos
		+ water_centavos
		+ stall_rent_centavos
		+ employee_salaries_centavos
		+ maintenance_centavos
	)


func get_net_profit_centavos() -> int:
	return get_total_revenue_centavos() - get_total_expenses_centavos()


func to_summary_dict() -> Dictionary:
	var rev: int = get_total_revenue_centavos()
	var exp: int = get_total_expenses_centavos()
	var net: int = rev - exp
	return {
		"day_number": day_number,
		"revenue_centavos": rev,
		"expenses_centavos": exp,
		"net_profit_centavos": net,
		"profitable": net >= 0,
		"revenue_formatted": PesoMoney.format_php(rev, true),
		"expenses_formatted": PesoMoney.format_php(exp, true),
		"net_profit_formatted": PesoMoney.format_php(net, true),
		"breakdown_centavos": {
			"ingredients": ingredient_purchases_centavos,
			"electricity": electricity_centavos,
			"lpg": lpg_gas_centavos,
			"water": water_centavos,
			"rent": stall_rent_centavos,
			"salaries": employee_salaries_centavos,
			"maintenance": maintenance_centavos,
		},
	}
