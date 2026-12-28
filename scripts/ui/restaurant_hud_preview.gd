extends Control
## Interactive Phase 0 Restaurant HUD & Customer Order Dialogue preview controller.
## Connects camera view buttons, Peso balance display, stage badge, and sample customer order bubble.

@onready var lbl_peso: Label = %PesoValueLabel
@onready var lbl_stage: Label = %StageBadgeLabel
@onready var btn_cam_counter: Button = %BtnCounterView
@onready var btn_cam_kitchen: Button = %BtnKitchenView
@onready var btn_cam_dining: Button = %BtnDiningView
@onready var btn_bell: Button = %BtnServiceBell


func _ready() -> void:
	_refresh_hud_values()
	EventBus.wallet_balance_changed.connect(_on_wallet_changed)
	if btn_cam_counter != null:
		btn_cam_counter.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			EventBus.camera_preset_requested.emit(&"counter")
		)
	if btn_cam_kitchen != null:
		btn_cam_kitchen.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			EventBus.camera_preset_requested.emit(&"kitchen")
		)
	if btn_cam_dining != null:
		btn_cam_dining.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			EventBus.camera_preset_requested.emit(&"dining")
		)
	if btn_bell != null:
		btn_bell.pressed.connect(func() -> void:
			AudioManager.play_cue(&"service_bell", &"SFX")
		)


func _refresh_hud_values() -> void:
	if lbl_peso != null:
		lbl_peso.text = PesoMoney.format_php(EconomyManager.wallet_centavos, true)
	if lbl_stage != null:
		var stg: StageDefinitionResource = ProgressionManager.get_current_stage()
		lbl_stage.text = "ARC %d • STAGE %d/300" % [stg.arc_index, stg.stage_number]


func _on_wallet_changed(_new_bal: int, _delta: int, _reason: String) -> void:
	_refresh_hud_values()
