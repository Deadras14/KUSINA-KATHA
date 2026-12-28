class_name CookingUI
extends Control
## Interactive Mobile Cooking UI connected to CookingManager, InventoryManager, and Gas Stove.
## Supports all 20 Filipino recipes, prep states, 4 burners, 5 heat levels, LPG tank, cooking actions, and 0-100 quality evaluation.

signal cooking_closed()

@onready var opt_recipe: OptionButton = %RecipeSelector
@onready var btn_start: Button = %BtnStartRecipe
@onready var btn_cancel: Button = %BtnCancelRecipe
@onready var btn_close: Button = %BtnCloseCooking
@onready var lbl_step_guide: Label = %StepGuideLabel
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

var _recipe_ids: Array[String] = []


func _ready() -> void:
	_populate_selectors()

	if btn_start != null:
		btn_start.pressed.connect(_on_start_recipe)
	if btn_cancel != null:
		btn_cancel.pressed.connect(func() -> void: CookingManager.cancel_active_recipe())
	if btn_close != null:
		btn_close.pressed.connect(close_cooking)
	if btn_quality_done != null:
		btn_quality_done.pressed.connect(func() -> void:
			AudioManager.play_ui_tap()
			if quality_modal != null:
				quality_modal.visible = false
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

	# Wire all cooking action buttons cleanly with real feedback & recipe-aware cooking method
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
				if not bool(res.get("ok", false)) and lbl_step_guide != null:
					lbl_step_guide.text = "Action blocked (%s): Press 'Start Recipe' first or follow step guide!" % String(res.get("error", ""))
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
	if quality_modal != null:
		quality_modal.visible = false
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


func _populate_selectors() -> void:
	_recipe_ids = CookingManager.validator.get_all_recipe_ids()
	if opt_recipe != null:
		opt_recipe.clear()
		for rid: String in _recipe_ids:
			var rec: Dictionary = CookingManager.validator.get_recipe(StringName(rid))
			opt_recipe.add_item("%s (%s)" % [String(rec.get("recipe_name", rid)), String(rec.get("vessel", "POT"))])
	if opt_burner != null:
		opt_burner.clear()
		for i: int in range(4):
			opt_burner.add_item("Burner %d" % (i + 1), i)
	if opt_heat != null:
		opt_heat.clear()
		for h: int in range(6):
			opt_heat.add_item(String(CookingTemperature.HEAT_LABELS.get(h, str(h))), h)


func _on_start_recipe() -> void:
	if opt_recipe == null or opt_recipe.selected < 0:
		return
	var rid: String = _recipe_ids[opt_recipe.selected]
	var res: Dictionary = CookingManager.start_recipe(StringName(rid))
	if not bool(res.get("ok", false)) and lbl_step_guide != null:
		lbl_step_guide.text = "Missing stock: %s" % ", ".join(res.get("missing", []))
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
	quality_body.text = "State: %s  |  Servings: %d  |  Sellable: %s\n\nQuality Breakdown:\n• Ingredient Freshness: %d / 15\n• Exact Quantities: %d / 15\n• Preparation Quality: %d / 15\n• Cooking Sequence: %d / 15\n• Heat Management: %d / 15\n• Timing & Care: %d / 15\n• Plating Presentation: %d / 10" % [
		String(res.get("done_state", "")),
		int(res.get("servings", 6)),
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


func refresh_ui() -> void:
	if CookingManager.stove != null:
		if lbl_lpg != null:
			lbl_lpg.text = "LPG Gasul: %.2f / 11.00 kg" % (CookingManager.stove.lpg_grams_remaining / 1000.0)
		if bar_lpg != null:
			bar_lpg.value = CookingManager.stove.get_lpg_ratio() * 100.0
		var b: BurnerController = CookingManager.stove.get_selected_burner()
		if b != null and opt_heat != null:
			opt_heat.select(b.get_heat())

	var has_active: bool = not CookingManager.active_recipe.is_empty()
	if lbl_step_guide != null:
		if has_active:
			var next_s: String = CookingManager.get_expected_next_step()
			lbl_step_guide.text = "Active: %s  •  Next Step: %s" % [String(CookingManager.active_recipe["recipe_name"]), next_s if not next_s.is_empty() else "PLATE"]
		else:
			lbl_step_guide.text = "Select one of 20 Filipino recipes and tap Start Recipe."

	if lbl_vessel_info != null:
		if has_active:
			var b2: BurnerController = CookingManager.stove.get_selected_burner()
			var temp_c: float = b2.temp_sim.current_celsius if b2 != null else 26.0
			lbl_vessel_info.text = "Vessel: %s  |  Target Heat: %s  |  Temp: %.0f°C" % [
				CookingManager.active_vessel_type if CookingManager.vessel_placed else "None (Place %s)" % String(CookingManager.active_recipe.get("vessel", "POT")),
				String(CookingTemperature.HEAT_LABELS.get(int(CookingManager.active_recipe.get("target_heat", 3)), "3")),
				temp_c,
			]
		else:
			lbl_vessel_info.text = "Vessel: None  |  Burner Ready"

	if bar_cook != null:
		bar_cook.value = clampf(CookingManager.timer.get_progress_ratio() * 100.0, 0.0, 100.0)
	if lbl_cook_state != null:
		lbl_cook_state.text = "Status: %s  (%.1fs / %.1fs)  •  Stirs: %d" % [
			CookingManager.timer.get_state_label(),
			CookingManager.timer.elapsed_sec,
			CookingManager.timer.target_duration_sec,
			CookingManager.stir_count,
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
			var lbl: Label = Label.new()
			var qty_txt: String = data.format_base_quantity(need) if data != null else str(need)
			var avail_txt: String = data.format_base_quantity(avail) if data != null else str(avail)
			lbl.text = "• %s: %s (Stock: %s)  [%s -> %s]" % [
				data.display_name if data != null else iid,
				qty_txt,
				avail_txt,
				prep_state,
				String(req.get("prep", "MEASURED")),
			]
			lbl.add_theme_font_size_override("font_size", 15)
			lbl.add_theme_color_override("font_color", Color("#2E8B57") if avail >= need else Color("#C93824"))
			ingredients_vbox.add_child(lbl)
