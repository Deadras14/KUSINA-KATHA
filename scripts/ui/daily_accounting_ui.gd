class_name DailyAccountingUI
extends Control
## Daily Sales Accounting, Cash Drawer Reconciliation & Transaction History Ledger UI (Phase 6).

signal accounting_closed()
signal day_closed_reconciled(report: Dictionary)

@onready var lbl_day_header: Label = %LblDayHeader
@onready var lbl_sales_summary: Label = %LblSalesSummary
@onready var lbl_reconciliation: Label = %LblReconciliation
@onready var lbl_denom_counts: Label = %LblDenomCounts
@onready var tx_list_box: VBoxContainer = %TxListBox
@onready var btn_close_day: Button = %BtnCloseDay
@onready var btn_close: Button = %BtnClose


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(func() -> void:
			visible = false
			accounting_closed.emit()
		)
	if btn_close_day != null:
		btn_close_day.pressed.connect(_on_close_day_pressed)


func open_accounting() -> void:
	visible = true
	refresh_ui()


func refresh_ui() -> void:
	if PaymentProcessor == null:
		return
	var s: Dictionary = PaymentProcessor.accounting.build_daily_summary(PaymentProcessor.ledger, PaymentProcessor.drawer)
	if lbl_day_header != null:
		lbl_day_header.text = "DAILY ACCOUNTING & CASH RECONCILIATION — DAY %d" % int(s["business_day"])

	if lbl_sales_summary != null:
		lbl_sales_summary.text = (
			"Total Completed Sales : %s\n"
			+ "Cash Sales            : %s\n"
			+ "Simulated Digital     : %s\n"
			+ "Completed Txns        : %d   (Cancelled: %d)\n"
			+ "Average Order Value   : %s\n"
			+ "Total Refunds         : %s"
		) % [
			PesoMoney.format_php(int(s["total_sales_centavos"]), true),
			PesoMoney.format_php(int(s["cash_sales_centavos"]), true),
			PesoMoney.format_php(int(s["digital_sales_centavos"]), true),
			int(s["completed_transactions"]),
			int(s["cancelled_transactions"]),
			PesoMoney.format_php(int(s["average_order_centavos"]), true),
			PesoMoney.format_php(int(s["total_refunds_centavos"]), true),
		]

	var diff: int = int(s["discrepancy_centavos"])
	var diff_tag: String = "BALANCED (₱0.00)" if diff == 0 else ("OVERAGE +" + PesoMoney.format_php(diff, true) if diff > 0 else "SHORTAGE " + PesoMoney.format_php(diff, true))
	if lbl_reconciliation != null:
		lbl_reconciliation.text = (
			"Opening Cash Float    : %s\n"
			+ "+ Cash Sales          : %s\n"
			+ "- Cash Refunds        : %s\n"
			+ "Expected Drawer       : %s\n"
			+ "Actual Drawer (Kaha)  : %s\n"
			+ "Discrepancy           : %s"
		) % [
			PesoMoney.format_php(int(s["opening_cash_centavos"]), true),
			PesoMoney.format_php(int(s["cash_sales_centavos"]), true),
			PesoMoney.format_php(int(s["cash_refunds_centavos"]), true),
			PesoMoney.format_php(int(s["expected_drawer_centavos"]), true),
			PesoMoney.format_php(int(s["actual_drawer_centavos"]), true),
			diff_tag,
		]

	if lbl_denom_counts != null:
		var lines: PackedStringArray = PackedStringArray()
		for d: Dictionary in PaymentProcessor.currency.denominations:
			var did: String = String(d["id"])
			var qty: int = PaymentProcessor.drawer.get_count(did)
			var val: int = int(d["value_centavos"]) * qty
			lines.append("%-10s × %-3d = %s" % [String(d["label"]), qty, PesoMoney.format_php(val, true)])
		lbl_denom_counts.text = "\n".join(lines)

	if tx_list_box != null:
		for c: Node in tx_list_box.get_children():
			c.queue_free()
		var txs: Array[Dictionary] = PaymentProcessor.ledger.transactions
		if txs.is_empty():
			var empty_l: Label = Label.new()
			empty_l.text = "No transactions recorded yet."
			tx_list_box.add_child(empty_l)
		else:
			for i: int in range(txs.size() - 1, -1, -1):
				var tx: Dictionary = txs[i]
				var row: Label = Label.new()
				row.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
				row.text = "%s | %s | %s | %s | %s | %s" % [
					String(tx.get("transaction_id", "")),
					String(tx.get("order_id", "")),
					String(tx.get("customer_name", "")),
					String(tx.get("payment_method", "")).to_upper(),
					PesoMoney.format_php(int(tx.get("amount_due_centavos", 0)), true),
					String(tx.get("status", "")),
				]
				tx_list_box.add_child(row)


func _on_close_day_pressed() -> void:
	AudioManager.play_cue(&"register_chime", &"SFX")
	var report: Dictionary = PaymentProcessor.accounting.close_day_with_reconciliation(
		PaymentProcessor.ledger, PaymentProcessor.drawer, PaymentProcessor.drawer.get_total_centavos()
	)
	day_closed_reconciled.emit(report)
	refresh_ui()
