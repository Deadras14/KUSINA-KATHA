class_name CookingUI
extends Control
## Easy Guided & Manual Mobile Cooking UI connected to CookingManager, InventoryManager, OrderManager, and Gas Stove.
## Features a 4-step guided cooking flow (Prep -> Pot & Stove -> Cook & Stir -> Plate & Serve),
## 1-tap customer order dish chips, and collapsible manual kitchen controls for advanced chefs.

signal cooking_closed()
signal open_orders_requested()

@onready var opt_recipe: OptionButton = %RecipeSelector
@onready var btn_start: Button = %BtnStartRecipe
@onready var btn_cancel: Button = %BtnCancelRecipe
@onready var btn_back_orders: Button = %BtnBackToOrders
@onready var btn_close: Button = %BtnCloseCooking

@onready var orders_bar: PanelContainer = %ActiveOrdersBar
@onready var orders_bar_label: Label = %OrdersBarLabel
@onready var order_quick_chips: HBoxContainer = %OrderQuickChips

@onready var pill_1: Label = %StepPill1
@onready var pill_2: Label = %StepPill2
@onready var pill_3: Label = %StepPill3
@onready var pill_4: Label = %StepPill4
@onready var lbl_step_guide: Label = %StepGuideLabel
@onready var btn_guided_next: Button = %BtnGuidedNext
@onready var btn_toggle_manual: Button = %BtnToggleManual

@onready var prep_btns_grid: GridContainer = %PrepBtns
@onready var burner_heat_row: HBoxContainer = %BurnerHeatRow
@onready var cook_btns_grid: GridContainer = %CookBtns

@onready var lbl_vessel_info: Label = %VesselInfoLabel
@onready var lbl_lpg: Label = %LPGTankLabel
@onready var bar_lpg: ProgressBar = %LPGTankBar
@onready var bar_cook: ProgressBar = %CookProgressBar
@onready var lbl_cook_state: Label = %CookStateLabel
@onready var ingredients_vbox: VBoxContainer = %RecipeIngredientsVBox

@onready var opt_burner: OptionButton = %BurnerSelector
@onready var opt_heat: OptionButton = %HeatSelector

@onready var quality_modal: PanelContainer = %QualityModal
@onready var quality_title: Label = %QualityTitleLabel
@onready var quality_body: Label = %QualityBodyLabel
@onready var btn_quality_done: Button = %BtnQualityDone
@onready var btn_quality_go_orders: Button = %BtnQualityGoOrders

var _recipe_ids: Array[String] = []
var _manual_expanded: bool = false
var _last_error_feedback: String = ""


