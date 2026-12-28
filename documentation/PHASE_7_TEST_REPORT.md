# KUSINA KATHA — PHASE 7 TEST REPORT

### How to Reproduce
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/economy/test_phase7_runner.tscn
```

### Automated Test Coverage (`res://tests/economy/test_phase7_business.gd`)
- **Tests 1–4 (UI & Electricity):** `Business_Management_UI` instantiation, 0.0 kWh when all appliances OFF, exact `150W × 10h = 1.5 kWh = ₱18.00` tariff math, duplicate billing period rejection.
- **Tests 5–6 (Water):** 0L when no activity performed, exact `200L = 0.2 m³ = ₱9.00` calculation.
- **Tests 7–9 (LPG):** 0g when burner OFF, low flame < high flame, 11kg tank refill restores capacity and records expense.
- **Tests 10–13 (Rent & Payroll):** Monthly rent paid once and cannot be double-paid; zero payroll when no staff hired; hired staff exact wage sum (`₱1,200/day`); payroll period cannot be duplicated.
- **Tests 14–16 (Maintenance, Upgrades, Supplies):** Equipment wear & repair restores 100%; Refrigerator efficiency upgrade drops active wattage `150W → 95W`; operating supplies decrement and record OpEx.
- **Tests 17–20 (Full Gameplay Loop, P&L & Save v6):** Phase 4 cooking triggers Water + COGS; Phase 6 payment connects to Daily/Weekly/Monthly P&L (separate from cash balance); bill payment clears outstanding balance; Save v6 & Load restores all Phase 6 & 7 financial records with zero duplicates.
