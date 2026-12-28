# KUSINA KATHA — Complete Asset Audit

## Executive Summary

- **Total top-level source files inspected:** 33 (18 Mint `.glb` models + 15 `.zip` archives)
- **Total archived file entries recursively inspected across 15 ZIPs:** 3,016
- **Grand total file entries audited:** 3,049
- **Usable unique assets extracted & organized into `res://assets/`:** 844
- **Studio-authored Phase 0 foundation assets added:** 17 PBR `.tres` materials (11 ambientCG + 6 Karinderya), 1 UI Theme `.tres`, 6 HUD `.svg` icons, 4 synthesized `.wav` audio cues, 1 `AnimationLibrary` `.tres` (30 clips extracted from Quaternius rig)
- **Original archives preserved untouched:** All 15 `.zip` archives moved safely to `res://assets/_archives/` (with `.gdignore`)

## Category Breakdown (17 Official Categories)

| # | Category | Usable Extracted Count | Authored / Derived | Status |
|---|---|---:|---:|---|
| 1 | Characters | 33 | 33 `.tres` profiles | Integrated (17 Mint static anime + 16 Quaternius rigged) |
| 2 | Character animations | 0 standalone files (30 embedded in Quaternius glTFs) | 1 shared `AnimationLibrary` (30 clips) | Integrated for rigged characters; Mint anime GLBs require Phase 1 rigging |
| 3 | Restaurant environments | 38 | — | Integrated in scene & expansion catalog |
| 4 | Kitchen equipment | 160 | 8 core `.tres` | Integrated in kitchen scene & catalog |
| 5 | Furniture | 14 | — | Integrated in dining area & catalog |
| 6 | Food models (combined) | 312 (156 raw + 156 cooked) | 15 Filipino `.tres` recipes | Split cleanly into Categories 7 & 8 below |
| 7 | Raw ingredients | 156 | 18 core `.tres` | Integrated in ingredient catalog & recipes |
| 8 | Cooked food | 156 | 15 core `.tres` | Integrated in bain-marie display & recipes |
| 9 | Materials | 11 ambientCG `.tres` (archived) | 17 mobile-tuned `.tres` | 100% mobile-optimized (OpenGL NormalGL, no parallax raymarching) |
| 10 | Textures | 51 | — | 48 ambientCG 2K OpenGL maps + 3 shared model atlases |
| 11 | UI elements | 0 external | 1 `kusina_katha_theme.tres` | Warm Filipino karinderya mobile theme ready |
| 12 | Icons | 211 | 6 HUD `.svg` icons | 200 Kenney food/kitchen PNGs + 11 ambientCG swatches + 6 HUD SVGs |
| 13 | Audio | 0 external | 4 `.wav` cues + 5-bus layout | Missing external BGM/ambience pack (documented in Remaining Work) |
| 14 | Visual effects | 0 external | — | Missing external VFX pack (steam/sizzle particles planned for Phase 1) |
| 15 | Buildings | Included in Restaurant environments (`Truck`, `ToriiGate`, modular walls/doors) | — | Exterior neighborhood facades planned for Arc 2 expansion |
| 16 | Decorations | 25 | — | Includes `anime-boy-figurine.glb`, plants, paintings, lights, bell, menus |
| 17 | Miscellaneous | 0 runtime | 15 `.zip` backups in `_archives/` | Preserved untouched with `.gdignore` |

## Critical Technical Audit Findings

1. **Mint.gg Anime Character GLBs (18 files):** All 18 models (`12,513–15,900` vertices, `1.89m–1.91m` tall, three embedded `2048x2048` JPEG PBR maps: `diffuse`, `orm`, `normal`) have **`skins = 0, joints = 0, animations = 0`**. They are high-quality static meshes. `anime-girl-in-t-pose.glb` and `anime-boy-in-t-pose.glb` are T-posed and ready for Mixamo/AccuRIG/Blender skeletal rigging in Phase 1. `anime-boy-figurine.glb` stands on a `1.05m` circular base and has been repurposed intelligently as a tabletop counter mascot figurine.
2. **Quaternius Sushi Restaurant Kit Characters (16 glTFs):** The 8 `Normal` characters (`Panda`, `Rabbit_*`) each contain a **43-joint humanoid skeleton and 30 complete restaurant/cooking animations** (`Idle`, `Walk`, `Run`, `Chop_Start/Loop/End`, `Pan_Start/Loop/End`, `Assembly_Start/Loop/End`, `Sitting_Start/Idle/Eating/End`, `Wave`, `Yes`, `No`, etc.).
3. **Texture Atlas Deduplication:** KayKit (`restaurantbits_texture.png`) and Kenney (`colormap.png`) relative image URIs were remapped during extraction to single shared textures under `res://assets/textures/atlases/`, eliminating duplicate GPU VRAM uploads on Android/iOS.
4. **ambientCG Mobile PBR Tuning:** Excluded all 11 DirectX `NormalDX.jpg` maps (inverted Y-channel incompatible with Godot OpenGL) and disabled per-pixel parallax heightmap raymarching on mobile `StandardMaterial3D` resources while retaining `Displacement.jpg` files for future baking.

