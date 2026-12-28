extends Node
## Global RestaurantBuilding autoload managing Phase 8 Build Mode, Furniture Placement,
## Rotation, Moving (zero duplicate charge), Selling (resale refund), Undo/Redo,
## Interior & Exterior Material Customization, 5 Restaurant Expansions, Kitchen Upgrades,
## Dynamic Customer Seating Capacity, Layout Presets, and Save v7 Persistence.

signal build_state_changed()
signal furniture_spawned(record: Dictionary, node: Node3D)
signal furniture_removed(instance_id: String)
signal expansion_unlocked(expansion_id: String)
signal material_applied(surface_group: String, material_id: String)

var catalog: FurnitureCatalogManager = null
var placed_items: Array[Dictionary] = [] # {"instance_id", "item_id", "pos_x", "pos_y", "pos_z", "rot_deg", "footprint", "adds_seats", "condition"}
var unlocked_expansions: Dictionary = {} # exp_id -> true
var owned_upgrades: Dictionary = {} # upgrade_id -> true
var active_materials: Dictionary = {
	"floors": "floor_ceramic_classic",
	"walls": "wall_warm_cream",
	"counters": "counter_narra",
	"exteriors": "ext_terracotta",
}
var custom_saved_layouts: Dictionary = {} # layout_name -> Dictionary

var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _node_by_instance: Dictionary = {} # instance_id -> Node3D
var _seats_by_instance: Dictionary = {} # instance_id -> Array[CustomerSeat]
var _world_container: Node3D = null
var _preview_node: Node3D = null
var _next_inst_seq: int = 1


func _ready() -> void:
	catalog = FurnitureCatalogManager.new()


func reset_building_state() -> void:
	_clear_spawned_nodes()
	placed_items.clear()
	unlocked_expansions.clear()
	owned_upgrades.clear()
	active_materials = {
		"floors": "floor_ceramic_classic",
		"walls": "wall_warm_cream",
		"counters": "counter_narra",
		"exteriors": "ext_terracotta",
	}
	_undo_stack.clear()
	_redo_stack.clear()
	_next_inst_seq = 1
	_sync_inventory_and_customer_capacity()
	build_state_changed.emit()


func bind_world_container(container: Node3D) -> void:
	_world_container = container
	rebuild_world_from_state()


func rebuild_world_from_state() -> void:
	_clear_spawned_nodes()
	for rec: Dictionary in placed_items:
		_instantiate_furniture_node(rec)
	for grp: String in active_materials.keys():
		_apply_material_to_world(grp, String(active_materials[grp]))
	_sync_inventory_and_customer_capacity()


func get_total_seating_capacity() -> int:
	var base_seats: int = 4 # 2 starting dining tables × 2 seats
	for rec: Dictionary in placed_items:
		base_seats += int(rec.get("adds_seats", 0))
	for eid: String in unlocked_expansions.keys():
		var ex: Dictionary = catalog.expansion_by_id.get(eid, {})
		base_seats += int(ex.get("extra_capacity", 0))
	return base_seats


func get_design_comfort_bonus() -> int:
	var pts: int = 0
	for rec: Dictionary in placed_items:
		var def: Dictionary = catalog.get_furniture(String(rec["item_id"]))
		pts += int(def.get("comfort_bonus", 0))
	for eid: String in unlocked_expansions.keys():
		var ex: Dictionary = catalog.expansion_by_id.get(eid, {})
		pts += int(ex.get("comfort_bonus", 0))
	return clampi(pts, 0, 25)


