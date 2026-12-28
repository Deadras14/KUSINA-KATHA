class_name FoodDisplayCabinet
extends Node3D
## Reusable Filipino turo-turo glass food display cabinet with 6 interactive food tray slots,
## stainless steel frame, transparent glass sneeze guard, upper shelf, and warm display lighting.

signal tray_slot_selected(slot_index: int, recipe_id: StringName)

@export var assigned_recipes: PackedStringArray = [
	"adobo_manok_baboy",
	"sinigang_na_baboy",
	"pinoy_fried_chicken",
	"lumpiang_shanghai",
	"tortang_talong",
	"pork_menudo",
]

@onready var tray_slots_root: Node3D = $TraySlots


func _ready() -> void:
	add_to_group(&"food_display")
	add_to_group(&"interactable_stations")


func get_slot_count() -> int:
	return tray_slots_root.get_child_count() if tray_slots_root != null else 0


func get_slot_recipe_id(slot_index: int) -> StringName:
	if slot_index < 0 or slot_index >= assigned_recipes.size():
		return &""
	return StringName(assigned_recipes[slot_index])


func select_slot(slot_index: int) -> void:
	var rid: StringName = get_slot_recipe_id(slot_index)
	if not rid.is_empty():
		tray_slot_selected.emit(slot_index, rid)
