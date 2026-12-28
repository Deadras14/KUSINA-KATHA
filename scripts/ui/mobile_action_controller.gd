class_name MobileActionController
extends Control
## Context-sensitive mobile action cluster (Interact, Run, Pick Up, Drop) + Interaction Prompt & Feedback Toast.
## Shows ONLY actions relevant to the player's current interaction/carry state.

@onready var prompt_pill: PanelContainer = %InteractionPromptPill
@onready var prompt_label: Label = %InteractionPromptLabel
@onready var feedback_toast: PanelContainer = %InteractionFeedbackToast
@onready var feedback_label: Label = %InteractionFeedbackLabel
@onready var btn_interact: Button = %BtnActionInteract
@onready var btn_pickup: Button = %BtnActionPickup
@onready var btn_drop: Button = %BtnActionDrop
@onready var btn_run: Button = %BtnActionRun

var _toast_timer: float = 0.0


func _ready() -> void:
	if btn_interact != null:
		btn_interact.visible = false
		btn_interact.pressed.connect(func() -> void: InputManager.trigger_interact())
	if btn_pickup != null:
		btn_pickup.visible = false
		btn_pickup.pressed.connect(func() -> void: InputManager.trigger_pickup_drop())
	if btn_drop != null:
		btn_drop.visible = false
		btn_drop.pressed.connect(func() -> void: InputManager.trigger_pickup_drop())
	if btn_run != null:
		btn_run.toggled.connect(func(pressed: bool) -> void:
			AudioManager.play_ui_tap()
			InputManager.set_virtual_run(pressed)
		)
	if prompt_pill != null:
		prompt_pill.visible = false
	if feedback_toast != null:
		feedback_toast.visible = false

	call_deferred("_bind_interaction_manager")


func _bind_interaction_manager() -> void:
	var mgr: InteractionManager = get_tree().get_first_node_in_group(&"interaction_manager") as InteractionManager
	if mgr == null:
		return
	mgr.focus_updated.connect(_on_focus_updated)
	mgr.interaction_result_received.connect(_on_interaction_result)


func _on_focus_updated(target: Interactable, is_carrying: bool, carried_name: String) -> void:
	var show_interact: bool = (target != null and not target.is_pickable)
	var show_pickup: bool = (target != null and target.is_pickable and not is_carrying)
	var show_drop: bool = is_carrying

	if btn_interact != null:
		btn_interact.visible = show_interact
	if btn_pickup != null:
		btn_pickup.visible = show_pickup
	if btn_drop != null:
		btn_drop.visible = show_drop

	if prompt_pill != null and prompt_label != null:
		if show_interact:
			prompt_label.text = "[E] %s" % target.get_prompt_text()
			prompt_pill.visible = true
		elif show_pickup:
			prompt_label.text = "[F] %s" % target.get_prompt_text()
			prompt_pill.visible = true
		elif show_drop:
			prompt_label.text = "[F] Drop %s" % carried_name
			prompt_pill.visible = true
		else:
			prompt_pill.visible = false


func _on_interaction_result(title: String, detail: String) -> void:
	if feedback_toast == null or feedback_label == null:
		return
	feedback_label.text = "%s — %s" % [title, detail]
	feedback_toast.visible = true
	_toast_timer = 3.2


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and feedback_toast != null:
			feedback_toast.visible = false
