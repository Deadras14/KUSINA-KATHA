class_name CustomerAIAgent
extends CustomerCharacterController
## Complete 18-State Customer AI FSM extending CustomerCharacterController (preserving Phase 1/2 compatibility).
## Handles NavigationAgent3D movement, Queueing, Menu Inspection, Real Order Placement, Patience Decay,
## Serving, Dining/Eating, Payment Handoff, Satisfaction Feedback, and Departure.

signal state_changed(agent: CustomerAIAgent, new_state: AIState)
signal customer_departed_scene(agent: CustomerAIAgent, satisfied: bool)

enum AIState {
	SPAWNING = 0,
	ENTERING = 1,
	WALKING_TO_QUEUE = 2,
	QUEUING = 3,
	APPROACHING_COUNTER = 4,
	INSPECTING_MENU = 5,
	ORDERING = 6,
	WAITING_FOR_FOOD = 7,
	FOOD_READY = 8,
	RECEIVING_ORDER = 9,
	WALKING_TO_TABLE = 10,
	SITTING = 11,
	EATING = 12,
	REQUESTING_BILL = 13,
	PAYING = 14,
	EXITING = 15,
	COMPLETED = 16,
	LEAVING_DISSATISFIED = 17,
}

@export var ai_enabled: bool = false
@export var archetype_id: StringName = &"neighborhood_regular"
@export var walk_speed: float = 2.15
@export var eat_duration_sec: float = 10.0

@onready var nav_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
@onready var patience_bar_mesh: MeshInstance3D = get_node_or_null("PatienceIndicator3D") as MeshInstance3D
@onready var served_meal_mount: Node3D = get_node_or_null("ServedMealMount") as Node3D

var customer_uid: String = ""
var customer_display_name: String = "Suki"
var ai_state: AIState = AIState.SPAWNING
var max_patience_sec: float = 52.0
var remaining_patience_sec: float = 52.0
var current_order: CustomerOrder = null
var assigned_seat: CustomerSeat = null
var current_dialogue: String = ""
var queue_slot_index: int = -1

var _move_target: Vector3 = Vector3.ZERO
var _has_move_target: bool = false
var _state_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_pos: Vector3 = Vector3.ZERO
var _last_error: String = ""
var _entrance_pos: Vector3 = Vector3(0.0, 0.0, 3.85)
var _exit_pos: Vector3 = Vector3(0.0, 0.0, 6.65)
var _queue_mgr: QueueManager = null
var _table_mgr: DiningTableManager = null


func _ready() -> void:
	super._ready()
	if patience_bar_mesh != null:
		patience_bar_mesh.visible = ai_enabled


func configure_for_simulation(uid: String, display_name: String, arch_id: StringName, visual_preset: String, q_mgr: QueueManager, t_mgr: DiningTableManager) -> void:
	customer_uid = uid
	customer_display_name = display_name
	archetype_id = arch_id
	archetype_preset = visual_preset
	_queue_mgr = q_mgr
	_table_mgr = t_mgr

	var arch: Dictionary = CustomerArchetypeDB.get_archetype(arch_id)
	walk_speed = float(arch.get("walk_speed", 2.15))
	max_patience_sec = float(arch.get("base_patience_sec", 52.0)) * (0.85 + (OrderManager.restaurant_reputation / 300.0))
	remaining_patience_sec = max_patience_sec
	ai_enabled = true
	if is_inside_tree():
		load_archetype()
	if patience_bar_mesh != null:
		patience_bar_mesh.visible = true
	transition_to(AIState.ENTERING)


