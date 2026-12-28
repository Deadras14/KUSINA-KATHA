extends Node
## Global DailyRoutine autoload (Phase 8.9 Parts 3, 13, 14, 15, 16):
## Manages Before Opening -> Open Business Hours -> Closing Routine -> End-of-Day Summary,
## Original Filipino Karinderya Story Milestones, Restaurant Cleaning, and Fair Consecutive-Day Streaks.

signal routine_changed()
signal day_summary_ready(summary: Dictionary)

enum RoutinePhase {
	BEFORE_OPENING = 0,
	OPEN_FOR_BUSINESS = 1,
	CLOSING_TIME = 2,
	DAY_CLOSED = 3,
}

const STORY_MILESTONES: Array[Dictionary] = [
	{"day": 1, "title": "Pamana ni Lola Consuelo", "text": "You reopen your grandmother's beloved corner karinderya, Kusina Katha, with her handwritten adobo recipe and a warm neighborhood dream."},
	{"day": 3, "title": "Mga Unang Suki", "text": "Jeepney drivers, barangay tanods, and students start recognizing the aroma of your freshly scooped rice and simmering ulam!"},
	{"day": 7, "title": "Linggong Matagumpay", "text": "One full week of profitable service! Neighbors talk about Kusina Katha as the warmest lutong-bahay spot on the street."},
]

var phase: RoutinePhase = RoutinePhase.OPEN_FOR_BUSINESS
var dining_cleanliness: float = 100.0
var kitchen_cleanliness: float = 100.0
var dirty_dishes_count: int = 0
var waste_bags_pending: int = 0

# Progression & Fair Streaks (no punishment for skipping real-world days)
var consecutive_successful_days: int = 0
var longest_streak: int = 0
var best_sales_centavos: int = 0
var highest_daily_orders: int = 0
var unlocked_milestones: PackedStringArray = []
var previous_day_summaries: Array[Dictionary] = []


func reset_routine_state() -> void:
	phase = RoutinePhase.OPEN_FOR_BUSINESS
	dining_cleanliness = 100.0
	kitchen_cleanliness = 100.0
	dirty_dishes_count = 0
	waste_bags_pending = 0
	consecutive_successful_days = 0
	longest_streak = 0
	best_sales_centavos = 0
	highest_daily_orders = 0
	unlocked_milestones.clear()
	previous_day_summaries.clear()
	routine_changed.emit()


func open_restaurant_for_day() -> void:
	phase = RoutinePhase.OPEN_FOR_BUSINESS
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null:
		spawner.auto_spawn_enabled = true
	routine_changed.emit()


func start_closing_routine() -> void:
	phase = RoutinePhase.CLOSING_TIME
	# Stop new customer arrivals while letting active orders finish
	var spawner: CustomerSpawner = get_tree().get_first_node_in_group(&"customer_spawner") as CustomerSpawner
	if spawner != null:
		spawner.auto_spawn_enabled = false
	routine_changed.emit()


# --- CLEANING & MAINTENANCE ---

func mark_table_used() -> void:
	dirty_dishes_count += 1
	dining_cleanliness = maxf(25.0, dining_cleanliness - 6.0)
	kitchen_cleanliness = maxf(30.0, kitchen_cleanliness - 4.0)
	waste_bags_pending += 1
	routine_changed.emit()


func wipe_all_dirty_tables() -> Dictionary:
	var t_mgr: DiningTableManager = get_tree().get_first_node_in_group(&"dining_table_manager") as DiningTableManager
	var cleaned: int = 0
	if t_mgr != null:
		for s: CustomerSeat in t_mgr.seats:
			if s.needs_cleaning:
				s.clean_seat()
				cleaned += 1
	if BusinessFinance != null:
		BusinessFinance.consume_supply("cleaning_materials", 1)
	dining_cleanliness = 100.0
	AudioManager.play_ui_tap()
	routine_changed.emit()
	return {"ok": true, "tables_cleaned": cleaned}


func wash_dirty_dishes() -> Dictionary:
	var count: int = dirty_dishes_count
	dirty_dishes_count = 0
	if BusinessFinance != null:
		BusinessFinance.water.record_activity("dishwashing", maxi(1, count))
		BusinessFinance.consume_supply("dishwashing_liquid", 1)
	kitchen_cleanliness = minf(100.0, kitchen_cleanliness + 40.0)
	AudioManager.play_ui_tap()
	routine_changed.emit()
	return {"ok": true, "dishes_washed": count}


func dispose_waste() -> Dictionary:
	var bags: int = waste_bags_pending
	waste_bags_pending = 0
	if BusinessFinance != null:
		BusinessFinance.consume_supply("trash_bags", 1)
	kitchen_cleanliness = 100.0
	AudioManager.play_ui_tap()
	routine_changed.emit()
	return {"ok": true, "bags_disposed": bags}


func get_overall_cleanliness() -> float:
	return (dining_cleanliness + kitchen_cleanliness) * 0.5


func get_current_story_entry() -> Dictionary:
	var day: int = BusinessFinance.get_business_day() if BusinessFinance != null else 1
	var best: Dictionary = STORY_MILESTONES[0]
	for m: Dictionary in STORY_MILESTONES:
		if day >= int(m["day"]):
			best = m
	return best


# --- END-OF-DAY BUSINESS SUMMARY & CLOSING ---

