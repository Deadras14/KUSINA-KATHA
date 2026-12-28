class_name KarinderyaDailyOpsUI
extends Control
## Unified Phase 8.9 Karinderya Operations UI:
## 1. Rice Cooker & 3D Rice Scooping (Measure -> Wash -> Water -> Cook -> Scoop 1 / 2 Portions)
## 2. Cleaning & Closing Routine (Wipe Tables, Wash Dishes, Dispose Waste)
## 3. Optional Pet Care ("Bantay" — Feed, Water, Pet, Clean Area)
## 4. Story, Fair Streaks & End-of-Day Business Receipt Summary.

signal ops_closed()

const TABS: PackedStringArray = ["Rice Cooker", "Cleaning", "Pet Care", "Story & EOD Summary"]

@onready var tab_bar: HBoxContainer = %TabBar
@onready var content_box: VBoxContainer = %ContentBox
@onready var lbl_status: Label = %LblStatus
@onready var btn_close: Button = %BtnClose

var active_tab: String = "Rice Cooker"


func _ready() -> void:
	if btn_close != null:
		btn_close.pressed.connect(func() -> void:
			visible = false
			ops_closed.emit()
		)
	_build_tabs()
	if RiceServingManager != null:
		RiceServingManager.rice_state_changed.connect(_refresh_if_visible)
	if DailyRoutine != null:
		DailyRoutine.routine_changed.connect(_refresh_if_visible)


func open_ops(tab_name: String = "Rice Cooker") -> void:
	visible = true
	if TABS.has(tab_name):
		active_tab = tab_name
	refresh_ui()


func _refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func _build_tabs() -> void:
	if tab_bar == null:
		return
	for c: Node in tab_bar.get_children():
		c.queue_free()
	for t: String in TABS:
		var b: Button = Button.new()
		b.text = t
		b.custom_minimum_size = Vector2(150, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			active_tab = t
			refresh_ui()
		)
		tab_bar.add_child(b)


func refresh_ui() -> void:
	if content_box == null:
		return
	for c: Node in content_box.get_children():
		c.queue_free()
	match active_tab:
		"Rice Cooker": _render_rice()
		"Cleaning": _render_cleaning()
		"Pet Care": _render_pet()
		"Story & EOD Summary": _render_eod()


func _add_lbl(txt: String, size_px: int = 15, col: Color = Color(0.20, 0.16, 0.12, 1)) -> void:
	var l: Label = Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	content_box.add_child(l)


func _render_rice() -> void:
	var r: Node = RiceServingManager
	_add_lbl("FILIPINO RICE COOKER & SCOOPING STATION", 18, Color(0.42, 0.18, 0.08, 1))
	_add_lbl("Cooker State: %s   |   Cooked Portions Left: %d / %d   |   Scooped Today: %d" % [
		r.get_state_label(), r.servings_remaining, RiceServingManager.SERVINGS_PER_BATCH, r.daily_scoops_served
	])
	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	for pair: Array in [
		["1. Measure 500g Rice", func() -> void: _handle_res(r.measure_raw_rice())],
		["2. Wash Rice", func() -> void: _handle_res(r.wash_rice())],
		["3. Add 600mL Water", func() -> void: _handle_res(r.add_cooking_water())],
		["4. Start Cooker", func() -> void: _handle_res(r.start_rice_cooker())],
	]:
		var b: Button = Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(180, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pair[1])
		row1.add_child(b)
	content_box.add_child(row1)

	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	var b_s1: Button = Button.new()
	b_s1.text = "Scoop 1 Rice Serving -> Plate"
	b_s1.custom_minimum_size = Vector2(220, 48)
	b_s1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_s1.pressed.connect(func() -> void: _handle_res(r.scoop_serving(1)))
	row2.add_child(b_s1)

	var b_s2: Button = Button.new()
	b_s2.text = "Scoop 2 Rice Servings -> Plate"
	b_s2.custom_minimum_size = Vector2(220, 48)
	b_s2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_s2.pressed.connect(func() -> void: _handle_res(r.scoop_serving(2)))
	row2.add_child(b_s2)
	content_box.add_child(row2)


func _render_cleaning() -> void:
	_add_lbl("CLEANING & CLOSING MAINTENANCE", 18, Color(0.42, 0.18, 0.08, 1))
	_add_lbl("Dining Cleanliness: %.0f%%   |   Kitchen Cleanliness: %.0f%%   |   Dirty Dishes: %d   |   Waste Bags: %d" % [
		DailyRoutine.dining_cleanliness, DailyRoutine.kitchen_cleanliness, DailyRoutine.dirty_dishes_count, DailyRoutine.waste_bags_pending
	])
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for pair: Array in [
		["Wipe Dirty Tables", func() -> void: DailyRoutine.wipe_all_dirty_tables(); _set_status("Dining tables wiped clean!")],
		["Wash Dirty Dishes", func() -> void: DailyRoutine.wash_dirty_dishes(); _set_status("Dishes washed (water & dish soap used)!")],
		["Dispose Waste Bags", func() -> void: DailyRoutine.dispose_waste(); _set_status("Waste disposed cleanly!")],
	]:
		var b: Button = Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(180, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pair[1])
		row.add_child(b)
	content_box.add_child(row)


