class_name ObjectPickup
extends Node
## Reusable lightweight object carry & safe drop system.
## Only allows carrying lightweight props (plates, bowls, utensils, trays, ingredient containers, takeaway bags).

signal object_picked_up(prop_node: Node3D, interactable: Interactable)
signal object_dropped(prop_node: Node3D, world_pos: Vector3)

@export var hand_attach_path: NodePath
@export var drop_forward_distance: float = 0.72

var carried_interactable: Interactable = null
var carried_prop: Node3D = null
var _original_parent: Node = null
var _disabled_colliders: Array[CollisionShape3D] = []


func is_carrying() -> bool:
	return is_instance_valid(carried_prop) and is_instance_valid(carried_interactable)


func can_pick_up(target: Interactable) -> bool:
	if is_carrying() or target == null:
		return false
	return target.is_pickable and target.is_available and not target.is_currently_carried


func pick_up(target: Interactable) -> bool:
	if not can_pick_up(target):
		return false
	var attach_point: Node3D = get_node_or_null(hand_attach_path) as Node3D
	var prop: Node3D = target.get_visual_node()
	if attach_point == null or prop == null:
		return false

	_original_parent = prop.get_parent()
	carried_interactable = target
	carried_prop = prop
	target.is_currently_carried = true
	target.monitorable = false
	target.set_highlighted(false)

	# Disable any physics colliders on the carried prop so it does not push the player
	_disabled_colliders.clear()
	_set_prop_colliders_disabled(prop, true)

	prop.reparent(attach_point, false)
	prop.position = Vector3.ZERO
	prop.rotation = Vector3.ZERO

	AudioManager.play_ui_tap()
	object_picked_up.emit(prop, target)
	return true


func drop_carried(actor: Node3D) -> bool:
	if not is_carrying():
		return false

	var prop: Node3D = carried_prop
	var target: Interactable = carried_interactable
	var drop_parent: Node = _original_parent if is_instance_valid(_original_parent) else actor.get_parent()

	# Compute safe drop position in front of player using downward raycast to floor/counter
	var forward: Vector3 = actor.global_transform.basis.z.normalized()
	var probe_start: Vector3 = actor.global_position + (forward * drop_forward_distance) + Vector3(0.0, 1.35, 0.0)
	var probe_end: Vector3 = probe_start + Vector3(0.0, -3.0, 0.0)
	var drop_pos: Vector3 = actor.global_position + (forward * drop_forward_distance)
	drop_pos.y = maxf(0.04, actor.global_position.y + 0.04)

	var world: World3D = actor.get_world_3d()
	if world != null:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(probe_start, probe_end, 1)
		var hit: Dictionary = world.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			drop_pos = (hit["position"] as Vector3) + Vector3(0.0, 0.04, 0.0)

	prop.reparent(drop_parent, true)
	prop.global_position = drop_pos
	prop.rotation = Vector3(0.0, actor.rotation.y, 0.0)
	_set_prop_colliders_disabled(prop, false)
	_disabled_colliders.clear()

	target.is_currently_carried = false
	target.monitorable = true
	carried_prop = null
	carried_interactable = null

	AudioManager.play_ui_tap()
	object_dropped.emit(prop, drop_pos)
	return true


func _set_prop_colliders_disabled(root_node: Node, disabled: bool) -> void:
	if root_node is CollisionShape3D and not (root_node.get_parent() is Interactable):
		var cs: CollisionShape3D = root_node as CollisionShape3D
		cs.disabled = disabled
		if disabled:
			_disabled_colliders.append(cs)
	for c: Node in root_node.get_children():
		_set_prop_colliders_disabled(c, disabled)