## Purchases and places a new furniture item after strict validation.
func purchase_and_place(item_id: String, world_pos: Vector3, rot_deg: float = 0.0, use_grid: bool = true) -> Dictionary:
	var def: Dictionary = catalog.get_furniture(item_id)
	if def.is_empty():
		return {"ok": false, "error": "UNKNOWN_ITEM"}

	var snapped: Vector3 = FurniturePlacementController.snap_to_grid(world_pos, use_grid)
	var check: Dictionary = FurniturePlacementController.validate_placement(def, snapped, rot_deg, placed_items, unlocked_expansions)
	if not bool(check["valid"]):
		return {"ok": false, "error": String(check["error"]), "reason": String(check["reason"])}

	var price: int = int(def.get("price_centavos", 0))
	if price > 0 and not EconomyManager.record_expense(&"maintenance", price):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS", "reason": "Not enough funds to buy %s." % String(def["name"])}

	var inst_id: String = "FURN-%05d" % _next_inst_seq
	_next_inst_seq += 1
	var rec: Dictionary = {
		"instance_id": inst_id,
		"item_id": item_id,
		"pos_x": snapped.x,
		"pos_y": snapped.y,
		"pos_z": snapped.z,
		"rot_deg": fmod(rot_deg, 360.0),
		"footprint": (def.get("footprint", [0.8, 0.8]) as Array).duplicate(),
		"adds_seats": int(def.get("adds_seats", 0)),
		"condition": 100.0,
	}
	placed_items.append(rec)
	_undo_stack.append({"op": "PLACE", "record": rec.duplicate(true), "price": price})
	_redo_stack.clear()

	var node: Node3D = _instantiate_furniture_node(rec)
	_sync_inventory_and_customer_capacity()
	AudioManager.play_ui_tap()
	build_state_changed.emit()
	return {"ok": true, "record": rec, "node": node}


## Moves or rotates an already-owned furniture item WITHOUT charging the purchase price again.
func move_owned_furniture(instance_id: String, new_pos: Vector3, new_rot_deg: float, use_grid: bool = true) -> Dictionary:
	var rec: Dictionary = _find_record(instance_id)
	if rec.is_empty():
		return {"ok": false, "error": "INSTANCE_NOT_FOUND"}
	var def: Dictionary = catalog.get_furniture(String(rec["item_id"]))
	var snapped: Vector3 = FurniturePlacementController.snap_to_grid(new_pos, use_grid)
	var check: Dictionary = FurniturePlacementController.validate_placement(def, snapped, new_rot_deg, placed_items, unlocked_expansions, instance_id)
	if not bool(check["valid"]):
		return {"ok": false, "error": String(check["error"]), "reason": String(check["reason"])}

	var prev: Dictionary = rec.duplicate(true)
	rec["pos_x"] = snapped.x
	rec["pos_y"] = snapped.y
	rec["pos_z"] = snapped.z
	rec["rot_deg"] = fmod(new_rot_deg, 360.0)
	_undo_stack.append({"op": "MOVE", "instance_id": instance_id, "prev": prev, "next": rec.duplicate(true)})
	_redo_stack.clear()

	if _node_by_instance.has(instance_id) and is_instance_valid(_node_by_instance[instance_id]):
		var n: Node3D = _node_by_instance[instance_id] as Node3D
		n.position = snapped
		n.rotation_degrees.y = float(rec["rot_deg"])
	AudioManager.play_ui_tap()
	build_state_changed.emit()
	return {"ok": true, "record": rec}


## Sells an owned non-essential furniture item and credits its resale value.
func sell_furniture(instance_id: String) -> Dictionary:
	var rec: Dictionary = _find_record(instance_id)
	if rec.is_empty():
		return {"ok": false, "error": "INSTANCE_NOT_FOUND"}
	var def: Dictionary = catalog.get_furniture(String(rec["item_id"]))
	if bool(def.get("essential", false)):
		return {"ok": false, "error": "ESSENTIAL_ITEM_PROTECTED"}

	var resale: int = int(def.get("resale_centavos", 0))
	placed_items.erase(rec)
	_remove_instance_node(instance_id)
	if resale > 0:
		EconomyManager.wallet_centavos += resale
		EventBus.wallet_balance_changed.emit(EconomyManager.wallet_centavos, resale, "furniture_resale_" + instance_id)
	_sync_inventory_and_customer_capacity()
	AudioManager.play_cue(&"register_chime", &"SFX")
	build_state_changed.emit()
	return {"ok": true, "resale_centavos": resale}


