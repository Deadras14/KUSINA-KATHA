extends Node
## Manages Arc 1 (Stages 1-150) and Arc 2 (Stages 151-300) stage loading and star records.

var stage_generator: StageGenerator = StageGenerator.new()
var current_stage_number: int = 1
var stage_stars: Dictionary = {} # stage_number (int) -> stars (1..3)


func get_current_stage() -> StageDefinitionResource:
	return stage_generator.get_stage_definition(current_stage_number)


func record_stage_result(stage_number: int, earned_centavos: int, orders_served: int, avg_quality: float, avg_satisfaction: float) -> int:
	var def: StageDefinitionResource = stage_generator.get_stage_definition(stage_number)
	var stars: int = def.evaluate_stars(earned_centavos, orders_served, avg_quality, avg_satisfaction)
	if stars > 0:
		var prev: int = int(stage_stars.get(stage_number, 0))
		stage_stars[stage_number] = maxi(prev, stars)
		EventBus.stage_completed.emit(stage_number, stars, def.completion_reward_centavos)
	return stars
