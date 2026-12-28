class_name PesoMoney
extends RefCounted
## Decimal-safe Philippine Peso (PHP / ₱) monetary math using integer centavos (1 PHP = 100 centavos).
## Supports all official karinderya cash denominations: ₱1, ₱5, ₱10, ₱20, ₱50, ₱100, ₱200, ₱500, ₱1,000.

const CENTAVOS_PER_PESO: int = 100

## Official Philippine Peso denominations in centavos (descending order for change calculation).
const DENOMINATIONS_CENTAVOS: PackedInt64Array = [
	100000, # ₱1,000 bill
	50000,  # ₱500 bill
	20000,  # ₱200 bill
	10000,  # ₱100 bill
	5000,   # ₱50 bill
	2000,   # ₱20 coin/bill
	1000,   # ₱10 coin
	500,    # ₱5 coin
	100,    # ₱1 coin
]

const DENOMINATION_LABELS: Dictionary = {
	100000: "₱1,000",
	50000: "₱500",
	20000: "₱200",
	10000: "₱100",
	5000: "₱50",
	2000: "₱20",
	1000: "₱10",
	500: "₱5",
	100: "₱1",
}


static func pesos_to_centavos(whole_pesos: int, centavos: int = 0) -> int:
	return (whole_pesos * CENTAVOS_PER_PESO) + centavos


static func format_php(amount_centavos: int, show_zero_decimals: bool = false) -> String:
	var is_negative: bool = amount_centavos < 0
	var abs_val: int = absi(amount_centavos)
	var pesos: int = abs_val / CENTAVOS_PER_PESO
	var cents: int = abs_val % CENTAVOS_PER_PESO
	var peso_str: String = _insert_thousands_commas(str(pesos))
	var sign_prefix: String = "-" if is_negative else ""
	if cents == 0 and not show_zero_decimals:
		return "%s₱%s" % [sign_prefix, peso_str]
	return "%s₱%s.%02d" % [sign_prefix, peso_str, cents]


static func calculate_change_centavos(amount_due_centavos: int, tendered_centavos: int) -> int:
	if tendered_centavos < amount_due_centavos:
		return -1
	return tendered_centavos - amount_due_centavos


## Computes optimal change breakdown using available cash drawer denomination counts.
## Pass an empty `available_drawer` dictionary for unconstrained greedy breakdown.
static func compute_change_breakdown(change_centavos: int, available_drawer: Dictionary = {}) -> Dictionary:
	var remaining: int = change_centavos
	var breakdown: Dictionary = {}
	var constrained: bool = not available_drawer.is_empty()
	for denom: int in DENOMINATIONS_CENTAVOS:
		if remaining < denom:
			continue
		var needed: int = remaining / denom
		var use_count: int = needed
		if constrained:
			var in_drawer: int = int(available_drawer.get(denom, 0))
			use_count = mini(needed, maxi(0, in_drawer))
		if use_count > 0:
			breakdown[denom] = use_count
			remaining -= use_count * denom
	return {
		"exact": remaining == 0,
		"unfulfilled_centavos": remaining,
		"denominations": breakdown,
	}


static func sum_denominations(packet: Dictionary) -> int:
	var total: int = 0
	for denom_key: Variant in packet.keys():
		var denom: int = int(denom_key)
		var count: int = int(packet[denom_key])
		total += denom * count
	return total


static func _insert_thousands_commas(digits: String) -> String:
	var out: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = digits[i] + out
		count += 1
	return out
