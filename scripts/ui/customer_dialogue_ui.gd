class_name CustomerDialogueUI
extends Control
## Interactive Customer Dialogue & Active Restaurant Service Panel (Phase 5).
## Displays customer portrait/name/archetype, Filipino/English dialogue, order details,
## patience bar, active kitchen orders, queue status, table occupancy, reputation, and Serve / Cook actions.

signal dialogue_closed()
signal cook_order_requested(recipe_id: String)

@onready var lbl_customer_name: Label = %LblCustomerName
@onready var lbl_archetype: Label = %LblArchetype
@onready var lbl_dialogue: Label = %LblDialogue
@onready var lbl_order_summary: Label = %LblOrderSummary
@onready var bar_patience: ProgressBar = %BarPatience
@onready var lbl_service_stats: Label = %LblServiceStats
@onready var lbl_reputation: Label = %LblReputation
@onready var lbl_status_banner: Label = %LblStatusBanner
@onready var orders_list_box: VBoxContainer = %OrdersListBox
@onready var btn_cook_order: Button = %BtnCookOrder
@onready var btn_serve_dish: Button = %BtnServeDish
@onready var btn_next_customer: Button = %BtnNextCustomer
@onready var btn_close: Button = %BtnClose

var _selected_agent: CustomerAIAgent = null
var _selected_order: CustomerOrder = null


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(close_dialogue)
	if btn_cook_order != null:
		btn_cook_order.pressed.connect(_on_cook_pressed)
	if btn_serve_dish != null:
		btn_serve_dish.pressed.connect(_on_serve_pressed)
	if btn_next_customer != null:
		btn_next_customer.pressed.connect(_on_next_customer_pressed)

	OrderManager.order_created.connect(func(_o: CustomerOrder) -> void: _refresh_if_visible())
	OrderManager.orders_changed.connect(_refresh_if_visible)
	OrderManager.menu_stock_changed.connect(_refresh_if_visible)


func _process(_delta: float) -> void:
	if visible and is_instance_valid(_selected_agent) and bar_patience != null:
		bar_patience.value = _selected_agent.get_patience_ratio() * 100.0


func open_for_customer(agent: CustomerAIAgent = null) -> void:
	visible = true
	if agent != null and is_instance_valid(agent):
		_selected_agent = agent
		_selected_order = agent.current_order
	else:
		_pick_first_active_customer()
	refresh_ui()


func close_dialogue() -> void:
	visible = false
	dialogue_closed.emit()


func set_status_message(msg: String) -> void:
	if lbl_status_banner != null:
		lbl_status_banner.text = msg


func refresh_ui() -> void:
	_refresh_service_header()
	_refresh_selected_customer()
	_refresh_orders_list()


func _refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func _pick_first_active_customer() -> void:
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null and not spawner.active_customers.is_empty():
		for a: CustomerAIAgent in spawner.active_customers:
			if is_instance_valid(a):
				_selected_agent = a
				_selected_order = a.current_order
				return
	_selected_agent = null
	var active: Array[CustomerOrder] = OrderManager.active_orders
	_selected_order = active[0] if not active.is_empty() else null


func _refresh_service_header() -> void:
	var q_mgr: QueueManager = get_tree().get_first_node_in_group(&"queue_manager") as QueueManager
	var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
	var q_len: int = q_mgr.get_queue_size() if q_mgr != null else 0
	var q_cap: int = q_mgr.max_queue_capacity if q_mgr != null else 5
	var t_occ: int = t_mgr.get_occupied_count() if t_mgr != null else 0
	var t_tot: int = t_mgr.seats.size() if t_mgr != null else 4
	var active_cnt: int = OrderManager.active_orders.size()

	if lbl_service_stats != null:
		lbl_service_stats.text = "Queue: %d/%d   |   Tables: %d/%d   |   Active Orders: %d   |   Served Today: %d" % [
			q_len, q_cap, t_occ, t_tot, active_cnt, OrderManager.total_customers_served
		]
	if lbl_reputation != null:
		lbl_reputation.text = "Reputation: %.1f / 100   ★" % OrderManager.restaurant_reputation


