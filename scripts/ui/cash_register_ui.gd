class_name CashRegisterUI
extends Control
## Interactive 3-Column Philippine Peso Cash Register UI (Phase 6).
## Left: Customer Order | Center: Payment & Simulated QR/Wallet | Right: Change & Drawer | Bottom: Actions.

signal register_closed()
signal open_receipt_requested(receipt: Dictionary)
signal open_accounting_requested()
signal open_utang_requested()

@onready var lbl_drawer_total: Label = %LblDrawerTotal
@onready var lbl_low_change: Label = %LblLowChange
@onready var lbl_customer_info: Label = %LblCustomerInfo
@onready var lbl_order_items: Label = %LblOrderItems
@onready var lbl_order_totals: Label = %LblOrderTotals

@onready var lbl_amount_due: Label = %LblAmountDue
@onready var lbl_amount_received: Label = %LblAmountReceived
@onready var lbl_tender_breakdown: Label = %LblTenderBreakdown
@onready var btn_method_cash: Button = %BtnMethodCash
@onready var btn_method_qr: Button = %BtnMethodQR
@onready var btn_method_wallet: Button = %BtnMethodWallet
@onready var digital_sim_box: PanelContainer = %DigitalSimBox
@onready var lbl_digital_status: Label = %LblDigitalStatus
@onready var btn_difficulty: Button = %BtnDifficulty
@onready var btn_hint: Button = %BtnHint
@onready var lbl_calc_lcd: Label = get_node_or_null("%LblCalcLCD") as Label
@onready var calc_grid: GridContainer = get_node_or_null("%CalcGrid") as GridContainer
@onready var btn_record_utang: Button = get_node_or_null("%BtnRecordUtang") as Button
@onready var btn_utang_ledger: Button = get_node_or_null("%BtnUtangLedger") as Button

@onready var lbl_required_change: Label = %LblRequiredChange
@onready var lbl_selected_change: Label = %LblSelectedChange
@onready var lbl_remaining_change: Label = %LblRemainingChange
@onready var lbl_selected_list: Label = %LblSelectedList
@onready var denom_grid: GridContainer = %DenomGrid
@onready var btn_clear_change: Button = %BtnClearChange

@onready var lbl_feedback: Label = %LblFeedback
@onready var btn_cancel: Button = %BtnCancel
@onready var btn_accounting: Button = %BtnAccounting
@onready var btn_confirm: Button = %BtnConfirm
@onready var btn_receipt: Button = %BtnReceipt
@onready var btn_close: Button = %BtnClose

var _selected_change: Dictionary = {} # denom_id -> int
var _last_receipt: Dictionary = {}
var _calc_input_pesos_str: String = ""


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(close_register)
	if btn_cancel != null:
		btn_cancel.pressed.connect(_on_cancel_pressed)
	if btn_confirm != null:
		btn_confirm.pressed.connect(_on_confirm_pressed)
	if btn_clear_change != null:
		btn_clear_change.pressed.connect(_on_clear_change_pressed)
	if btn_receipt != null:
		btn_receipt.pressed.connect(_on_view_receipt_pressed)
	if btn_accounting != null:
		btn_accounting.pressed.connect(_on_accounting_pressed)
	if btn_method_cash != null:
		btn_method_cash.pressed.connect(func() -> void: _switch_method("cash"))
	if btn_method_qr != null:
		btn_method_qr.pressed.connect(func() -> void: _switch_method("simulated_qr"))
	if btn_method_wallet != null:
		btn_method_wallet.pressed.connect(func() -> void: _switch_method("simulated_wallet"))
	if btn_difficulty != null:
		btn_difficulty.pressed.connect(_on_cycle_difficulty)
	if btn_hint != null:
		btn_hint.pressed.connect(_on_apply_hint)
	if btn_record_utang != null:
		btn_record_utang.pressed.connect(_on_record_utang_pressed)
	if btn_utang_ledger != null:
		btn_utang_ledger.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			open_utang_requested.emit()
		)
	_build_calculator_keypad()


func open_register(order: CustomerOrder = null, preferred_method: String = "cash") -> void:
	visible = true
	_selected_change.clear()
	var target_order: CustomerOrder = order
	if target_order == null:
		target_order = _find_first_unpaid_order()
	if target_order != null and PaymentProcessor.active_session.is_empty():
		PaymentProcessor.begin_order_payment(target_order, preferred_method)
	refresh_ui()


