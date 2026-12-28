class_name KusinaVirtualJoystick
extends Control
## Responsive Android/iOS touch-tracked circular virtual joystick styled for KUSINA KATHA.
## Tracks individual touch index, applies dead zone, emits normalized Vector2, and feeds InputManager.

signal joystick_vector_changed(output: Vector2)

@export var max_radius_px: float = 64.0
@export var dead_zone: float = 0.14

@onready var base_ring: Panel = $BaseRing
@onready var handle_knob: Panel = $BaseRing/HandleKnob

var output_vector: Vector2 = Vector2.ZERO
var _active_touch_index: int = -1
var _is_mouse_dragging: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_handle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and _active_touch_index == -1:
			_active_touch_index = st.index
			_update_from_local_pos(st.position)
			accept_event()
		elif not st.pressed and st.index == _active_touch_index:
			_release_joystick()
			accept_event()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _active_touch_index:
			_update_from_local_pos(sd.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_is_mouse_dragging = true
				_update_from_local_pos(mb.position)
			else:
				_release_joystick()
			accept_event()
	elif event is InputEventMouseMotion and _is_mouse_dragging:
		_update_from_local_pos((event as InputEventMouseMotion).position)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_release_joystick()
	elif what == NOTIFICATION_FOCUS_EXIT:
		_release_joystick()


func simulate_drag_vector(normalized_vec: Vector2) -> void:
	var clamped: Vector2 = normalized_vec.limit_length(1.0)
	var center: Vector2 = size * 0.5
	_update_from_local_pos(center + (clamped * max_radius_px))


func release_touch() -> void:
	_release_joystick()


func _update_from_local_pos(local_pos: Vector2) -> void:
	var center: Vector2 = size * 0.5
	var delta: Vector2 = local_pos - center
	var clamped: Vector2 = delta.limit_length(max_radius_px)
	var raw_norm: Vector2 = clamped / maxf(1.0, max_radius_px)

	if raw_norm.length() < dead_zone:
		output_vector = Vector2.ZERO
	else:
		var rescaled: float = (raw_norm.length() - dead_zone) / (1.0 - dead_zone)
		output_vector = raw_norm.normalized() * clampf(rescaled, 0.0, 1.0)

	if handle_knob != null and base_ring != null:
		handle_knob.position = (base_ring.size * 0.5) - (handle_knob.size * 0.5) + clamped

	InputManager.set_virtual_move_vector(output_vector)
	joystick_vector_changed.emit(output_vector)


func _release_joystick() -> void:
	_active_touch_index = -1
	_is_mouse_dragging = false
	output_vector = Vector2.ZERO
	_reset_handle()
	InputManager.set_virtual_move_vector(Vector2.ZERO)
	joystick_vector_changed.emit(Vector2.ZERO)


func _reset_handle() -> void:
	if handle_knob != null and base_ring != null:
		handle_knob.position = (base_ring.size * 0.5) - (handle_knob.size * 0.5)
