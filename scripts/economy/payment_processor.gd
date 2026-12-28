extends Node
## Global PaymentProcessor autoload orchestrating the complete Philippine Peso Cash Register,
## Cash Drawer, Change Calculation, Simulated QR / E-Wallet, Receipt Generation, Transaction Ledger,
## Daily Accounting, and Phase 5 Customer Satisfaction handoff.

signal payment_session_started(session: Dictionary)
signal payment_completed(tx: Dictionary, receipt: Dictionary)
signal payment_cancelled(order_id: String)
signal payment_failed(order_id: String, reason: String)
signal register_drawer_animation_requested(open_drawer: bool)

var currency: CurrencyManager = null
var drawer: CashDrawerController = null
var ledger: TransactionManager = null
var receipts: ReceiptManager = null
var accounting: DailyAccountingManager = null

var difficulty: ChangeCalculator.Difficulty = ChangeCalculator.Difficulty.BEGINNER
var active_session: Dictionary = {} # Non-empty while a customer payment is open at the register
var _is_committing: bool = false


func _ready() -> void:
	currency = CurrencyManager.new()
	drawer = CashDrawerController.new(currency)
	ledger = TransactionManager.new()
	receipts = ReceiptManager.new()
	accounting = DailyAccountingManager.new()


func reset_all_financial_state() -> void:
	active_session.clear()
	_is_committing = false
	drawer.reset_to_opening_float()
	ledger.clear_all()
	receipts.clear_all()
	accounting.clear_all()


## Starts a safe transactional payment session for a real Phase 5 CustomerOrder (or explicit order dict).
## Never modifies the drawer or ledger until confirm_* succeeds.
func begin_order_payment(order: CustomerOrder, preferred_method: String = "cash", tender_pattern: String = "auto", custom_tender_packet: Dictionary = {}) -> Dictionary:
	if order == null:
		return {"ok": false, "error": "NULL_ORDER"}
	if order.status == CustomerOrder.OrderStatus.PAID or ledger.has_completed_transaction_for_order(order.order_id):
		return {"ok": false, "error": "ORDER_ALREADY_PAID"}

	var due: int = order.total_price_centavos
	var method: String = preferred_method if not currency.get_payment_method(preferred_method).is_empty() else "cash"
	var tender_pkt: Dictionary = {}
	var received_centavos: int = due

	if method == "cash":
		if not custom_tender_packet.is_empty():
			tender_pkt = custom_tender_packet.duplicate(true)
		else:
			tender_pkt = currency.generate_customer_cash_tender(due, tender_pattern, order.order_id.hash())
		received_centavos = currency.sum_packet_centavos(tender_pkt)

	active_session = {
		"order_ref": order,
		"order_id": order.order_id,
		"customer_id": order.customer_id,
		"customer_name": order.customer_name,
		"items": order.food_items.duplicate(true),
		"subtotal_centavos": due,
		"discount_centavos": 0,
		"amount_due_centavos": due,
		"payment_method": method,
		"tender_packet": tender_pkt,
		"amount_received_centavos": received_centavos,
		"selected_change_packet": {},
		"mistake_count": 0,
	}
	register_drawer_animation_requested.emit(method == "cash")
	AudioManager.play_cue(&"register_chime", &"SFX")
	payment_session_started.emit(active_session)
	return {"ok": true, "session": active_session}


func set_session_payment_method(method_id: String) -> void:
	if active_session.is_empty() or currency.get_payment_method(method_id).is_empty():
		return
	active_session["payment_method"] = method_id
	var due: int = int(active_session["amount_due_centavos"])
	if method_id == "cash":
		if (active_session.get("tender_packet", {}) as Dictionary).is_empty():
			var pkt: Dictionary = currency.generate_customer_cash_tender(due, "larger_bill", String(active_session["order_id"]).hash())
			active_session["tender_packet"] = pkt
		active_session["amount_received_centavos"] = currency.sum_packet_centavos(active_session["tender_packet"])
	else:
		active_session["amount_received_centavos"] = due
		active_session["selected_change_packet"] = {}