func close_register() -> void:
	visible = false
	register_closed.emit()


func set_selected_change(packet: Dictionary) -> void:
	_selected_change = packet.duplicate(true)
	refresh_ui()


func refresh_ui() -> void:
	if PaymentProcessor == null:
		return
	var sess: Dictionary = PaymentProcessor.active_session
	if lbl_drawer_total != null:
		lbl_drawer_total.text = "Cash Drawer (Kaha): %s" % PesoMoney.format_php(PaymentProcessor.drawer.get_total_centavos(), true)

	var low_ids: PackedStringArray = PaymentProcessor.drawer.get_low_change_denominations()
	if lbl_low_change != null:
		lbl_low_change.visible = not low_ids.is_empty()
		if not low_ids.is_empty():
			lbl_low_change.text = "Low Change Warning: %s" % ", ".join(low_ids)

	if btn_difficulty != null:
		var dname: String = "Beginner" if PaymentProcessor.difficulty == ChangeCalculator.Difficulty.BEGINNER else ("Normal" if PaymentProcessor.difficulty == ChangeCalculator.Difficulty.NORMAL else "Advanced")
		btn_difficulty.text = "Mode: %s" % dname
	if btn_hint != null:
		btn_hint.visible = PaymentProcessor.difficulty == ChangeCalculator.Difficulty.BEGINNER

	if sess.is_empty():
		_render_idle_register()
		_rebuild_denomination_buttons({})
		return

	# Left Panel: Customer Order
	if lbl_customer_info != null:
		lbl_customer_info.text = "%s  •  %s" % [String(sess["customer_name"]), String(sess["order_id"])]
	if lbl_order_items != null:
		var lines: PackedStringArray = PackedStringArray()
		for it: Variant in sess.get("items", []):
			if it is Dictionary:
				var q: int = int(it.get("qty", 1))
				var nm: String = String(it.get("recipe_name", it.get("recipe_id", "")))
				var up: int = int(it.get("unit_price_centavos", 0))
				lines.append("%dx %s — %s" % [q, nm, PesoMoney.format_php(up * q, true)])
		lbl_order_items.text = "\n".join(lines)
	var due: int = int(sess["amount_due_centavos"])
	if lbl_order_totals != null:
		lbl_order_totals.text = "Subtotal: %s\nDiscount: %s\nTOTAL DUE: %s" % [
			PesoMoney.format_php(int(sess["subtotal_centavos"]), true),
			PesoMoney.format_php(int(sess["discount_centavos"]), true),
			PesoMoney.format_php(due, true),
		]

	# Center Panel: Payment
	var method: String = String(sess.get("payment_method", "cash"))
	var received: int = int(sess["amount_received_centavos"])
	var tender_pkt: Dictionary = sess.get("tender_packet", {})
	if lbl_amount_due != null:
		lbl_amount_due.text = "Amount Due: %s" % PesoMoney.format_php(due, true)
	if lbl_amount_received != null:
		lbl_amount_received.text = "Received: %s" % PesoMoney.format_php(received, true)
	if lbl_tender_breakdown != null:
		lbl_tender_breakdown.text = "Tendered: %s" % (PaymentProcessor.currency.format_packet_summary(tender_pkt) if method == "cash" else "Exact Digital Transfer (Simulated)")

	if digital_sim_box != null:
		digital_sim_box.visible = (method != "cash")
	if lbl_digital_status != null and method != "cash":
		var m_lbl: String = String(PaymentProcessor.currency.get_payment_method(method).get("display_name", "Simulated Digital Pay"))
		lbl_digital_status.text = "[SIMULATED QR / E-WALLET]\n%s\nAmount: %s\nStatus: Customer Ready — Press Confirm Payment\n(Offline Simulation • Drawer Unchanged)" % [m_lbl, PesoMoney.format_php(due, true)]

	# Right Panel: Change
	var req_change: int = maxi(0, received - due) if method == "cash" else 0
	var sel_total: int = PaymentProcessor.currency.sum_packet_centavos(_selected_change)
	var rem: int = req_change - sel_total
	if lbl_required_change != null:
		if PaymentProcessor.difficulty == ChangeCalculator.Difficulty.ADVANCED and method == "cash":
			lbl_required_change.text = "Required Change: (Calculate Manually)"
		else:
			lbl_required_change.text = "Required Change: %s" % PesoMoney.format_php(req_change, true)
	if lbl_selected_change != null:
		lbl_selected_change.text = "Selected Change: %s" % PesoMoney.format_php(sel_total, true)
	if lbl_remaining_change != null:
		if method != "cash":
			lbl_remaining_change.text = "No Physical Change Required"
		elif rem == 0:
			lbl_remaining_change.text = "Exact Change Matched!"
		elif rem > 0:
			lbl_remaining_change.text = "Remaining: %s" % PesoMoney.format_php(rem, true)
		else:
			lbl_remaining_change.text = "Excess by: %s" % PesoMoney.format_php(absi(rem), true)
	if lbl_selected_list != null:
		lbl_selected_list.text = "Selected Bills/Coins: %s" % PaymentProcessor.currency.format_packet_summary(_selected_change)

	var preview_drawer: Dictionary = PaymentProcessor.drawer.preview_after_tender(tender_pkt)
	_rebuild_denomination_buttons(preview_drawer if method == "cash" else {})
	if btn_confirm != null:
		btn_confirm.disabled = false


