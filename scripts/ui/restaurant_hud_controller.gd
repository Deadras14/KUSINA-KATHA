extends Control
## Controller for Restaurant_HUD.tscn connecting Top Bar, Customer Dialogue, Kitchen Panel,
## Main Action Buttons (Inventory, Restaurant, Upgrade, Market, Settings), and physical Storage interactions.

@onready var lbl_cash: Label = %CashBalanceLabel
@onready var lbl_stage: Label = %StageLabel
@onready var lbl_customers: Label = %CustomerCountLabel
@onready var kitchen_panel: PanelContainer = %KitchenInteractionPanel
@onready var btn_inventory: Button = %BtnInventory
@onready var btn_restaurant: Button = %BtnRestaurant
@onready var btn_upgrade: Button = %BtnUpgrade
@onready var btn_market: Button = %BtnMarket
@onready var btn_settings: Button = %BtnSettings
@onready var btn_kitchen_toggle: Button = %BtnKitchenPanelToggle

var _market_ui: SupplierMarketUI = null
var _inventory_ui: InventoryUI = null
var _cooking_ui: CookingUI = null
var _dialogue_ui: CustomerDialogueUI = null
var _register_ui: CashRegisterUI = null
var _receipt_ui: ReceiptUI = null
var _accounting_ui: DailyAccountingUI = null
var _business_ui: BusinessManagementUI = null
var _build_ui: BuildModeUI = null
var _utang_ui: UtangLedgerUI = null
var _custom_ui: CharacterCustomizationUI = null
var _daily_ops_ui: KarinderyaDailyOpsUI = null


func _ready() -> void:
	_refresh_top_bar()
	EventBus.wallet_balance_changed.connect(_on_wallet_changed)
	OrderManager.order_created.connect(func(_o: CustomerOrder) -> void: _refresh_top_bar())
	OrderManager.orders_changed.connect(_refresh_top_bar)
	OrderManager.menu_stock_changed.connect(_refresh_top_bar)
	if PaymentProcessor != null and PaymentProcessor.has_signal("pending_payments_changed"):
		PaymentProcessor.pending_payments_changed.connect(_refresh_top_bar)

	var main_buttons: Array[Button] = [btn_inventory, btn_restaurant, btn_upgrade, btn_market, btn_settings]
	for b: Button in main_buttons:
		if b != null:
			b.pressed.connect(func() -> void:
				_select_main_button(b, main_buttons)
			)

	if btn_inventory != null:
		btn_inventory.pressed.connect(func() -> void: open_inventory_modal(&"ALL"))
	if btn_market != null:
		btn_market.pressed.connect(func() -> void: open_market_modal(&"wet_market"))
	if btn_upgrade != null:
		btn_upgrade.pressed.connect(func() -> void: open_business_modal("Overview"))
	if btn_settings != null:
		btn_settings.pressed.connect(func() -> void: open_build_mode_modal("Furniture Catalog"))
	if btn_restaurant != null:
		btn_restaurant.button_pressed = true
		btn_restaurant.pressed.connect(close_all_modals)

	if btn_kitchen_toggle != null:
		btn_kitchen_toggle.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			open_cooking_modal("chicken_adobo")
		)

	# Wire quick KitchenInteractionPanel buttons & clickable CustomerDialoguePanel so ZERO dead buttons exist!
	var quick_btns: Array[Array] = [
		["KitchenInteractionPanel/KitchenVBox/ActionsGrid/BtnWash", "chicken_adobo"],
		["KitchenInteractionPanel/KitchenVBox/ActionsGrid/BtnChop", "chicken_adobo"],
		["KitchenInteractionPanel/KitchenVBox/ActionsGrid/BtnCook", "chicken_adobo"],
		["KitchenInteractionPanel/KitchenVBox/ActionsGrid/BtnPlate", "chicken_adobo"],
	]
	for qb: Array in quick_btns:
		var bn: Button = get_node_or_null(qb[0]) as Button
		if bn != null:
			bn.pressed.connect(func() -> void: open_cooking_modal(qb[1]))

	var cust_card: Control = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel") as Control
	if cust_card != null:
		cust_card.mouse_filter = Control.MOUSE_FILTER_STOP
		cust_card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				open_dialogue_modal()
		)

	# Add quick Orders & Register buttons to MainActionsRow for 1-tap access
	var act_row: HBoxContainer = get_node_or_null("BottomMargin/BottomHBox/MainActionsRow") as HBoxContainer
	if act_row != null:
		var btn_orders: Button = Button.new()
		btn_orders.name = "BtnOrdersQuick"
		btn_orders.text = "Orders"
		btn_orders.custom_minimum_size = Vector2(104, 60)
		btn_orders.pressed.connect(func() -> void: open_dialogue_modal())
		act_row.add_child(btn_orders)
		act_row.move_child(btn_orders, 0)

		var btn_reg: Button = Button.new()
		btn_reg.name = "BtnRegisterQuick"
		btn_reg.text = "Register"
		btn_reg.custom_minimum_size = Vector2(112, 60)
		btn_reg.pressed.connect(func() -> void: open_cash_register_modal())
		act_row.add_child(btn_reg)
		act_row.move_child(btn_reg, 1)

		var btn_itsura: Button = Button.new()
		btn_itsura.name = "BtnItsuraQuick"
		btn_itsura.text = "Itsura"
		btn_itsura.custom_minimum_size = Vector2(96, 60)
		btn_itsura.pressed.connect(func() -> void: open_customization_modal())
		act_row.add_child(btn_itsura)
		act_row.move_child(btn_itsura, 2)

		var btn_ops: Button = Button.new()
		btn_ops.name = "BtnDailyOpsQuick"
		btn_ops.text = "Rice/Ops"
		btn_ops.custom_minimum_size = Vector2(106, 60)
		btn_ops.pressed.connect(func() -> void: open_daily_ops_modal("Rice Cooker"))
		act_row.add_child(btn_ops)
		act_row.move_child(btn_ops, 3)

	call_deferred("_bind_modals_and_storage_interactables")


