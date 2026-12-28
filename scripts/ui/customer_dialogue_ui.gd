class_name CustomerDialogueUI
extends Control
## Interactive Customer Dialogue & Easy Restaurant Service Panel.
## Displays customer name/archetype, Filipino/Taglish dialogue, per-dish stock badges with 1-tap Cook buttons,
## 1-tap Serve Order, and 1-tap Collect Payment (Register) shortcut.

signal dialogue_closed()
signal cook_order_requested(recipe_id: String)
signal open_register_requested(order: CustomerOrder)

@onready var lbl_customer_name: Label = %LblCustomerName
@onready var lbl_archetype: Label = %LblArchetype
@onready var lbl_dialogue: Label = %LblDialogue
@onready var lbl_order_summary: Label = %LblOrderSummary
@onready var order_items_box: VBoxContainer = %OrderItemsBox
@onready var bar_patience: ProgressBar = %BarPatience
@onready var lbl_service_stats: Label = %LblServiceStats
@onready var lbl_reputation: Label = %LblReputation
@onready var lbl_status_banner: Label = %LblStatusBanner
@onready var orders_list_box: VBoxContainer = %OrdersListBox
@onready var btn_cook_order: Button = %BtnCookOrder
@onready var btn_serve_dish: Button = %BtnServeDish
@onready var btn_collect_payment: Button = %BtnCollectPayment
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
	if btn_collect_payment != null:
		btn_collect_payment.pressed.connect(_on_collect_payment_pressed)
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
	# Prioritize any customer with an active order first so the player sees actionable orders immediately!
	var active: Array[CustomerOrder] = OrderManager.active_orders
	if not active.is_empty():
		_selected_order = active[0]
		_select_agent_by_uid(_selected_order.customer_id)
		return
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null and not spawner.active_customers.is_empty():
		for a: CustomerAIAgent in spawner.active_customers:
			if is_instance_valid(a):
				_selected_agent = a
				_selected_order = a.current_order
				return
	_selected_agent = null
	_selected_order = null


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


func _get_first_missing_recipe_id(order: CustomerOrder) -> String:
	if order == null:
		return "chicken_adobo"
	for item: Dictionary in order.food_items:
		var rid: String = String(item.get("recipe_id", ""))
		var qty: int = int(item.get("qty", 1))
		if OrderManager.get_display_servings(StringName(rid)) < qty:
			return rid
	if not order.food_items.is_empty():
		return String(order.food_items[0].get("recipe_id", "chicken_adobo"))
	return "chicken_adobo"


