class_name ReceiptUI
extends Control
## Paper-style Transaction Receipt Viewer with daily receipt browsing.

signal receipt_closed()

@onready var lbl_receipt_body: Label = %LblReceiptBody
@onready var lbl_counter: Label = %LblCounter
@onready var btn_prev: Button = %BtnPrev
@onready var btn_next: Button = %BtnNext
@onready var btn_close: Button = %BtnClose

var _index: int = 0


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(func() -> void:
			visible = false
			receipt_closed.emit()
		)
	if btn_prev != null:
		btn_prev.pressed.connect(func() -> void:
			_index = maxi(0, _index - 1)
			_render_current()
		)
	if btn_next != null:
		btn_next.pressed.connect(func() -> void:
			var n: int = PaymentProcessor.receipts.receipts.size()
			_index = mini(maxi(0, n - 1), _index + 1)
			_render_current()
		)


func show_receipt(receipt: Dictionary = {}) -> void:
	visible = true
	var all_r: Array[Dictionary] = PaymentProcessor.receipts.receipts
	if not receipt.is_empty():
		var found: int = all_r.find(receipt)
		_index = found if found >= 0 else maxi(0, all_r.size() - 1)
	else:
		_index = maxi(0, all_r.size() - 1)
	_render_current()


func _render_current() -> void:
	var all_r: Array[Dictionary] = PaymentProcessor.receipts.receipts
	if all_r.is_empty():
		if lbl_receipt_body != null:
			lbl_receipt_body.text = "No receipts generated yet.\nComplete a customer payment at the Cash Register."
		if lbl_counter != null:
			lbl_counter.text = "0 / 0"
		return
	_index = clampi(_index, 0, all_r.size() - 1)
	if lbl_receipt_body != null:
		lbl_receipt_body.text = PaymentProcessor.receipts.format_receipt_text(all_r[_index])
	if lbl_counter != null:
		lbl_counter.text = "Receipt %d / %d" % [_index + 1, all_r.size()]
