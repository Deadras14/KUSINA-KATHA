class_name SupplierMarketUI
extends Control
## Interactive Filipino Supplier Market UI supporting Wet Market, Rice & Grocery, Supermarket, and Wholesale.

signal market_closed()

@onready var lbl_cash: Label = %MarketCashLabel
@onready var lbl_supplier_desc: Label = %SupplierDescLabel
@onready var search_input: LineEdit = %MarketSearchInput
@onready var catalog_grid: GridContainer = %CatalogGrid
@onready var cart_list: VBoxContainer = %CartItemsVBox
@onready var lbl_cart_total: Label = %CartTotalLabel
@onready var lbl_remaining_cash: Label = %RemainingCashLabel
@onready var opt_delivery: OptionButton = %DeliveryOption
@onready var btn_confirm: Button = %BtnConfirmPurchase
@onready var btn_close: Button = %BtnCloseMarket
@onready var receipt_overlay: PanelContainer = %ReceiptOverlay
@onready var receipt_body: Label = %ReceiptBodyLabel
@onready var btn_receipt_done: Button = %BtnReceiptDone

@onready var tab_wet: Button = %TabWetMarket
@onready var tab_rice: Button = %TabRiceGrocery
@onready var tab_super: Button = %TabSupermarket
@onready var tab_whole: Button = %TabWholesale

var _supplier_tabs: Dictionary = {}


func _ready() -> void:
	_supplier_tabs = {
		&"wet_market": tab_wet,
		&"rice_grocery": tab_rice,
		&"supermarket": tab_super,
		&"wholesale": tab_whole,
	}
	for sid: StringName in _supplier_tabs.keys():
		var b: Button = _supplier_tabs[sid]
		if b != null:
			b.pressed.connect(func() -> void: select_supplier(sid))

	if opt_delivery != null:
		opt_delivery.clear()
		opt_delivery.add_item("Immediate Market Pickup (Free)", 0)
		opt_delivery.add_item("Scheduled Supplier Delivery (+Fee)", 1)
		opt_delivery.item_selected.connect(func(_idx: int) -> void: _refresh_cart_ui())

	if search_input != null:
		search_input.text_changed.connect(func(_t: String) -> void: _rebuild_catalog())
	if btn_confirm != null:
		btn_confirm.pressed.connect(_on_confirm_purchase)
	if btn_close != null:
		btn_close.pressed.connect(close_market)
	if btn_receipt_done != null:
		btn_receipt_done.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			if receipt_overlay != null:
				receipt_overlay.visible = false
		)

	SupplierMarketManager.cart_updated.connect(_refresh_all)
	EventBus.wallet_balance_changed.connect(func(_n: int, _d: int, _r: String) -> void: _refresh_cart_ui())
	if receipt_overlay != null:
		receipt_overlay.visible = false
	select_supplier(&"wet_market")


func open_market(supplier_id: StringName = &"wet_market") -> void:
	visible = true
	if receipt_overlay != null:
		receipt_overlay.visible = false
	select_supplier(supplier_id)


func close_market() -> void:
	AudioManager.play_ui_tap()
	visible = false
	market_closed.emit()


func select_supplier(supplier_id: StringName) -> void:
	SupplierMarketManager.set_active_supplier(supplier_id)
	for sid: StringName in _supplier_tabs.keys():
		var b: Button = _supplier_tabs[sid]
		if b != null:
			b.set_pressed_no_signal(sid == supplier_id)
	var cfg: Dictionary = SupplierMarketManager.SUPPLIERS.get(supplier_id, {})
	if lbl_supplier_desc != null:
		lbl_supplier_desc.text = "%s — %s" % [String(cfg.get("name", "")), String(cfg.get("subtitle", ""))]
	_refresh_all()


func _refresh_all() -> void:
	_rebuild_catalog()
	_refresh_cart_ui()


func _rebuild_catalog() -> void:
	if catalog_grid == null:
		return
	for c: Node in catalog_grid.get_children():
		c.queue_free()

	var q: String = search_input.text.strip_edges().to_lower() if search_input != null else ""
	var items: Array[IngredientData] = SupplierMarketManager.get_supplier_catalog(SupplierMarketManager.active_supplier_id, 300)
	for data: IngredientData in items:
		if not q.is_empty():
			if not data.display_name.to_lower().contains(q) and not data.filipino_name.to_lower().contains(q):
				continue
		catalog_grid.add_child(_create_catalog_card(data))