func _refresh_selected_customer() -> void:
	if is_instance_valid(_selected_agent):
		_selected_order = _selected_agent.current_order
		var arch: Dictionary = CustomerArchetypeDB.get_archetype(_selected_agent.archetype_id)
		if lbl_customer_name != null:
			lbl_customer_name.text = _selected_agent.customer_display_name
		if lbl_archetype != null:
			lbl_archetype.text = "%s  •  State: %s" % [String(arch.get("title", "Customer")), _state_to_label(_selected_agent.ai_state)]
		if lbl_dialogue != null:
			lbl_dialogue.text = "\"%s\"" % (_selected_agent.current_dialogue if not _selected_agent.current_dialogue.is_empty() else "Magandang araw! Ano pong masarap na ulam ngayon?")
		if bar_patience != null:
			bar_patience.value = _selected_agent.get_patience_ratio() * 100.0
	else:
		if lbl_customer_name != null:
			lbl_customer_name.text = "Karinderya Service Counter"
		if lbl_archetype != null:
			lbl_archetype.text = "Ready for Customers"
		if lbl_dialogue != null:
			lbl_dialogue.text = "\"Walang nakapila sa ngayon. Magluto ng mainit na ulam sa kusina para handa sa mga suki!\""
		if bar_patience != null:
			bar_patience.value = 100.0

	if _selected_order != null:
		var order_type_str: String = "Takeaway" if _selected_order.order_type == CustomerOrder.OrderType.TAKEAWAY else "Dine-In"
		var status_str: String = _order_status_label(_selected_order.status)
		if lbl_order_summary != null:
			lbl_order_summary.text = "%s (%s) — %s\nTotal: %s   |   Status: %s" % [
				_selected_order.order_id,
				order_type_str,
				_selected_order.get_order_summary_text(),
				PesoMoney.format_php(_selected_order.total_price_centavos, true),
				status_str,
			]
		var can_serve: bool = _selected_order.status != CustomerOrder.OrderStatus.SERVED \
			and _selected_order.status != CustomerOrder.OrderStatus.PAID \
			and _selected_order.status != CustomerOrder.OrderStatus.CANCELLED \
			and OrderManager.can_serve_order(_selected_order)
		if btn_serve_dish != null:
			btn_serve_dish.disabled = not can_serve
		if btn_cook_order != null:
			btn_cook_order.disabled = _selected_order.food_items.is_empty()
	else:
		if lbl_order_summary != null:
			lbl_order_summary.text = "No active order selected. Display stock: %s" % _format_display_stock_summary()
		if btn_serve_dish != null:
			btn_serve_dish.disabled = true
		if btn_cook_order != null:
			btn_cook_order.disabled = false


func _refresh_orders_list() -> void:
	if orders_list_box == null:
		return
	for c: Node in orders_list_box.get_children():
		c.queue_free()

	var orders: Array[CustomerOrder] = OrderManager.active_orders
	if orders.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "No pending kitchen orders."
		empty_lbl.add_theme_color_override("font_color", Color(0.55, 0.45, 0.36, 1))
		orders_list_box.add_child(empty_lbl)
		return

	for order: CustomerOrder in orders:
		var row_btn: Button = Button.new()
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.custom_minimum_size = Vector2(0, 44)
		var ready_tag: String = "[READY TO SERVE]" if OrderManager.can_serve_order(order) else "[COOKING NEEDED]"
		row_btn.text = "%s • %s — %s  %s" % [
			order.order_id,
			order.customer_name,
			order.get_order_summary_text(),
			ready_tag,
		]
		row_btn.pressed.connect(func() -> void:
			_selected_order = order
			_select_agent_by_uid(order.customer_id)
			refresh_ui()
		)
		orders_list_box.add_child(row_btn)


func _select_agent_by_uid(uid: String) -> void:
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner == null:
		return
	for a: CustomerAIAgent in spawner.active_customers:
		if is_instance_valid(a) and a.customer_uid == uid:
			_selected_agent = a
			return


