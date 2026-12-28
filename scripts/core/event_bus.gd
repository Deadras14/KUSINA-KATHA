extends Node
## Decoupled global signal bus for KUSINA KATHA — BUHAY KARINDERYA.
## Keeps UI, Cooking, Customer Queue, Peso Register, Economy, and Save systems modular.

# Navigation & Lifecycle
signal screen_requested(screen_id: int, payload: Dictionary)
signal camera_preset_requested(preset_name: StringName)
signal save_completed(slot_index: int, success: bool)
signal save_loaded(slot_index: int, version: int)

# Cooking & Food Library
signal cooking_step_started(station_id: StringName, recipe_id: StringName, step_type: int)
signal cooking_step_completed(station_id: StringName, recipe_id: StringName, quality_score: float)
signal dish_plated(recipe_id: StringName, servings: int, quality_grade: int)
signal tray_stock_changed(recipe_id: StringName, remaining_servings: int)

# Customer Simulation
signal customer_spawned(customer_id: StringName, queue_index: int)
signal customer_order_placed(customer_id: StringName, order_summary: Dictionary)
signal customer_patience_warning(customer_id: StringName, ratio_remaining: float)
signal customer_served(customer_id: StringName, satisfaction_score: float)
signal customer_departed(customer_id: StringName, satisfied: bool)

# Philippine Peso Payment & Economy
signal payment_settled(receipt: Dictionary)
signal wallet_balance_changed(new_balance_centavos: int, delta_centavos: int, reason: String)
signal expense_recorded(category: StringName, amount_centavos: int)
signal daily_report_generated(day_number: int, report_summary: Dictionary)

# Progression (Arc 1: 1-150, Arc 2: 151-300)
signal stage_started(stage_number: int, arc_index: int)
signal stage_completed(stage_number: int, stars_earned: int, reward_centavos: int)