func confirm_cash_payment(selected_change_by_id: Dictionary) -> Dictionary:
	if _is_committing:
		return {"ok": false, "error": "DUPLICATE_CONFIRMATION_BLOCKED"}
	if active_session.is_empty():
		return {"ok": false, "error": "NO_ACTIVE_SESSION"}

	var oid: String = String(active_session["order_id"])
	if ledger.has_completed_transaction_for_order(oid):
		return {"ok": false, "error": "DUPLICATE_TRANSACTION_BLOCKED"}

	_is_committing = true
	var due: int = int(active_session["amount_due_centavos"])
	var tender_pkt: Dictionary = active_session.get("tender_packet", {})
	var received: int = int(active_session["amount_received_centavos"])
	var preview_drawer: Dictionary = drawer.preview_after_tender(tender_pkt)

	var validation: Dictionary = ChangeCalculator.validate_selected_change(
		currency, due, received, selected_change_by_id, preview_drawer
	)
	if not bool(validation["ok"]):
		active_session["mistake_count"] = int(active_session.get("mistake_count", 0)) + 1
		_is_committing = false
		AudioManager.play_ui_tap()
		payment_failed.emit(oid, String(validation["message"]))
		return validation

	var commit_res: Dictionary = drawer.commit_cash_movement(tender_pkt, selected_change_by_id)
	if not bool(commit_res["ok"]):
		_is_committing = false
		payment_failed.emit(oid, String(commit_res.get("error", "DRAWER_COMMIT_FAILED")))
		return commit_res

	var method_info: Dictionary = currency.get_payment_method("cash")
	var tx: Dictionary = ledger.record_transaction({
		"business_day": accounting.current_business_day,
		"order_id": oid,
		"customer_id": String(active_session["customer_id"]),
		"customer_name": String(active_session["customer_name"]),
		"subtotal_centavos": int(active_session["subtotal_centavos"]),
		"discount_centavos": int(active_session["discount_centavos"]),
		"amount_due_centavos": due,
		"payment_method": "cash",
		"payment_method_label": String(method_info.get("display_name", "Philippine Peso Cash")),
		"tender_packet": tender_pkt.duplicate(true),
		"amount_received_centavos": received,
		"change_packet": selected_change_by_id.duplicate(true),
		"change_returned_centavos": int(validation["required_change_centavos"]),
		"drawer_balance_after_centavos": int(commit_res["new_total_centavos"]),
		"status": "COMPLETED",
	})

	var receipt: Dictionary = _finalize_order_and_receipt(tx)
	register_drawer_animation_requested.emit(false)
	_is_committing = false
	return {"ok": true, "transaction": tx, "receipt": receipt}


func confirm_simulated_digital_payment(method_id: String = "simulated_qr") -> Dictionary:
	if _is_committing:
		return {"ok": false, "error": "DUPLICATE_CONFIRMATION_BLOCKED"}
	if active_session.is_empty():
		return {"ok": false, "error": "NO_ACTIVE_SESSION"}
	var oid: String = String(active_session["order_id"])
	if ledger.has_completed_transaction_for_order(oid):
		return {"ok": false, "error": "DUPLICATE_TRANSACTION_BLOCKED"}

	var method_info: Dictionary = currency.get_payment_method(method_id)
	if method_info.is_empty() or not bool(method_info.get("is_simulated_digital", false)):
		return {"ok": false, "error": "INVALID_DIGITAL_METHOD"}

	_is_committing = true
	var due: int = int(active_session["amount_due_centavos"])
	# Physical cash drawer is intentionally UNTOUCHED for simulated digital payments!
	var tx: Dictionary = ledger.record_transaction({
		"business_day": accounting.current_business_day,
		"order_id": oid,
		"customer_id": String(active_session["customer_id"]),
		"customer_name": String(active_session["customer_name"]),
		"subtotal_centavos": int(active_session["subtotal_centavos"]),
		"discount_centavos": int(active_session["discount_centavos"]),
		"amount_due_centavos": due,
		"payment_method": method_id,
		"payment_method_label": String(method_info.get("display_name", "Simulated Digital Pay")),
		"tender_packet": {},
		"amount_received_centavos": due,
		"change_packet": {},
		"change_returned_centavos": 0,
		"drawer_balance_after_centavos": drawer.get_total_centavos(),
		"status": "COMPLETED",
	})

	var receipt: Dictionary = _finalize_order_and_receipt(tx)
	_is_committing = false
	return {"ok": true, "transaction": tx, "receipt": receipt}