func _on_cook_pressed() -> void:
	AudioManager.play_ui_tap()
	var target_recipe: String = "chicken_adobo"
	if _selected_order != null and not _selected_order.food_items.is_empty():
		target_recipe = String(_selected_order.food_items[0].get("recipe_id", "chicken_adobo"))
	close_dialogue()
	cook_order_requested.emit(target_recipe)


func _on_serve_pressed() -> void:
	AudioManager.play_ui_tap()
	if _selected_order == null:
		return
	if is_instance_valid(_selected_agent) and _selected_agent.current_order == _selected_order:
		var ok: bool = _selected_agent.receive_served_food()
		set_status_message("Served %s to %s!" % [_selected_order.get_order_summary_text(), _selected_agent.customer_display_name] if ok else "Dish not yet cooked in display!")
	else:
		var served: Dictionary = OrderManager.serve_order(_selected_order)
		set_status_message("Served order %s!" % _selected_order.order_id if bool(served.get("ok", false)) else String(served.get("reason", "Cannot serve")))
	refresh_ui()


func _on_next_customer_pressed() -> void:
	AudioManager.play_ui_tap()
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner == null or spawner.active_customers.is_empty():
		return
	var idx: int = spawner.active_customers.find(_selected_agent)
	var next_idx: int = (idx + 1) % spawner.active_customers.size()
	open_for_customer(spawner.active_customers[next_idx])


func _format_display_stock_summary() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for rid: String in OrderManager.display_menu_stock.keys():
		var q: int = OrderManager.get_display_servings(StringName(rid))
		if q > 0:
			var rdata: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			parts.append("%s (%d)" % [String(rdata.get("recipe_name", rid)), q])
	return ", ".join(parts) if not parts.is_empty() else "Empty (Cook in Kitchen)"


func _state_to_label(st: CustomerAIAgent.AIState) -> String:
	match st:
		CustomerAIAgent.AIState.ENTERING: return "Entering"
		CustomerAIAgent.AIState.WALKING_TO_QUEUE: return "Walking to Queue"
		CustomerAIAgent.AIState.QUEUING: return "In Queue"
		CustomerAIAgent.AIState.APPROACHING_COUNTER: return "At Counter"
		CustomerAIAgent.AIState.INSPECTING_MENU: return "Inspecting Menu"
		CustomerAIAgent.AIState.ORDERING: return "Ordering"
		CustomerAIAgent.AIState.WAITING_FOR_FOOD: return "Waiting for Food"
		CustomerAIAgent.AIState.FOOD_READY: return "Food Ready!"
		CustomerAIAgent.AIState.RECEIVING_ORDER: return "Receiving Order"
		CustomerAIAgent.AIState.WALKING_TO_TABLE: return "Going to Table"
		CustomerAIAgent.AIState.SITTING: return "Sitting"
		CustomerAIAgent.AIState.EATING: return "Eating"
		CustomerAIAgent.AIState.REQUESTING_BILL: return "Requesting Bill"
		CustomerAIAgent.AIState.PAYING: return "Paying"
		CustomerAIAgent.AIState.EXITING: return "Exiting"
		CustomerAIAgent.AIState.COMPLETED: return "Completed"
		CustomerAIAgent.AIState.LEAVING_DISSATISFIED: return "Left Dissatisfied"
		_: return "Spawning"


func _order_status_label(st: CustomerOrder.OrderStatus) -> String:
	match st:
		CustomerOrder.OrderStatus.PENDING: return "Pending"
		CustomerOrder.OrderStatus.IN_KITCHEN: return "In Kitchen"
		CustomerOrder.OrderStatus.READY: return "Ready to Serve"
		CustomerOrder.OrderStatus.SERVED: return "Served"
		CustomerOrder.OrderStatus.PAID: return "Paid"
		CustomerOrder.OrderStatus.CANCELLED: return "Cancelled"
		_: return "Unknown"
