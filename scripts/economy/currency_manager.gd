class_name CurrencyManager
extends RefCounted
## Data-driven Philippine Peso (PHP / ₱) denomination & payment method catalog.
## All monetary math uses integer centavos (1 PHP = 100 centavos) for zero floating-point drift.

const DENOM_PATH: String = "res://data/economy/currency_denominations.json"
const METHODS_PATH: String = "res://data/economy/payment_methods.json"

var denominations: Array[Dictionary] = []
var denom_by_id: Dictionary = {} # String -> Dictionary
var payment_methods: Array[Dictionary] = []
var method_by_id: Dictionary = {} # String -> Dictionary


func _init() -> void:
	load_catalogs()


func load_catalogs() -> void:
	denominations.clear()
	denom_by_id.clear()
	if FileAccess.file_exists(DENOM_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DENOM_PATH))
		if parsed is Dictionary:
			for d: Variant in (parsed as Dictionary).get("denominations", []):
				if d is Dictionary:
					denominations.append(d)
					denom_by_id[String(d["id"])] = d

	payment_methods.clear()
	method_by_id.clear()
	if FileAccess.file_exists(METHODS_PATH):
		var mparsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(METHODS_PATH))
		if mparsed is Dictionary:
			for m: Variant in (mparsed as Dictionary).get("payment_methods", []):
				if m is Dictionary:
					payment_methods.append(m)
					method_by_id[String(m["id"])] = m


func get_denomination(denom_id: String) -> Dictionary:
	return denom_by_id.get(denom_id, {})


func get_denomination_value(denom_id: String) -> int:
	return int(denom_by_id.get(denom_id, {}).get("value_centavos", 0))


func get_payment_method(method_id: String) -> Dictionary:
	return method_by_id.get(method_id, {})


func sum_packet_centavos(packet_by_id: Dictionary) -> int:
	var total: int = 0
	for denom_id: Variant in packet_by_id.keys():
		var qty: int = int(packet_by_id[denom_id])
		if qty > 0:
			total += get_denomination_value(String(denom_id)) * qty
	return total


func format_packet_summary(packet_by_id: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for d: Dictionary in denominations:
		var did: String = String(d["id"])
		var qty: int = int(packet_by_id.get(did, 0))
		if qty > 0:
			parts.append("%dx %s" % [qty, String(d["label"])])
	return ", ".join(parts) if not parts.is_empty() else "None"


## Generates a realistic valid customer cash payment packet (>= amount_due_centavos).
## pattern: "exact", "larger_bill", "mixed", or "auto"
func generate_customer_cash_tender(amount_due_centavos: int, pattern: String = "auto", seed_hint: int = 1) -> Dictionary:
	if amount_due_centavos <= 0:
		return {}
	var chosen_pattern: String = pattern
	if chosen_pattern == "auto":
		var mod_val: int = absi(seed_hint) % 3
		chosen_pattern = "larger_bill" if mod_val == 0 else ("mixed" if mod_val == 1 else "exact")

	if chosen_pattern == "exact":
		return decompose_greedy_by_id(amount_due_centavos)

	if chosen_pattern == "larger_bill":
		# Pick the smallest standard bill >= amount_due (e.g. ₱120 -> ₱200 or ₱500)
		var bill_order: Array[String] = ["bill_50", "bill_100", "bill_200", "bill_500", "bill_1000"]
		for bid: String in bill_order:
			var val: int = get_denomination_value(bid)
			if val > amount_due_centavos:
				# Sometimes use ₱500 for ₱100-₱250 orders to give rewarding change gameplay
				if bid == "bill_200" and amount_due_centavos >= 10000 and (seed_hint % 2 == 0):
					return {"bill_500": 1}
				return {bid: 1}
		return decompose_greedy_by_id(((amount_due_centavos / 100000) + 1) * 100000)

	# "mixed": round up to next ₱50 or ₱100 + coins if applicable
	var step: int = 5000 if amount_due_centavos <= 20000 else 10000
	var rounded_up: int = ((amount_due_centavos + step - 1) / step) * step
	if rounded_up == amount_due_centavos:
		rounded_up += 5000
	return decompose_greedy_by_id(rounded_up)


func decompose_greedy_by_id(target_centavos: int, available_counts: Dictionary = {}) -> Dictionary:
	var remaining: int = target_centavos
	var out: Dictionary = {}
	var constrained: bool = not available_counts.is_empty()
	for d: Dictionary in denominations:
		var did: String = String(d["id"])
		var val: int = int(d["value_centavos"])
		if val <= 0 or remaining < val:
			continue
		var need: int = remaining / val
		var take: int = need
		if constrained:
			take = mini(need, maxi(0, int(available_counts.get(did, 0))))
		if take > 0:
			out[did] = take
			remaining -= take * val
	return out