func undo_last_action() -> bool:
	if _undo_stack.is_empty():
		return false
	var act: Dictionary = _undo_stack.pop_back()
	if String(act["op"]) == "PLACE":
		var rec: Dictionary = act["record"]
		var iid: String = String(rec["instance_id"])
		var cur: Dictionary = _find_record(iid)
		if not cur.is_empty():
			placed_items.erase(cur)
			_remove_instance_node(iid)
			var refund: int = int(act.get("price", 0))
			if refund > 0:
				EconomyManager.wallet_centavos += refund
				EventBus.wallet_balance_changed.emit(EconomyManager.wallet_centavos, refund, "undo_placement")
			_redo_stack.append(act)
			_sync_inventory_and_customer_capacity()
			build_state_changed.emit()
			return true
	elif String(act["op"]) == "MOVE":
		var prev: Dictionary = act["prev"]
		var cur: Dictionary = _find_record(String(act["instance_id"]))
		if not cur.is_empty():
			cur["pos_x"] = prev["pos_x"]
			cur["pos_z"] = prev["pos_z"]
			cur["rot_deg"] = prev["rot_deg"]
			if _node_by_instance.has(String(act["instance_id"])):
				var n: Node3D = _node_by_instance[String(act["instance_id"])] as Node3D
				if is_instance_valid(n):
					n.position = Vector3(float(prev["pos_x"]), 0.0, float(prev["pos_z"]))
					n.rotation_degrees.y = float(prev["rot_deg"])
			_redo_stack.append(act)
			build_state_changed.emit()
			return true
	return false


func redo_last_action() -> bool:
	if _redo_stack.is_empty():
		return false
	var act: Dictionary = _redo_stack.pop_back()
	if String(act["op"]) == "PLACE":
		var rec: Dictionary = act["record"]
		var price: int = int(act.get("price", 0))
		if price > 0 and not EconomyManager.record_expense(&"maintenance", price):
			return false
		placed_items.append(rec.duplicate(true))
		_instantiate_furniture_node(rec)
		_undo_stack.append(act)
		_sync_inventory_and_customer_capacity()
		build_state_changed.emit()
		return true
	elif String(act["op"]) == "MOVE":
		var nxt: Dictionary = act["next"]
		var cur: Dictionary = _find_record(String(act["instance_id"]))
		if not cur.is_empty():
			cur["pos_x"] = nxt["pos_x"]
			cur["pos_z"] = nxt["pos_z"]
			cur["rot_deg"] = nxt["rot_deg"]
			if _node_by_instance.has(String(act["instance_id"])):
				var n: Node3D = _node_by_instance[String(act["instance_id"])] as Node3D
				if is_instance_valid(n):
					n.position = Vector3(float(nxt["pos_x"]), 0.0, float(nxt["pos_z"]))
					n.rotation_degrees.y = float(nxt["rot_deg"])
			_undo_stack.append(act)
			build_state_changed.emit()
			return true
	return false


## Purchases one of the 5 Restaurant Expansions (never double-bought).
func purchase_expansion(expansion_id: String) -> Dictionary:
	if unlocked_expansions.has(expansion_id):
		return {"ok": false, "error": "EXPANSION_ALREADY_UNLOCKED"}
	var ex: Dictionary = catalog.expansion_by_id.get(expansion_id, {})
	if ex.is_empty():
		return {"ok": false, "error": "UNKNOWN_EXPANSION"}
	var price: int = int(ex.get("price_centavos", 500000))
	if not EconomyManager.record_expense(&"maintenance", price):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}

	unlocked_expansions[expansion_id] = true
	_sync_inventory_and_customer_capacity()
	AudioManager.play_cue(&"register_chime", &"SFX")
	expansion_unlocked.emit(expansion_id)
	build_state_changed.emit()
	return {"ok": true, "expansion": ex}


