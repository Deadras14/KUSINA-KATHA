class_name TransactionManager
extends RefCounted
## Persistent financial transaction ledger with unique IDs, idempotency protection (no duplicate charges),
## and strict separation of COMPLETED, CANCELLED, FAILED, and REFUNDED statuses.

signal ledger_updated()

var transactions: Array[Dictionary] = []
var paid_order_ids: Dictionary = {} # order_id (String) -> transaction_id (String)
var next_tx_seq: int = 1


func has_completed_transaction_for_order(order_id: String) -> bool:
	return not order_id.is_empty() and paid_order_ids.has(order_id)


func record_transaction(entry: Dictionary) -> Dictionary:
	var tx: Dictionary = entry.duplicate(true)
	var tx_id: String = "TXN-%06d" % next_tx_seq
	next_tx_seq += 1
	tx["transaction_id"] = tx_id
	tx["timestamp_unix"] = int(Time.get_unix_time_from_system())
	transactions.append(tx)

	var oid: String = String(tx.get("order_id", ""))
	if String(tx.get("status", "")) == "COMPLETED" and not oid.is_empty():
		paid_order_ids[oid] = tx_id
	ledger_updated.emit()
	return tx


func get_transactions_by_status(status_filter: String = "") -> Array[Dictionary]:
	if status_filter.is_empty():
		return transactions.duplicate()
	var out: Array[Dictionary] = []
	for t: Dictionary in transactions:
		if String(t.get("status", "")) == status_filter:
			out.append(t)
	return out


func clear_all() -> void:
	transactions.clear()
	paid_order_ids.clear()
	next_tx_seq = 1
	ledger_updated.emit()


func serialize_state() -> Dictionary:
	return {
		"next_tx_seq": next_tx_seq,
		"paid_order_ids": paid_order_ids.duplicate(true),
		"transactions": transactions.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	next_tx_seq = maxi(1, int(raw.get("next_tx_seq", 1)))
	paid_order_ids = (raw.get("paid_order_ids", {}) as Dictionary).duplicate(true)
	transactions.clear()
	for t: Variant in raw.get("transactions", []):
		if t is Dictionary:
			transactions.append(t)
	ledger_updated.emit()
