extends Node
## Centralized input manager unifying Desktop Keyboard (WASD, Shift, E, F, Esc),
## Mobile Virtual Joystick, Touch Action Buttons, and future Gamepad inputs.

signal interact_pressed()
signal pickup_drop_pressed()
signal pause_pressed()

var _virtual_move: Vector2 = Vector2.ZERO
var _virtual_run: bool = false


func _ready() -> void:
	_register_default_actions()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact"):
		interact_pressed.emit()
	elif event.is_action_pressed(&"pickup_drop"):
		pickup_drop_pressed.emit()
	elif event.is_action_pressed(&"pause_menu"):
		pause_pressed.emit()


func set_virtual_move_vector(vec: Vector2) -> void:
	_virtual_move = vec.limit_length(1.0)


func set_virtual_run(running: bool) -> void:
	_virtual_run = running


func trigger_interact() -> void:
	interact_pressed.emit()


func trigger_pickup_drop() -> void:
	pickup_drop_pressed.emit()


func trigger_pause() -> void:
	pause_pressed.emit()


func get_move_vector() -> Vector2:
	if _virtual_move.length_squared() > 0.001:
		return _virtual_move
	var kb: Vector2 = Vector2(
		Input.get_action_strength(&"move_right") - Input.get_action_strength(&"move_left"),
		Input.get_action_strength(&"move_backward") - Input.get_action_strength(&"move_forward")
	)
	return kb.limit_length(1.0)


func is_running() -> bool:
	return _virtual_run or Input.is_action_pressed(&"sprint_run")


func _register_default_actions() -> void:
	_ensure_key_action(&"move_forward", [KEY_W, KEY_UP])
	_ensure_key_action(&"move_backward", [KEY_S, KEY_DOWN])
	_ensure_key_action(&"move_left", [KEY_A, KEY_LEFT])
	_ensure_key_action(&"move_right", [KEY_D, KEY_RIGHT])
	_ensure_key_action(&"sprint_run", [KEY_SHIFT])
	_ensure_key_action(&"interact", [KEY_E])
	_ensure_key_action(&"pickup_drop", [KEY_F])
	_ensure_key_action(&"pause_menu", [KEY_ESCAPE])


func _ensure_key_action(action_name: StringName, keys: Array[Key]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = k
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)
