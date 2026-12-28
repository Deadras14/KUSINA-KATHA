# Easy Simulation Pass: Cooking, Prep & Ordering UI

## Changes
1. **Removed extra characters from the stall:** `Female_Cashier`, `Employee_Cook` and `Employee_Server` are no longer placed in `Karinderya_Main.tscn`. Only the player and the real customers are inside now. The scene files themselves are kept so they can be used later (for example by hiring staff).
2. **Guided cooking (`Cooking_UI.tscn` / `cooking_ui.gd`):**
   - One big green button walks you through **Start → 1. Prep → 2. Pot & Stove → 3. Cook & Stir → 4. Plate & Serve**.
   - Step labels show done (✓), current (▶) and upcoming steps.
   - A "Customers Need" bar shows a one-tap **Cook X** button for each dish customers ordered that isn't in the display yet.
   - The recipe picker shows how many servings of each dish are in the display.
   - The old 12 manual buttons plus the burner/heat pickers are folded under **Manual Controls ▾** and still work.
   - After cooking, the result popup offers **Cook Another Dish** or **Serve to Customer →**.
3. **Easier cooking rules (`cooking_manager.gd`):**
   - Added `get_guided_stage()` and `perform_guided_step()`.
   - The guided flow always uses the right order, sets the recipe's target heat, and cooks to Properly Cooked. It still uses real inventory, LPG and water.
   - Placing the vessel now turns the burner on to the recipe's target heat automatically.
4. **Orders panel (`Customer_Dialogue.tscn` / `customer_dialogue_ui.gd`):**
   - Each dish in an order has its own row with ✓ Ready / ✗ Needs Cooking and a **Cook Now →** button.
   - The main buttons are **Cook Missing Dish**, **✓ Serve Order Now** and **₱ Collect Payment**, which opens the register with that order.
   - Orders that are ready to serve or pay are labelled.
5. **HUD:** The Orders and Register buttons now show counts, e.g. `Orders (2 ✓)` and `Register (1 ₱)`.

## Tests (Godot 4.8 headless)
- `test_easy_flow_runner.tscn`: **5/5 passed** (only the player in the stall; manual controls hidden at first; the guided button cooks Adobo in 5 taps, adding 6 servings to the display; the result popup appears; the order action buttons exist).
- Regression runs: Phase 1 (52/52), Phase 4 (44/44), Phase 5 (25/25), Phase 8.5 (12/12; check 8 now uses the staff prefab), Phase 8.7 (9/9), Phase 8.9 (9/9).
