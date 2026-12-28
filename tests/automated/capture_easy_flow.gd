extends Node
## Captures real GPU screenshots of the simplified Cooking & Orders UIs.

const OUT_DIR: String = "/Users/emerson/.gemini/antigravity/brain/3469e061-dcb9-45eb-8324-6f7c05488e3d/"


func _ready() -> void:
	var main_inst: Node = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	add_child(main_inst)
	for _i: int in range(40):
		await get_tree().process_frame
	await _shot("easy_01_restaurant_no_extra_npcs.png")

	var cooking_ui: CookingUI = main_inst.get_node("HUDLayer/Cooking_UI") as CookingUI
	cooking_ui.open_cooking("chicken_adobo")
	cooking_ui.btn_guided_next.pressed.emit()
	cooking_ui.btn_guided_next.pressed.emit()
	for _i: int in range(6):
		await get_tree().process_frame
	await _shot("easy_02_guided_cooking.png")

	cooking_ui.btn_guided_next.pressed.emit()
	cooking_ui.btn_guided_next.pressed.emit()
	cooking_ui.btn_guided_next.pressed.emit()
	for _i: int in range(6):
		await get_tree().process_frame
	await _shot("easy_03_dish_done.png")

	cooking_ui.visible = false
	var dlg: CustomerDialogueUI = main_inst.get_node("HUDLayer/Customer_Dialogue") as CustomerDialogueUI
	dlg.open_for_customer()
	for _i: int in range(6):
		await get_tree().process_frame
	await _shot("easy_04_orders_panel.png")
	get_tree().quit(0)


func _shot(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(OUT_DIR + fname)
	print("Saved ", fname)
