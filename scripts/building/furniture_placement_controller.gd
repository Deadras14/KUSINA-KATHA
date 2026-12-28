class_name FurniturePlacementController
extends RefCounted
## Grid-snapping, rotation, and collision/boundary validation engine for Phase 8 Furniture Placement.
## Prevents placing inside walls, outside unlocked restaurant boundaries, across doorways,
## inside restricted kitchen areas (for dining items), or overlapping existing furniture.

const GRID_STEP: float = 0.25

# Base Karinderya interior bounds: X in [-5.15, 5.15], Z in [-4.05, 4.10]
# Serving counter occupies X in [-2.3, 2.0], Z in [-0.45, 0.65]
# Entrance doorway occupies X in [-0.95, 0.95], Z in [3.45, 4.60]
# Restricted kitchen area: Z < -0.35


static func snap_to_grid(pos: Vector3, use_grid: bool = true) -> Vector3:
	if not use_grid:
		return Vector3(pos.x, 0.0, pos.z)
	return Vector3(
		round(pos.x / GRID_STEP) * GRID_STEP,
		0.0,
		round(pos.z / GRID_STEP) * GRID_STEP
	)


static func validate_placement(
	item_def: Dictionary,
	world_pos: Vector3,
	rot_deg: float,
	existing_items: Array[Dictionary],
	unlocked_expansions: Dictionary,
	ignore_instance_id: String = ""
) -> Dictionary:
	if item_def.is_empty():
		return {"valid": false, "error": "UNKNOWN_ITEM", "reason": "Unknown furniture item."}

	var fp: Array = item_def.get("footprint", [0.8, 0.8])
	var half_w: float = float(fp[0]) * 0.5
	var half_d: float = float(fp[1]) * 0.5
	# Swap half extents if rotated ~90 or 270 degrees
	var norm_rot: int = absi(int(round(rot_deg))) % 180
	if norm_rot >= 45 and norm_rot <= 135:
		var tmp: float = half_w
		half_w = half_d
		half_d = tmp

	var zone: String = String(item_def.get("zone", "dining"))
	var min_x: float = -5.15 - (1.8 if unlocked_expansions.has("expansion_dining") else 0.0)
	var max_x: float = 5.15 + (1.8 if unlocked_expansions.has("expansion_dining") else 0.0)
	var min_z: float = -4.05 - (1.4 if unlocked_expansions.has("expansion_kitchen") else 0.0)
	var max_z: float = 4.05

	if zone == "exterior":
		if not unlocked_expansions.has("expansion_exterior") and world_pos.z > 5.8:
			return {"valid": false, "error": "EXTERIOR_LOCKED", "reason": "Unlock Expansion E (Exterior Patio) for extended outdoor seating."}
		if world_pos.z < 4.55 or world_pos.z > 6.85 or world_pos.x < -5.2 or world_pos.x > 5.2:
			return {"valid": false, "error": "OUTSIDE_EXTERIOR_BOUNDS", "reason": "Exterior items must be placed on the front sidewalk patio."}
	else:
		# 1. Check wall / interior boundaries (wall clearance >= 0.15m)
		if world_pos.x - half_w < min_x or world_pos.x + half_w > max_x or world_pos.z - half_d < min_z or world_pos.z + half_d > max_z:
			return {"valid": false, "error": "OUTSIDE_OR_WALL_COLLISION", "reason": "Cannot place inside walls or outside restaurant boundaries."}

		# 2. Prevent blocking main entrance doorway
		if absf(world_pos.x) < (0.95 + half_w) and world_pos.z + half_d > 3.45:
			return {"valid": false, "error": "BLOCKS_DOORWAY", "reason": "Cannot block the restaurant entrance doorway."}

		# 3. Prevent overlapping fixed serving counter
		if world_pos.x + half_w > -2.35 and world_pos.x - half_w < 2.05 and world_pos.z + half_d > -0.45 and world_pos.z - half_d < 0.72:
			return {"valid": false, "error": "BLOCKS_COUNTER", "reason": "Cannot overlap the serving counter & glass display."}

		# 4. Zone enforcement (dining furniture cannot go inside restricted kitchen; kitchen gear stays in kitchen)
		if zone == "dining" and world_pos.z - half_d < 0.68:
			return {"valid": false, "error": "RESTRICTED_KITCHEN_ZONE", "reason": "Dining furniture cannot be placed in the restricted kitchen zone."}
		if zone == "kitchen" and world_pos.z + half_d > -0.40:
			return {"valid": false, "error": "KITCHEN_ONLY_ITEM", "reason": "Kitchen equipment must be placed inside the kitchen area."}

	# 5. Overlap check against all existing placed furniture
	for ex: Dictionary in existing_items:
		if not ignore_instance_id.is_empty() and String(ex.get("instance_id", "")) == ignore_instance_id:
			continue
		var ex_pos: Vector3 = Vector3(float(ex["pos_x"]), 0.0, float(ex["pos_z"]))
		var ex_fp: Array = ex.get("footprint", [0.8, 0.8])
		var ex_hw: float = float(ex_fp[0]) * 0.5
		var ex_hd: float = float(ex_fp[1]) * 0.5
		var overlap_x: bool = absf(world_pos.x - ex_pos.x) < (half_w + ex_hw - 0.06)
		var overlap_z: bool = absf(world_pos.z - ex_pos.z) < (half_d + ex_hd - 0.06)
		if overlap_x and overlap_z:
			return {"valid": false, "error": "OVERLAPS_FURNITURE", "reason": "Cannot overlap existing furniture."}

	return {"valid": true, "error": "", "reason": "Valid placement."}