func _ready() -> void:
	_populate_selectors()

	if opt_recipe != null:
		opt_recipe.item_selected.connect(func(_idx: int) -> void: refresh_ui())
	if btn_start != null:
		btn_start.pressed.connect(_on_start_recipe)
	if btn_cancel != null:
		btn_cancel.pressed.connect(func() -> void: CookingManager.cancel_active_recipe())
	if btn_back_orders != null:
		btn_back_orders.pressed.connect(_on_go_to_orders)
	if btn_close != null:
		btn_close.pressed.connect(close_cooking)
	if btn_guided_next != null:
		btn_guided_next.pressed.connect(_on_guided_next_pressed)
	if btn_toggle_manual != null:
		btn_toggle_manual.pressed.connect(_on_toggle_manual)
	if btn_quality_done != null:
		btn_quality_done.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			if quality_modal != null:
				quality_modal.visible = false
			refresh_ui()
		)
	if btn_quality_go_orders != null:
		btn_quality_go_orders.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			if quality_modal != null:
				quality_modal.visible = false
			_on_go_to_orders()
		)

	if opt_burner != null:
		opt_burner.item_selected.connect(func(idx: int) -> void:
			CookingManager.stove.select_burner(idx)
			refresh_ui()
		)
	if opt_heat != null:
		opt_heat.item_selected.connect(func(idx: int) -> void:
			CookingManager.stove.set_selected_burner_heat(idx)
			refresh_ui()
		)

	# Wire all manual cooking action buttons (still 100% functional for manual chefs & tests)
	for pair: Array in [
		["%BtnWashIng", "WASH"],
		["%BtnChopVeg", "CHOP"],
		["%BtnPrepMeat", "PREP_MEAT"],
		["%BtnMeasure", "MEASURE"],
		["%BtnPlaceVessel", "PLACE_VESSEL"],
		["%BtnPourLiquid", "POUR_LIQUID"],
		["%BtnAddIng", "ADD_INGREDIENT"],
		["%BtnStir", "STIR"],
		["%BtnFlip", "FLIP"],
		["%BtnCover", "COVER"],
	]:
		var btn: Button = get_node_or_null(pair[0]) as Button
		if btn != null:
			var act: String = pair[1]
			btn.pressed.connect(func() -> void:
				var res: Dictionary = CookingManager.perform_action(act)
				if not bool(res.get("ok", false)):
					_last_error_feedback = "Action blocked (%s): Press 'Start Recipe' first or follow the green button!" % String(res.get("error", ""))
				else:
					_last_error_feedback = ""
				refresh_ui()
			)

	var btn_cook_act: Button = get_node_or_null("%BtnCookAction") as Button
	if btn_cook_act != null:
		btn_cook_act.pressed.connect(func() -> void:
			var method_code: String = String(CookingManager.active_recipe.get("cooking_method", "simmer")).to_upper()
			if method_code not in ["FRY", "BOIL", "SIMMER"]:
				method_code = "SIMMER"
			var res: Dictionary = CookingManager.perform_action(method_code)
			if bool(res.get("ok", false)):
				CookingManager.simulate_cook_seconds(4.0)
			elif lbl_step_guide != null:
				lbl_step_guide.text = "Cannot cook (%s): Place vessel & add ingredients first!" % String(res.get("error", ""))
			refresh_ui()
		)

	var btn_plate: Button = get_node_or_null("%BtnPlateDish") as Button
	if btn_plate != null:
		btn_plate.pressed.connect(_on_plate_dish)

	CookingManager.session_updated.connect(refresh_ui)
	CookingManager.dish_completed.connect(show_quality_result)
	OrderManager.orders_changed.connect(_refresh_if_visible)
	OrderManager.menu_stock_changed.connect(_refresh_if_visible)
	if quality_modal != null:
		quality_modal.visible = false
	_apply_manual_visibility()
	refresh_ui()


func open_cooking(preselect_recipe: String = "chicken_adobo") -> void:
	visible = true
	if quality_modal != null:
		quality_modal.visible = false
	var idx: int = _recipe_ids.find(preselect_recipe)
	if idx >= 0 and opt_recipe != null:
		opt_recipe.select(idx)
	refresh_ui()


func close_cooking() -> void:
	AudioManager.play_ui_tap()
	visible = false
	cooking_closed.emit()


func _on_go_to_orders() -> void:
	AudioManager.play_ui_tap()
	visible = false
	open_orders_requested.emit()


func _on_toggle_manual() -> void:
	AudioManager.play_ui_tap()
	_manual_expanded = not _manual_expanded
	_apply_manual_visibility()


func _apply_manual_visibility() -> void:
	if prep_btns_grid != null:
		prep_btns_grid.visible = _manual_expanded
	if burner_heat_row != null:
		burner_heat_row.visible = _manual_expanded
	if cook_btns_grid != null:
		cook_btns_grid.visible = _manual_expanded
	if btn_toggle_manual != null:
		btn_toggle_manual.text = "Manual Controls ▴" if _manual_expanded else "Manual Controls ▾"


