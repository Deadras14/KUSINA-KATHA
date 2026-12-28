# KUSINA KATHA — PHASE 8 TEST REPORT

### How to Reproduce
```bash
HOME=/tmp/godot_home /Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/emerson/kusina-katha res://tests/building/test_phase8_runner.tscn
```

### Automated Test Coverage (`res://tests/building/test_phase8_building.gd`)
- **Tests 1–5 (Placement Validation):** 24-item catalog load, valid placement + exact deduction (`₱1,800`) + `+2` real `CustomerSeat`s, wall/out-of-bounds rejection, overlap rejection, restricted kitchen & doorway blocking rejection.
- **Tests 6–9 (Move, Undo/Redo, Comfort, Resale):** Moving/rotating owned furniture with `₱0` duplicate charge, Undo & Redo accuracy, decorative plant adds comfort without inflating seating capacity, selling furniture credits exact resale (`₱420`).
- **Tests 10–12 (Expansions, Upgrades, Materials):** Dining expansion increases capacity and blocks duplicate purchase; Fridge & Stove upgrades integrate with Phase 3 storage (`+20`), Phase 4 burners (`+2`), and Phase 7 electricity (`95W`); PBR floor/wall/counter finishes apply live.
- **Tests 13–14 (Customer Flow & Save v7):** Phase 5 customer AI reserves seats cleanly; Save v7 & Load restores all furniture, materials, expansions, and upgrades with zero duplication.