func _render_pet() -> void:
	var pet: RestaurantPetController = get_tree().get_first_node_in_group(&"restaurant_pet") as RestaurantPetController
	_add_lbl("OPTIONAL RESTAURANT PET CARE (SAFE OUTSIDE KITCHEN)", 18, Color(0.42, 0.18, 0.08, 1))
	if pet == null:
		_add_lbl("No pet active in scene.")
		return
	_add_lbl("Pet: %s   |   State: %s   |   Outside Kitchen: %s\nHunger: %.0f%%   |   Thirst: %.0f%%   |   Happiness: %.0f%%   |   Area Clean: %.0f%%" % [
		pet.pet_name, pet.get_state_label(), "YES (Safe)" if pet.is_outside_kitchen() else "NO",
		pet.hunger, pet.thirst, pet.happiness, pet.area_cleanliness
	])
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for pair: Array in [
		["Feed Bantay", func() -> void: pet.feed_pet(); _set_status("Fed Bantay!"); refresh_ui()],
		["Refill Water", func() -> void: pet.refill_water(); _set_status("Refilled Bantay's water bowl!"); refresh_ui()],
		["Pet Bantay", func() -> void: pet.pet_interact(); _set_status("Bantay is wagging its tail!"); refresh_ui()],
		["Clean Pet Area", func() -> void: pet.clean_pet_area(); _set_status("Pet mat cleaned!"); refresh_ui()],
	]:
		var b: Button = Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(140, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pair[1])
		row.add_child(b)
	content_box.add_child(row)


func _render_eod() -> void:
	var story: Dictionary = DailyRoutine.get_current_story_entry()
	_add_lbl("STORY — %s (Day %d)" % [String(story["title"]), BusinessFinance.get_business_day()], 17, Color(0.45, 0.20, 0.08, 1))
	_add_lbl(String(story["text"]), 14)

	var s: Dictionary = DailyRoutine.build_end_of_day_summary()
	_add_lbl("END-OF-DAY BUSINESS RECEIPT & STREAK SUMMARY", 17, Color(0.14, 0.42, 0.20, 1))
	_add_lbl(
		("Completed Orders : %d   (Lost Customers: %d)   |   Cleanliness: %d%%\n"
		+ "Food Sales       : %s   |   Rice Sales: %s\n"
		+ "Cash Received    : %s   |   Digital: %s   |   Unpaid Utang (Not Cash): %s\n"
		+ "Expenses         : COGS -%s | Elec -%s | Water -%s | LPG -%s | Rent -%s | Wages -%s\n"
		+ "NET PROFIT/LOSS  : %s   |   Success Streak: %d days (Best: %d days)") % [
			int(s["completed_orders"]), int(s["lost_customers"]), int(s["cleanliness_pct"]),
			PesoMoney.format_php(int(s["food_sales_centavos"]), true),
			PesoMoney.format_php(int(s["rice_sales_centavos"]), true),
			PesoMoney.format_php(int(s["cash_received_centavos"]), true),
			PesoMoney.format_php(int(s["digital_sales_centavos"]), true),
			PesoMoney.format_php(int(s["outstanding_utang_centavos"]), true),
			PesoMoney.format_php(int(s["cogs_centavos"]), true),
			PesoMoney.format_php(int(s["electricity_centavos"]), true),
			PesoMoney.format_php(int(s["water_centavos"]), true),
			PesoMoney.format_php(int(s["lpg_centavos"]), true),
			PesoMoney.format_php(int(s["rent_centavos"]), true),
			PesoMoney.format_php(int(s["wages_centavos"]), true),
			PesoMoney.format_php(int(s["net_profit_centavos"]), true),
			DailyRoutine.consecutive_successful_days,
			DailyRoutine.longest_streak,
		]
	)

	var btn_close_day: Button = Button.new()
	btn_close_day.custom_minimum_size = Vector2(0, 46)
	btn_close_day.text = "Close Karinderya & Finalize Business Day"
	btn_close_day.pressed.connect(func() -> void:
		DailyRoutine.complete_and_close_business_day()
		SaveManager.save_slot(1)
		_set_status("Business Day finalized and saved locally!")
		refresh_ui()
	)
	content_box.add_child(btn_close_day)


func _handle_res(res: Dictionary) -> void:
	if bool(res.get("ok", false)):
		_set_status("Success: %s" % str(res))
	else:
		_set_status("Notice: %s" % String(res.get("error", "")))
	refresh_ui()


func _set_status(msg: String) -> void:
	if lbl_status != null:
		lbl_status.text = msg
