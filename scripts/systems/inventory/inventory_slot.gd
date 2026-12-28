class_name InventorySlot
extends RefCounted
## Single tracked inventory batch with strict integer base-unit quantity, storage location,
## purchase timestamp, and simulated freshness/expiration tracking.

enum FreshnessState {
	FRESH = 0,
	USE_SOON = 1,
	NEAR_EXPIRATION = 2,
	EXPIRED = 3,
}

var slot_id: String = ""
var ingredient_id: StringName = &""
var quantity_base: int = 0
var unit_cost_centavos: int = 0 # Cost per purchase_base_qty unit
var storage_location: StringName = &"DRY_STORAGE"
var purchased_sim_hour: float = 0.0
var remaining_fresh_hours: float = 72.0
var max_fresh_hours: float = 72.0


func get_freshness_ratio() -> float:
	if max_fresh_hours <= 0.0:
		return 0.0
	return clampf(remaining_fresh_hours / max_fresh_hours, 0.0, 1.0)


func get_freshness_state() -> FreshnessState:
	var r: float = get_freshness_ratio()
	if remaining_fresh_hours <= 0.0:
		return FreshnessState.EXPIRED
	if r <= 0.25:
		return FreshnessState.NEAR_EXPIRATION
	if r <= 0.55:
		return FreshnessState.USE_SOON
	return FreshnessState.FRESH


func get_freshness_label() -> String:
	match get_freshness_state():
		FreshnessState.FRESH:
			return "Fresh"
		FreshnessState.USE_SOON:
			return "Use Soon"
		FreshnessState.NEAR_EXPIRATION:
			return "Near Expiration"
		_:
			return "Expired"


func get_estimated_value_centavos(data: IngredientData) -> int:
	if data == null or data.purchase_base_qty <= 0 or get_freshness_state() == FreshnessState.EXPIRED:
		return 0
	return int(round(float(quantity_base) * float(unit_cost_centavos) / float(data.purchase_base_qty)))


func to_dict() -> Dictionary:
	return {
		"slot_id": slot_id,
		"ingredient_id": String(ingredient_id),
		"quantity_base": quantity_base,
		"unit_cost_centavos": unit_cost_centavos,
		"storage_location": String(storage_location),
		"purchased_sim_hour": purchased_sim_hour,
		"remaining_fresh_hours": remaining_fresh_hours,
		"max_fresh_hours": max_fresh_hours,
	}


static func from_dict(d: Dictionary) -> InventorySlot:
	var s: InventorySlot = InventorySlot.new()
	s.slot_id = String(d.get("slot_id", ""))
	s.ingredient_id = StringName(String(d.get("ingredient_id", "")))
	s.quantity_base = maxi(0, int(d.get("quantity_base", 0)))
	s.unit_cost_centavos = maxi(0, int(d.get("unit_cost_centavos", 0)))
	s.storage_location = StringName(String(d.get("storage_location", "DRY_STORAGE")))
	s.purchased_sim_hour = float(d.get("purchased_sim_hour", 0.0))
	s.remaining_fresh_hours = float(d.get("remaining_fresh_hours", 72.0))
	s.max_fresh_hours = maxf(1.0, float(d.get("max_fresh_hours", 72.0)))
	return s
