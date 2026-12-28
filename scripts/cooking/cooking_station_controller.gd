class_name CookingStationController
extends Node3D
## Modular 3D kitchen station anchor prepared for Phase 1 interactive cooking workflows.

@export var station_id: StringName = &"stove_primary"
@export var station_type: CookingTypes.StationType = CookingTypes.StationType.LPG_STOVE
@export var active_heat_level: CookingTypes.HeatLevel = CookingTypes.HeatLevel.OFF
@export var speed_multiplier: float = 1.0

var occupied_recipe_id: StringName = &""
var elapsed_cook_sec: float = 0.0


func can_accept_step(step_action: CookingTypes.StepAction) -> bool:
	match station_type:
		CookingTypes.StationType.PREP_SINK:
			return step_action == CookingTypes.StepAction.WASH
		CookingTypes.StationType.CHOPPING_BOARD:
			return step_action in [CookingTypes.StepAction.SELECT_INGREDIENT, CookingTypes.StepAction.CHOP, CookingTypes.StepAction.MEASURE]
		CookingTypes.StationType.LPG_STOVE:
			return step_action in [CookingTypes.StepAction.FRY, CookingTypes.StepAction.BOIL, CookingTypes.StepAction.SIMMER, CookingTypes.StepAction.STIR]
		CookingTypes.StationType.RICE_STEAMER:
			return step_action in [CookingTypes.StepAction.BOIL, CookingTypes.StepAction.SIMMER]
		CookingTypes.StationType.PLATING_COUNTER, CookingTypes.StationType.BAIN_MARIE_DISPLAY:
			return step_action in [CookingTypes.StepAction.PLATE, CookingTypes.StepAction.SERVE]
	return false