## Purchases a Kitchen / Storage Equipment Upgrade and connects directly to Phases 3, 4, and 7!
func purchase_building_upgrade(upgrade_id: String) -> Dictionary:
	if owned_upgrades.has(upgrade_id):
		return {"ok": false, "error": "UPGRADE_ALREADY_OWNED"}
	var up: Dictionary = catalog.upgrade_by_id.get(upgrade_id, {})
	if up.is_empty():
		return {"ok": false, "error": "UNKNOWN_UPGRADE"}
	var price: int = int(up.get("price_centavos", 250000))
	if not EconomyManager.record_expense(&"maintenance", price):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}

	owned_upgrades[upgrade_id] = true

	# Real Phase 4 Stove Burner Expansion
	var extra_burners: int = int(up.get("extra_burners", 0))
	if extra_burners > 0 and CookingManager != null and CookingManager.stove != null:
		for i: int in range(extra_burners):
			var b: BurnerController = BurnerController.new()
			b.burner_index = CookingManager.stove.burners.size()
			CookingManager.stove.add_child(b)
			CookingManager.stove.burners.append(b)

	# Real Phase 7 Electricity Efficiency Upgrade Link
	var app_link: String = String(up.get("appliance_link", ""))
	if not app_link.is_empty() and BusinessFinance != null:
		BusinessFinance.electricity.mark_appliance_upgraded(app_link)

	_sync_inventory_and_customer_capacity()
	AudioManager.play_cue(&"register_chime", &"SFX")
	build_state_changed.emit()
	return {"ok": true, "upgrade": up}


## Applies Interior or Exterior material finish (Floor, Wall, Counter, Exterior).
func apply_surface_material(surface_group: String, mat_id: String, charge_cost: bool = true) -> Dictionary:
	var entry: Dictionary = catalog.get_material_entry(surface_group, mat_id)
	if entry.is_empty():
		return {"ok": false, "error": "UNKNOWN_MATERIAL"}
	if String(active_materials.get(surface_group, "")) == mat_id:
		return {"ok": true, "already_active": true}
	var price: int = int(entry.get("price_centavos", 0)) if charge_cost else 0
	if price > 0 and not EconomyManager.record_expense(&"maintenance", price):
		return {"ok": false, "error": "INSUFFICIENT_FUNDS"}
	active_materials[surface_group] = mat_id
	_apply_material_to_world(surface_group, mat_id)
	material_applied.emit(surface_group, mat_id)
	build_state_changed.emit()
	return {"ok": true, "material": entry}


func apply_layout_preset(preset_id: String, charge_cost: bool = false) -> Dictionary:
	for p: Dictionary in catalog.presets:
		if String(p["id"]) == preset_id:
			apply_surface_material("floors", String(p["floor_id"]), charge_cost)
			apply_surface_material("walls", String(p["wall_id"]), charge_cost)
			apply_surface_material("counters", String(p["counter_id"]), charge_cost)
			apply_surface_material("exteriors", String(p["exterior_id"]), charge_cost)
			return {"ok": true, "preset": p}
	return {"ok": false, "error": "UNKNOWN_PRESET"}


func show_placement_preview(item_id: String, world_pos: Vector3, rot_deg: float = 0.0) -> Dictionary:
	clear_placement_preview()
	var def: Dictionary = catalog.get_furniture(item_id)
	if def.is_empty():
		return {"valid": false}
	var snapped: Vector3 = FurniturePlacementController.snap_to_grid(world_pos, true)
	var check: Dictionary = FurniturePlacementController.validate_placement(def, snapped, rot_deg, placed_items, unlocked_expansions)
	if _world_container == null:
		return check
	var asset_path: String = String(def.get("asset_path", ""))
	if ResourceLoader.exists(asset_path):
		var ps: PackedScene = load(asset_path) as PackedScene
		if ps != null:
			_preview_node = Node3D.new()
			_preview_node.name = "PlacementPreview"
			var m: Node3D = ps.instantiate() as Node3D
			m.scale = Vector3.ONE * float(def.get("scale", 1.0))
			_preview_node.add_child(m)
			_preview_node.position = snapped + Vector3(0, 0.02, 0)
			_preview_node.rotation_degrees.y = rot_deg
			_tint_preview_recursive(_preview_node, Color(0.22, 0.85, 0.42, 0.55) if bool(check["valid"]) else Color(0.92, 0.22, 0.18, 0.55))
			_world_container.add_child(_preview_node)
	return check


