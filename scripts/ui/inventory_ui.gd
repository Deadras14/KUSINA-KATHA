class_name InventoryUI
extends Control
## Complete Inventory & Physical Storage Management UI (All, Refrigerator, Freezer, Dry Storage, Kitchen Prep, History).

signal inventory_closed()
signal open_market_requested()

@onready var lbl_valuation: Label = %ValuationLabel
@onready var lbl_capacity: Label = %CapacityLabel
@onready var search_input: LineEdit = %InvSearchInput
@onready var opt_category: OptionButton = %InvCategoryFilter
@onready var opt_sort: OptionButton = %InvSortOption
@onready var items_grid: GridContainer = %InventoryGrid
@onready var detail_title: Label = %DetailTitleLabel
@onready var detail_body: Label = %DetailBodyLabel
@onready var detail_freshness_bar: ProgressBar = %DetailFreshnessBar
@onready var btn_move_fridge: Button = %BtnMoveFridge
@onready var btn_move_freezer: Button = %BtnMoveFreezer
@onready var btn_move_dry: Button = %BtnMoveDry
@onready var btn_move_kitchen: Button = %BtnMoveKitchen
@onready var btn_discard: Button = %BtnDiscardSlot
@onready var btn_buy_more: Button = %BtnBuyMore
@onready var btn_close: Button = %BtnCloseInventory

@onready var tab_all: Button = %TabAllStock
@onready var tab_fridge: Button = %TabFridge
@onready var tab_freezer: Button = %TabFreezer
@onready var tab_dry: Button = %TabDryStorage
@onready var tab_kitchen: Button = %TabKitchenPrep
@onready var tab_history: Button = %TabPurchaseHistory

var active_storage_tab: StringName = &"ALL"
var selected_slot_id: String = ""
var _storage_tabs: Dictionary = {}


func _ready() -> void:
	_storage_tabs = {
		&"ALL": tab_all,
		&"REFRIGERATOR": tab_fridge,
		&"FREEZER": tab_freezer,
		&"DRY_STORAGE": tab_dry,
		&"KITCHEN_STATION": tab_kitchen,
		&"HISTORY": tab_history,
	}
	for tid: StringName in _storage_tabs.keys():
		var b: Button = _storage_tabs[tid]
		if b != null:
			b.pressed.connect(func() -> void: select_storage_tab(tid))

	if opt_category != null:
		opt_category.clear()
		for pair: Array in [
			["All Categories", "ALL"],
			["Rice & Grains", "rice_grains"],
			["Meat", "meat"],
			["Seafood", "seafood"],
			["Vegetables", "vegetables"],
			["Eggs & Dairy", "eggs_dairy"],
			["Seasonings & Oil", "cooking_seasonings"],
			["Beverages", "beverages"],
		]:
			opt_category.add_item(pair[0])
			opt_category.set_item_metadata(opt_category.item_count - 1, pair[1])
		opt_category.item_selected.connect(func(_i: int) -> void: refresh_ui())

	if opt_sort != null:
		opt_sort.clear()
		opt_sort.add_item("Sort: Name", 0)
		opt_sort.add_item("Sort: Quantity", 1)
		opt_sort.add_item("Sort: Freshness (Urgent First)", 2)
		opt_sort.item_selected.connect(func(_i: int) -> void: refresh_ui())

	if search_input != null:
		search_input.text_changed.connect(func(_t: String) -> void: refresh_ui())

	if btn_move_fridge != null:
		btn_move_fridge.pressed.connect(func() -> void: _move_selected(&"REFRIGERATOR"))
	if btn_move_freezer != null:
		btn_move_freezer.pressed.connect(func() -> void: _move_selected(&"FREEZER"))
	if btn_move_dry != null:
		btn_move_dry.pressed.connect(func() -> void: _move_selected(&"DRY_STORAGE"))
	if btn_move_kitchen != null:
		btn_move_kitchen.pressed.connect(func() -> void: _move_selected(&"KITCHEN_STATION"))
	if btn_discard != null:
		btn_discard.pressed.connect(_discard_selected)
	if btn_buy_more != null:
		btn_buy_more.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			visible = false
			open_market_requested.emit()
		)
	if btn_close != null:
		btn_close.pressed.connect(close_inventory)

	InventoryManager.inventory_changed.connect(refresh_ui)
	select_storage_tab(&"ALL")