func transition_to(new_state: AIState) -> void:
	ai_state = new_state
	_state_timer = 0.0
	match new_state:
		AIState.ENTERING:
			_set_destination(_entrance_pos)
			play_customer_state(&"Walking")
		AIState.WALKING_TO_QUEUE:
			if _queue_mgr != null:
				queue_slot_index = _queue_mgr.join_queue(self)
				if queue_slot_index < 0:
					current_dialogue = "Ang haba na ng pila! Balik na lang ako mamaya."
					transition_to(AIState.LEAVING_DISSATISFIED)
					return
				_set_destination(_queue_mgr.get_slot_world_position(queue_slot_index))
			play_customer_state(&"Walking")
		AIState.QUEUING:
			_has_move_target = false
			play_customer_state(&"Standing")
			if queue_slot_index == 0:
				transition_to(AIState.APPROACHING_COUNTER)
		AIState.APPROACHING_COUNTER:
			if _queue_mgr != null:
				_set_destination(_queue_mgr.get_slot_world_position(0))
			play_customer_state(&"Walking")
		AIState.INSPECTING_MENU:
			_has_move_target = false
			play_customer_state(&"LookingAround")
			_state_timer = 1.2
		AIState.ORDERING:
			play_customer_state(&"Talking")
			_place_real_order()
		AIState.WAITING_FOR_FOOD:
			play_customer_state(&"Standing")
			if current_order != null and current_order.order_type == CustomerOrder.OrderType.TAKEAWAY and _queue_mgr != null:
				_set_destination(_queue_mgr.get_takeaway_pickup_position())
		AIState.FOOD_READY:
			play_customer_state(&"PaymentReady")
		AIState.RECEIVING_ORDER:
			play_customer_state(&"Talking")
			if _queue_mgr != null:
				_queue_mgr.leave_queue(self)
			_state_timer = 0.8
		AIState.WALKING_TO_TABLE:
			if _table_mgr != null:
				assigned_seat = _table_mgr.find_and_reserve_seat(customer_uid)
			if assigned_seat != null:
				_set_destination(assigned_seat.global_position)
				play_customer_state(&"Walking")
			else:
				# No free seat -> convert smoothly to takeaway pickup
				transition_to(AIState.REQUESTING_BILL)
		AIState.SITTING:
			_has_move_target = false
			_clear_carried_meal()
			if assigned_seat != null:
				global_position = assigned_seat.global_position
				look_at(assigned_seat.get_look_target_world(), Vector3.UP)
				if current_order != null:
					var rec: Dictionary = CookingManager.validator.get_recipe(current_order.get_primary_recipe_id())
					assigned_seat.show_served_meal(String(rec.get("plated_model_path", "")))
			play_customer_state(&"Sitting")
			_state_timer = 0.6
		AIState.EATING:
			play_customer_state(&"Eating")
			_state_timer = eat_duration_sec
		AIState.REQUESTING_BILL:
			play_customer_state(&"PaymentReady")
			_state_timer = 0.6
		AIState.PAYING:
			play_customer_state(&"Talking")
			if current_order != null:
				var pay_res: Dictionary = OrderManager.settle_order_payment(current_order, get_patience_ratio())
				current_dialogue = String(pay_res.get("comment", "Salamat po!"))
			if assigned_seat != null and _table_mgr != null:
				_table_mgr.release_customer_seat(customer_uid, true)
				assigned_seat = null
			_state_timer = 0.8
		AIState.EXITING:
			_clear_carried_meal()
			if _queue_mgr != null:
				_queue_mgr.leave_queue(self)
			_set_destination(_exit_pos)
			play_customer_state(&"Walking")
		AIState.LEAVING_DISSATISFIED:
			if _queue_mgr != null:
				_queue_mgr.leave_queue(self)
			if current_order != null:
				OrderManager.cancel_order(current_order, true)
			_set_destination(_exit_pos)
			play_customer_state(&"Walking")
		AIState.COMPLETED:
			_has_move_target = false
			customer_departed_scene.emit(self, true)

	state_changed.emit(self, new_state)


func on_queue_slot_updated(new_index: int, target_pos: Vector3) -> void:
	queue_slot_index = new_index
	if ai_state == AIState.QUEUING or ai_state == AIState.WALKING_TO_QUEUE:
		_set_destination(target_pos)
		if new_index == 0 and ai_state == AIState.QUEUING:
			transition_to(AIState.APPROACHING_COUNTER)


