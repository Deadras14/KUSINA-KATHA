# KUSINA KATHA — PHASE 8 IMPLEMENTATION REPORT
## Restaurant Expansion, Interior Customization, Furniture Placement & Building Upgrades

### Implemented Features
1. **Data-Driven Building Catalogs (`res://data/building/`):**
   - 24 distinct furniture & decor items (`furniture_catalog.json`), 5 building expansions (`restaurant_expansions.json`), 17 interior/exterior PBR finishes (`interior_materials.json`), 5 kitchen/storage equipment upgrades (`building_upgrades.json`), and 5 design presets (`restaurant_layout_presets.json`).
2. **Furniture Placement & Validation Engine (`FurniturePlacementController` + `RestaurantBuilding` Autoload):**
   - Grid snapping (`0.25m`), 45° rotation, translucent green/red 3D placement previews, strict validation against walls, exterior boundaries, entrance doorway, serving counter, restricted kitchen zone, and overlapping furniture.
   - Safe purchase deduction, `65%` resale refund (essential items protected), move/rotate owned furniture at `₱0` extra charge, and full Undo/Redo stack.
3. **Dynamic Seating Capacity & Customer Flow:**
   - Placing usable dining tables (`adds_seats > 0`) dynamically registers new `CustomerSeat` nodes with Phase 5 `DiningTableManager` and raises `CustomerSpawner.max_simultaneous_customers`. Decorative items add comfort bonus without falsely inflating seating capacity.
4. **Kitchen Equipment Upgrades Connected to Phases 3, 4 & 7:**
   - `upgrade_fridge_pro` adds `+20` Refrigerator slots in `InventoryManager` AND upgrades Phase 7 Refrigerator to `95W` Inverter efficiency.
   - `upgrade_stove_pro` adds `+2` real `BurnerController`s to Phase 4 `CookingManager.stove`.
   - `upgrade_dry_storage_rack` adds `+25` Dry Storage slots in `InventoryManager`.
5. **Interior/Exterior PBR Customization & Modern Build Mode UI (`Build_Mode_UI.tscn`):**
   - Live material override swaps on `Karinderya_Main` floor, interior walls, serving counter, and storefront exterior walls using verified `ambientCG` & `karinderya` PBR `.tres` resources.
6. **Offline Save v7 (`SaveManager`):**
   - Persists placed furniture positions/rotations, materials, unlocked expansions, and owned upgrades without duplicating nodes on reload or breaking Phases 0–7 save data.