func _refresh_selected_customer() -> void:
	if is_instance_valid(_selected_agent):
		if _selected_agent.current_order != null:
			_selected_order = _selected_agent.current_order
		var arch: Dictionary = CustomerArchetypeDB.get_archetype(_selected_agent.archetype_id)
		if lbl_customer_name != null:
			lbl_customer_name.text = _selected_agent.customer_display_name
		if lbl_archetype != null:
			lbl_archetype.text = "%s  •  %s" % [String(arch.get("title", "Customer")), _state_to_label(_selected_agent.ai_state)]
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

	if order_items_box != null:
		for c: Node in order_items_box.get_children():
			c.queue_free()

	if _selected_order != null:
		var order_type_str: String = "Takeaway" if _selected_order.order_type == CustomerOrder.OrderType.TAKEAWAY else "Dine-In"
		var status_str: String = _order_status_label(_selected_order.status)
		if lbl_order_summary != null:
			lbl_order_summary.text = "%s (%s)  •  Total: %s  •  Status: %s" % [
				_selected_order.order_id,
				order_type_str,
				PesoMoney.format_php(_selected_order.total_price_centavos, true),
				status_str,
			]

		# Per-dish rows with instant status badge & 1-tap Cook button for missing items!
		var missing_rid: String = ""
		if order_items_box != null:
			for item: Dictionary in _selected_order.food_items:
				var rid: String = String(item.get("recipe_id", ""))
				var rname: String = String(item.get("recipe_name", rid))
				var qty: int = int(item.get("qty", 1))
				var stock: int = OrderManager.get_display_servings(StringName(rid))
				var is_ready: bool = stock >= qty
				if not is_ready and missing_rid.is_empty():
					missing_rid = rid

				var row: HBoxContainer = HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				var item_lbl: Label = Label.new()
				item_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				item_lbl.add_theme_font_size_override("font_size", 15)
				if is_ready:
					item_lbl.text = "✓ %dx %s  (In Display: %d — Ready!)" % [qty, rname, stock]
					item_lbl.add_theme_color_override("font_color", Color(0.14, 0.48, 0.24, 1))
				else:
					item_lbl.text = "✗ %dx %s  (In Display: %d — Needs Cooking)" % [qty, rname, stock]
					item_lbl.add_theme_color_override("font_color", Color(0.76, 0.22, 0.12, 1))
				row.add_child(item_lbl)

				if not is_ready:
					var quick_cook: Button = Button.new()
					quick_cook.custom_minimum_size = Vector2(145, 32)
					quick_cook.text = "Cook Now →"
					var cap_rid: String = rid
					quick_cook.pressed.connect(func() -> void:
						AudioManager.play_ui_tap()
						close_dialogue()
						cook_order_requested.emit(cap_rid)
					)
					row.add_child(quick_cook)
				order_items_box.add_child(row)

		var can_serve: bool = _selected_order.status != CustomerOrder.OrderStatus.SERVED \
			and _selected_order.status != CustomerOrder.OrderStatus.PAID \
			and _selected_order.status != CustomerOrder.OrderStatus.CANCELLED \
			and OrderManager.can_serve_order(_selected_order)
		var can_pay: bool = _selected_order.status == CustomerOrder.OrderStatus.SERVED \
			or (is_instance_valid(_selected_agent) and (_selected_agent.ai_state == CustomerAIAgent.AIState.REQUESTING_BILL or _selected_agent.ai_state == CustomerAIAgent.AIState.PAYING))

		if btn_serve_dish != null:
			btn_serve_dish.disabled = not can_serve
			btn_serve_dish.text = "✓ SERVE ORDER NOW!" if can_serve else "Serve Order (Cook First)"
		if btn_cook_order != null:
			btn_cook_order.disabled = _selected_order.food_items.is_empty()
			if not missing_rid.is_empty():
				var mrec: Dictionary = CookingManager.validator.get_recipe(StringName(missing_rid))
				btn_cook_order.text = "Cook %s →" % String(mrec.get("recipe_name", missing_rid))
			else:
				btn_cook_order.text = "Open Kitchen"
		if btn_collect_payment != null:
			btn_collect_payment.disabled = not can_pay
			btn_collect_payment.text = "₱ COLLECT PAYMENT!" if can_pay else "₱ Register"
	else:
		if lbl_order_summary != null:
			lbl_order_summary.text = "No active order selected. Display stock: %s" % _format_display_stock_summary()
		if btn_serve_dish != null:
			btn_serve_dish.disabled = true
			btn_serve_dish.text = "Serve Order"
		if btn_cook_order != null:
			btn_cook_order.disabled = false
			btn_cook_order.text = "Cook in Kitchen"
		if btn_collect_payment != null:
			var pay_cnt: int = 0
			for ao: CustomerOrder in OrderManager.active_orders:
				if ao.status == CustomerOrder.OrderStatus.SERVED:
					pay_cnt += 1
			btn_collect_payment.disabled = pay_cnt == 0
			btn_collect_payment.text = "₱ Register (%d)" % pay_cnt if pay_cnt > 0 else "₱ Register"


func _refresh_orders_list() -> void:
	if orders_list_box == null:
		return
	for c: Node in orders_list_box.get_children():
		c.queue_free()

	var orders: Array[CustomerOrder] = OrderManager.active_orders
	if orders.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "No pending kitchen orders right now. Cook ahead or wait for customers!"
		empty_lbl.add_theme_color_override("font_color", Color(0.55, 0.45, 0.36, 1))
		orders_list_box.add_child(empty_lbl)
		return

	for order: CustomerOrder in orders:
		var row_btn: Button = Button.new()
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.custom_minimum_size = Vector2(0, 44)
		var tag: String = "[COOKING NEEDED]"
		if order.status == CustomerOrder.OrderStatus.SERVED:
			tag = "[₱ READY TO PAY]"
		elif OrderManager.can_serve_order(order):
			tag = "[✓ READY TO SERVE!]"
		var sel_prefix: String = "▶ " if order == _selected_order else "   "
		row_btn.text = "%s%s • %s — %s  %s" % [
			sel_prefix,
			order.order_id,
			order.customer_name,
			order.get_order_summary_text(),
			tag,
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
	var target_recipe: String = _get_first_missing_recipe_id(_selected_order)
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


func _on_collect_payment_pressed() -> void:
	AudioManager.play_ui_tap()
	var order_to_pay: CustomerOrder = _selected_order
	close_dialogue()
	open_register_requested.emit(order_to_pay)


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
		CustomerOrder.OrderStatus.SERVED: return "Served (Ready to Pay)"
		CustomerOrder.OrderStatus.PAID: return "Paid"
		CustomerOrder.OrderStatus.CANCELLED: return "Cancelled"
		_: return "Unknown"