func _populate_selectors() -> void:
	_recipe_ids = CookingManager.validator.get_all_recipe_ids()
	if opt_recipe != null:
		opt_recipe.clear()
		for rid: String in _recipe_ids:
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			var stock_cnt: int = OrderManager.get_display_servings(StringName(rid))
			opt_recipe.add_item("%s  (Display: %d)" % [String(rec.get("recipe_name", rid)), stock_cnt])
	if opt_burner != null:
		opt_burner.clear()
		for i: int in range(4):
			opt_burner.add_item("Burner %d" % (i + 1), i)
	if opt_heat != null:
		opt_heat.clear()
		for h: int in range(6):
			opt_heat.add_item(String(CookingTemperature.HEAT_LABELS.get(h, str(h))), h)


func _on_guided_next_pressed() -> void:
	AudioManager.play_ui_tap()
	if CookingManager.active_recipe.is_empty():
		_on_start_recipe()
		return
	var res: Dictionary = CookingManager.perform_guided_step()
	if not bool(res.get("ok", false)) and lbl_step_guide != null:
		lbl_step_guide.text = "Cannot continue: %s" % String(res.get("error", ""))
	elif res.has("score"):
		show_quality_result(res)
	refresh_ui()


func _on_start_recipe() -> void:
	if opt_recipe == null or opt_recipe.selected < 0 or opt_recipe.selected >= _recipe_ids.size():
		return
	var rid: String = _recipe_ids[opt_recipe.selected]
	var res: Dictionary = CookingManager.start_recipe(StringName(rid))
	if not bool(res.get("ok", false)):
		_last_error_feedback = "Missing stock: %s  (Buy in Market!)" % ", ".join(res.get("missing", []))
	else:
		_last_error_feedback = ""
	refresh_ui()


func _on_plate_dish() -> void:
	var res: Dictionary = CookingManager.finish_and_plate(true, true)
	if bool(res.get("ok", false)):
		show_quality_result(res)
	elif lbl_step_guide != null:
		lbl_step_guide.text = "Cannot plate (%s): Start and cook a recipe first!" % String(res.get("error", ""))


func show_quality_result(res: Dictionary) -> void:
	if quality_modal == null or quality_title == null or quality_body == null:
		return
	quality_title.text = "%s — %d / 100 (%s)" % [String(res.get("recipe_name", "")), int(res.get("score", 0)), String(res.get("grade", ""))]
	var bd: Dictionary = res.get("breakdown", {})
	quality_body.text = "Added +%d servings to the Food Display!\nState: %s  |  Sellable: %s\n\nQuality Breakdown:\n• Freshness: %d/15  |  Quantities: %d/15  |  Prep: %d/15\n• Sequence: %d/15  |  Heat: %d/15  |  Timing: %d/15  |  Plating: %d/10" % [
		int(res.get("servings", 6)),
		String(res.get("done_state", "")),
		"YES" if bool(res.get("sellable", false)) else "NO (Wasted)",
		int(bd.get("freshness", 0)),
		int(bd.get("quantities", 0)),
		int(bd.get("preparation", 0)),
		int(bd.get("sequence", 0)),
		int(bd.get("heat", 0)),
		int(bd.get("timing", 0)),
		int(bd.get("plating", 0)),
	]
	quality_modal.visible = true


func _refresh_if_visible() -> void:
	if visible:
		refresh_ui()


