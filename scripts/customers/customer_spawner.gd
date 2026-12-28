class_name CustomerSpawner
extends Node3D
## Time-of-day driven Customer Spawner supporting Morning, Lunch Rush, Afternoon, and Dinner schedules.
## Respects max simultaneous customer cap and routes customers cleanly into QueueManager & DiningTableManager.

signal customer_spawned_agent(agent: CustomerAIAgent)

@export var customer_scene: PackedScene = preload("res://scenes/customers/Customer_Base.tscn")
@export var max_simultaneous_customers: int = 6
@export var auto_spawn_enabled: bool = true
@export var spawn_interval_sec: float = 9.0
@export var queue_manager_path: NodePath
@export var table_manager_path: NodePath

var active_customers: Array[CustomerAIAgent] = []
var _spawn_timer: float = 7.8 # Spawn first customer ~1.2s after launch so restaurant feels alive immediately!
var _seq: int = 1


func _ready() -> void:
	add_to_group(&"customer_spawner")


func _process(delta: float) -> void:
	if not auto_spawn_enabled:
		return
	_spawn_timer += delta
	var interval: float = get_scheduled_spawn_interval()
	if _spawn_timer >= interval:
		_spawn_timer = 0.0
		spawn_next_customer()


func get_scheduled_spawn_interval() -> float:
	var hour_of_day: float = fmod(8.0 + InventoryManager.sim_hours_elapsed, 24.0)
	if hour_of_day >= 11.5 and hour_of_day <= 13.5:
		return spawn_interval_sec * 0.55 # Lunch rush!
	if hour_of_day >= 18.0 and hour_of_day <= 20.5:
		return spawn_interval_sec * 0.65 # Dinner rush!
	if hour_of_day >= 14.0 and hour_of_day <= 17.0:
		return spawn_interval_sec * 1.45 # Afternoon quiet period
	return spawn_interval_sec


func pick_scheduled_archetype() -> StringName:
	var hour_of_day: float = fmod(8.0 + InventoryManager.sim_hours_elapsed, 24.0)
	var pool: Array[StringName] = [&"neighborhood_regular", &"student", &"office_worker", &"elderly_suki", &"family_group", &"delivery_rider"]
	if hour_of_day >= 11.5 and hour_of_day <= 13.5:
		pool = [&"office_worker", &"student", &"delivery_rider", &"neighborhood_regular"]
	elif hour_of_day >= 18.0 and hour_of_day <= 20.5:
		pool = [&"family_group", &"neighborhood_regular", &"delivery_rider", &"office_worker"]
	elif hour_of_day < 10.5:
		pool = [&"neighborhood_regular", &"elderly_suki", &"student"]
	return pool[_seq % pool.size()]


func spawn_next_customer(force_archetype: StringName = &"") -> CustomerAIAgent:
	_prune_invalid()
	if active_customers.size() >= max_simultaneous_customers or customer_scene == null:
		return null

	var q_mgr: QueueManager = get_node_or_null(queue_manager_path) as QueueManager
	var t_mgr: DiningTableManager = get_node_or_null(table_manager_path) as DiningTableManager
	var arch_id: StringName = force_archetype if not String(force_archetype).is_empty() else pick_scheduled_archetype()
	var arch: Dictionary = CustomerArchetypeDB.get_archetype(arch_id)

	var names: Array = arch.get("names", ["Suki"])
	var presets: Array = arch.get("visual_presets", ["AdultFemale"])
	var cname: String = String(names[_seq % names.size()])
	var vpreset: String = String(presets[_seq % presets.size()])
	var uid: String = "CUST-%04d" % _seq
	_seq += 1

	var agent: CustomerAIAgent = customer_scene.instantiate() as CustomerAIAgent
	add_child(agent)
	agent.global_position = global_position + Vector3(randf_range(-0.6, 0.6), 0.02, 0.0)
	agent.configure_for_simulation(uid, cname, arch_id, vpreset, q_mgr, t_mgr)
	agent.customer_departed_scene.connect(_on_customer_departed)
	active_customers.append(agent)
	customer_spawned_agent.emit(agent)
	return agent


func _on_customer_departed(agent: CustomerAIAgent, _satisfied: bool) -> void:
	active_customers.erase(agent)
	if is_instance_valid(agent):
		agent.queue_free()


func _prune_invalid() -> void:
	for i: int in range(active_customers.size() - 1, -1, -1):
		if not is_instance_valid(active_customers[i]):
			active_customers.remove_at(i)