func _create_catalog_card(data: IngredientData) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(330, 104)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var tex: TextureRect = TextureRect.new()
	tex.custom_minimum_size = Vector2(54, 54)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(data.icon_path):
		tex.texture = load(data.icon_path) as Texture2D
	hbox.add_child(tex)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var lbl_name: Label = Label.new()
	lbl_name.text = "%s (%s)" % [data.display_name, data.filipino_name]
	lbl_name.add_theme_font_size_override("font_size", 16)
	lbl_name.clip_text = true
	info.add_child(lbl_name)

	var u_price: int = SupplierMarketManager.get_unit_price_centavos(data.ingredient_id)
	var stock_left: int = SupplierMarketManager.get_available_stock(data.ingredient_id)
	var lbl_price: Label = Label.new()
	lbl_price.text = "%s / %s  •  Stock: %d" % [PesoMoney.format_php(u_price, true), data.purchase_unit_label, stock_left]
	lbl_price.add_theme_font_size_override("font_size", 14)
	lbl_price.add_theme_color_override("font_color", Color("#75533E"))
	info.add_child(lbl_price)

	var stepper: HBoxContainer = HBoxContainer.new()
	stepper.add_theme_constant_override("separation", 6)
	stepper.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(stepper)

	var btn_minus: Button = Button.new()
	btn_minus.text = "-"
	btn_minus.custom_minimum_size = Vector2(40, 42)
	btn_minus.pressed.connect(func() -> void:
		AudioManager.play_ui_tap()
		SupplierMarketManager.add_to_cart(data.ingredient_id, -1)
	)
	stepper.add_child(btn_minus)

	var cur_qty: int = int(SupplierMarketManager.cart.get(data.ingredient_id, 0))
	var lbl_qty: Label = Label.new()
	lbl_qty.text = str(cur_qty)
	lbl_qty.custom_minimum_size = Vector2(28, 0)
	lbl_qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_qty.add_theme_font_size_override("font_size", 17)
	stepper.add_child(lbl_qty)

	var btn_plus: Button = Button.new()
	btn_plus.text = "+"
	btn_plus.custom_minimum_size = Vector2(40, 42)
	btn_plus.disabled = stock_left < SupplierMarketManager.get_min_purchase_units()
	btn_plus.pressed.connect(func() -> void:
		AudioManager.play_ui_tap()
		SupplierMarketManager.add_to_cart(data.ingredient_id, 1)
	)
	stepper.add_child(btn_plus)

	return card


func _refresh_cart_ui() -> void:
	if lbl_cash != null:
		lbl_cash.text = "Cash: %s" % PesoMoney.format_php(EconomyManager.wallet_centavos, true)

	if cart_list != null:
		for c: Node in cart_list.get_children():
			c.queue_free()
		if SupplierMarketManager.cart.is_empty():
			var empty_l: Label = Label.new()
			empty_l.text = "Cart is empty. Tap + on ingredients to add."
			empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			empty_l.add_theme_font_size_override("font_size", 15)
			cart_list.add_child(empty_l)
		else:
			for iid: StringName in SupplierMarketManager.cart.keys():
				var qty: int = int(SupplierMarketManager.cart[iid])
				var data: IngredientData = InventoryManager.get_ingredient_data(iid)
				var line_cost: int = SupplierMarketManager.get_unit_price_centavos(iid) * qty
				var row_l: Label = Label.new()
				row_l.text = "%dx %s (%s) — %s" % [qty, data.display_name, data.purchase_unit_label, PesoMoney.format_php(line_cost, true)]
				row_l.add_theme_font_size_override("font_size", 15)
				cart_list.add_child(row_l)

	var del_method: SupplierMarketManager.DeliveryMethod = _get_selected_delivery_method()
	var total: int = SupplierMarketManager.get_cart_total_centavos(del_method)
	var remaining: int = EconomyManager.wallet_centavos - total

	if lbl_cart_total != null:
		lbl_cart_total.text = "Order Total: %s" % PesoMoney.format_php(total, true)
	if lbl_remaining_cash != null:
		lbl_remaining_cash.text = "Remaining Cash: %s" % PesoMoney.format_php(remaining, true)
		lbl_remaining_cash.add_theme_color_override("font_color", Color("#C93824") if remaining < 0 else Color("#2E8B57"))
	if btn_confirm != null:
		btn_confirm.disabled = SupplierMarketManager.cart.is_empty() or remaining < 0


func _get_selected_delivery_method() -> SupplierMarketManager.DeliveryMethod:
	if opt_delivery != null and opt_delivery.selected == 1:
		return SupplierMarketManager.DeliveryMethod.SCHEDULED_DELIVERY
	return SupplierMarketManager.DeliveryMethod.IMMEDIATE_PICKUP


func _on_confirm_purchase() -> void:
	var receipt: Dictionary = SupplierMarketManager.checkout_cart(_get_selected_delivery_method())
	if bool(receipt.get("ok", false)):
		show_receipt(receipt)


func show_receipt(receipt: Dictionary) -> void:
	if receipt_overlay == null or receipt_body == null:
		return
	var lines: PackedStringArray = [
		"RECEIPT #%s" % String(receipt.get("receipt_no", "")),
		"Supplier: %s" % String(receipt.get("supplier_name", "")),
		"Delivery: %s (%s)" % [String(receipt.get("delivery_method", "")), String(receipt.get("delivery_status", ""))],
		"--------------------------------",
	]
	for item: Dictionary in receipt.get("items", []):
		lines.append("• %dx %s — %s" % [int(item["units"]), String(item["display_name"]), PesoMoney.format_php(int(item["line_total_centavos"]), true)])
	lines.append("--------------------------------")
	lines.append("TOTAL PAID: %s" % String(receipt.get("total_formatted", "")))
	lines.append("REMAINING CASH: %s" % PesoMoney.format_php(int(receipt.get("remaining_cash_centavos", 0)), true))
	receipt_body.text = "\n".join(lines)
	receipt_overlay.visible = true
