# PHASE 8.5 — ROOT CAUSE ANALYSIS

| Symptom | File Responsible | Verified Root Cause | Fix Implemented |
|---|---|---|---|
| Customers never spawn / stand frozen | `Customer_Manager.tscn`, `Karinderya_Main.tscn`, `customer_spawner.gd` | `auto_spawn_enabled = false`; 4 static Phase 1 `Customer_*` nodes had `ai_enabled = false` | Removed 4 frozen static nodes; enabled `auto_spawn_enabled = true` with 1.2s initial spawn |
| Customers cannot enter stall | `Customer_Manager.tscn`, `customer_ai_agent.gd` | NavMesh T-junction at `z=4.35` lacked shared vertex indices between outdoor & indoor polygons | Stitched NavMesh with shared indices `(3, 4)` across doorway + auto door-open + stuck recovery |
| Customers do not place orders | `inventory_manager.gd` | Fresh launch had 0 ingredients so `get_available_orderable_recipes()` returned `[]` | Added `seed_starter_karinderya_stock()` on fresh launch |
| Cooking & HUD buttons unresponsive | `Restaurant_HUD.tscn`, `restaurant_hud_controller.gd`, `cooking_ui.gd` | Mockup `KitchenInteractionPanel` buttons had no signals; `BtnCookAction` hardcoded `"SIMMER"`; silent error returns | Wired `Kitchen` & quick buttons to real `Cooking_UI`; recipe-aware `FRY`/`BOIL`/`SIMMER`; live HUD dialogue sync; added Orders/Register/Build buttons |
| Player glides instead of walking | `player_controller.gd`, `player_animation_controller.gd` | Default Mint.gg `.glb` has 0 bones | Switched active player visual to rigged 43-bone `quaternius_chef/*.gltf` with speed-synced `Idle`/`Walk`/`Run` clips |
| Customers & Staff lack walk animations | `customer_character_controller.gd`, `employee_character_controller.gd` | Customer presets used 0-bone Mint `.glb`s; Staff had no movement loop | Mapped all customer presets to rigged 43-bone `quaternius_normal/*.gltf` (`Walk`/`Idle`/`Yes`/`Wave`/`Sitting_Idle`/`Sitting_Eating`); added Staff station patrol with `Walk` + `Pan_Loop`/`Idle_Holding` |
