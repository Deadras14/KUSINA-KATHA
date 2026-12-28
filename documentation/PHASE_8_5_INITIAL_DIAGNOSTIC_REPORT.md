# PHASE 8.5 — INITIAL DIAGNOSTIC REPORT

Every reported live-gameplay failure was reproduced and audited directly in the Godot 4.8 project before making edits:

1. **Customers standing frozen & never entering/ordering:**
   - `Customer_Manager.tscn` had `auto_spawn_enabled = false`, so zero living AI customers spawned at launch.
   - `Karinderya_Main.tscn` contained 4 static Phase 1 decorative customer nodes (`Customer_Amina`, `Customer_Carlo`, `Customer_LoloErnie`, `Customer_Elena`) with `ai_enabled = false`, standing motionless forever.
   - `Customer_Manager.tscn`'s `NavigationMesh` had a T-junction seam between Polygon 0 (`z=4.35`, `x=-4.6..4.6`) and Polygon 1 (`z=4.35`, `x=-1.8..1.8`) that did not share vertex indices, disconnecting the outdoor sidewalk from the indoor stall.
   - `InventoryManager` started with `0` ingredients on a fresh launch, causing `OrderManager.get_available_orderable_recipes()` to return `[]` and blocking all customer orders.
2. **Cooking not working & unresponsive buttons:**
   - Empty starter inventory blocked `BtnStartRecipe` (`MISSING_INGREDIENTS`), leaving `CookingManager.active_recipe` empty while action buttons returned errors silently.
   - `CookingUI`'s `BtnCookAction` hardcoded `"SIMMER"`, breaking frying/boiling recipes.
   - `Restaurant_HUD.tscn`'s `Kitchen` button opened the Phase 1 mockup `KitchenInteractionPanel` whose 4 buttons (`BtnWash`, `BtnChop`, `BtnCook`, `BtnPlate (Soon)`) had zero signal connections; `BtnSettings` had no callback; `CustomerDialoguePanel` displayed static hardcoded Phase 1 text.
3. **Player gliding/sliding & customers/staff lacking walk animations:**
   - `PlayerController` and `CustomerCharacterController` defaulted to static unrigged Mint.gg `.glb` meshes (`0` skeleton bones), causing gliding movement.
   - `EmployeeCharacterController` played a single static idle loop with no station movement.
