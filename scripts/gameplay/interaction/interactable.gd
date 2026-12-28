class_name Interactable
extends Area3D
## Reusable interactable component for restaurant equipment, doors, furniture, and pickable lightweight props.

signal interacted(actor: Node3D, interactable: Interactable)
signal interaction_cancelled(actor: Node3D)

enum Category {
	GENERIC = 0,
	STOVE = 1,
	REFRIGERATOR = 2,
	FOOD_DISPLAY = 3,
	DINING_TABLE = 4,
	ENTRANCE_DOOR = 5,
	STORAGE_SHELF = 6,
	PICKUP_LIGHTWEIGHT = 7,
	CASH_REGISTER = 8,
}

@export var interactable_id: StringName = &""
@export var display_name: String = "Object"
@export var prompt_verb: String = "Interact"
@export var category: Category = Category.GENERIC
@export var is_available: bool = true
@export var is_pickable: bool = false
@export var target_visual_path: NodePath
@export var door_hinge_path: NodePath
@export var interaction_detail_text: String = ""

var is_open_state: bool = false
var is_currently_carried: bool = false
var _is_highlighted: bool = false
var _base_visual_scale: Vector3 = Vector3.ONE
var _highlight_tween: Tween = null
var _door_tween: Tween = null


func _ready() -> void:
	add_to_group(&"interactables")
	collision_layer = 8 # Dedicated Interactable layer 4 (bit 8)
	collision_mask = 0
	monitoring = false
	monitorable = true
	var vis: Node3D = get_visual_node()
	if vis != null:
		_base_visual_scale = vis.scale


func get_visual_node() -> Node3D:
	if not target_visual_path.is_empty():
		return get_node_or_null(target_visual_path) as Node3D
	return get_parent() as Node3D


func get_prompt_text() -> String:
	if is_pickable:
		return "Pick Up %s" % display_name
	if category == Category.ENTRANCE_DOOR or category == Category.REFRIGERATOR:
		var verb: String = "Close" if is_open_state else "Open"
		return "%s %s" % [verb, display_name]
	return "%s %s" % [prompt_verb, display_name]


func set_highlighted(active: bool) -> void:
	if _is_highlighted == active:
		return
	_is_highlighted = active
	var vis: Node3D = get_visual_node()
	if vis == null:
		return
	if _highlight_tween != null and _highlight_tween.is_valid():
		_highlight_tween.kill()
	var target_s: Vector3 = _base_visual_scale * (1.035 if active else 1.0)
	_highlight_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_highlight_tween.tween_property(vis, "scale", target_s, 0.14)


func trigger_interact(actor: Node3D) -> Dictionary:
	if not is_available:
		return {"ok": false, "title": display_name, "detail": "Not currently available."}

	var detail: String = interaction_detail_text
	match category:
		Category.STOVE:
			AudioManager.play_cue(&"stove_sizzle", &"SFX")
			if detail.is_empty():
				detail = "LPG Stove ready — 4 burners & stew pots (Cooking opens in Phase 3)."
		Category.REFRIGERATOR:
			is_open_state = not is_open_state
			AudioManager.play_ui_tap()
			_animate_hinge_open(is_open_state, 65.0)
			detail = "Refrigerator %s — Cold storage ready for fresh meat & produce." % ("opened" if is_open_state else "closed")
		Category.FOOD_DISPLAY:
			AudioManager.play_cue(&"service_bell", &"SFX")
			detail = "Glass Display inspected — 6 Ulam trays stocked (Adobo, Sinigang, Chicken, Lumpia, Torta, Menudo)."
		Category.DINING_TABLE:
			AudioManager.play_ui_tap()
			detail = "Dining Table inspected — Clean & ready for karinderya customers."
		Category.ENTRANCE_DOOR:
			is_open_state = not is_open_state
			AudioManager.play_door_chime()
			_animate_hinge_open(is_open_state, 82.0)
			detail = "Karinderya Entrance Door %s." % ("opened" if is_open_state else "closed")
		Category.STORAGE_SHELF:
			AudioManager.play_ui_tap()
			detail = "Storage Shelf inspected — Dry goods, spices, and plastic prep bins stocked."
		Category.CASH_REGISTER:
			AudioManager.play_cue(&"register_chime", &"SFX")
			detail = "Cash Register opened — Ready to process Philippine Peso payments & change."
		_:
			AudioManager.play_ui_tap()
			if detail.is_empty():
				detail = "Interacted with %s." % display_name

	interacted.emit(actor, self)
	return {"ok": true, "title": display_name, "detail": detail, "category": category, "is_open": is_open_state}


func cancel_interaction(actor: Node3D) -> void:
	interaction_cancelled.emit(actor)


func _animate_hinge_open(open_now: bool, angle_deg: float) -> void:
	var hinge: Node3D = get_node_or_null(door_hinge_path) as Node3D
	if hinge == null:
		hinge = get_visual_node()
	if hinge == null:
		return
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var target_rot_y: float = deg_to_rad(angle_deg) if open_now else 0.0
	_door_tween.tween_property(hinge, "rotation:y", target_rot_y, 0.35)