## Detailed Mint.gg Character Model Inspection

| Filename | Vertices | Dimensions (W×H×D m) | Embedded Textures | Rig / Animations | Godot 4.8 | Assigned Role |
|---|---:|---|---|---|---|---|
| `anime-basketball-player.glb` | 12,513 | 0.8×1.903×0.464 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-boy-figurine.glb` | 14,350 | 1.053×1.892×1.05 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Counter Mascot Figurine |
| `anime-boy-in-hoodie.glb` | 14,399 | 0.659×1.914×0.475 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-boy-in-t-pose.glb` | 13,562 | 1.688×1.899×0.344 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | T-Pose Rig Candidate |
| `anime-boy-with-black-hair.glb` | 13,966 | 0.656×1.908×0.383 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-boy-with-dark-skin.glb` | 13,882 | 0.694×1.912×0.402 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-gamer-boy.glb` | 13,761 | 0.715×1.904×0.611 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-gamer-girl.glb` | 14,494 | 0.757×1.906×0.827 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-girl-in-casual-clothes.glb` | 13,139 | 0.988×1.908×0.366 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-girl-in-hijab.glb` | 13,247 | 0.686×1.898×0.408 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-girl-in-t-pose.glb` | 14,898 | 1.677×1.902×0.415 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | T-Pose Rig Candidate |
| `anime-girl-with-dark-skin.glb` | 13,167 | 0.589×1.896×0.442 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-girl-with-pink-hair.glb` | 14,507 | 0.679×1.89×0.575 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-man-in-business-suit.glb` | 15,325 | 0.662×1.904×0.425 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-nurse-character.glb` | 13,924 | 0.617×1.901×0.504 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-schoolboy-in-blazer-uniform.glb` | 15,900 | 0.6×1.904×0.37 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `anime-woman-in-business-suit.glb` | 13,599 | 0.596×1.898×0.555 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |
| `semi-realistic-anime-girl.glb` | 15,423 | 0.69×1.899×0.412 | diffuse (2048x2048), orm (2048x2048), normal (2048x2048) | Unrigged (0 joints, 0 anims) | Compatible | Player / Cashier / Customer |

## Archive Summary (All 15 Source Packages)

| Archive Filename | Total Files Inside | Source | License | Extracted Runtime Format |
|---|---:|---|---|---|
| `Asphalt001_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Concrete047A_2K-JPG.zip` | 11 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Fabric001_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `KayKit_Restaurant_Bits_1.0_FREE.zip` | 886 | Kay Lousberg (KayKit) | CC0 1.0 Universal | 144 GLTF+BIN + 1 shared PNG atlas |
| `Metal010_2K-JPG.zip` | 11 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Paper004_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Plaster001_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Plastic001_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Sushi Restaurant Kit - May 2023-20261228T045305Z-1-001.zip` | 593 | Quaternius | CC0 1.0 Universal | 117 GLTF + 1 shared PNG atlas |
| `Tiles101_2K-JPG.zip` | 11 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Tiles139_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Ultimate Food Pack - Oct 2019-20261228T045728Z-1-001.zip` | 414 | Quaternius | CC0 1.0 Universal | 103 FBX (native Godot 4.8 ufbx) |
| `Wood049_2K-JPG.zip` | 10 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `Wood091A_2K-JPG.zip` | 11 | ambientCG | CC0 1.0 Universal | OpenGL 2K JPG maps + 512px PNG swatch |
| `kenney_food-kit.zip` | 1,009 | Kenney.nl | CC0 1.0 Universal | 200 GLB + 1 shared PNG colormap + 200 PNG icons |

---

## Phase 1 Update — Complete 3D Environment, Characters, PBR & Audio Integration

- **Main Entry Scene:** `res://scenes/main/Main.tscn` (`Karinderya_Main.tscn` + `Restaurant_HUD.tscn`).
- **Phase 1 Authored Assets Added:**
  - **7 Refined Karinderya PBR Materials** (`mat_kitchen_wall_tiles.tres`, `mat_dining_table_wood.tres`, `mat_curtain_fabric.tres`, `mat_cashier_apron.tres`, `mat_storage_plastic.tres`, `mat_takeaway_paper.tres`, `mat_lpg_tank_blue.tres`, `mat_exterior_terracotta.tres`, `mat_signboard.tres`) applying **all 11 ambientCG PBR packs** directly to architectural surfaces in `Karinderya_Main.tscn`.
  - **5 New Environmental & Interaction WAV Cues** (`restaurant_ambience.wav`, `outdoor_ambience.wav`, `kitchen_ambience.wav`, `footstep_tile.wav`, `door_chime.wav`) routed through `AudioManager` (`Ambience` and `SFX` buses).
  - **2 Original Vector Branding Assets** (`kusina_katha_logo.svg`, `karinderya_signboard.svg`) + **8 Phase 1 HUD Icons** (`icon_clock.svg`, `icon_sun_weather.svg`, `icon_customers.svg`, `icon_level.svg`, `icon_inventory.svg`, `icon_market.svg`, `icon_upgrade.svg`, `portrait_amina.svg`).