func _render_idle_register() -> void:
	if lbl_customer_info != null:
		lbl_customer_info.text = "No Active Unpaid Customer Order"
	if lbl_order_items != null:
		lbl_order_items.text = "Serve a cooked meal to a customer first, or open Daily Accounting to review sales."
	if lbl_order_totals != null:
		lbl_order_totals.text = "TOTAL DUE: ₱0.00"
	if lbl_amount_due != null:
		lbl_amount_due.text = "Amount Due: ₱0.00"
	if lbl_amount_received != null:
		lbl_amount_received.text = "Received: ₱0.00"
	if lbl_tender_breakdown != null:
		lbl_tender_breakdown.text = "Tendered: None"
	if digital_sim_box != null:
		digital_sim_box.visible = false
	if lbl_required_change != null:
		lbl_required_change.text = "Required Change: ₱0.00"
	if lbl_selected_change != null:
		lbl_selected_change.text = "Selected Change: ₱0.00"
	if lbl_remaining_change != null:
		lbl_remaining_change.text = "Register Ready"
	if lbl_selected_list != null:
		lbl_selected_list.text = "Selected Bills/Coins: None"
	if btn_confirm != null:
		btn_confirm.disabled = true


func _rebuild_denomination_buttons(avail_drawer: Dictionary) -> void:
	if denom_grid == null or PaymentProcessor == null:
		return
	for c: Node in denom_grid.get_children():
		c.queue_free()

	for d: Dictionary in PaymentProcessor.currency.denominations:
		var did: String = String(d["id"])
		var label: String = String(d["label"])
		var stock: int = int(avail_drawer.get(did, PaymentProcessor.drawer.get_count(did)))
		var picked: int = int(_selected_change.get(did, 0))
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(118, 52)
		b.text = "%s\n(%d left | +%d)" % [label, maxi(0, stock - picked), picked]
		b.disabled = avail_drawer.is_empty() or (stock - picked <= 0)
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			_selected_change[did] = int(_selected_change.get(did, 0)) + 1
			refresh_ui()
		)
		denom_grid.add_child(b)


func _switch_method(method_id: String) -> void:
	AudioManager.play_ui_tap()
	_selected_change.clear()
	PaymentProcessor.set_session_payment_method(method_id)
	refresh_ui()


func _on_clear_change_pressed() -> void:
	AudioManager.play_ui_tap()
	_selected_change.clear()
	refresh_ui()


func _on_cycle_difficulty() -> void:
	AudioManager.play_ui_tap()
	PaymentProcessor.difficulty = ((int(PaymentProcessor.difficulty) + 1) % 3) as ChangeCalculator.Difficulty
	refresh_ui()


func _on_apply_hint() -> void:
	AudioManager.play_ui_tap()
	var sess: Dictionary = PaymentProcessor.active_session
	if sess.is_empty() or String(sess.get("payment_method", "cash")) != "cash":
		return
	var req: int = maxi(0, int(sess["amount_received_centavos"]) - int(sess["amount_due_centavos"]))
	var avail: Dictionary = PaymentProcessor.drawer.preview_after_tender(sess.get("tender_packet", {}))
	_selected_change = ChangeCalculator.suggest_change_hint(PaymentProcessor.currency, req, avail)
	if lbl_feedback != null:
		lbl_feedback.text = "Hint applied: %s" % PaymentProcessor.currency.format_packet_summary(_selected_change)
	refresh_ui()


