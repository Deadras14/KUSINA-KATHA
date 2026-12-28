# KUSINA KATHA — BUHAY KARINDERYA
## Project Architecture & Technical Design Specification

**Tagline:** *"Mula Isang Munting Kainan, Hanggang sa Pangarap na Kainan."*  
**Engine:** Godot 4.8 (`4.8.stable.official`, Mobile Renderer, Jolt Physics)  
**Language:** Strictly Typed GDScript  
**Target Platforms:** Android & iOS (Landscape, Offline-First, Mid-Range Mobile Optimized)

---

## 1. Directory & Module Architecture

```text
res://
├── project.godot                 # Godot 4.8 Mobile Landscape config (1920x1080, ETC2/ASTC, MSAA 2x)
├── default_bus_layout.tres       # 5-Bus Audio Architecture (Master, BGM, SFX, Ambience, UI)
├── assets/
│   ├── _archives/                # Preserved original 15 .zip archives (.gdignore excluded from runtime)
│   ├── characters/               # 17 Mint anime GLBs + 16 Quaternius rigged glTFs
│   ├── animations/               # Extracted 30-clip quaternius_restaurant_anims.tres AnimationLibrary
│   ├── environment/              # Modular walls, floors, doors, windows, beams, street props
│   ├── restaurant/               # Service counters, lights, plants, signs, bells, menus, mascot figurine
│   ├── kitchen/                  # Stoves, hoods, sinks, fridges, steamers, pots, pans, knives, tableware
│   ├── furniture/                # Tables, chairs, stools, benches, sofas
│   ├── food/                     # 156 cooked/plated food & beverage 3D models
│   ├── ingredients/              # 156 raw & chopped ingredient 3D models
│   ├── materials/                # 11 ambientCG + 6 custom Karinderya mobile PBR StandardMaterial3D (.tres)
│   ├── textures/                 # 48 ambientCG 2K OpenGL maps + 3 deduplicated model atlases + 11 swatches
│   ├── audio/                    # Studio WAV cues (ui_tap, service_bell, register_chime, stove_sizzle)
│   ├── ui/                       # kusina_katha_theme.tres (Warm Filipino Karinderya UI Theme)
│   └── icons/                    # 200 Kenney 2D item PNGs + 6 custom HUD SVGs
├── scenes/                       # main, restaurant, kitchen, characters, objects, ui, menus
├── scripts/                      # core, managers, gameplay, cooking, customers, payment, economy, inventory, progression, upgrades, characters, ui, save
├── resources/                    # Data-driven .tres definitions (recipes, ingredients, customers, employees, equipment, stages)
├── data/                         # Complete JSON asset catalogs & 300-stage arc progression tables
├── documentation/                # ASSET_AUDIT, ASSET_USAGE_MAP, ASSET_LICENSES, UNUSED_ASSETS, PROJECT_ARCHITECTURE, DEVELOPMENT_ROADMAP
└── tests/                        # Automated Godot 4.8 headless validation & integration tests
```

---

## 2. Autoload Singletons & Decoupled Event Architecture

| Autoload | Script | Responsibility |
|---|---|---|
| `EventBus` | `res://scripts/core/event_bus.gd` | Global signal router decoupling cooking, queue, payment, economy, progression, save, and UI. |
| `GameConfig` | `res://scripts/core/game_config.gd` | Brand metadata, mobile quality tiers (`LOW`, `BALANCED`, `HIGH`), and stage arc bounds (`1–150`, `151–300`). |
| `AssetRegistry` | `res://scripts/managers/asset_registry.gd` | Indexes all 4 JSON asset catalogs and typed `.tres` resource libraries at startup. |
| `SaveManager` | `res://scripts/save/save_manager.gd` | Offline-first atomic local JSON persistence with SHA-256 checksum validation, `.bak` recovery, and schema versioning. |
| `AudioManager` | `res://scripts/managers/audio_manager.gd` | Pooled mobile audio playback routed through `default_bus_layout.tres`. |
| `EconomyManager` | `res://scripts/managers/economy_manager.gd` | Coordinates player wallet (integer centavos), `CashDrawerState`, and `DailyLedger`. |
| `ProgressionManager` | `res://scripts/managers/progression_manager.gd` | Resolves Stages `1–300` via `StageGenerator` and tracks 1–3 star completion records. |
| `UIRouter` | `res://scripts/managers/ui_router.gd` | Manages navigation contracts for all 17 planned mobile UI screens. |

---

## 3. Core Gameplay Systems (Phase 0 Architecture)

