class_name InteractionDetector
extends Area3D
## Detects nearby Interactables within player reach, prevents interaction through solid walls via raycast,
## and always prioritizes the single closest valid object.

signal focused_interactable_changed(new_target: Interactable)

@export var max_interaction_distance: float = 2.35
@export var wall_collision_mask: int = 1

var _nearby_candidates: Array[Interactable] = []
var current_target: Interactable = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8 # Detect Interactables on layer 4 (bit 8)
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	_update_best_target()


func force_refresh() -> void:
	_nearby_candidates.clear()
	for area: Area3D in get_overlapping_areas():
		if area is Interactable:
			_nearby_candidates.append(area as Interactable)
	_update_best_target()


func _on_area_entered(area: Area3D) -> void:
	if area is Interactable and not _nearby_candidates.has(area):
		_nearby_candidates.append(area as Interactable)


func _on_area_exited(area: Area3D) -> void:
	if area is Interactable:
		_nearby_candidates.erase(area)


func _update_best_target() -> void:
	var best: Interactable = null
	var best_dist_sq: float = max_interaction_distance * max_interaction_distance
	var origin: Vector3 = global_position + Vector3(0.0, 0.65, 0.0)

	for i: int in range(_nearby_candidates.size() - 1, -1, -1):
		var item: Interactable = _nearby_candidates[i]
		if not is_instance_valid(item):
			_nearby_candidates.remove_at(i)
			continue
		if not item.is_available or item.is_currently_carried:
			continue
		var target_pos: Vector3 = item.global_position
		var dsq: float = global_position.distance_squared_to(target_pos)
		if dsq > best_dist_sq:
			continue
		if _is_blocked_by_wall(origin, target_pos + Vector3(0.0, 0.25, 0.0), item):
			continue
		best = item
		best_dist_sq = dsq

	if best != current_target:
		if is_instance_valid(current_target):
			current_target.set_highlighted(false)
		current_target = best
		if is_instance_valid(current_target):
			current_target.set_highlighted(true)
		focused_interactable_changed.emit(current_target)


func _is_blocked_by_wall(from_pos: Vector3, to_pos: Vector3, target: Interactable) -> bool:
	var world: World3D = get_world_3d()
	if world == null:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pos, to_pos, wall_collision_mask)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider: Object = hit.get("collider")
	if collider == null:
		return false
	# Allow hitting the interactable's own parent furniture/counter body (e.g., stove/counter/fridge)
	if collider == target.get_parent() or collider == target.get_visual_node():
		return false
	# Only block if an intervening solid wall/obstacle sits significantly closer than the target
	var hit_dist: float = from_pos.distance_to(hit["position"])
	var target_dist: float = from_pos.distance_to(to_pos)
	return hit_dist < (target_dist - 0.55)
