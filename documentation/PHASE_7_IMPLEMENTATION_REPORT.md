# KUSINA KATHA — PHASE 7 IMPLEMENTATION REPORT
## Restaurant Operating Expenses, Utilities, Profit & Loss and Business Management

### Implemented Systems
1. **BusinessFinance Autoload (`res://scripts/economy/business_finance_manager.gd`):**
   - Coordinates `ElectricityManager`, `WaterManager`, `LPGManager`, `RentManager`, `EmployeePayrollManager`, `MaintenanceManager`, and `ProfitLossManager`.
2. **Electricity Simulation (`electricity_manager.gd` + `appliance_data.json`):**
   - Exact formula `Energy (kWh) = Power (W) × Hours / 1000`, `Cost = round(kWh × tariff × difficulty_mult)`.
   - 7 configurable appliances (`Refrigerator`, `Freezer`, `Rice Cooker`, `Electric Fan`, `Capiz LED Lights`, `Glass Display Light`, `Water Dispenser`) with ON/OFF toggles and real energy-saving upgrades.
3. **Water Simulation (`water_manager.gd`):**
   - Linked directly to `CookingManager.perform_action("WASH")` and cleaning actions (`handwashing`, `vegetable_washing`, `meat_washing`, `dishwashing`, `floor_cleaning`, `general_cleaning`). Zero water charged for unperformed actions.
4. **LPG Integration (`lpg_manager.gd`):**
   - Subscribed directly to `CookingManager.stove.lpg_level_changed` (11kg Gasul cylinder). Burner OFF = 0g; low flame < high flame; low-LPG notification below 20%; one-tap ₱950.00 refill.
5. **Rent, Payroll, Maintenance & Supplies (`rent_manager.gd`, `employee_payroll_manager.gd`, `maintenance_manager.gd`, `expense_categories.json`):**
   - Unique billing periods prevent double-charging; payroll includes ONLY hired employees; equipment wear/repair affects equipment condition; takeaway orders in `OrderManager` automatically consume `takeaway_containers` and `paper_packaging`.
6. **Daily / Weekly / Monthly Profit & Loss (`profit_loss_manager.gd`) & Unified 9-Tab Dashboard (`Business_Management_UI.tscn`):**
   - Separates Revenue (Cash + Simulated Digital), COGS (ingredients consumed during cooking — never double-counted with stock purchases), Operating Expenses, and Net Operating Profit, alongside Cash Balance, Cash Drawer, Inventory Asset Value, and Outstanding Bills.
7. **Offline Save v6 (`SaveManager`):**
   - Persists all Phase 7 meters, bills, upgrades, maintenance, supplies, payroll, and reports without resetting Phase 6 balances or ledger history.
