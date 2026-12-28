# PHASE 8.5 — NAVIGATION AUDIT REPORT

- **Root Cause Found:** In `Customer_Manager.tscn`, `NavMesh_karinderya` had a T-junction along `z = 4.35` where Polygon 0 used vertices `(2, 3)` at `x = ±4.6` while Polygon 1 used vertices `(4, 5)` at `x = ±1.8`. Without shared vertex indices, Godot `NavigationServer3D` treated the outdoor sidewalk and indoor dining hall as disconnected islands.
- **Fix Implemented:**
  - Replaced with shared-vertex polygons `[0, 1, 2, 3, 4, 5]` (indoor) and `[4, 3, 6, 7]` (outdoor sidewalk) sharing exact doorway edge vertices `(3, 4)` at `(±1.6, 0.02, 4.35)`.
  - Added automatic `Interactable_EntranceDoor` opening when customers approach `z = 4.55` and `1.8s` stall-detection recovery in `CustomerAIAgent`.
- **Verification:** Confirmed in `test_phase8_5_repair.gd` that a customer spawned outside (`z = 6.2`) physically walks through the entrance (`z < 4.2`) to the counter and places a real order.