func clear_placement_preview() -> void:
	if _preview_node != null and is_instance_valid(_preview_node):
		_preview_node.queue_free()
	_preview_node = null


func _tint_preview_recursive(node: Node, col: Color) -> void:
	if node is MeshInstance3D:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = col
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(node as MeshInstance3D).material_override = mat
	for c: Node in node.get_children():
		_tint_preview_recursive(c, col)


func _instantiate_furniture_node(rec: Dictionary) -> Node3D:
	if _world_container == null:
		return null
	var iid: String = String(rec["instance_id"])
	var def: Dictionary = catalog.get_furniture(String(rec["item_id"]))
	var asset_path: String = String(def.get("asset_path", ""))
	if asset_path.is_empty() or not ResourceLoader.exists(asset_path):
		return null
	var ps: PackedScene = load(asset_path) as PackedScene
	if ps == null:
		return null
	var root: Node3D = Node3D.new()
	root.name = iid
	var vis: Node3D = ps.instantiate() as Node3D
	vis.scale = Vector3.ONE * float(def.get("scale", 1.0))
	root.add_child(vis)
	root.position = Vector3(float(rec["pos_x"]), float(rec.get("pos_y", 0.0)), float(rec["pos_z"]))
	root.rotation_degrees.y = float(rec.get("rot_deg", 0.0))
	_world_container.add_child(root)
	_node_by_instance[iid] = root

	# If this is a usable dining table, dynamically register real CustomerSeat nodes with DiningTableManager!
	var adds: int = int(rec.get("adds_seats", 0))
	if adds > 0:
		var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
		if t_mgr != null:
			var seat_scn: PackedScene = load("res://scenes/customers/Customer_Seat.tscn") as PackedScene
			var created_seats: Array[CustomerSeat] = []
			for i: int in range(adds):
				var s: CustomerSeat = seat_scn.instantiate() as CustomerSeat
				s.table_id = StringName(iid)
				s.seat_id = "%s_S%d" % [iid, i + 1]
				var side_x: float = -0.68 if (i % 2 == 0) else 0.68
				var side_z: float = 0.0 if i < 2 else (0.55 if i == 2 else -0.55)
				t_mgr.add_child(s)
				s.global_position = root.global_position + Vector3(side_x, 0.0, side_z)
				s.face_target_offset = Vector3(-side_x, 0.0, 0.0)
				t_mgr.seats.append(s)
				created_seats.append(s)
			_seats_by_instance[iid] = created_seats

	furniture_spawned.emit(rec, root)
	return root


func _remove_instance_node(instance_id: String) -> void:
	if _node_by_instance.has(instance_id):
		var n: Node3D = _node_by_instance[instance_id] as Node3D
		if is_instance_valid(n):
			n.queue_free()
		_node_by_instance.erase(instance_id)
	if _seats_by_instance.has(instance_id):
		var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
		for s: CustomerSeat in _seats_by_instance[instance_id]:
			if t_mgr != null:
				t_mgr.seats.erase(s)
			if is_instance_valid(s):
				s.queue_free()
		_seats_by_instance.erase(instance_id)
	furniture_removed.emit(instance_id)


func _clear_spawned_nodes() -> void:
	for iid: String in _node_by_instance.keys().duplicate():
		_remove_instance_node(iid)
	clear_placement_preview()


