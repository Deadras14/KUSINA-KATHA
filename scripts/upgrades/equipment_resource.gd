class_name EquipmentResource
extends Resource
## Typed resource for kitchen equipment, appliances, and restaurant upgrade items.

@export var equipment_id: StringName = &""
@export var display_name: String = ""
@export var station_type: CookingTypes.StationType = CookingTypes.StationType.LPG_STOVE
@export var tier: int = 1
@export var purchase_cost_centavos: int = 150000 # ₱1,500
@export var speed_multiplier: float = 1.0
@export var quality_bonus: float = 0.0
@export var daily_electricity_centavos: int = 0
@export var daily_lpg_centavos: int = 0
@export var unlock_stage: int = 1
@export_file("*.glb", "*.gltf", "*.fbx") var model_path: String = ""
@export_file("*.png", "*.svg") var icon_path: String = ""
