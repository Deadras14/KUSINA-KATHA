class_name CashDrawerState
extends RefCounted
## Manages physical Philippine Peso coins & bills inside the karinderya cash register (kaha).

var counts_by_denomination: Dictionary = {}
var next_receipt_number: int = 1


func _init() -> void:
	reset_to_opening_float()


## Standard morning karinderya kaha opening float (panukli): ₱1,500 total across coins and small bills.
func reset_to_opening_float() -> void:
	counts_by_denomination = {
		100000: 0,  # ₱1,000 x 0
		50000: 0,   # ₱500 x 0
		20000: 1,   # ₱200 x 1 = ₱200
		10000: 4,   # ₱100 x 4 = ₱400
		5000: 8,    # ₱50 x 8  = ₱400
		2000: 15,   # ₱20 x 15 = ₱300
		1000: 10,   # ₱10 x 10 = ₱100
		500: 14,    # ₱5 x 14  = ₱70
		100: 30,    # ₱1 x 30  = ₱30
	}


func get_total_drawer_centavos() -> int:
	return PesoMoney.sum_denominations(counts_by_denomination)


func settle_cash_transaction(order_id: String, amount_due_centavos: int, tendered_packet: Dictionary, line_items: Array = []) -> Dictionary:
	var tendered_centavos: int = PesoMoney.sum_denominations(tendered_packet)
	var change_due: int = PesoMoney.calculate_change_centavos(amount_due_centavos, tendered_centavos)
	if change_due < 0:
		return {"ok": false, "error": "INSUFFICIENT_TENDER", "shortfall_centavos": amount_due_centavos - tendered_centavos}

	# Temporarily add tendered bills/coins to drawer before dispensing change
	var working_drawer: Dictionary = counts_by_denomination.duplicate()
	for denom_key: Variant in tendered_packet.keys():
		var d: int = int(denom_key)
		working_drawer[d] = int(working_drawer.get(d, 0)) + int(tendered_packet[denom_key])

	var change_plan: Dictionary = PesoMoney.compute_change_breakdown(change_due, working_drawer)
	if not bool(change_plan.get("exact", false)):
		return {"ok": false, "error": "INSUFFICIENT_CHANGE_IN_DRAWER", "unfulfilled_centavos": change_plan.get("unfulfilled_centavos", 0)}

	var change_denoms: Dictionary = change_plan["denominations"]
	for denom_key: Variant in change_denoms.keys():
		var d: int = int(denom_key)
		working_drawer[d] = int(working_drawer.get(d, 0)) - int(change_denoms[denom_key])

	counts_by_denomination = working_drawer
	var receipt: Dictionary = {
		"ok": true,
		"receipt_no": "KK-%05d" % next_receipt_number,
		"order_id": order_id,
		"items": line_items,
		"amount_due_centavos": amount_due_centavos,
		"tendered_centavos": tendered_centavos,
		"change_centavos": change_due,
		"change_breakdown": change_denoms,
		"amount_due_formatted": PesoMoney.format_php(amount_due_centavos, true),
		"tendered_formatted": PesoMoney.format_php(tendered_centavos, true),
		"change_formatted": PesoMoney.format_php(change_due, true),
		"timestamp_unix": int(Time.get_unix_time_from_system()),
	}
	next_receipt_number += 1
	return receipt
