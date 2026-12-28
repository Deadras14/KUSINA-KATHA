class_name CustomerOrder
extends Resource
## Data-driven customer order ticket linking Customer AI, Menu/Display stock, Phase 4 Cooking, and Payment handoff.

enum OrderType {
	DINE_IN = 0,
	TAKEAWAY = 1,
}

enum OrderStatus {
	PENDING = 0,
	IN_KITCHEN = 1,
	READY = 2,
	SERVED = 3,
	PAID = 4,
	CANCELLED = 5,
}

@export var order_id: String = ""
@export var customer_id: String = ""
@export var customer_name: String = ""
@export var archetype_id: StringName = &"neighborhood_regular"
## Each item: {"recipe_id": String, "recipe_name": String, "qty": int, "unit_price_centavos": int}
@export var food_items: Array[Dictionary] = []
@export var total_price_centavos: int = 0
@export var order_type: OrderType = OrderType.DINE_IN
@export var status: OrderStatus = OrderStatus.PENDING
@export var creation_sim_hour: float = 0.0
@export var estimated_prep_sec: float = 18.0
@export var patience_ratio: float = 1.0
@export var priority: int = 1
@export var served_quality_score: int = 0
@export var seat_id: String = ""


func get_primary_recipe_id() -> StringName:
	if food_items.is_empty():
		return &""
	return StringName(String(food_items[0].get("recipe_id", "")))


func get_order_summary_text() -> String:
	var parts: PackedStringArray = []
	for it: Dictionary in food_items:
		parts.append("%dx %s" % [int(it.get("qty", 1)), String(it.get("recipe_name", it.get("recipe_id", "")))])
	var mode_tag: String = "Takeaway" if order_type == OrderType.TAKEAWAY else "Dine-In"
	return "%s (%s • %s)" % [", ".join(parts), mode_tag, PesoMoney.format_php(total_price_centavos, true)]


func to_dict() -> Dictionary:
	return {
		"order_id": order_id,
		"customer_id": customer_id,
		"customer_name": customer_name,
		"archetype_id": String(archetype_id),
		"food_items": food_items.duplicate(true),
		"total_price_centavos": total_price_centavos,
		"order_type": int(order_type),
		"status": int(status),
		"served_quality_score": served_quality_score,
	}
