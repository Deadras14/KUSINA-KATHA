class_name ReceiptManager
extends RefCounted
## Generates, formats, and stores KUSINA KATHA paper-style transaction receipts.

var receipts: Array[Dictionary] = []
var next_receipt_seq: int = 1


func create_receipt(tx: Dictionary, order_items: Array, business_day: int, sim_time_label: String) -> Dictionary:
	var receipt_id: String = "KK-D%02d-%05d" % [business_day, next_receipt_seq]
	next_receipt_seq += 1
	var receipt: Dictionary = {
		"receipt_id": receipt_id,
		"restaurant_name": "KUSINA KATHA — BUHAY KARINDERYA",
		"transaction_id": String(tx.get("transaction_id", "")),
		"order_id": String(tx.get("order_id", "")),
		"customer_name": String(tx.get("customer_name", "Walk-in Suki")),
		"business_day": business_day,
		"sim_time_label": sim_time_label,
		"timestamp_unix": int(tx.get("timestamp_unix", Time.get_unix_time_from_system())),
		"items": order_items.duplicate(true),
		"subtotal_centavos": int(tx.get("subtotal_centavos", tx.get("amount_due_centavos", 0))),
		"discount_centavos": int(tx.get("discount_centavos", 0)),
		"total_centavos": int(tx.get("amount_due_centavos", 0)),
		"payment_method": String(tx.get("payment_method", "cash")),
		"payment_method_label": String(tx.get("payment_method_label", "Philippine Peso Cash")),
		"amount_received_centavos": int(tx.get("amount_received_centavos", 0)),
		"change_returned_centavos": int(tx.get("change_returned_centavos", 0)),
		"status": String(tx.get("status", "COMPLETED")),
	}
	receipts.append(receipt)
	return receipt


func format_receipt_text(receipt: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("========================================")
	lines.append("   KUSINA KATHA — BUHAY KARINDERYA")
	lines.append("  Mula Isang Munting Kainan, Hanggang sa")
	lines.append("           Pangarap na Kainan")
	lines.append("========================================")
	lines.append("Receipt No : %s" % String(receipt.get("receipt_id", "")))
	lines.append("Txn ID     : %s" % String(receipt.get("transaction_id", "")))
	lines.append("Day / Time : Day %d • %s" % [int(receipt.get("business_day", 1)), String(receipt.get("sim_time_label", "12:00 PM"))])
	lines.append("Customer   : %s (%s)" % [String(receipt.get("customer_name", "")), String(receipt.get("order_id", ""))])
	lines.append("----------------------------------------")
	for it: Variant in receipt.get("items", []):
		if it is Dictionary:
			var qty: int = int(it.get("qty", 1))
			var nm: String = String(it.get("recipe_name", it.get("recipe_id", "Dish")))
			var up: int = int(it.get("unit_price_centavos", 0))
			lines.append("%dx %-22s %10s" % [qty, nm.left(22), PesoMoney.format_php(up * qty, true)])
	lines.append("----------------------------------------")
	lines.append("Subtotal   : %26s" % PesoMoney.format_php(int(receipt.get("subtotal_centavos", 0)), true))
	var disc: int = int(receipt.get("discount_centavos", 0))
	if disc > 0:
		lines.append("Discount   : %26s" % ("-" + PesoMoney.format_php(disc, true)))
	lines.append("TOTAL DUE  : %26s" % PesoMoney.format_php(int(receipt.get("total_centavos", 0)), true))
	lines.append("Method     : %s" % String(receipt.get("payment_method_label", "Cash")))
	if String(receipt.get("payment_method", "cash")) == "cash":
		lines.append("Tendered   : %26s" % PesoMoney.format_php(int(receipt.get("amount_received_centavos", 0)), true))
		lines.append("Change     : %26s" % PesoMoney.format_php(int(receipt.get("change_returned_centavos", 0)), true))
	lines.append("Status     : %s" % String(receipt.get("status", "COMPLETED")))
	lines.append("========================================")
	lines.append("     Maraming salamat po! Balik po!")
	lines.append("========================================")
	return "\n".join(lines)


func get_latest_receipt() -> Dictionary:
	return receipts[-1] if not receipts.is_empty() else {}


func clear_all() -> void:
	receipts.clear()
	next_receipt_seq = 1


func serialize_state() -> Dictionary:
	return {
		"next_receipt_seq": next_receipt_seq,
		"receipts": receipts.duplicate(true),
	}


func deserialize_state(raw: Dictionary) -> void:
	next_receipt_seq = maxi(1, int(raw.get("next_receipt_seq", 1)))
	receipts.clear()
	for r: Variant in raw.get("receipts", []):
		if r is Dictionary:
			receipts.append(r)