func cancel_active_payment() -> void:
	if active_session.is_empty():
		return
	var oid: String = String(active_session.get("order_id", ""))
	ledger.record_transaction({
		"business_day": accounting.current_business_day,
		"order_id": oid,
		"customer_id": String(active_session.get("customer_id", "")),
		"customer_name": String(active_session.get("customer_name", "")),
		"amount_due_centavos": int(active_session.get("amount_due_centavos", 0)),
		"payment_method": String(active_session.get("payment_method", "cash")),
		"amount_received_centavos": 0,
		"change_returned_centavos": 0,
		"drawer_balance_after_centavos": drawer.get_total_centavos(),
		"status": "CANCELLED",
	})
	active_session.clear()
	register_drawer_animation_requested.emit(false)
	payment_cancelled.emit(oid)


func _finalize_order_and_receipt(tx: Dictionary) -> Dictionary:
	var order: CustomerOrder = active_session.get("order_ref", null) as CustomerOrder
	var items: Array = active_session.get("items", [])
	var mistakes: int = int(active_session.get("mistake_count", 0))
	var sim_hour: float = fmod(8.0 + InventoryManager.sim_hours_elapsed, 24.0)
	var h_int: int = int(sim_hour)
	var m_int: int = int(fmod(sim_hour, 1.0) * 60.0)
	var ampm: String = "PM" if h_int >= 12 else "AM"
	var h12: int = h_int % 12
	if h12 == 0:
		h12 = 12
	var time_str: String = "%02d:%02d %s" % [h12, m_int, ampm]

	var receipt: Dictionary = receipts.create_receipt(tx, items, accounting.current_business_day, time_str)

	# Connect directly to Phase 5 OrderManager (which updates EconomyManager, Satisfaction, Reputation & Loyalty)
	if order != null and order.status != CustomerOrder.OrderStatus.PAID:
		var adjusted_patience: float = clampf(order.patience_ratio - (float(mistakes) * 0.05), 0.15, 1.0)
		OrderManager.settle_order_payment(order, adjusted_patience)
	else:
		EconomyManager.add_revenue(int(tx["amount_due_centavos"]), "register_" + String(tx["transaction_id"]))
		AudioManager.play_cue(&"register_chime", &"SFX")

	active_session.clear()
	payment_completed.emit(tx, receipt)
	return receipt


func serialize_state() -> Dictionary:
	return {
		"difficulty": int(difficulty),
		"drawer": drawer.serialize_state(),
		"ledger": ledger.serialize_state(),
		"receipts": receipts.serialize_state(),
		"accounting": accounting.serialize_state(),
	}


func deserialize_state(raw: Dictionary) -> void:
	# Always clear any interrupted unfinished session on load to prevent double-charging!
	active_session.clear()
	_is_committing = false
	difficulty = int(raw.get("difficulty", ChangeCalculator.Difficulty.BEGINNER)) as ChangeCalculator.Difficulty
	drawer.deserialize_state(raw.get("drawer", {}))
	ledger.deserialize_state(raw.get("ledger", {}))
	receipts.deserialize_state(raw.get("receipts", {}))
	accounting.deserialize_state(raw.get("accounting", {}))