func open_inventory(storage_tab: StringName = &"ALL") -> void:
	visible = true
	select_storage_tab(storage_tab)


func close_inventory() -> void:
	AudioManager.play_ui_tap()
	visible = false
	inventory_closed.emit()


func select_storage_tab(tab_id: StringName) -> void:
	active_storage_tab = tab_id
	for tid: StringName in _storage_tabs.keys():
		var b: Button = _storage_tabs[tid]
		if b != null:
			b.set_pressed_no_signal(tid == tab_id)
	refresh_ui()


func refresh_ui() -> void:
	if lbl_valuation != null:
		lbl_valuation.text = "Cash: %s  |  Stock Value: %s  |  Waste: %s" % [
			PesoMoney.format_php(EconomyManager.wallet_centavos, true),
			PesoMoney.format_php(InventoryManager.get_total_inventory_valuation_centavos(), true),
			PesoMoney.format_php(InventoryManager.total_spoiled_waste_centavos, true),
		]
	if lbl_capacity != null:
		if active_storage_tab == &"ALL" or active_storage_tab == &"HISTORY":
			lbl_capacity.text = "Total Batches: %d  •  Sim Clock: %.1f hrs" % [InventoryManager.slots.size(), InventoryManager.sim_hours_elapsed]
		else:
			var cfg: Dictionary = InventoryManager.STORAGE_CONFIG.get(active_storage_tab, {})
			lbl_capacity.text = "%s — %d / %d Slots Used" % [
				String(cfg.get("label", String(active_storage_tab))),
				InventoryManager.get_storage_used_slots(active_storage_tab),
				InventoryManager.get_storage_capacity(active_storage_tab),
			]

	if items_grid == null:
		return
	for c: Node in items_grid.get_children():
		c.queue_free()

	if active_storage_tab == &"HISTORY":
		items_grid.columns = 1
		if SupplierMarketManager.transaction_history.is_empty():
			var l: Label = Label.new()
			l.text = "No supplier purchases recorded yet."
			items_grid.add_child(l)
		else:
			for tx: Dictionary in SupplierMarketManager.transaction_history:
				var p: PanelContainer = PanelContainer.new()
				p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var lbl: Label = Label.new()
				lbl.text = "%s  •  %s  •  %s  •  %s (%d items)" % [
					String(tx.get("receipt_no", "")),
					String(tx.get("supplier_name", "")),
					String(tx.get("total_formatted", "")),
					String(tx.get("delivery_status", "")),
					(tx.get("items", []) as Array).size(),
				]
				lbl.add_theme_font_size_override("font_size", 16)
				p.add_child(lbl)
				items_grid.add_child(p)
		_refresh_detail_panel()
		return

	items_grid.columns = 2
	var cat_filter: StringName = &"ALL"
	if opt_category != null and opt_category.selected >= 0:
		cat_filter = StringName(String(opt_category.get_item_metadata(opt_category.selected)))
	var sort_keys: Array[StringName] = [&"name", &"quantity", &"freshness"]
	var sort_by: StringName = sort_keys[clampi(opt_sort.selected if opt_sort != null else 0, 0, 2)]
	var q: String = search_input.text if search_input != null else ""

	var results: Array[InventorySlot] = InventoryManager.query_slots(active_storage_tab, cat_filter, q, sort_by)
	if results.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "No ingredients in this storage. Visit the Supplier Market to purchase supplies."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		items_grid.add_child(empty_l)
	else:
		if selected_slot_id.is_empty() or InventoryManager.find_slot(selected_slot_id) == null:
			selected_slot_id = results[0].slot_id
		for slot: InventorySlot in results:
			items_grid.add_child(_create_slot_card(slot))

	_refresh_detail_panel()


