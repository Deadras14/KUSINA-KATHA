class_name StageDefinitionResource
extends Resource
## Data-driven stage definition supporting Arc 1 (Stages 1-150) and Arc 2 (Stages 151-300).

@export_range(1, 300) var stage_number: int = 1
@export_range(1, 2) var arc_index: int = 1
@export var stage_title: String = "Unang Araw sa Kanto"
@export var objective_summary: String = ""
@export var required_orders: int = 6
@export var target_earnings_centavos: int = 45000     # 1-Star baseline
@export var star_2_earnings_centavos: int = 60000     # 2-Star threshold
@export var star_3_earnings_centavos: int = 78000     # 3-Star threshold
@export var min_avg_food_quality: float = 0.65
@export var min_customer_satisfaction: float = 0.70
@export var completion_reward_centavos: int = 15000
@export var featured_recipe_ids: PackedStringArray = []
@export var unlock_recipe_ids: PackedStringArray = []
@export var unlock_upgrade_ids: PackedStringArray = []


func evaluate_stars(earned_centavos: int, orders_served: int, avg_quality: float, avg_satisfaction: float) -> int:
	if orders_served < required_orders:
		return 0
	if earned_centavos < target_earnings_centavos:
		return 0
	if avg_quality < min_avg_food_quality or avg_satisfaction < min_customer_satisfaction:
		return 0
	if earned_centavos >= star_3_earnings_centavos and avg_quality >= min_avg_food_quality + 0.15 and avg_satisfaction >= min_customer_satisfaction + 0.12:
		return 3
	if earned_centavos >= star_2_earnings_centavos and avg_quality >= min_avg_food_quality + 0.07:
		return 2
	return 1