1. **Cooking Pipeline (`scripts/cooking/`):** Supports `SELECT_INGREDIENT`, `WASH`, `CHOP`, `MEASURE`, `FRY`, `BOIL`, `SIMMER`, `STIR`, `PLATE`, `SERVE`, heat zones (`OFF`, `LOW_SIMMER`, `MEDIUM_BOIL`, `HIGH_FRY`, `OVERHEAT`), quality scoring (`CookingTypes.evaluate_quality_grade()`), and 15 authentic Filipino `RecipeResource` dishes backed by 18 `IngredientResource` entries.
2. **Decimal-Safe Philippine Peso Payment (`scripts/payment/`):** All money is stored as `int` centavos (`₱1.00 = 100`). Supports all 9 official denominations (`₱1`, `₱5`, `₱10`, `₱20`, `₱50`, `₱100`, `₱200`, `₱500`, `₱1,000`), drawer-constrained change calculation (`CashDrawerState.settle_cash_transaction()`), and structured receipt generation.
3. **Business Simulation (`scripts/economy/` & `scripts/inventory/`):** `DailyLedger` tracks gross food/beverage revenue against operating expenses (`ingredients`, `electricity`, `lpg`, `water`, `rent`, `salaries`, `maintenance`) for daily Profit & Loss reports. `InventoryStore` manages FIFO shelf-life ingredient batches.
4. **Customer & Staff Simulation (`scripts/customers/` & `scripts/characters/`):** 23 `CustomerProfileResource` + 10 `EmployeeProfileResource` definitions mapped across all 33 3D characters, plus `CharacterVisualRig` supporting both rigged 30-clip `AnimationLibrary` playback and procedural idle motion for static anime meshes.
5. **Data-Driven 300-Stage Progression (`scripts/progression/`):** `StageGenerator` combines curated milestone `.tres` stages (`stage_001`, `stage_150`, `stage_151`, `stage_300`) with parametric curves in `res://data/stages/stage_arcs_config.json` covering **Arc 1 (Stages 1–150)** and **Arc 2 (Stages 151–300)**.

---

## 4. Visual & UI/UX Design System

- **Visual Direction:** Warm golden-hour Filipino neighborhood karinderya; wooden narra service counter (`Wood091A`), transparent glass turo-turo display case (`mat_turo_turo_glass.tres`), brushed stainless food trays (`Metal010`), warm plaster walls (`Plaster001`), tiled dining floor (`Tiles101`), ACES Filmic tonemapping, and soft directional shadows.
- **UI Palette (`UIDesignTokens`):** Primary Terracotta (`#D95D24`), Deep Terracotta (`#9E3810`), Mango Gold (`#F4A92F`), Pandan Green (`#2E8B57`), Capiz Cream (`#FFF8EC`), Dark Narra Wood (`#4A2511`), Ink Text (`#2F180B`).
- **Touch Ergonomics:** Minimum touch targets `>= 56px` at `1920x1080` reference with `canvas_items` + `expand` stretch mode for seamless scaling across 16:9, 19.5:9, 20:9 phones and tablets.
- **17 Planned UI Screens:** Splash Screen, Main Menu, New Game, Continue, Restaurant HUD, Cooking Interface, Customer Orders, Cash Register, Inventory, Supplier Market, Business Management, Upgrade Shop, Stage Selection, Stage Results, Employee Management, Settings, Developer Support.

---

## 5. Mobile Optimization Baseline (Android & iOS)

- **Renderer:** Godot 4.8 Mobile Forward renderer (`renderer/rendering_method="mobile"`).
- **Textures:** ETC2/ASTC VRAM compression enabled (`import_etc2_astc=true`); shared single-atlas URI remapping for KayKit and Kenney packs; parallax heightmaps disabled on mobile PBR materials.
- **Shadows & AA:** `2048px` directional/positional shadow atlases with soft filter quality 2, `2x MSAA` (low-cost on tile-based mobile GPUs), and runtime `GameConfig.apply_mobile_quality_tier()` scaling.


---

## Phase 6 Payment & Accounting Architecture
- **Autoload Added:** `PaymentProcessor` (`res://scripts/economy/payment_processor.gd`) orchestrating `CurrencyManager`, `ChangeCalculator`, `CashDrawerController`, `TransactionManager`, `ReceiptManager`, and `DailyAccountingManager`.
- **Save Schema:** Upgraded to `SAVE_VERSION = 5` in `res://scripts/save/save_manager.gd`, persisting physical cash drawer denomination counts, transaction ledger, receipts, and daily accounting safely across restarts.


---

## Phase 7 Operating Expenses & Business Finance Architecture
- **Autoload Added:** `BusinessFinance` (`res://scripts/economy/business_finance_manager.gd`) connecting Phase 4 cooking (LPG, Water, COGS), Phase 5 takeaway orders (Packaging supplies), and Phase 6 revenue ledger into Daily/Weekly/Monthly Profit & Loss.
- **Save Schema:** Upgraded to `SAVE_VERSION = 6` in `res://scripts/save/save_manager.gd`.


---

## Phase 8 Building, Customization & Expansion Architecture
- **Autoload Added:** `RestaurantBuilding` (`res://scripts/building/restaurant_building_manager.gd`) dynamically spawning furniture + `CustomerSeat`s, applying live PBR overrides, and syncing expansions/upgrades with `InventoryManager`, `CookingManager`, `DiningTableManager`, `CustomerSpawner`, and `BusinessFinance`.
- **Save Schema:** Upgraded to `SAVE_VERSION = 7` in `res://scripts/save/save_manager.gd`.