func receive_served_food() -> bool:
	if current_order == null:
		return false
	var res: Dictionary = OrderManager.serve_order(current_order)
	if not bool(res.get("ok", false)):
		return false
	_show_carried_meal()
	transition_to(AIState.RECEIVING_ORDER)
	return true


func get_patience_ratio() -> float:
	return clampf(remaining_patience_sec / maxf(1.0, max_patience_sec), 0.0, 1.0)


func get_state_name() -> String:
	return String(AIState.keys()[ai_state])


func _physics_process(delta: float) -> void:
	if not ai_enabled:
		return

	# Patience decay during waiting states
	if ai_state in [AIState.QUEUING, AIState.WAITING_FOR_FOOD, AIState.FOOD_READY]:
		var queue_penalty: float = 1.0 + (0.08 * float(_queue_mgr.get_queue_size() if _queue_mgr != null else 0))
		remaining_patience_sec = maxf(0.0, remaining_patience_sec - (delta * queue_penalty))
		if current_order != null:
			current_order.patience_ratio = get_patience_ratio()
		_update_patience_visual()
		if remaining_patience_sec <= 0.0:
			current_dialogue = CustomerArchetypeDB.pick_satisfaction_line(10)
			transition_to(AIState.LEAVING_DISSATISFIED)
			return

	# Movement steering (NavigationAgent3D + smooth direct fallback + stuck recovery)
	if _has_move_target:
		# Open entrance door automatically if approaching doorway
		if absf(global_position.x) < 1.5 and absf(global_position.z - 4.55) < 1.35:
			_ensure_entrance_door_open()

		var next_pos: Vector3 = _move_target
		if nav_agent != null and not nav_agent.is_navigation_finished():
			var candidate: Vector3 = nav_agent.get_next_path_position()
			if candidate.distance_to(global_position) > 0.05:
				next_pos = candidate
		var to_target: Vector3 = Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
		var dist_final: float = Vector2(global_position.x - _move_target.x, global_position.z - _move_target.z).length()
		if dist_final <= 0.28:
			velocity = Vector3.ZERO
			_has_move_target = false
			_stuck_timer = 0.0
			_on_arrived_at_destination()
		else:
			var dir: Vector3 = to_target.normalized() if to_target.length_squared() > 0.0001 else Vector3.ZERO
			velocity.x = dir.x * walk_speed
			velocity.z = dir.z * walk_speed
			velocity.y = 0.0
			if dir.length_squared() > 0.001:
				var target_yaw: float = atan2(dir.x, dir.z)
				rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 9.0, 0.0, 1.0))
			move_and_slide()

			# Stuck detection & gentle recovery so customers never freeze on furniture or doorways
			if global_position.distance_to(_last_pos) < 0.015:
				_stuck_timer += delta
				if _stuck_timer >= 1.8:
					_last_error = "Nav recovered from stall at %s" % str(global_position)
					global_position = global_position.move_toward(_move_target, 0.45)
					_stuck_timer = 0.0
			else:
				_stuck_timer = 0.0
			_last_pos = global_position
		return

	# Timed state transitions
	if _state_timer > 0.0:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_on_state_timer_finished()


func _on_arrived_at_destination() -> void:
	match ai_state:
		AIState.ENTERING:
			AudioManager.play_door_chime()
			transition_to(AIState.WALKING_TO_QUEUE)
		AIState.WALKING_TO_QUEUE:
			transition_to(AIState.QUEUING)
		AIState.APPROACHING_COUNTER:
			rotation.y = PI # Face counter & cashier
			transition_to(AIState.INSPECTING_MENU)
		AIState.WALKING_TO_TABLE:
			transition_to(AIState.SITTING)
		AIState.EXITING:
			transition_to(AIState.COMPLETED)
		AIState.LEAVING_DISSATISFIED:
			customer_departed_scene.emit(self, false)


