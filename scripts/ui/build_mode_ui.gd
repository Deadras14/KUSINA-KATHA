class_name BuildModeUI
extends Control
## Modern Mobile-Friendly Build Mode, Furniture Catalog, Interior/Exterior Customization,
## Restaurant Expansion, Kitchen Upgrades, and Layout Presets UI (Phase 8).

signal build_mode_closed()

const TABS: PackedStringArray = ["Furniture Catalog", "Interior & Exterior", "Expansions", "Kitchen Upgrades", "Layout Presets"]

@onready var lbl_header_stats: Label = %LblHeaderStats
@onready var tab_bar: HBoxContainer = %TabBar
@onready var content_box: VBoxContainer = %ContentBox
@onready var lbl_feedback: Label = %LblFeedback
@onready var btn_rotate_l: Button = %BtnRotateL
@onready var btn_rotate_r: Button = %BtnRotateR
@onready var btn_undo: Button = %BtnUndo
@onready var btn_redo: Button = %BtnRedo
@onready var btn_confirm: Button = %BtnConfirm
@onready var btn_cancel: Button = %BtnCancel
@onready var btn_close: Button = %BtnClose

var active_tab: String = "Furniture Catalog"
var active_category: String = "All"
var selected_item_id: String = "table_wood_small"
var preview_pos: Vector3 = Vector3(1.5, 0.0, 2.75)
var preview_rot_deg: float = 0.0


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(close_build_mode)
	if btn_rotate_l != null:
		btn_rotate_l.pressed.connect(func() -> void:
			preview_rot_deg = fmod(preview_rot_deg - 45.0 + 360.0, 360.0)
			_update_preview()
		)
	if btn_rotate_r != null:
		btn_rotate_r.pressed.connect(func() -> void:
			preview_rot_deg = fmod(preview_rot_deg + 45.0, 360.0)
			_update_preview()
		)
	if btn_undo != null:
		btn_undo.pressed.connect(func() -> void:
			var ok: bool = RestaurantBuilding.undo_last_action()
			_set_feedback("Undid last placement/move." if ok else "Nothing to undo.")
			refresh_ui()
		)
	if btn_redo != null:
		btn_redo.pressed.connect(func() -> void:
			var ok: bool = RestaurantBuilding.redo_last_action()
			_set_feedback("Redid action." if ok else "Nothing to redo.")
			refresh_ui()
		)
	if btn_confirm != null:
		btn_confirm.pressed.connect(_on_confirm_place)
	if btn_cancel != null:
		btn_cancel.pressed.connect(func() -> void:
			RestaurantBuilding.clear_placement_preview()
			_set_feedback("Placement cancelled. No money spent.")
		)

	_build_tab_buttons()
	if RestaurantBuilding != null:
		RestaurantBuilding.build_state_changed.connect(func() -> void:
			if visible:
				refresh_ui()
		)


func open_build_mode(tab_name: String = "Furniture Catalog") -> void:
	visible = true
	if TABS.has(tab_name):
		active_tab = tab_name
	refresh_ui()
	if active_tab == "Furniture Catalog":
		_update_preview()


func close_build_mode() -> void:
	visible = false
	RestaurantBuilding.clear_placement_preview()
	build_mode_closed.emit()


func _build_tab_buttons() -> void:
	if tab_bar == null:
		return
	for c: Node in tab_bar.get_children():
		c.queue_free()
	for t: String in TABS:
		var b: Button = Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(140, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			active_tab = t
			if t != "Furniture Catalog":
				RestaurantBuilding.clear_placement_preview()
			refresh_ui()
		)
		tab_bar.add_child(b)


func refresh_ui() -> void:
	if RestaurantBuilding == null or content_box == null:
		return
	if lbl_header_stats != null:
		lbl_header_stats.text = "Funds: %s   |   Seats: %d   |   Comfort: +%d   |   Placed: %d" % [
			PesoMoney.format_php(EconomyManager.wallet_centavos, true),
			RestaurantBuilding.get_total_seating_capacity(),
			RestaurantBuilding.get_design_comfort_bonus(),
			RestaurantBuilding.placed_items.size(),
		]
	for c: Node in content_box.get_children():
		c.queue_free()

	match active_tab:
		"Furniture Catalog": _render_catalog()
		"Interior & Exterior": _render_materials()
		"Expansions": _render_expansions()
		"Kitchen Upgrades": _render_upgrades()
		"Layout Presets": _render_presets()


func _render_catalog() -> void:
	var cat_row: HBoxContainer = HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	for cat: String in ["All", "Tables", "Chairs", "Kitchen Equipment", "Storage", "Plants", "Decorations", "Lighting", "Exterior"]:
		var b: Button = Button.new()
		b.text = cat
		b.custom_minimum_size = Vector2(78, 34)
		b.pressed.connect(func() -> void:
			active_category = cat
			refresh_ui()
		)
		cat_row.add_child(b)
	content_box.add_child(cat_row)

	var items: Array[Dictionary] = RestaurantBuilding.catalog.get_furniture_by_category(active_category)
	for it: Dictionary in items:
		var iid: String = String(it["id"])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var seat_tag: String = (" (+%d seats)" % int(it["adds_seats"])) if int(it.get("adds_seats", 0)) > 0 else ""
		lbl.text = "%s%s — %s  |  %s" % [
			String(it["name"]), seat_tag, PesoMoney.format_php(int(it["price_centavos"]), false), String(it["description"])
		]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var btn_sel: Button = Button.new()
		btn_sel.custom_minimum_size = Vector2(130, 38)
		btn_sel.text = "Selected" if selected_item_id == iid else "Preview"
		btn_sel.pressed.connect(func() -> void:
			selected_item_id = iid
			_update_preview()
			refresh_ui()
		)
		row.add_child(btn_sel)
		content_box.add_child(row)


