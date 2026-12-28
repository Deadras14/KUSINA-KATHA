class_name CashRegister3D
extends Node3D
## Physical 3D Karinderya Cash Register on the wooden serving counter.
## Features animated sliding cash drawer, live digital price display (Label3D), thermal receipt paper animation,
## and direct connection to PaymentProcessor signals.

@onready var drawer_pivot: Node3D = get_node_or_null("Cash_Drawer") as Node3D
@onready var display_label: Label3D = get_node_or_null("DisplayHousing/DigitalPriceLabel") as Label3D
@onready var receipt_paper: MeshInstance3D = get_node_or_null("ReceiptPrinter/ReceiptPaper") as MeshInstance3D

var is_drawer_open: bool = false
var _drawer_tween: Tween = null
var _receipt_tween: Tween = null


func _ready() -> void:
	add_to_group(&"cash_register_3d")
	if PaymentProcessor != null:
		PaymentProcessor.register_drawer_animation_requested.connect(set_drawer_open)
		PaymentProcessor.payment_session_started.connect(_on_session_started)
		PaymentProcessor.payment_completed.connect(_on_payment_completed)
		PaymentProcessor.payment_cancelled.connect(func(_oid: String) -> void: set_display_text("READY"))


func set_display_text(text_val: String) -> void:
	if display_label != null:
		display_label.text = text_val


func set_drawer_open(open_now: bool) -> void:
	is_drawer_open = open_now
	if drawer_pivot == null:
		return
	if _drawer_tween != null and _drawer_tween.is_valid():
		_drawer_tween.kill()
	_drawer_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var target_z: float = 0.22 if open_now else 0.0
	_drawer_tween.tween_property(drawer_pivot, "position:z", target_z, 0.28)


func animate_receipt_print() -> void:
	if receipt_paper == null:
		return
	if _receipt_tween != null and _receipt_tween.is_valid():
		_receipt_tween.kill()
	receipt_paper.position.y = 0.01
	receipt_paper.visible = true
	_receipt_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_receipt_tween.tween_property(receipt_paper, "position:y", 0.095, 0.35)


func _on_session_started(session: Dictionary) -> void:
	var due: int = int(session.get("amount_due_centavos", 0))
	set_display_text(PesoMoney.format_php(due, true))


func _on_payment_completed(tx: Dictionary, _receipt: Dictionary) -> void:
	var chg: int = int(tx.get("change_returned_centavos", 0))
	set_display_text("CHG " + PesoMoney.format_php(chg, true) if chg > 0 else "PAID")
	animate_receipt_print()
