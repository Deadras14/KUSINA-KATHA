class_name CharacterCustomizationUI
extends Control
## "Itsura mo" 3D Character Customization UI inspired by Reference Image 3.
## Displays a live rotatable/zoomable 3D SubViewport preview of the actual rigged Player character,
## with Ikaw, Buhok, Damit, and Dagdag tabs, real EconomyManager purchases, and Save v8 persistence.

signal customization_closed()

const TABS: PackedStringArray = ["Ikaw", "Buhok", "Damit", "Dagdag"]

const CATALOG: Dictionary = {
	"Ikaw": [
		{"id": "ikaw_ate_pink", "name": "Ate Katha (Classic)", "gender": 0, "style": 0, "price": 0},
		{"id": "ikaw_ate_blond", "name": "Ate Morenang Chef", "gender": 0, "style": 1, "price": 15000},
		{"id": "ikaw_ate_purple", "name": "Ate Pink Hair", "gender": 0, "style": 2, "price": 20000},
		{"id": "ikaw_kuya_panda", "name": "Kuya Marco (Classic)", "gender": 1, "style": 0, "price": 0},
		{"id": "ikaw_kuya_cyan", "name": "Kuya Hoodie Style", "gender": 1, "style": 1, "price": 15000},
		{"id": "ikaw_kuya_green", "name": "Kuya Moreno Style", "gender": 1, "style": 2, "price": 20000},
	],
	"Buhok": [
		{"id": "buhok_classic", "name": "Classic Chef Hat", "price": 0},
		{"id": "buhok_gold_trim", "name": "Golden Chef Accent", "price": 12000},
		{"id": "buhok_bandana", "name": "Karinderya Bandana", "price": 18000},
	],
	"Damit": [
		{"id": "damit_terracotta", "name": "Terracotta Apron", "color": Color(0.84, 0.36, 0.16, 1), "price": 0},
		{"id": "damit_pandan", "name": "Pandan Green Uniform", "color": Color(0.18, 0.56, 0.34, 1), "price": 16000},
		{"id": "damit_adobo", "name": "Classic Adobo Brown", "color": Color(0.45, 0.24, 0.12, 1), "price": 16000},
		{"id": "damit_royal", "name": "Fiesta Royal Blue", "color": Color(0.16, 0.38, 0.72, 1), "price": 25000},
	],
	"Dagdag": [
		{"id": "dagdag_none", "name": "Walang Dagdag", "price": 0},
		{"id": "dagdag_scarf", "name": "Chef Neck Scarf", "price": 14000},
		{"id": "dagdag_glasses", "name": "Kusina Specs", "price": 22000},
	],
}

@onready var lbl_balance: Label = %LblBalance
@onready var tab_bar: HBoxContainer = %TabBar
@onready var items_grid: GridContainer = %ItemsGrid
@onready var lbl_status: Label = %LblStatus
@onready var btn_rot_l: Button = %BtnRotL
@onready var btn_rot_r: Button = %BtnRotR
@onready var btn_zoom_in: Button = %BtnZoomIn
@onready var btn_zoom_out: Button = %BtnZoomOut
@onready var btn_buy_equip: Button = %BtnBuyEquip
@onready var btn_close: Button = %BtnClose
@onready var preview_mount: Node3D = %PreviewMount
@onready var preview_cam: Camera3D = %PreviewCam

var active_tab: String = "Ikaw"
var owned_items: Dictionary = {
	"ikaw_ate_pink": true, "ikaw_kuya_panda": true,
	"buhok_classic": true, "damit_terracotta": true, "dagdag_none": true,
}
var equipped: Dictionary = {
	"Ikaw": "ikaw_ate_pink",
	"Buhok": "buhok_classic",
	"Damit": "damit_terracotta",
	"Dagdag": "dagdag_none",
}
var _selected_preview_id: String = "ikaw_ate_pink"
var _preview_yaw: float = 0.25
var _cam_dist: float = 2.45


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(func() -> void:
			visible = false
			customization_closed.emit()
		)
	if btn_rot_l != null:
		btn_rot_l.pressed.connect(func() -> void:
			_preview_yaw -= 0.45
			if preview_mount != null: preview_mount.rotation.y = _preview_yaw
		)
	if btn_rot_r != null:
		btn_rot_r.pressed.connect(func() -> void:
			_preview_yaw += 0.45
			if preview_mount != null: preview_mount.rotation.y = _preview_yaw
		)
	if btn_zoom_in != null:
		btn_zoom_in.pressed.connect(func() -> void:
			_cam_dist = clampf(_cam_dist - 0.3, 1.5, 3.5)
			if preview_cam != null: preview_cam.position.z = _cam_dist
		)
	if btn_zoom_out != null:
		btn_zoom_out.pressed.connect(func() -> void:
			_cam_dist = clampf(_cam_dist + 0.3, 1.5, 3.5)
			if preview_cam != null: preview_cam.position.z = _cam_dist
		)
	if btn_buy_equip != null:
		btn_buy_equip.pressed.connect(_on_buy_or_equip_pressed)
	_build_tabs()


func open_customization() -> void:
	visible = true
	_selected_preview_id = String(equipped.get(active_tab, "ikaw_ate_pink"))
	refresh_ui()
	_rebuild_3d_preview()


