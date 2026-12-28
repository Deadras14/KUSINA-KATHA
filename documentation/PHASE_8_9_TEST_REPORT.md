# PHASE 8.9 — TEST REPORT (TESTS A–H)

### How to Reproduce
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/automated/test_phase8_9_runner.tscn
```

### Automated Test Coverage (`res://tests/automated/test_phase8_9_complete.gd`)
- **Test A (Customer):** Mint.gg anime human customer spawns outside, enters stall, orders, receives food, sits, eats, pays, and leaves.
- **Test B (Cooking):** Prepares & cooks Chicken Adobo via `CookingManager` and stocks real display servings.
- **Test C (Rice Cooker & Scooping):** Measures 500g rice, washes, adds 600mL water, cooks 10 finite servings, scoops exact 2 portions into display, and blocks unlimited rice.
- **Test D (Sukli Cash Register):** Calculator computes `₱500 − ₱163 = ₱337`, exact change accepted, cash drawer reconciled, receipt generated.
- **Test E (Suki):** Returning customer visit updates loyalty tier & retains favorite dish.
- **Test F (Pet):** Bantay spawns, walks, eats, rests, stays strictly outside kitchen (`z >= 2.25`), and persists in Save v9.
- **Test G (Closing & Cleaning):** Stops new arrivals, wipes dirty tables, washes dishes, disposes waste, computes accurate End-of-Day Summary (separating unpaid utang from cash), and increments fair day streak.
- **Test H (Offline Save v9):** Saves completely offline, resets runtime state, reloads Save v9, and verifies full persistence of Rice Cooker, Pet, Streaks, Suki, Utang, Cash Drawer, and Building state.