func _refresh_order_chips() -> void:
	if order_quick_chips == null:
		return
	for c: Node in order_quick_chips.get_children():
		c.queue_free()

	var missing_rids: Array[String] = []
	for order: CustomerOrder in OrderManager.active_orders:
		if order.status == CustomerOrder.OrderStatus.SERVED or order.status == CustomerOrder.OrderStatus.PAID or order.status == CustomerOrder.OrderStatus.CANCELLED:
			continue
		for item: Dictionary in order.food_items:
			var rid: String = String(item.get("recipe_id", ""))
			var qty: int = int(item.get("qty", 1))
			if OrderManager.get_display_servings(StringName(rid)) < qty and not missing_rids.has(rid):
				missing_rids.append(rid)

	if missing_rids.is_empty():
		if orders_bar_label != null:
			orders_bar_label.text = "Customer Orders: All ordered dishes are in Display! Ready to serve."
		return

	if orders_bar_label != null:
		orders_bar_label.text = "Customers Need:"
	for rid: String in missing_rids:
		var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
		var chip: Button = Button.new()
		chip.custom_minimum_size = Vector2(0, 34)
		chip.text = "Cook %s" % String(rec.get("recipe_name", rid))
		chip.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			var idx: int = _recipe_ids.find(rid)
			if idx >= 0 and opt_recipe != null:
				opt_recipe.select(idx)
			if CookingManager.active_recipe.is_empty():
				_on_start_recipe()
			else:
				refresh_ui()
		)
		order_quick_chips.add_child(chip)


func _update_step_pills(stage: int) -> void:
	var pills: Array[Label] = [pill_1, pill_2, pill_3, pill_4]
	var titles: Array[String] = ["1. Prep Ingredients", "2. Pot & Stove", "3. Cook & Stir", "4. Plate & Serve"]
	for i: int in range(4):
		if pills[i] == null:
			continue
		var step_num: int = i + 1
		if stage == 0:
			pills[i].text = titles[i]
			pills[i].add_theme_color_override("font_color", Color(0.55, 0.45, 0.36, 1))
		elif step_num < stage:
			pills[i].text = "✓ " + titles[i]
			pills[i].add_theme_color_override("font_color", Color(0.16, 0.54, 0.28, 1))
		elif step_num == stage:
			pills[i].text = "▶ " + titles[i]
			pills[i].add_theme_color_override("font_color", Color(0.84, 0.36, 0.06, 1))
		else:
			pills[i].text = titles[i]
			pills[i].add_theme_color_override("font_color", Color(0.55, 0.45, 0.36, 1))


