# PHASE 8.7 — TEST REPORT

### How to Reproduce
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/automated/test_phase8_7_runner.tscn
```

### Automated Test Coverage (`res://tests/automated/test_phase8_7_karinderya.gd`)
1. Scene instantiation of Calculator Cash Register, Utang Ledger, Itsura Customization, 3D Menu/Sales Board, and Street Life.
2. Functional Calculator computes `₱500 − ₱163 = ₱337` and completes exact change transaction (`₱200+₱100+₱20+₱10+₱5+2×₱1`).
3. Unpaid Utang records credit without crediting cash or cash drawer.
4. Utang partial (`₱100`) & full (`₱120`) repayments credit revenue only on receipt and reject duplicate repayment keys.
5. Suki Loyalty tracks visits, upgrades tier to `Regular Suki`, and generates Filipino/Taglish dialogue.
6. Custom menu pricing updates recipe price (`₱95.00`) and live 3D Menu/Sales Chalkboard reflects real sales.
7. 3D Character Customization (`Itsura mo`) purchases & equips rigged chef model cleanly.
8. Street traffic & pedestrians move along valid road/sidewalk lanes clear of the entrance.
9. Save v8 & Load restores Utang ledger, Suki profiles, and custom menu prices cleanly.
