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


func _ready() -> void:
	_refresh_top_bar()
	EventBus.wallet_balance_changed.connect(_on_wallet_changed)
	OrderManager.order_created.connect(func(_o: CustomerOrder) -> void: _refresh_top_bar())
	OrderManager.orders_changed.connect(_refresh_top_bar)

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
	if btn_restaurant != null:
		btn_restaurant.button_pressed = true
		btn_restaurant.pressed.connect(close_all_modals)

	if btn_kitchen_toggle != null and kitchen_panel != null:
		btn_kitchen_toggle.toggled.connect(func(pressed: bool) -> void:
			AudioManager.play_ui_tap()
			kitchen_panel.visible = pressed
			EventBus.camera_preset_requested.emit(&"kitchen" if pressed else &"counter")
		)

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

	if _market_ui != null:
		_market_ui.market_closed.connect(func() -> void: _set_player_controls(true))
	if _inventory_ui != null:
		_inventory_ui.inventory_closed.connect(func() -> void: _set_player_controls(true))
		_inventory_ui.open_market_requested.connect(func() -> void: open_market_modal(&"wet_market"))
	if _cooking_ui != null:
		_cooking_ui.cooking_closed.connect(func() -> void: _set_player_controls(true))
	if _dialogue_ui != null:
		_dialogue_ui.dialogue_closed.connect(func() -> void: _set_player_controls(true))
		_dialogue_ui.cook_order_requested.connect(func(rid: String) -> void: open_cooking_modal(rid))
	if _register_ui != null:
		_register_ui.register_closed.connect(func() -> void: _set_player_controls(true))
		_register_ui.open_receipt_requested.connect(func(rec: Dictionary) -> void:
			if _receipt_ui != null:
				_receipt_ui.show_receipt(rec)
		)
		_register_ui.open_accounting_requested.connect(func() -> void: open_accounting_modal())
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
		var count: int = get_tree().get_nodes_in_group(&"customers").size()
		lbl_customers.text = "%d / 8" % maxi(count, 4)


func _on_wallet_changed(_new_bal: int, _delta: int, _reason: String) -> void:
	_refresh_top_bar()