func _bind_modals_and_storage_interactables() -> void:
	var hud_layer: Node = get_parent()
	if hud_layer != null:
		_market_ui = hud_layer.get_node_or_null("Supplier_Market") as SupplierMarketUI
		_inventory_ui = hud_layer.get_node_or_null("Inventory_UI") as InventoryUI
		_cooking_ui = hud_layer.get_node_or_null("Cooking_UI") as CookingUI
		_dialogue_ui = hud_layer.get_node_or_null("Customer_Dialogue") as CustomerDialogueUI
		_register_ui = hud_layer.get_node_or_null("Cash_Register_UI") as CashRegisterUI
		_receipt_ui = hud_layer.get_node_or_null("Receipt_UI") as ReceiptUI
		_accounting_ui = hud_layer.get_node_or_null("Daily_Accounting_UI") as DailyAccountingUI
		_business_ui = hud_layer.get_node_or_null("Business_Management_UI") as BusinessManagementUI
		_build_ui = hud_layer.get_node_or_null("Build_Mode_UI") as BuildModeUI
		_utang_ui = hud_layer.get_node_or_null("Utang_Ledger_UI") as UtangLedgerUI
		_custom_ui = hud_layer.get_node_or_null("Character_Customization_UI") as CharacterCustomizationUI
		_daily_ops_ui = hud_layer.get_node_or_null("Karinderya_Daily_Ops_UI") as KarinderyaDailyOpsUI

	if _market_ui != null:
		_market_ui.market_closed.connect(func() -> void: _set_player_controls(true))
	if _inventory_ui != null:
		_inventory_ui.inventory_closed.connect(func() -> void: _set_player_controls(true))
		_inventory_ui.open_market_requested.connect(func() -> void: open_market_modal(&"wet_market"))
	if _cooking_ui != null:
		_cooking_ui.cooking_closed.connect(func() -> void: _set_player_controls(true))
		_cooking_ui.open_orders_requested.connect(func() -> void: open_dialogue_modal())
	if _dialogue_ui != null:
		_dialogue_ui.dialogue_closed.connect(func() -> void: _set_player_controls(true))
		_dialogue_ui.cook_order_requested.connect(func(rid: String) -> void: open_cooking_modal(rid))
		_dialogue_ui.open_register_requested.connect(func(ord: CustomerOrder) -> void: open_cash_register_modal(ord))
	if _register_ui != null:
		_register_ui.register_closed.connect(func() -> void: _set_player_controls(true))
		_register_ui.open_receipt_requested.connect(func(rec: Dictionary) -> void:
			if _receipt_ui != null:
				_receipt_ui.show_receipt(rec)
		)
		_register_ui.open_accounting_requested.connect(func() -> void: open_accounting_modal())
		_register_ui.open_utang_requested.connect(func() -> void: open_utang_modal())
	if _utang_ui != null:
		_utang_ui.utang_ui_closed.connect(func() -> void: _set_player_controls(true))
	if _custom_ui != null:
		_custom_ui.customization_closed.connect(func() -> void: _set_player_controls(true))
	if _daily_ops_ui != null:
		_daily_ops_ui.ops_closed.connect(func() -> void: _set_player_controls(true))
	if _accounting_ui != null:
		_accounting_ui.accounting_closed.connect(func() -> void: _set_player_controls(true))
	if _business_ui != null:
		_business_ui.business_closed.connect(func() -> void: _set_player_controls(true))
	if _build_ui != null:
		_build_ui.build_mode_closed.connect(func() -> void: _set_player_controls(true))

	# Connect physical Refrigerator, Dry Storage Shelf, Gas Stove, Food Display, Dining Table & Cash Register!
	for node: Node in get_tree().get_nodes_in_group(&"interactables"):
		if node is Interactable:
			var inter: Interactable = node as Interactable
			if inter.category == Interactable.Category.REFRIGERATOR:
				inter.interacted.connect(func(_actor: Node3D, _i: Interactable) -> void:
					open_inventory_modal(&"REFRIGERATOR")
				)
			elif inter.category == Interactable.Category.STORAGE_SHELF:
				inter.interacted.connect(func(_actor: Node3D, _i: Interactable) -> void:
					open_inventory_modal(&"DRY_STORAGE")
				)
			elif inter.category == Interactable.Category.STOVE:
				inter.interacted.connect(func(_actor: Node3D, _i: Interactable) -> void:
					open_cooking_modal("chicken_adobo")
				)
			elif inter.category == Interactable.Category.FOOD_DISPLAY or inter.category == Interactable.Category.DINING_TABLE:
				inter.interacted.connect(func(_actor: Node3D, _i: Interactable) -> void:
					open_dialogue_modal()
				)
			elif inter.category == Interactable.Category.CASH_REGISTER:
				inter.interacted.connect(func(_actor: Node3D, _i: Interactable) -> void:
					open_cash_register_modal()
				)


