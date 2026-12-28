class_name StoveController
extends Node3D
## 4-burner Filipino LPG Gas Stove controller with shared 11kg Gasul LPG tank tracking & expense hooks.

signal lpg_level_changed(grams_remaining: float, max_grams: float)

const MAX_LPG_GRAMS: float = 11000.0 # Standard 11 kg Filipino LPG Gasul tank
const LPG_REFILL_COST_CENTAVOS: int = 95000 # ₱950 tank refill

var lpg_grams_remaining: float = MAX_LPG_GRAMS
var total_lpg_consumed_grams: float = 0.0
var selected_burner_index: int = 0
var burners: Array[BurnerController] = []


func _ready() -> void:
	burners.clear()
	for child: Node in get_children():
		if child is BurnerController:
			burners.append(child as BurnerController)
	if burners.is_empty():
		for i: int in range(4):
			var b: BurnerController = BurnerController.new()
			b.burner_index = i
			add_child(b)
			burners.append(b)


func get_selected_burner() -> BurnerController:
	if burners.is_empty():
		return null
	return burners[clampi(selected_burner_index, 0, burners.size() - 1)]


func select_burner(idx: int) -> void:
	selected_burner_index = clampi(idx, 0, maxi(0, burners.size() - 1))


func set_selected_burner_heat(level: int) -> bool:
	if lpg_grams_remaining <= 0.0 and level > 0:
		return false
	var b: BurnerController = get_selected_burner()
	if b != null:
		b.set_heat(level)
		return true
	return false


func tick_stove(delta: float) -> void:
	var used_now: float = 0.0
	for b: BurnerController in burners:
		used_now += b.tick_burner(delta)
	if used_now > 0.0:
		lpg_grams_remaining = maxf(0.0, lpg_grams_remaining - used_now)
		total_lpg_consumed_grams += used_now
		if lpg_grams_remaining <= 0.0:
			for b: BurnerController in burners:
				b.set_heat(0)
		lpg_level_changed.emit(lpg_grams_remaining, MAX_LPG_GRAMS)


func get_lpg_ratio() -> float:
	return clampf(lpg_grams_remaining / MAX_LPG_GRAMS, 0.0, 1.0)


func refill_lpg_tank() -> bool:
	if not EconomyManager.record_expense(&"lpg", LPG_REFILL_COST_CENTAVOS):
		return false
	lpg_grams_remaining = MAX_LPG_GRAMS
	lpg_level_changed.emit(lpg_grams_remaining, MAX_LPG_GRAMS)
	return true