func _on_state_timer_finished() -> void:
	match ai_state:
		AIState.INSPECTING_MENU:
			transition_to(AIState.ORDERING)
		AIState.RECEIVING_ORDER:
			if current_order != null and current_order.order_type == CustomerOrder.OrderType.TAKEAWAY:
				transition_to(AIState.REQUESTING_BILL)
			else:
				transition_to(AIState.WALKING_TO_TABLE)
		AIState.SITTING:
			transition_to(AIState.EATING)
		AIState.EATING:
			transition_to(AIState.REQUESTING_BILL)
		AIState.REQUESTING_BILL:
			transition_to(AIState.PAYING)
		AIState.PAYING:
			transition_to(AIState.EXITING)


func _place_real_order() -> void:
	current_order = OrderManager.create_order_for_customer(customer_uid, customer_display_name, archetype_id)
	if current_order == null:
		current_dialogue = "Ay, wala pong available sa menu ngayon? Balik na lang po ako!"
		transition_to(AIState.LEAVING_DISSATISFIED)
		return
	var primary_name: String = String(current_order.food_items[0].get("recipe_name", "ulam"))
	current_dialogue = CustomerArchetypeDB.pick_order_dialogue(archetype_id, primary_name)
	if current_order.status == CustomerOrder.OrderStatus.READY:
		transition_to(AIState.FOOD_READY)
	else:
		transition_to(AIState.WAITING_FOR_FOOD)


func _set_destination(world_pos: Vector3) -> void:
	_move_target = world_pos
	_has_move_target = true
	if nav_agent != null:
		nav_agent.target_position = world_pos


func _update_patience_visual() -> void:
	if patience_bar_mesh == null:
		return
	var r: float = get_patience_ratio()
	patience_bar_mesh.scale.x = maxf(0.05, r)
	var mat: StandardMaterial3D = patience_bar_mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		patience_bar_mesh.set_surface_override_material(0, mat)
	if r > 0.60:
		mat.albedo_color = Color("#2E8B57") # Normal waiting
	elif r > 0.35:
		mat.albedo_color = Color("#E5A024") # Becoming impatient
	elif r > 0.15:
		mat.albedo_color = Color("#E05A2B") # Very impatient
	else:
		mat.albedo_color = Color("#C92424") # Leaving


func _show_carried_meal() -> void:
	if served_meal_mount == null or current_order == null:
		return
	for c: Node in served_meal_mount.get_children():
		c.queue_free()
	var rec: Dictionary = CookingManager.validator.get_recipe(current_order.get_primary_recipe_id())
	var mpath: String = String(rec.get("plated_model_path", ""))
	if not mpath.is_empty() and ResourceLoader.exists(mpath):
		var ps: PackedScene = load(mpath) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			if inst != null:
				var s: float = 0.24 if mpath.contains("kaykit") else 0.72
				inst.scale = Vector3.ONE * s
				served_meal_mount.add_child(inst)


func _clear_carried_meal() -> void:
	if served_meal_mount == null:
		return
	for c: Node in served_meal_mount.get_children():
		c.queue_free()


func _ensure_entrance_door_open() -> void:
	for n: Node in get_tree().get_nodes_in_group(&"interactables"):
		if n is Interactable and (n as Interactable).category == Interactable.Category.ENTRANCE_DOOR:
			var door_int: Interactable = n as Interactable
			if not door_int.is_open_state:
				door_int.trigger_interact(self)
			break


func get_debug_info() -> Dictionary:
	return {
		"id": customer_uid,
		"name": customer_display_name,
		"state": get_state_name(),
		"target": _move_target,
		"speed": Vector2(velocity.x, velocity.z).length(),
		"anim": String(current_state),
		"order_id": current_order.order_id if current_order != null else "None",
		"patience_pct": int(round(get_patience_ratio() * 100.0)),
		"last_error": _last_error,
	}
