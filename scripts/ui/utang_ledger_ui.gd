class_name UtangLedgerUI
extends Control
## Listahan ng Utang (Credit Ledger), Suki Loyalty Profiles, and Live Menu Price Manager UI (Phase 8.7).

signal utang_ui_closed()

@onready var lbl_summary: Label = %LblSummary
@onready var btn_toggle_utang: Button = %BtnToggleUtang
@onready var btn_close: Button = %BtnClose
@onready var utang_list_box: VBoxContainer = %UtangListBox
@onready var suki_list_box: VBoxContainer = %SukiListBox
@onready var menu_price_box: VBoxContainer = %MenuPriceBox
@onready var lbl_status: Label = %LblStatus


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(func() -> void:
			visible = false
			utang_ui_closed.emit()
		)
	if btn_toggle_utang != null:
		btn_toggle_utang.pressed.connect(func() -> void:
			UtangSukiManager.utang_enabled = not UtangSukiManager.utang_enabled
			refresh_ui()
		)
	if UtangSukiManager != null:
		UtangSukiManager.utang_ledger_changed.connect(_refresh_if_visible)
		UtangSukiManager.suki_profiles_changed.connect(_refresh_if_visible)
		UtangSukiManager.menu_prices_changed.connect(_refresh_if_visible)


func open_ledger() -> void:
	visible = true
	refresh_ui()


func _refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func refresh_ui() -> void:
	if UtangSukiManager == null:
		return
	if lbl_summary != null:
		lbl_summary.text = "Total Outstanding Utang: %s   |   Suki Profiles: %d   |   Credit Mode: %s" % [
			PesoMoney.format_php(UtangSukiManager.get_total_outstanding_utang_centavos(), true),
			UtangSukiManager.customer_profiles.size(),
			"ENABLED" if UtangSukiManager.utang_enabled else "DISABLED",
		]
	if btn_toggle_utang != null:
		btn_toggle_utang.text = "Utang: ON" if UtangSukiManager.utang_enabled else "Utang: OFF"

	# 1. Utang Ledger Rows
	if utang_list_box != null:
		for c: Node in utang_list_box.get_children():
			c.queue_free()
		if UtangSukiManager.utang_records.is_empty():
			var empty_l: Label = Label.new()
			empty_l.text = "Walang utang sa kuwaderno ngayon."
			empty_l.add_theme_color_override("font_color", Color(0.35, 0.25, 0.16, 1))
			utang_list_box.add_child(empty_l)
		else:
			for rec: Dictionary in UtangSukiManager.utang_records:
				var uid: String = String(rec["utang_id"])
				var rem: int = int(rec["remaining_centavos"])
				var row: HBoxContainer = HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				var l: Label = Label.new()
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.add_theme_color_override("font_color", Color(0.20, 0.14, 0.10, 1))
				l.text = "%s • %s (Day %d) — Orig: %s | Paid: %s | Bal: %s [%s]" % [
					uid, String(rec["customer_name"]), int(rec["day"]),
					PesoMoney.format_php(int(rec["original_centavos"]), false),
					PesoMoney.format_php(int(rec["paid_centavos"]), false),
					PesoMoney.format_php(rem, false),
					String(rec["status"]),
				]
				row.add_child(l)
				if rem > 0:
					var b_part: Button = Button.new()
					b_part.text = "Partial 50%"
					b_part.custom_minimum_size = Vector2(110, 36)
					b_part.pressed.connect(func() -> void:
						var res: Dictionary = UtangSukiManager.collect_utang_repayment(uid, maxi(100, rem / 2))
						_set_status("Collected partial repayment!" if bool(res["ok"]) else String(res.get("error", "")))
						refresh_ui()
					)
					row.add_child(b_part)

					var b_full: Button = Button.new()
					b_full.text = "Collect Full"
					b_full.custom_minimum_size = Vector2(110, 36)
					b_full.pressed.connect(func() -> void:
						var res: Dictionary = UtangSukiManager.collect_utang_repayment(uid, rem)
						_set_status("Utang fully repaid!" if bool(res["ok"]) else String(res.get("error", "")))
						refresh_ui()
					)
					row.add_child(b_full)
				utang_list_box.add_child(row)

	# 2. Suki Profiles
	if suki_list_box != null:
		for c: Node in suki_list_box.get_children():
			c.queue_free()
		for k: String in UtangSukiManager.customer_profiles.keys():
			var p: Dictionary = UtangSukiManager.customer_profiles[k]
			var l: Label = Label.new()
			l.add_theme_color_override("font_color", Color(0.18, 0.34, 0.20, 1))
			l.text = "• %s — %s | Visits: %d | Spent: %s | Fav: %s | Utang: %s" % [
				String(p["name"]), String(p["loyalty_level"]), int(p["visits"]),
				PesoMoney.format_php(int(p["total_spent_centavos"]), false),
				String(p["favorite_dish"]),
				PesoMoney.format_php(int(p["utang_balance_centavos"]), false),
			]
			suki_list_box.add_child(l)

	# 3. Live Menu Price Editor
	if menu_price_box != null:
		for c: Node in menu_price_box.get_children():
			c.queue_free()
		for rid: String in ["chicken_adobo", "sinigang_na_baboy", "pork_menudo", "lumpiang_shanghai", "steamed_white_rice"]:
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			if rec.is_empty():
				continue
			var cur_p: int = UtangSukiManager.get_menu_price_centavos(rid)
			var row: HBoxContainer = HBoxContainer.new()
			var l: Label = Label.new()
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.add_theme_color_override("font_color", Color(0.22, 0.16, 0.12, 1))
			l.text = "%s — %s (Sold today: %d)" % [String(rec["recipe_name"]), PesoMoney.format_php(cur_p, false), int(UtangSukiManager.daily_dish_sold_counts.get(rid, 0))]
			row.add_child(l)
			var b_minus: Button = Button.new()
			b_minus.text = "-₱5"
			b_minus.custom_minimum_size = Vector2(64, 34)
			b_minus.pressed.connect(func() -> void:
				UtangSukiManager.set_menu_price(rid, maxi(500, cur_p - 500))
				refresh_ui()
			)
			row.add_child(b_minus)
			var b_plus: Button = Button.new()
			b_plus.text = "+₱5"
			b_plus.custom_minimum_size = Vector2(64, 34)
			b_plus.pressed.connect(func() -> void:
				UtangSukiManager.set_menu_price(rid, cur_p + 500)
				refresh_ui()
			)
			row.add_child(b_plus)
			menu_price_box.add_child(row)


func _set_status(msg: String) -> void:
	if lbl_status != null:
		lbl_status.text = msg