func _create_slot_card(slot: InventorySlot) -> PanelContainer:
	var data: IngredientData = InventoryManager.get_ingredient_data(slot.ingredient_id)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 108)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var tex: TextureRect = TextureRect.new()
	tex.custom_minimum_size = Vector2(54, 54)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if data != null and ResourceLoader.exists(data.icon_path):
		tex.texture = load(data.icon_path) as Texture2D
	hbox.add_child(tex)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 3)
	hbox.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var lbl_n: Label = Label.new()
	lbl_n.text = data.display_name if data != null else String(slot.ingredient_id)
	lbl_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_n.add_theme_font_size_override("font_size", 16)
	top_row.add_child(lbl_n)

	var badge: Label = Label.new()
	badge.text = " %s " % slot.get_freshness_label().to_upper()
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", _freshness_color(slot.get_freshness_state()))
	top_row.add_child(badge)

	var lbl_qty: Label = Label.new()
	var qty_str: String = data.format_base_quantity(slot.quantity_base) if data != null else str(slot.quantity_base)
	var stor_label: String = String(InventoryManager.STORAGE_CONFIG.get(slot.storage_location, {}).get("label", String(slot.storage_location)))
	lbl_qty.text = "%s  •  %s" % [qty_str, stor_label]
	lbl_qty.add_theme_font_size_override("font_size", 14)
	lbl_qty.add_theme_color_override("font_color", Color("#75533E"))
	vbox.add_child(lbl_qty)

	var btn_sel: Button = Button.new()
	btn_sel.text = "Inspect" if slot.slot_id != selected_slot_id else "Selected"
	btn_sel.custom_minimum_size = Vector2(96, 36)
	btn_sel.pressed.connect(func() -> void:
		AudioManager.play_ui_tap()
		selected_slot_id = slot.slot_id
		refresh_ui()
	)
	hbox.add_child(btn_sel)
	return card


func _refresh_detail_panel() -> void:
	var slot: InventorySlot = InventoryManager.find_slot(selected_slot_id)
	var has_slot: bool = (slot != null)
	if btn_move_fridge != null:
		btn_move_fridge.disabled = not has_slot or slot.storage_location == &"REFRIGERATOR"
	if btn_move_freezer != null:
		btn_move_freezer.disabled = not has_slot or slot.storage_location == &"FREEZER"
	if btn_move_dry != null:
		btn_move_dry.disabled = not has_slot or slot.storage_location == &"DRY_STORAGE"
	if btn_move_kitchen != null:
		btn_move_kitchen.disabled = not has_slot or slot.storage_location == &"KITCHEN_STATION"
	if btn_discard != null:
		btn_discard.disabled = not has_slot

	if not has_slot:
		if detail_title != null:
			detail_title.text = "Select an Ingredient"
		if detail_body != null:
			detail_body.text = "Tap any ingredient batch to inspect freshness, storage temperature, value, or move between storage zones."
		if detail_freshness_bar != null:
			detail_freshness_bar.value = 0.0
		return

	var data: IngredientData = InventoryManager.get_ingredient_data(slot.ingredient_id)
	if detail_title != null and data != null:
		detail_title.text = "%s (%s)" % [data.display_name, data.filipino_name]
	if detail_freshness_bar != null:
		detail_freshness_bar.value = slot.get_freshness_ratio() * 100.0
	if detail_body != null and data != null:
		var est_val: int = slot.get_estimated_value_centavos(data)
		var stor_lbl: String = String(InventoryManager.STORAGE_CONFIG.get(slot.storage_location, {}).get("label", ""))
		detail_body.text = "Quantity: %s\nStorage: %s\nFreshness: %s (%.1f hrs left)\nUnit Cost: %s / %s\nEstimated Value: %s" % [
			data.format_base_quantity(slot.quantity_base),
			stor_lbl,
			slot.get_freshness_label(),
			slot.remaining_fresh_hours,
			PesoMoney.format_php(slot.unit_cost_centavos, true),
			data.purchase_unit_label,
			PesoMoney.format_php(est_val, true),
		]


func _move_selected(dest_storage: StringName) -> void:
	if selected_slot_id.is_empty():
		return
	AudioManager.play_ui_tap()
	InventoryManager.move_slot_to_storage(selected_slot_id, dest_storage)


func _discard_selected() -> void:
	if selected_slot_id.is_empty():
		return
	AudioManager.play_ui_tap()
	InventoryManager.discard_slot(selected_slot_id)
	selected_slot_id = ""


func _freshness_color(state: InventorySlot.FreshnessState) -> Color:
	match state:
		InventorySlot.FreshnessState.FRESH:
			return Color("#2E8B57")
		InventorySlot.FreshnessState.USE_SOON:
			return Color("#C97A16")
		InventorySlot.FreshnessState.NEAR_EXPIRATION:
			return Color("#D94B24")
		_:
			return Color("#A61C1C")
