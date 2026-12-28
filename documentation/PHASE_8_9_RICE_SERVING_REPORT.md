# PHASE 8.9 — RICE SERVING REPORT

- **Autoload:** `RiceServingManager` (`res://scripts/cooking/rice_serving_manager.gd`).
- **Workflow:** `measure_raw_rice()` (`-500g regular_rice`) → `wash_rice()` (`+8L water`) → `add_cooking_water()` (`-600mL bottled_water`) → `start_rice_cooker()` (turns on `rice_cooker` electricity appliance for `10s`) → `READY_TO_SCOOP` (`10` exact portions).
- **Scooping:** `scoop_serving(portions)` deducts exact portions, adds them to `OrderManager.display_menu_stock["steamed_white_rice"]`, tracks `daily_scoops_served`, and resets to `EMPTY` when `0` portions remain (zero unlimited rice).
