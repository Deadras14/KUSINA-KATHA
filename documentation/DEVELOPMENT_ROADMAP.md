# KUSINA KATHA — BUHAY KARINDERYA
## Development Roadmap & Phase 1 Implementation Plan

### Phase 0: Project Foundation, Asset Audit & Architecture (COMPLETED)
- Recursive audit of all 33 source files and 3,026 archived entries; acquisition of Kenney Food Kit 2.0.
- Extraction and organization of 844 unique usable assets with texture atlas deduplication and archive preservation.
- Godot 4.8 Mobile Landscape configuration, 17 PBR materials, 3D Karinderya interior preview, UI Theme, modular GDScript architecture, offline-first SHA-256 save system, and automated validation suite.

---

### Phase 1: Core Gameplay Loop — Cooking, Turo-Turo Service & Peso Cash Register (NEXT PHASE)

#### Milestone 1.1 — Character Rigging & Animation Retargeting
- Rig `anime-girl-in-t-pose.glb` (Player/Cashier) and `anime-boy-in-t-pose.glb` + 4 priority Mint customer models to standard Humanoid skeletons (Blender/AccuRIG/Mixamo) and bind to `res://assets/animations/quaternius_restaurant_anims.tres` via Godot 4.8 `SkeletonProfileHumanoid` `BoneMap`.

#### Milestone 1.2 — Interactive Cooking Loop (4 Launch Dishes)
- Implement touch-friendly interactive cooking minigames for Stage 1–10 dishes (`Adobong Manok at Baboy`, `Sinaing na Kanin`, `Tortang Talong`, `Lumpiang Shanghai`, `Sinigang na Baboy`):
  - Washing at Prep Sink, rhythmic Chopping at Cutting Board, Heat/Simmer temperature gauge on LPG Stove, and Plating into Bain-Marie Stainless Trays.
  - Connect cooking output to live tray serving counts and `CookingTypes.evaluate_quality_grade()`.

#### Milestone 1.3 — Customer Queue, Order Bubbles & Turo-Turo Serving
- Build `CustomerQueueManager` with `NavigationRegion3D` pathfinding from sidewalk entrance -> order queue -> dining table -> exit.
- Implement interactive Customer Order Dialogue Panel with patience bar, dish selection from glass display trays, and animated eating states.

#### Milestone 1.4 — Interactive Philippine Peso Cash Register (`Kaha`)
- Build the touch-first Cash Register UI where customers hand over ₱20–₱1,000 bills/coins and players tap physical denomination buttons (`₱1`–`₱500`) to assemble exact change (`panukli`), updating `CashDrawerState` and printing a receipt.

#### Milestone 1.5 — Stage 1–15 Playable Vertical Slice & Mobile Profiling
- Implement Splash Screen, Main Menu (New Game / Continue), Stage Results (1–3 Stars), End-of-Day Profit & Loss modal, and Palengke Ingredient Restock screen.
- Profile frame time (<16.6 ms / 60 FPS), draw calls (<120), and VRAM (<350 MB) on Android/iOS mobile presets.

---

### Phase 2: Full Business Simulation & Arc 1 Content (Stages 16–150)
- Unlock remaining 10+ Filipino dishes (`Tinola`, `Menudo`, `Afritada`, `Sisig`, `Fried Chicken`, `Pancit Bihon`, `Bicol Express`, `Bulalo`, `Pork Barbecue`, `Palamig`), utility bills (`kuryente`, `LPG`, `tubig`, `upa`), equipment Upgrade Shop, Employee Hiring, and custom Filipino dish hero 3D models + authentic Filipino acoustic BGM & street ambience audio.

### Phase 3: Arc 2 Expansion (Stages 151–300) & Commercial Release Polish
- Multi-station expanded "Pangarap na Kainan" dining hall, rush-hour fiesta events, full localization polish (Tagalog / English toggle), Android/iOS store packaging, accessibility QA, and optional cloud backup adapter.


---

## Phase 6 — Philippine Peso Cash Register, Customer Payments, Change Calculation & Financial Transactions (COMPLETED)
- Implemented `CurrencyManager`, `ChangeCalculator`, `CashDrawerController`, `TransactionManager`, `ReceiptManager`, `DailyAccountingManager`, and `PaymentProcessor` autoload.
- Built 3D `Cash_Register.tscn`, `Cash_Drawer.tscn`, `Cash_Bill.tscn`, `Cash_Coin.tscn` and placed on the Karinderya serving counter with `Interactable.Category.CASH_REGISTER`.
- Built `Cash_Register_UI.tscn`, `Receipt_UI.tscn`, and `Daily_Accounting_UI.tscn` integrated with Phase 5 orders and Save v5.


---

## Phase 7 — Restaurant Operating Expenses, Utilities, Profit & Loss and Business Management (COMPLETED)
- Implemented `BusinessFinance` autoload orchestrating `ElectricityManager`, `WaterManager`, `LPGManager`, `RentManager`, `EmployeePayrollManager`, `MaintenanceManager`, and `ProfitLossManager`.
- Built unified 9-tab `Business_Management_UI.tscn` connected to `BtnUpgrade` in `Restaurant_HUD` and Save v6.


---

## Phase 8 — Restaurant Expansion, Interior Customization, Furniture Placement & Building Upgrades (COMPLETED)
- Implemented `RestaurantBuilding` autoload, `FurnitureCatalogManager` (24 items, 5 expansions, 17 PBR finishes, 5 upgrades, 5 presets), and `FurniturePlacementController` (grid snap, rotation, collision/zone validation, Undo/Redo).
- Built `Build_Mode_UI.tscn` and `Restaurant_Expansion_Controller.tscn`, integrated with Phases 3/4/5/7 and Save v7.


---

## Phase 8.7 — Complete Filipino Karinderya Simulator Experience (COMPLETED)
- Added data-driven Filipino/Taglish dialogue DB, functional Calculator Cash Register (`Sukli`), Utang & Suki Loyalty system (`UtangSukiManager` + `Utang_Ledger_UI.tscn`), live 3D Menu & Daily Sales Chalkboard (`Menu_Sales_Board_3D.tscn`), "Itsura mo" 3D Character Customization (`Character_Customization_UI.tscn`), 3D Neighborhood Street Life (`Street_Traffic_Controller.tscn`), and Save v8.