- **Phase 1 Scenes Verified in Godot 4.8:** `Main.tscn`, `Karinderya_Main.tscn`, `Food_Display_Cabinet.tscn`, `Restaurant_Camera.tscn`, `Female_Cashier.tscn`, `Player_Character.tscn`, `Customer_Base.tscn`, `Employee_Base.tscn`, `Restaurant_HUD.tscn`.

---

## Phase 3 Update — Complete 71-Ingredient Library, Supplier Market & Physical Storage Integration

- **Ingredient Database:** `res://data/ingredients/filipino_ingredients_db.json` (**71 authentic Filipino karinderya ingredients** across 7 categories: Rice & Grains 11, Meat 11, Seafood 6, Vegetables 18, Eggs & Dairy 6, Cooking & Seasonings 14, Beverages 5).
- **Reusable 3D Ingredient Prefabs (20):** `res://scenes/food/ingredients/{rice,chicken,pork,beef,tilapia,shrimp,squid,tomato,onion,garlic,potato,carrot,cabbage,eggplant,bell_pepper,calamansi,chili,egg,cooking_oil,soy_sauce}.tscn` using distinct imported Kenney, KayKit, and Quaternius models.
- **Systems Integrated:** `InventoryManager` & `SupplierMarketManager` autoloads, `Supplier_Market.tscn`, `Inventory_UI.tscn`, `SaveManager` v2 persistence, and direct physical storage wiring to `Interactable_Refrigerator` (`REFRIGERATOR`) and `Interactable_StorageShelf` (`DRY_STORAGE`).

---

## Phase 4 Update — Complete Filipino Cooking Simulation & 20 Playable Recipes

- **20 Authentic Filipino Recipes:** `res://data/recipes/filipino_recipes_v2.json` (2 Rice, 4 Chicken, 5 Pork, 4 Vegetables, 5 Specialties) — all 20 fully playable end-to-end through `CookingManager` and consuming real Phase 3 `InventoryManager` stock.
- **14 Modular Cooking Scripts:** `res://scripts/gameplay/cooking/` (`cooking_manager.gd`, `cooking_station.gd`, `stove_controller.gd`, `burner_controller.gd`, `pan_controller.gd`, `pot_controller.gd`, `ingredient_preparation.gd`, `chopping_controller.gd`, `cooking_temperature.gd`, `cooking_timer.gd`, `cooking_quality.gd`, `plating_controller.gd`, `recipe_validator.gd`, `food_state_manager.gd`).
- **10 Reusable Kitchen Scenes:** `res://scenes/kitchen/{Cooking_Station,Gas_Stove,Stove_Burner,Wok,Frying_Pan,Cooking_Pot,Cutting_Board,Kitchen_Sink,Ingredient_Preparation_Table,Plate_Station}.tscn` + mobile `res://scenes/ui/Cooking_UI.tscn`.
- **Save System v3:** Persists LPG Gasul tank grams, unlocked recipes, completed dishes, and best quality scores per recipe.


---

## Phase 5 Update — Customer AI, Order Management, Waiting Queues & Restaurant Service

- **Customer AI & Service Scenes Added/Updated:**
  - `res://scenes/customers/Customer_Base.tscn` (upgraded to `CustomerAIAgent` 18-state FSM + `NavigationAgent3D` + 3D `PatienceIndicator3D` + `ServedMealMount`)
  - `res://scenes/customers/Customer_Manager.tscn` (includes `NavigationRegion3D` walkable customer navmesh, `CustomerSpawner`, `Customer_Queue`, and `DiningTableManager`)
  - `res://scenes/customers/Customer_Queue.tscn` (5 orderly `Marker3D` queue slots + `TakeawayPickupSpot`)
  - `res://scenes/customers/Customer_Seat.tscn` (4 reusable dining seats across `DiningTable_1` and `DiningTable_2` with `TableMealMount`)
  - `res://scenes/ui/Customer_Dialogue.tscn` (mobile-friendly Filipino/English customer dialogue, order summary, patience bar, active kitchen orders, queue/table/reputation stats, Cook & Serve actions)
- **Customer & Order Scripts Added:** `customer_order.gd`, `customer_archetype_db.gd` (6 archetypes), `order_manager.gd` (Autoload), `customer_seat.gd`, `dining_table_manager.gd`, `queue_manager.gd`, `customer_ai_agent.gd`, `customer_spawner.gd`, `customer_dialogue_ui.gd`.
- **Save System:** Upgraded to `SAVE_VERSION = 4` persisting restaurant reputation, customer loyalty, service statistics, display stock, and completed order history.
- **No duplicate assets downloaded:** Reused existing Phase 1–4 Mint.gg customer `.glb` models, KayKit/Quaternius served plate/bowl meshes, dining tables/chairs, glass food display, and UI theme/audio.