func _on_confirm_pressed() -> void:
	var sess: Dictionary = PaymentProcessor.active_session
	if sess.is_empty():
		return
	var method: String = String(sess.get("payment_method", "cash"))
	var res: Dictionary
	if method == "cash":
		res = PaymentProcessor.confirm_cash_payment(_selected_change)
	else:
		res = PaymentProcessor.confirm_simulated_digital_payment(method)

	if bool(res.get("ok", false)):
		_last_receipt = res.get("receipt", {})
		_selected_change.clear()
		if lbl_feedback != null:
			lbl_feedback.text = "Payment Confirmed! Receipt %s generated." % String(_last_receipt.get("receipt_id", ""))
		refresh_ui()
	else:
		if lbl_feedback != null:
			lbl_feedback.text = String(res.get("message", res.get("error", "Payment rejected.")))


func _on_cancel_pressed() -> void:
	AudioManager.play_ui_tap()
	PaymentProcessor.cancel_active_payment()
	_selected_change.clear()
	if lbl_feedback != null:
		lbl_feedback.text = "Transaction cancelled. No cash drawer changes committed."
	refresh_ui()


func _on_view_receipt_pressed() -> void:
	AudioManager.play_ui_tap()
	var rec: Dictionary = _last_receipt if not _last_receipt.is_empty() else PaymentProcessor.receipts.get_latest_receipt()
	open_receipt_requested.emit(rec)


func _on_accounting_pressed() -> void:
	AudioManager.play_ui_tap()
	open_accounting_requested.emit()


func _build_calculator_keypad() -> void:
	if calc_grid == null:
		return
	for c: Node in calc_grid.get_children():
		c.queue_free()
	var keys: PackedStringArray = ["7", "8", "9", "C", "4", "5", "6", "⌫", "1", "2", "3", "=", "0", "00"]
	for k: String in keys:
		var b: Button = Button.new()
		b.text = k
		b.custom_minimum_size = Vector2(56, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: press_calculator_key(k))
		calc_grid.add_child(b)


func press_calculator_key(key: String) -> void:
	AudioManager.play_ui_tap()
	if key == "C":
		_calc_input_pesos_str = ""
	elif key == "⌫":
		if _calc_input_pesos_str.length() > 0:
			_calc_input_pesos_str = _calc_input_pesos_str.left(_calc_input_pesos_str.length() - 1)
	elif key == "=":
		var sess: Dictionary = PaymentProcessor.active_session
		if not sess.is_empty() and not _calc_input_pesos_str.is_empty():
			var entered_centavos: int = int(_calc_input_pesos_str) * 100
			sess["amount_received_centavos"] = entered_centavos
			sess["tender_packet"] = PaymentProcessor.currency.decompose_greedy_by_id(entered_centavos)
			var req_chg: int = maxi(0, entered_centavos - int(sess["amount_due_centavos"]))
			if lbl_calc_lcd != null:
				lbl_calc_lcd.text = "Sukli: %s" % PesoMoney.format_php(req_chg, false)
			refresh_ui()
			return
	else:
		if _calc_input_pesos_str.length() < 6:
			_calc_input_pesos_str += key
	if lbl_calc_lcd != null:
		var disp: String = ("₱" + _calc_input_pesos_str) if not _calc_input_pesos_str.is_empty() else "Sukli Calc: ₱0"
		lbl_calc_lcd.text = disp


func _on_record_utang_pressed() -> void:
	var sess: Dictionary = PaymentProcessor.active_session
	if sess.is_empty() or UtangSukiManager == null:
		return
	var ord: CustomerOrder = sess.get("order_ref", null) as CustomerOrder
	var res: Dictionary = UtangSukiManager.record_utang_order(ord)
	if bool(res.get("ok", false)):
		PaymentProcessor.active_session.clear()
		_selected_change.clear()
		if lbl_feedback != null:
			lbl_feedback.text = "Recorded as Utang (%s)! Cash drawer unchanged until customer repays." % String(res["record"]["utang_id"])
		refresh_ui()
	elif lbl_feedback != null:
		lbl_feedback.text = "Cannot record utang: %s" % String(res.get("error", ""))


func _find_first_unpaid_order() -> CustomerOrder:
	for o: CustomerOrder in OrderManager.active_orders:
		if o.status != CustomerOrder.OrderStatus.PAID and o.status != CustomerOrder.OrderStatus.CANCELLED:
			return o
	return null