func _build_tabs() -> void:
	if tab_bar == null:
		return
	for c: Node in tab_bar.get_children():
		c.queue_free()
	for t: String in TABS:
		var b: Button = Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(110, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			active_tab = t
			_selected_preview_id = String(equipped.get(t, ""))
			refresh_ui()
		)
		tab_bar.add_child(b)


func refresh_ui() -> void:
	if lbl_balance != null:
		lbl_balance.text = PesoMoney.format_php(EconomyManager.wallet_centavos, true)
	if items_grid == null:
		return
	for c: Node in items_grid.get_children():
		c.queue_free()

	var items: Array = CATALOG.get(active_tab, [])
	for it: Dictionary in items:
		var iid: String = String(it["id"])
		var is_owned: bool = owned_items.has(iid)
		var is_eq: bool = String(equipped.get(active_tab, "")) == iid
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(185, 76)
		var tag: String = "EQUIPPED ✓" if is_eq else ("OWNED" if is_owned else PesoMoney.format_php(int(it["price"]), false))
		b.text = "%s\n[%s]" % [String(it["name"]), tag]
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			_selected_preview_id = iid
			_rebuild_3d_preview()
			_update_action_button()
		)
		items_grid.add_child(b)
	_update_action_button()


func _update_action_button() -> void:
	if btn_buy_equip == null:
		return
	var item: Dictionary = _find_item(active_tab, _selected_preview_id)
	if item.is_empty():
		btn_buy_equip.disabled = true
		return
	var is_owned: bool = owned_items.has(_selected_preview_id)
	var is_eq: bool = String(equipped.get(active_tab, "")) == _selected_preview_id
	btn_buy_equip.disabled = is_eq
	btn_buy_equip.text = "Equipped ✓" if is_eq else ("Isuot (Equip)" if is_owned else "Bilhin at isuot (%s)" % PesoMoney.format_php(int(item["price"]), false))


func _on_buy_or_equip_pressed() -> void:
	var item: Dictionary = _find_item(active_tab, _selected_preview_id)
	if item.is_empty():
		return
	if not owned_items.has(_selected_preview_id):
		var price: int = int(item.get("price", 0))
		if price > 0 and not EconomyManager.record_expense(&"maintenance", price):
			if lbl_status != null: lbl_status.text = "Insufficient funds to purchase %s!" % String(item["name"])
			return
		owned_items[_selected_preview_id] = true
		AudioManager.play_cue(&"register_chime", &"SFX")
	equipped[active_tab] = _selected_preview_id
	apply_to_live_player()
	if lbl_status != null: lbl_status.text = "Equipped %s!" % String(item["name"])
	refresh_ui()
	_rebuild_3d_preview()


func apply_to_live_player() -> void:
	var player: PlayerController = get_tree().get_first_node_in_group(&"player") as PlayerController
	if player == null:
		return
	var ikaw_item: Dictionary = _find_item("Ikaw", String(equipped.get("Ikaw", "ikaw_ate_pink")))
	if not ikaw_item.is_empty():
		player.gender_variant = int(ikaw_item.get("gender", 0)) as PlayerController.GenderVariant
		player.style_index = int(ikaw_item.get("style", 0))
	var damit_item: Dictionary = _find_item("Damit", String(equipped.get("Damit", "damit_terracotta")))
	if not damit_item.is_empty() and damit_item.has("color"):
		player.apron_color = damit_item["color"]
	player.apply_customization()


func _rebuild_3d_preview() -> void:
	if preview_mount == null:
		return
	for c: Node in preview_mount.get_children():
		c.queue_free()
	var ikaw_id: String = _selected_preview_id if active_tab == "Ikaw" else String(equipped.get("Ikaw", "ikaw_ate_pink"))
	var ikaw_item: Dictionary = _find_item("Ikaw", ikaw_id)
	var gender: int = int(ikaw_item.get("gender", 0))
	var style: int = int(ikaw_item.get("style", 0))
	var pool: Array[String] = PlayerController.FEMALE_MODELS if gender == 0 else PlayerController.MALE_MODELS
	var mpath: String = pool[clampi(style, 0, pool.size() - 1)]
	if ResourceLoader.exists(mpath):
		var ps: PackedScene = load(mpath) as PackedScene
		if ps != null:
			var inst: Node3D = ps.instantiate() as Node3D
			inst.scale = Vector3.ONE * 0.88
			inst.position.y = 0.85
			preview_mount.add_child(inst)
			preview_mount.rotation.y = _preview_yaw


func _find_item(tab_name: String, item_id: String) -> Dictionary:
	for it: Dictionary in CATALOG.get(tab_name, []):
		if String(it["id"]) == item_id:
			return it
	return {}


func serialize_state() -> Dictionary:
	return {"owned_items": owned_items.duplicate(true), "equipped": equipped.duplicate(true)}


func deserialize_state(raw: Dictionary) -> void:
	if raw.has("owned_items") and raw["owned_items"] is Dictionary:
		owned_items = (raw["owned_items"] as Dictionary).duplicate(true)
	if raw.has("equipped") and raw["equipped"] is Dictionary:
		equipped = (raw["equipped"] as Dictionary).duplicate(true)
	apply_to_live_player()