func _render_materials() -> void:
	for grp: String in ["floors", "walls", "counters", "exteriors"]:
		var h: Label = Label.new()
		h.text = grp.to_upper() + " FINISHES"
		h.add_theme_color_override("font_color", Color(0.45, 0.20, 0.08, 1))
		h.add_theme_font_size_override("font_size", 16)
		content_box.add_child(h)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for m: Variant in RestaurantBuilding.catalog.materials.get(grp, []):
			if m is Dictionary:
				var mid: String = String(m["id"])
				var is_cur: bool = String(RestaurantBuilding.active_materials.get(grp, "")) == mid
				var b: Button = Button.new()
				b.custom_minimum_size = Vector2(175, 46)
				b.text = "%s\n%s" % [String(m["name"]), "ACTIVE" if is_cur else PesoMoney.format_php(int(m["price_centavos"]), false)]
				b.disabled = is_cur
				b.pressed.connect(func() -> void:
					var res: Dictionary = RestaurantBuilding.apply_surface_material(grp, mid, true)
					_set_feedback("Applied %s!" % String(m["name"]) if bool(res["ok"]) else String(res.get("error", "Insufficient funds")))
					refresh_ui()
				)
				row.add_child(b)
		content_box.add_child(row)


func _render_expansions() -> void:
	for ex: Dictionary in RestaurantBuilding.catalog.expansions:
		var eid: String = String(ex["id"])
		var unlocked: bool = RestaurantBuilding.unlocked_expansions.has(eid)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — %s\n%s" % [String(ex["name"]), PesoMoney.format_php(int(ex["price_centavos"]), false), String(ex["description"])]
		lbl.add_theme_color_override("font_color", Color(0.16, 0.36, 0.20, 1) if unlocked else Color(0.20, 0.16, 0.12, 1))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(160, 44)
		btn.text = "UNLOCKED" if unlocked else "Unlock"
		btn.disabled = unlocked
		btn.pressed.connect(func() -> void:
			var res: Dictionary = RestaurantBuilding.purchase_expansion(eid)
			_set_feedback("Unlocked %s!" % String(ex["name"]) if bool(res["ok"]) else String(res.get("error", "Cannot unlock")))
			refresh_ui()
		)
		row.add_child(btn)
		content_box.add_child(row)


func _render_upgrades() -> void:
	for up: Dictionary in RestaurantBuilding.catalog.upgrades:
		var uid: String = String(up["id"])
		var owned: bool = RestaurantBuilding.owned_upgrades.has(uid)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — %s\n%s" % [String(up["name"]), PesoMoney.format_php(int(up["price_centavos"]), false), String(up["description"])]
		lbl.add_theme_color_override("font_color", Color(0.16, 0.36, 0.20, 1) if owned else Color(0.20, 0.16, 0.12, 1))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(160, 44)
		btn.text = "INSTALLED" if owned else "Upgrade"
		btn.disabled = owned
		btn.pressed.connect(func() -> void:
			var res: Dictionary = RestaurantBuilding.purchase_building_upgrade(uid)
			_set_feedback("Installed %s!" % String(up["name"]) if bool(res["ok"]) else String(res.get("error", "Cannot upgrade")))
			refresh_ui()
		)
		row.add_child(btn)
		content_box.add_child(row)


func _render_presets() -> void:
	for p: Dictionary in RestaurantBuilding.catalog.presets:
		var pid: String = String(p["id"])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s\n%s" % [String(p["name"]), String(p["description"])]
		lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12, 1))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(160, 44)
		btn.text = "Apply Preset"
		btn.pressed.connect(func() -> void:
			RestaurantBuilding.apply_layout_preset(pid, false)
			_set_feedback("Applied layout preset: %s" % String(p["name"]))
			refresh_ui()
		)
		row.add_child(btn)
		content_box.add_child(row)


func _update_preview() -> void:
	if selected_item_id.is_empty():
		return
	var check: Dictionary = RestaurantBuilding.show_placement_preview(selected_item_id, preview_pos, preview_rot_deg)
	_set_feedback("Preview (%s @ %.1f, %.1f, rot %.0f°): %s" % [selected_item_id, preview_pos.x, preview_pos.z, preview_rot_deg, String(check.get("reason", ""))])


func _on_confirm_place() -> void:
	var res: Dictionary = RestaurantBuilding.purchase_and_place(selected_item_id, preview_pos, preview_rot_deg, true)
	if bool(res["ok"]):
		RestaurantBuilding.clear_placement_preview()
		_set_feedback("Placed %s! Seating Capacity: %d" % [selected_item_id, RestaurantBuilding.get_total_seating_capacity()])
	else:
		_set_feedback("Blocked: %s" % String(res.get("reason", res.get("error", ""))))
	refresh_ui()


func _set_feedback(msg: String) -> void:
	if lbl_feedback != null:
		lbl_feedback.text = msg