func _apply_material_to_world(surface_group: String, mat_id: String) -> void:
	if _world_container == null:
		return
	var karinderya: Node = _world_container.get_parent()
	if karinderya == null:
		return
	var entry: Dictionary = catalog.get_material_entry(surface_group, mat_id)
	var mpath: String = String(entry.get("material_path", ""))
	if mpath.is_empty() or not ResourceLoader.exists(mpath):
		return
	var mat: Material = load(mpath) as Material
	if mat == null:
		return

	var target_paths: PackedStringArray = []
	match surface_group:
		"floors": target_paths = ["Interior/MainFloor/FloorMesh"]
		"walls": target_paths = ["Interior/BackWall", "Interior/LeftWall", "Interior/RightWall"]
		"counters": target_paths = ["ServingCounter/CounterBase"]
		"exteriors": target_paths = ["Exterior/FrontWallLeft", "Exterior/FrontWallRight", "Exterior/FrontHeader"]

	for p: String in target_paths:
		var m_node: MeshInstance3D = karinderya.get_node_or_null(p) as MeshInstance3D
		if m_node != null:
			m_node.set_surface_override_material(0, mat)


func _sync_inventory_and_customer_capacity() -> void:
	# Update Phase 3 InventoryManager bonus storage slots from Expansions & Upgrades
	if InventoryManager != null:
		var fridge_bonus: int = 0
		var dry_bonus: int = 0
		var kitchen_bonus: int = 0
		if unlocked_expansions.has("expansion_storage"):
			dry_bonus += 25
			fridge_bonus += 10
		if unlocked_expansions.has("expansion_kitchen"):
			kitchen_bonus += 10
		if owned_upgrades.has("upgrade_fridge_pro"):
			fridge_bonus += 20
		if owned_upgrades.has("upgrade_dry_storage_rack"):
			dry_bonus += 25
		if owned_upgrades.has("upgrade_prep_station"):
			kitchen_bonus += 8
		InventoryManager.bonus_storage_capacity[&"REFRIGERATOR"] = fridge_bonus
		InventoryManager.bonus_storage_capacity[&"DRY_STORAGE"] = dry_bonus
		InventoryManager.bonus_storage_capacity[&"KITCHEN_STATION"] = kitchen_bonus

	# Update Phase 5 CustomerSpawner simultaneous customer capacity
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null:
		spawner.max_simultaneous_customers = maxi(6, get_total_seating_capacity() + 2)


func _find_record(instance_id: String) -> Dictionary:
	for r: Dictionary in placed_items:
		if String(r["instance_id"]) == instance_id:
			return r
	return {}


func serialize_state() -> Dictionary:
	return {
		"placed_items": placed_items.duplicate(true),
		"unlocked_expansions": unlocked_expansions.duplicate(true),
		"owned_upgrades": owned_upgrades.duplicate(true),
		"active_materials": active_materials.duplicate(true),
		"custom_saved_layouts": custom_saved_layouts.duplicate(true),
		"next_inst_seq": _next_inst_seq,
	}


func deserialize_state(raw: Dictionary) -> void:
	_clear_spawned_nodes()
	placed_items.clear()
	for r: Variant in raw.get("placed_items", []):
		if r is Dictionary and r.has("item_id") and r.has("instance_id"):
			placed_items.append((r as Dictionary).duplicate(true))
	unlocked_expansions = (raw.get("unlocked_expansions", {}) as Dictionary).duplicate(true)
	owned_upgrades = (raw.get("owned_upgrades", {}) as Dictionary).duplicate(true)
	if raw.has("active_materials") and raw["active_materials"] is Dictionary:
		active_materials = (raw["active_materials"] as Dictionary).duplicate(true)
	custom_saved_layouts = (raw.get("custom_saved_layouts", {}) as Dictionary).duplicate(true)
	_next_inst_seq = maxi(1, int(raw.get("next_inst_seq", placed_items.size() + 1)))
	rebuild_world_from_state()
	build_state_changed.emit()