func open_market_modal(supplier_id: StringName = &"wet_market") -> void:
	if _inventory_ui != null:
		_inventory_ui.visible = false
	if _market_ui != null:
		_market_ui.open_market(supplier_id)
		_set_player_controls(false)


func open_inventory_modal(storage_tab: StringName = &"ALL") -> void:
	if _market_ui != null:
		_market_ui.visible = false
	if _inventory_ui != null:
		_inventory_ui.open_inventory(storage_tab)
		_set_player_controls(false)


func open_cooking_modal(recipe_id: String = "chicken_adobo") -> void:
	if _market_ui != null:
		_market_ui.visible = false
	if _inventory_ui != null:
		_inventory_ui.visible = false
	if _dialogue_ui != null:
		_dialogue_ui.visible = false
	if _cooking_ui != null:
		_cooking_ui.open_cooking(recipe_id)
		_set_player_controls(false)


func open_dialogue_modal(agent: CustomerAIAgent = null) -> void:
	if _market_ui != null:
		_market_ui.visible = false
	if _inventory_ui != null:
		_inventory_ui.visible = false
	if _cooking_ui != null:
		_cooking_ui.visible = false
	if _dialogue_ui != null:
		_dialogue_ui.open_for_customer(agent)
		_set_player_controls(false)


func open_cash_register_modal(order: CustomerOrder = null) -> void:
	close_all_modals()
	if _register_ui != null:
		_register_ui.open_register(order)
		_set_player_controls(false)


func open_accounting_modal() -> void:
	close_all_modals()
	if _accounting_ui != null:
		_accounting_ui.open_accounting()
		_set_player_controls(false)


func open_business_modal(tab_name: String = "Overview") -> void:
	close_all_modals()
	if _business_ui != null:
		_business_ui.open_dashboard(tab_name)
		_set_player_controls(false)


func open_build_mode_modal(tab_name: String = "Furniture Catalog") -> void:
	close_all_modals()
	if _build_ui != null:
		_build_ui.open_build_mode(tab_name)
		_set_player_controls(false)


func open_utang_modal() -> void:
	close_all_modals()
	if _utang_ui != null:
		_utang_ui.open_ledger()
		_set_player_controls(false)


func open_customization_modal() -> void:
	close_all_modals()
	if _custom_ui != null:
		_custom_ui.open_customization()
		_set_player_controls(false)


func open_daily_ops_modal(tab_name: String = "Rice Cooker") -> void:
	close_all_modals()
	if _daily_ops_ui != null:
		_daily_ops_ui.open_ops(tab_name)
		_set_player_controls(false)


func close_all_modals() -> void:
	if _market_ui != null:
		_market_ui.visible = false
	if _inventory_ui != null:
		_inventory_ui.visible = false
	if _cooking_ui != null:
		_cooking_ui.visible = false
	if _dialogue_ui != null:
		_dialogue_ui.visible = false
	if _register_ui != null:
		_register_ui.visible = false
	if _receipt_ui != null:
		_receipt_ui.visible = false
	if _accounting_ui != null:
		_accounting_ui.visible = false
	if _business_ui != null:
		_business_ui.visible = false
	if _build_ui != null:
		_build_ui.visible = false
	if _utang_ui != null:
		_utang_ui.visible = false
	if _custom_ui != null:
		_custom_ui.visible = false
	if _daily_ops_ui != null:
		_daily_ops_ui.visible = false
	_set_player_controls(true)