func build_end_of_day_summary() -> Dictionary:
	var day: int = BusinessFinance.get_business_day() if BusinessFinance != null else 1
	var pl: Dictionary = BusinessFinance.build_current_daily_pl()
	var acct: Dictionary = PaymentProcessor.accounting.build_daily_summary(PaymentProcessor.ledger, PaymentProcessor.drawer)
	var rice_price: int = UtangSukiManager.get_menu_price_centavos("steamed_white_rice") if UtangSukiManager != null else 1500
	var rice_sales: int = (RiceServingManager.daily_scoops_served if RiceServingManager != null else 0) * rice_price
	var food_sales: int = maxi(0, int(pl["revenue_centavos"]) - rice_sales)
	var unpaid_utang: int = UtangSukiManager.get_total_outstanding_utang_centavos() if UtangSukiManager != null else 0

	return {
		"business_day": day,
		"total_orders": int(acct["completed_transactions"]) + OrderManager.total_customers_lost,
		"completed_orders": int(acct["completed_transactions"]),
		"lost_customers": OrderManager.total_customers_lost,
		"food_sales_centavos": food_sales,
		"rice_sales_centavos": rice_sales,
		"cash_received_centavos": int(acct["cash_sales_centavos"]),
		"digital_sales_centavos": int(acct["digital_sales_centavos"]),
		"outstanding_utang_centavos": unpaid_utang,
		"cogs_centavos": int(pl["cogs_centavos"]),
		"electricity_centavos": int(pl["electricity_centavos"]),
		"water_centavos": int(pl["water_centavos"]),
		"lpg_centavos": int(pl["lpg_centavos"]),
		"rent_centavos": int(pl["rent_allocation_centavos"]),
		"wages_centavos": int(pl["payroll_centavos"]),
		"maintenance_supplies_centavos": int(pl["maintenance_centavos"]) + int(pl["supplies_centavos"]),
		"net_profit_centavos": int(pl["net_profit_centavos"]),
		"profitable": bool(pl["profitable"]),
		"cleanliness_pct": int(round(get_overall_cleanliness())),
		"streak_days": consecutive_successful_days,
	}


func complete_and_close_business_day() -> Dictionary:
	start_closing_routine()
	var summary: Dictionary = build_end_of_day_summary()
	if bool(summary["profitable"]) or int(summary["completed_orders"]) > 0:
		consecutive_successful_days += 1
		longest_streak = maxi(longest_streak, consecutive_successful_days)
	else:
		consecutive_successful_days = 0
	var tot_sales: int = int(summary["cash_received_centavos"]) + int(summary["digital_sales_centavos"])
	best_sales_centavos = maxi(best_sales_centavos, tot_sales)
	highest_daily_orders = maxi(highest_daily_orders, int(summary["completed_orders"]))
	summary["streak_days"] = consecutive_successful_days

	previous_day_summaries.append(summary)
	BusinessFinance.finalize_business_day()
	PaymentProcessor.accounting.close_day_with_reconciliation(
		PaymentProcessor.ledger, PaymentProcessor.drawer, PaymentProcessor.drawer.get_total_centavos()
	)
	if RiceServingManager != null:
		RiceServingManager.daily_scoops_served = 0
	phase = RoutinePhase.DAY_CLOSED
	day_summary_ready.emit(summary)
	routine_changed.emit()
	return summary


func serialize_state() -> Dictionary:
	var pet: RestaurantPetController = get_tree().get_first_node_in_group(&"restaurant_pet") as RestaurantPetController
	return {
		"phase": int(phase),
		"dining_cleanliness": dining_cleanliness,
		"kitchen_cleanliness": kitchen_cleanliness,
		"dirty_dishes_count": dirty_dishes_count,
		"waste_bags_pending": waste_bags_pending,
		"consecutive_successful_days": consecutive_successful_days,
		"longest_streak": longest_streak,
		"best_sales_centavos": best_sales_centavos,
		"highest_daily_orders": highest_daily_orders,
		"previous_day_summaries": previous_day_summaries.duplicate(true),
		"pet": pet.serialize_state() if pet != null else {},
	}


func deserialize_state(raw: Dictionary) -> void:
	phase = int(raw.get("phase", RoutinePhase.OPEN_FOR_BUSINESS)) as RoutinePhase
	dining_cleanliness = clampf(float(raw.get("dining_cleanliness", 100.0)), 0.0, 100.0)
	kitchen_cleanliness = clampf(float(raw.get("kitchen_cleanliness", 100.0)), 0.0, 100.0)
	dirty_dishes_count = maxi(0, int(raw.get("dirty_dishes_count", 0)))
	waste_bags_pending = maxi(0, int(raw.get("waste_bags_pending", 0)))
	consecutive_successful_days = maxi(0, int(raw.get("consecutive_successful_days", 0)))
	longest_streak = maxi(0, int(raw.get("longest_streak", 0)))
	best_sales_centavos = maxi(0, int(raw.get("best_sales_centavos", 0)))
	highest_daily_orders = maxi(0, int(raw.get("highest_daily_orders", 0)))
	previous_day_summaries.clear()
	for s: Variant in raw.get("previous_day_summaries", []):
		if s is Dictionary:
			previous_day_summaries.append(s)
	var pet: RestaurantPetController = get_tree().get_first_node_in_group(&"restaurant_pet") as RestaurantPetController
	if pet != null and raw.has("pet") and raw["pet"] is Dictionary:
		pet.deserialize_state(raw["pet"])
	routine_changed.emit()
