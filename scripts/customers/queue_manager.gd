class_name QueueManager
extends Node3D
## Manages orderly non-overlapping waiting queue slots in front of the Karinderya counter & takeaway pickup spot.

signal queue_updated(current_size: int, max_capacity: int)
signal queue_full_rejected()

@export var max_queue_capacity: int = 5

var queue_markers: Array[Marker3D] = []
var takeaway_pickup_marker: Marker3D = null
var queued_customers: Array[Node3D] = []


func _ready() -> void:
	add_to_group(&"queue_manager")
	queue_markers.clear()
	for child: Node in get_children():
		if child is Marker3D:
			if child.name == "TakeawayPickupSpot":
				takeaway_pickup_marker = child as Marker3D
			else:
				queue_markers.append(child as Marker3D)


func is_full() -> bool:
	var cap: int = mini(max_queue_capacity, maxi(1, queue_markers.size()))
	return queued_customers.size() >= cap


func join_queue(customer: Node3D) -> int:
	if queued_customers.has(customer):
		return queued_customers.find(customer)
	if is_full():
		queue_full_rejected.emit()
		return -1
	queued_customers.append(customer)
	var idx: int = queued_customers.size() - 1
	queue_updated.emit(queued_customers.size(), max_queue_capacity)
	return idx


func leave_queue(customer: Node3D) -> void:
	if not queued_customers.has(customer):
		return
	queued_customers.erase(customer)
	# Notify remaining customers to advance forward smoothly
	for i: int in range(queued_customers.size()):
		var c: Node3D = queued_customers[i]
		if is_instance_valid(c) and c.has_method("on_queue_slot_updated"):
			c.call("on_queue_slot_updated", i, get_slot_world_position(i))
	queue_updated.emit(queued_customers.size(), max_queue_capacity)


func get_slot_world_position(slot_index: int) -> Vector3:
	if queue_markers.is_empty():
		return global_position + Vector3(0.0, 0.0, float(slot_index) * 0.85)
	var idx: int = clampi(slot_index, 0, queue_markers.size() - 1)
	return queue_markers[idx].global_position


func get_takeaway_pickup_position() -> Vector3:
	if takeaway_pickup_marker != null:
		return takeaway_pickup_marker.global_position
	return global_position + Vector3(-1.35, 0.0, 0.35)


func get_queue_size() -> int:
	return queued_customers.size()