func refresh_ui() -> void:
	_refresh_order_chips()

	if opt_recipe != null and _recipe_ids.size() == opt_recipe.item_count:
		for i: int in range(_recipe_ids.size()):
			var rid: String = _recipe_ids[i]
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			var stock_cnt: int = OrderManager.get_display_servings(StringName(rid))
			opt_recipe.set_item_text(i, "%s  (Display: %d)" % [String(rec.get("recipe_name", rid)), stock_cnt])

	if CookingManager.stove != null:
		if lbl_lpg != null:
			lbl_lpg.text = "LPG Gasul: %.2f / 11.00 kg" % (CookingManager.stove.lpg_grams_remaining / 1000.0)
		if bar_lpg != null:
			bar_lpg.value = CookingManager.stove.get_lpg_ratio() * 100.0
		var b: BurnerController = CookingManager.stove.get_selected_burner()
		if b != null and opt_heat != null:
			opt_heat.select(b.get_heat())

	var has_active: bool = not CookingManager.active_recipe.is_empty()
	var stage: int = CookingManager.get_guided_stage()
	_update_step_pills(stage)

	var sel_name: String = "Dish"
	if opt_recipe != null and opt_recipe.selected >= 0 and opt_recipe.selected < _recipe_ids.size():
		var sel_rec: Dictionary = CookingManager.validator.get_recipe(StringName(_recipe_ids[opt_recipe.selected]))
		sel_name = String(sel_rec.get("recipe_name", "Dish"))

	if btn_guided_next != null:
		match stage:
			0:
				btn_guided_next.text = "▶  START COOKING: %s" % sel_name.to_upper()
			1:
				btn_guided_next.text = "1/4  PREP ALL INGREDIENTS (Wash, Chop & Measure)"
			2:
				btn_guided_next.text = "2/4  PUT %s ON STOVE & ADD INGREDIENTS" % String(CookingManager.active_recipe.get("vessel", "POT"))
			3:
				btn_guided_next.text = "3/4  COOK & STIR UNTIL PERFECT!"
			4:
				btn_guided_next.text = "4/4  ✓ PLATE & SERVE TO DISPLAY!"

	if lbl_step_guide != null:
		if not _last_error_feedback.is_empty():
			lbl_step_guide.text = _last_error_feedback
		else:
			match stage:
				0:
					lbl_step_guide.text = "Choose any Filipino dish above (or tap a customer's needed dish) and press Start!"
				1:
					lbl_step_guide.text = "Cooking %s — Tap Step 1 to wash, chop & measure all ingredients." % String(CookingManager.active_recipe["recipe_name"])
				2:
					lbl_step_guide.text = "Ingredients prepped! Tap Step 2 to place the vessel & start heating."
				3:
					lbl_step_guide.text = "Sizzling on the stove! Tap Step 3 to stir & cook to perfection."
				4:
					lbl_step_guide.text = "%s is cooked! Tap Step 4 to plate into the Food Display." % String(CookingManager.active_recipe["recipe_name"])

	if lbl_vessel_info != null:
		if has_active:
			var b2: BurnerController = CookingManager.stove.get_selected_burner()
			var temp_c: float = b2.temp_sim.current_celsius if b2 != null else 26.0
			lbl_vessel_info.text = "Vessel: %s  |  Target Heat: %s  |  Temp: %.0f°C" % [
				CookingManager.active_vessel_type if CookingManager.vessel_placed else "Ready (%s)" % String(CookingManager.active_recipe.get("vessel", "POT")),
				String(CookingTemperature.HEAT_LABELS.get(int(CookingManager.active_recipe.get("target_heat", 3)), "3")),
				temp_c,
			]
		else:
			lbl_vessel_info.text = "Vessel: Ready  |  4-Burner LPG Stove Ready"

	if bar_cook != null:
		bar_cook.value = clampf(CookingManager.timer.get_progress_ratio() * 100.0, 0.0, 100.0)
	if lbl_cook_state != null:
		lbl_cook_state.text = "Cooking Status: %s  (%.1fs / %.1fs)" % [
			CookingManager.timer.get_state_label(),
			CookingManager.timer.elapsed_sec,
			CookingManager.timer.target_duration_sec,
		]

	if ingredients_vbox != null:
		for c: Node in ingredients_vbox.get_children():
			c.queue_free()
		var display_rec: Dictionary = CookingManager.active_recipe
		if display_rec.is_empty() and opt_recipe != null and opt_recipe.selected >= 0 and opt_recipe.selected < _recipe_ids.size():
			display_rec = CookingManager.validator.get_recipe(StringName(_recipe_ids[opt_recipe.selected]))
		for req: Dictionary in display_rec.get("ingredients", []):
			var iid: String = String(req["ingredient_id"])
			var need: int = int(req["qty_base"])
			var avail: int = InventoryManager.get_usable_quantity(StringName(iid))
			var data: IngredientData = InventoryManager.get_ingredient_data(StringName(iid))
			var prep_state: String = String(CookingManager.prep.reserved_items.get(iid, {}).get("current_prep", "WHOLE"))
			var req_prep: String = String(req.get("prep", "MEASURED"))
			var is_prepped: bool = prep_state == req_prep or CookingManager.ingredients_in_vessel
			var lbl: Label = Label.new()
			var qty_txt: String = data.format_base_quantity(need) if data != null else str(need)
			var avail_txt: String = data.format_base_quantity(avail) if data != null else str(avail)
			var badge: String = "✓" if (avail >= need and is_prepped) else ("•" if avail >= need else "✗")
			lbl.text = "%s %s: %s  (Stock: %s)  [%s]" % [
				badge,
				data.display_name if data != null else iid,
				qty_txt,
				avail_txt,
				"Prepped" if is_prepped else "Needs Prep",
			]
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", Color("#2E8B57") if avail >= need else Color("#C93824"))
			ingredients_vbox.add_child(lbl)
