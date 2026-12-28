class_name StageGenerator
extends RefCounted
## Data-driven resolver for Stages 1-300 (Arc 1: 1-150, Arc 2: 151-300).
## Loads authored milestone StageDefinitionResource (.tres) files when present, or synthesizes
## deterministic stage definitions from `res://data/stages/stage_arcs_config.json`.

const ARCS_CONFIG_PATH: String = "res://data/stages/stage_arcs_config.json"

var _arcs_data: Dictionary = {}


func _init() -> void:
	if FileAccess.file_exists(ARCS_CONFIG_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARCS_CONFIG_PATH))
		if parsed is Dictionary:
			_arcs_data = parsed


func get_stage_definition(stage_number: int) -> StageDefinitionResource:
	var clamped_stage: int = clampi(stage_number, 1, 300)
	var override_path: String = "res://resources/stages/stage_%03d.tres" % clamped_stage
	if ResourceLoader.exists(override_path):
		var res: StageDefinitionResource = load(override_path) as StageDefinitionResource
		if res != null:
			return res

	var stage: StageDefinitionResource = StageDefinitionResource.new()
	stage.stage_number = clamped_stage
	stage.arc_index = 1 if clamped_stage <= 150 else 2

	var arc_key: String = "arc_1" if stage.arc_index == 1 else "arc_2"
	var arc_cfg: Dictionary = _arcs_data.get(arc_key, {})
	var local_idx: int = (clamped_stage - 1) if stage.arc_index == 1 else (clamped_stage - 151)

	var base_orders: int = int(arc_cfg.get("base_orders", 6 if stage.arc_index == 1 else 22))
	var orders_step: float = float(arc_cfg.get("orders_per_stage", 0.12))
	stage.required_orders = base_orders + int(floor(local_idx * orders_step))

	var avg_ticket: int = int(arc_cfg.get("avg_ticket_centavos", 7500 if stage.arc_index == 1 else 13500))
	var ticket_growth: int = int(arc_cfg.get("ticket_growth_centavos", 45))
	var expected_ticket: int = avg_ticket + (local_idx * ticket_growth)

	stage.target_earnings_centavos = stage.required_orders * expected_ticket
	stage.star_2_earnings_centavos = int(round(stage.target_earnings_centavos * 1.22))
	stage.star_3_earnings_centavos = int(round(stage.target_earnings_centavos * 1.45))
	stage.min_avg_food_quality = clampf(0.60 + (float(clamped_stage) / 1200.0), 0.60, 0.86)
	stage.min_customer_satisfaction = clampf(0.65 + (float(clamped_stage) / 1400.0), 0.65, 0.88)
	stage.completion_reward_centavos = 10000 + (clamped_stage * 250)

	var arc_label: String = String(arc_cfg.get("title_prefix", "Arc 1 — Karinderya sa Kanto" if stage.arc_index == 1 else "Arc 2 — Pangarap na Kainan"))
	stage.stage_title = "%s • Araw %d" % [arc_label, clamped_stage]
	stage.objective_summary = "Maghain ng %d order at kumita ng hindi bababa sa %s." % [
		stage.required_orders,
		PesoMoney.format_php(stage.target_earnings_centavos),
	]
	return stage
