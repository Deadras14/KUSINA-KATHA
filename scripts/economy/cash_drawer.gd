class_name CashDrawerController
extends RefCounted
## Manages physical Philippine Peso bill and coin inventory inside the cash drawer (kaha).
## Supports transactional commit/rollback, low-change warnings, reconciliation counts, and Save v5 serialization.

signal drawer_changed(total_centavos: int)
signal low_change_warning(low_denom_ids: PackedStringArray)

var currency: CurrencyManager = null
var counts_by_id: Dictionary = {} # denom_id (String) -> int
var opening_balance_centavos: int = 0


func _init(currency_mgr: CurrencyManager) -> void:
	currency = currency_mgr
	reset_to_opening_float()


func reset_to_opening_float() -> void:
	counts_by_id.clear()
	for d: Dictionary in currency.denominations:
		counts_by_id[String(d["id"])] = int(d.get("starting_qty", 0))
	opening_balance_centavos = get_total_centavos()
	drawer_changed.emit(opening_balance_centavos)


func get_count(denom_id: String) -> int:
	return int(counts_by_id.get(denom_id, 0))


func get_total_centavos() -> int:
	return currency.sum_packet_centavos(counts_by_id)


func preview_after_tender(tender_by_id: Dictionary) -> Dictionary:
	var copy: Dictionary = counts_by_id.duplicate()
	for did: Variant in tender_by_id.keys():
		var k: String = String(did)
		var q: int = int(tender_by_id[did])
		if q > 0:
			copy[k] = int(copy.get(k, 0)) + q
	return copy


## Atomic commit: adds received tender and removes returned change only if all counts remain >= 0.
func commit_cash_movement(tender_by_id: Dictionary, change_by_id: Dictionary) -> Dictionary:
	var working: Dictionary = preview_after_tender(tender_by_id)
	for did: Variant in change_by_id.keys():
		var k: String = String(did)
		var q: int = int(change_by_id[did])
		if q < 0:
			return {"ok": false, "error": "NEGATIVE_CHANGE_QTY"}
		var avail: int = int(working.get(k, 0))
		if q > avail:
			return {"ok": false, "error": "INSUFFICIENT_DENOMINATION", "denom_id": k}
		working[k] = avail - q

	counts_by_id = working
	var new_total: int = get_total_centavos()
	drawer_changed.emit(new_total)
	var low_ids: PackedStringArray = get_low_change_denominations()
	if not low_ids.is_empty():
		low_change_warning.emit(low_ids)
	return {"ok": true, "new_total_centavos": new_total, "low_change_ids": low_ids}


func apply_cash_refund(refund_by_id: Dictionary) -> Dictionary:
	return commit_cash_movement({}, refund_by_id)


func get_low_change_denominations() -> PackedStringArray:
	var low: PackedStringArray = PackedStringArray()
	for d: Dictionary in currency.denominations:
		var did: String = String(d["id"])
		var thresh: int = int(d.get("low_threshold", 0))
		if thresh > 0 and get_count(did) < thresh:
			low.append(did)
	return low


func serialize_state() -> Dictionary:
	return {
		"counts_by_id": counts_by_id.duplicate(true),
		"opening_balance_centavos": opening_balance_centavos,
		"total_centavos": get_total_centavos(),
	}


func deserialize_state(raw: Dictionary) -> void:
	var saved_counts: Dictionary = raw.get("counts_by_id", {})
	if saved_counts.is_empty():
		reset_to_opening_float()
		return
	counts_by_id.clear()
	for d: Dictionary in currency.denominations:
		var did: String = String(d["id"])
		counts_by_id[did] = maxi(0, int(saved_counts.get(did, 0)))
	opening_balance_centavos = maxi(0, int(raw.get("opening_balance_centavos", get_total_centavos())))
	drawer_changed.emit(get_total_centavos())