func _set_player_controls(enabled: bool) -> void:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player != null:
		player.set("controls_enabled", enabled)


func _select_main_button(active_btn: Button, all_buttons: Array[Button]) -> void:
	AudioManager.play_ui_tap()
	for b: Button in all_buttons:
		if b != null:
			b.set_pressed_no_signal(b == active_btn)


func _refresh_top_bar() -> void:
	if lbl_cash != null:
		lbl_cash.text = PesoMoney.format_php(EconomyManager.wallet_centavos, true)
	if lbl_stage != null:
		var stg: StageDefinitionResource = ProgressionManager.get_current_stage()
		lbl_stage.text = "Arc %d • Stage %d/300" % [stg.arc_index, stg.stage_number]
	if lbl_customers != null:
		var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
		var live_cnt: int = spawner.active_customers.size() if spawner != null else get_tree().get_nodes_in_group(&"customers").size()
		var cap: int = RestaurantBuilding.get_total_seating_capacity() if RestaurantBuilding != null else 4
		lbl_customers.text = "%d / %d" % [live_cnt, cap]

	# Live-update Orders & Register HUD button badges so the player never misses an order or payment!
	var btn_ord_q: Button = get_node_or_null("BottomMargin/BottomHBox/MainActionsRow/BtnOrdersQuick") as Button
	if btn_ord_q != null:
		var ready_cnt: int = 0
		for ao: CustomerOrder in OrderManager.active_orders:
			if OrderManager.can_serve_order(ao):
				ready_cnt += 1
		if ready_cnt > 0:
			btn_ord_q.text = "Orders (%d ✓)" % ready_cnt
		elif not OrderManager.active_orders.is_empty():
			btn_ord_q.text = "Orders (%d)" % OrderManager.active_orders.size()
		else:
			btn_ord_q.text = "Orders"

	var btn_reg_q: Button = get_node_or_null("BottomMargin/BottomHBox/MainActionsRow/BtnRegisterQuick") as Button
	if btn_reg_q != null:
		var pay_cnt: int = 0
		for ao: CustomerOrder in OrderManager.active_orders:
			if ao.status == CustomerOrder.OrderStatus.SERVED:
				pay_cnt += 1
		btn_reg_q.text = "Register (%d ₱)" % pay_cnt if pay_cnt > 0 else "Register"

	# Live-sync bottom-left CustomerDialoguePanel with actual OrderManager active orders!
	var cust_name_lbl: Label = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel/DialogueHBox/TextVBox/HeaderRow/CustName") as Label
	var status_lbl: Label = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel/DialogueHBox/TextVBox/HeaderRow/OrderStatusBadge/StatusText") as Label
	var dial_lbl: Label = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel/DialogueHBox/TextVBox/DialogueText") as Label
	var d1_lbl: Label = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel/DialogueHBox/TextVBox/OrderPreviewRow/Dish1Label") as Label
	var d2_lbl: Label = get_node_or_null("BottomMargin/BottomHBox/CustomerDialoguePanel/DialogueHBox/TextVBox/OrderPreviewRow/Dish2Label") as Label
	if not OrderManager.active_orders.is_empty():
		var o: CustomerOrder = OrderManager.active_orders[0]
		if cust_name_lbl != null: cust_name_lbl.text = "%s (%s)" % [o.customer_name.to_upper(), o.order_id]
		if status_lbl != null: status_lbl.text = "READY TO SERVE" if OrderManager.can_serve_order(o) else "ORDER IN KITCHEN"
		if dial_lbl != null: dial_lbl.text = "\"Pabili po ng %s!\" (Tap to manage order)" % o.get_order_summary_text()
		if d1_lbl != null and not o.food_items.is_empty(): d1_lbl.text = "1x " + String(o.food_items[0].get("recipe_name", "Ulam"))
		if d2_lbl != null: d2_lbl.text = PesoMoney.format_php(o.total_price_centavos, true)
	else:
		if cust_name_lbl != null: cust_name_lbl.text = "KARINDERYA COUNTER"
		if status_lbl != null: status_lbl.text = "WAITING FOR CUSTOMERS"
		if dial_lbl != null: dial_lbl.text = "Customers are walking in! Tap Orders or Kitchen to prepare dishes."
		if d1_lbl != null: d1_lbl.text = "Kitchen Ready"
		if d2_lbl != null: d2_lbl.text = "Tap Orders"


func _on_wallet_changed(_new_bal: int, _delta: int, _reason: String) -> void:
	_refresh_top_bar()
