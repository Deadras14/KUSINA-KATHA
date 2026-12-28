class_name ChangeCalculator
extends RefCounted
## Validates Philippine Peso change selection against required change & available cash drawer denominations.
## Supports BEGINNER (change amount + optional denomination hints), NORMAL, and ADVANCED difficulty modes.

enum Difficulty {
	BEGINNER = 0,
	NORMAL = 1,
	ADVANCED = 2,
}


static func compute_required_change(amount_due_centavos: int, amount_received_centavos: int) -> Dictionary:
	if amount_due_centavos < 0 or amount_received_centavos < 0:
		return {"valid_payment": false, "error": "NEGATIVE_AMOUNT", "required_change_centavos": 0, "shortfall_centavos": 0}
	if amount_received_centavos < amount_due_centavos:
		return {
			"valid_payment": false,
			"error": "INSUFFICIENT_PAYMENT",
			"required_change_centavos": 0,
			"shortfall_centavos": amount_due_centavos - amount_received_centavos,
		}
	return {
		"valid_payment": true,
		"error": "",
		"required_change_centavos": amount_received_centavos - amount_due_centavos,
		"shortfall_centavos": 0,
	}


static func validate_selected_change(
	currency: CurrencyManager,
	amount_due_centavos: int,
	amount_received_centavos: int,
	selected_change_by_id: Dictionary,
	available_drawer_after_tender: Dictionary
) -> Dictionary:
	var pay_check: Dictionary = compute_required_change(amount_due_centavos, amount_received_centavos)
	if not bool(pay_check["valid_payment"]):
		return {
			"ok": false,
			"error": String(pay_check["error"]),
			"message": "Payment is short by %s." % PesoMoney.format_php(int(pay_check["shortfall_centavos"]), true),
			"required_change_centavos": 0,
			"selected_change_centavos": 0,
			"difference_centavos": -int(pay_check["shortfall_centavos"]),
		}

	var required_change: int = int(pay_check["required_change_centavos"])
	var selected_total: int = 0

	# 1. Verify no negative quantities and drawer has enough of each selected denomination
	for denom_id: Variant in selected_change_by_id.keys():
		var did: String = String(denom_id)
		var qty: int = int(selected_change_by_id[denom_id])
		if qty < 0:
			return {
				"ok": false,
				"error": "NEGATIVE_DENOMINATION_QTY",
				"message": "Invalid negative quantity selected.",
				"required_change_centavos": required_change,
				"selected_change_centavos": selected_total,
				"difference_centavos": 0,
			}
		if qty == 0:
			continue
		var avail: int = int(available_drawer_after_tender.get(did, 0))
		if qty > avail:
			var label: String = String(currency.get_denomination(did).get("label", did))
			return {
				"ok": false,
				"error": "INSUFFICIENT_DRAWER_DENOMINATION",
				"message": "Not enough %s in drawer (have %d, selected %d)." % [label, avail, qty],
				"required_change_centavos": required_change,
				"selected_change_centavos": selected_total,
				"difference_centavos": 0,
				"short_denomination_id": did,
			}
		selected_total += currency.get_denomination_value(did) * qty

	# 2. Verify exact match with required change
	var diff: int = selected_total - required_change
	if diff < 0:
		return {
			"ok": false,
			"error": "CHANGE_SHORT",
			"message": "Change is short by %s." % PesoMoney.format_php(absi(diff), true),
			"required_change_centavos": required_change,
			"selected_change_centavos": selected_total,
			"difference_centavos": diff,
		}
	if diff > 0:
		return {
			"ok": false,
			"error": "CHANGE_EXCESS",
			"message": "Change exceeds required amount by %s." % PesoMoney.format_php(diff, true),
			"required_change_centavos": required_change,
			"selected_change_centavos": selected_total,
			"difference_centavos": diff,
		}

	return {
		"ok": true,
		"error": "",
		"message": "Exact change confirmed: %s" % PesoMoney.format_php(required_change, true),
		"required_change_centavos": required_change,
		"selected_change_centavos": selected_total,
		"difference_centavos": 0,
	}


static func suggest_change_hint(currency: CurrencyManager, required_change_centavos: int, available_drawer: Dictionary) -> Dictionary:
	if required_change_centavos <= 0:
		return {}
	return currency.decompose_greedy_by_id(required_change_centavos, available_drawer)
