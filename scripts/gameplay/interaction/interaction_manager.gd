class_name InteractionManager
extends Node
## Coordinates focused interactable prompts, active station interactions, and pickup/drop delegation.

signal focus_updated(interactable: Interactable, is_carrying: bool, carried_name: String)
signal interaction_result_received(title: String, detail: String)

@export var actor_path: NodePath
@export var detector_path: NodePath
@export var pickup_path: NodePath

var active_station: Interactable = null
var _actor: Node3D = null
var _detector: InteractionDetector = null
var _pickup: ObjectPickup = null


func _ready() -> void:
	add_to_group(&"interaction_manager")
	_actor = get_node_or_null(actor_path) as Node3D
	_detector = get_node_or_null(detector_path) as InteractionDetector
	_pickup = get_node_or_null(pickup_path) as ObjectPickup

	if _detector != null:
		_detector.focused_interactable_changed.connect(_on_focus_changed)
	if _pickup != null:
		_pickup.object_picked_up.connect(func(_p: Node3D, _i: Interactable) -> void: _emit_state())
		_pickup.object_dropped.connect(func(_p: Node3D, _pos: Vector3) -> void: _emit_state())

	InputManager.interact_pressed.connect(attempt_interact)
	InputManager.pickup_drop_pressed.connect(attempt_pickup_or_drop)
	InputManager.pause_pressed.connect(cancel_active_interaction)


func attempt_interact() -> Dictionary:
	if _detector == null or _actor == null:
		return {"ok": false}
	var target: Interactable = _detector.current_target
	if target == null:
		return {"ok": false}
	if target.is_pickable:
		var picked: bool = attempt_pickup_or_drop()
		return {"ok": picked, "title": target.display_name, "detail": "Picked up %s." % target.display_name}

	active_station = target
	var res: Dictionary = target.trigger_interact(_actor)
	if bool(res.get("ok", false)):
		interaction_result_received.emit(String(res.get("title", "")), String(res.get("detail", "")))
		_emit_state()
	return res


func attempt_pickup_or_drop() -> bool:
	if _pickup == null or _actor == null:
		return false
	if _pickup.is_carrying():
		var name_held: String = _pickup.carried_interactable.display_name
		var ok: bool = _pickup.drop_carried(_actor)
		if ok:
			interaction_result_received.emit("Placed Object", "Placed %s safely." % name_held)
			if _detector != null:
				_detector.force_refresh()
		return ok
	if _detector != null and _detector.current_target != null and _pickup.can_pick_up(_detector.current_target):
		var target_name: String = _detector.current_target.display_name
		var ok2: bool = _pickup.pick_up(_detector.current_target)
		if ok2:
			interaction_result_received.emit("Picked Up", "Carrying %s." % target_name)
			_detector.force_refresh()
		return ok2
	return false


func cancel_active_interaction() -> void:
	if active_station != null and _actor != null:
		active_station.cancel_interaction(_actor)
		active_station = null
		interaction_result_received.emit("Interaction Closed", "Returned to exploration.")


func _on_focus_changed(new_target: Interactable) -> void:
	if active_station != null and new_target != active_station:
		active_station.cancel_interaction(_actor)
		active_station = null
	_emit_state()


func _emit_state() -> void:
	var carrying: bool = _pickup != null and _pickup.is_carrying()
	var held_name: String = _pickup.carried_interactable.display_name if carrying else ""
	var target: Interactable = _detector.current_target if _detector != null else null
	focus_updated.emit(target, carrying, held_name)
