# PHASE 8.5 — TEST REPORT

### How to Reproduce
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/automated/test_phase8_5_repair.tscn
```

### Verified Test Suite (`res://tests/automated/test_phase8_5_repair.gd`)
- Starter morning karinderya stock seeds automatically on fresh launch so orders & cooking work immediately.
- `CustomerSpawner.auto_spawn_enabled == true` and zero frozen static decorative customers remain.
- Player uses real 43-bone skeletal rig and transitions `IDLE -> WALKING -> RUNNING -> IDLE` cleanly.
- Customer spawns outside (`z > 5.0`), physically walks through the entrance doorway into the stall, reaches the counter, and places a real order into `OrderManager`.
- Staff (`Employee_Cook`) patrols with real skeletal `Walk` animation.
- All Cooking UI buttons execute real callbacks, give clear invalid-action feedback, and produce real plated food into `OrderManager.display_menu_stock`.
- Full end-to-end Serve -> Sit/Eat -> Phase 6 Payment -> Customer Exiting loop succeeds.
- All Main HUD buttons (`Kitchen`, `Inventory`, `Market`, `Business`, `Build`) open their live UIs.
- Developer Debug HUD (`F3`) renders live Player, Cooking, Orders, and Customer AI telemetry.
