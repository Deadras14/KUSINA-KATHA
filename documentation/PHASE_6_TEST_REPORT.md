# KUSINA KATHA — PHASE 6 TEST REPORT

### How to Reproduce Automated Tests
Run inside the project root with Godot 4.8:
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/economy/test_phase6_runner.tscn
```

### Automated Test Coverage (`res://tests/economy/test_phase6_payments.gd`)
- **Test 0:** 3D `Cash_Register`, `Cash_Register_UI`, `Receipt_UI`, and `Daily_Accounting_UI` instantiate cleanly in `Main.tscn`.
- **Test 1 — Exact payment:** Order ₱120, received ₱120, change ₱0 -> accepted & drawer reconciled.
- **Test 2 — Simple change:** Order ₱120, received ₱500, change ₱380 (`₱200+₱100+₱50+₱20+₱10`) -> accepted.
- **Test 3 — Incorrect short change:** Order ₱135, received ₱500, selected ₱350 -> rejected with exact `-₱15.00` shortage, drawer untouched.
- **Test 4 — Excessive change:** Order ₱135, received ₱500, selected ₱380 -> rejected with exact `+₱15.00` excess, drawer untouched.
- **Test 5 — Insufficient payment:** Order ₱150, received ₱100 -> rejected (`INSUFFICIENT_PAYMENT`).
- **Test 6 — Insufficient drawer denominations:** Selected `₱200` when drawer has `0` -> rejected without modifying drawer.
- **Test 7 — Simulated QR digital payment:** Order ₱200 -> revenue updated, physical cash drawer unchanged.
- **Test 8 — Cancelled payment:** Records `CANCELLED`, zero completed sales added, drawer unchanged.
- **Test 9 — Duplicate confirmation:** Already-paid order blocked (`ORDER_ALREADY_PAID`).
- **Test 10 — Save v5 & Load:** Restores exact drawer balance, transaction ledger, and receipts.
- **Test 11 — Full End-to-End Gameplay Loop:** Phase 3 stock -> Phase 5 customer order -> Phase 4 cooking -> Serve -> Phase 6 cash register change -> Receipt -> Reconciled Daily Accounting.
