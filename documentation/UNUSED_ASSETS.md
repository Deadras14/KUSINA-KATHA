# KUSINA KATHA — Unused, Redundant & Excluded Assets Report

To keep mobile APK/IPA bundle sizes lean and prevent duplicate GPU imports in Godot 4.8, redundant multi-format duplicates and non-Godot DCC source files inside the 15 original archives were **intentionally not extracted** into the runtime asset tree. All original archives remain preserved intact inside `res://assets/_archives/` (ignored by Godot via `.gdignore`).

## 1. Redundant Multi-Format Duplicates Inside Archives (Not Extracted)

| Archive | Excluded Redundant Files | Count | Reason |
|---|---|---:|---|
| `KayKit_Restaurant_Bits_1.0_FREE.zip` | `Assets/fbx/*.fbx`, `Assets/fbx (unity)/*.fbx`, `Assets/obj/*.obj+.mtl`, duplicate `restaurantbits_texture.png` copies | 594 | Identical geometry already extracted in Godot-native `.gltf + .bin` format with 1 shared atlas texture. |
| `Sushi Restaurant Kit - May 2023...zip` | `*/Blends/*.blend`, `*/FBX/*.fbx`, `*/OBJ/*.obj+.mtl`, duplicate `Sushi_Atlas.png` copies | 473 | Identical geometry & 30-clip animations already extracted in self-contained `.gltf` format. |
| `Ultimate Food Pack - Oct 2019...zip` | `Blends/*.blend`, `OBJ/*.obj+.mtl` | 309 | Identical 103 food/cookware meshes already extracted in `.fbx` (native Godot 4.8 `ufbx` `PackedScene` import). |
| `kenney_food-kit.zip` | `Models/FBX format/*`, `Models/OBJ format/*` | 602 | Identical 200 models already extracted in `.glb` format with 1 shared `colormap.png`. |
| **Subtotal Redundant Duplicates** | | **1,978** | **Zero gameplay loss; prevents 3x–4x duplicate VRAM/storage bloat.** |

## 2. Incompatible or Non-Runtime Files Inside Archives (Not Extracted)

| File Group | Count | Reason |
|---|---:|---|
| ambientCG `*_NormalDX.jpg` (11 files) | 11 | DirectX normal map convention (inverted green/Y channel); Godot 4.8 uses OpenGL (`*_NormalGL.jpg`), which is extracted and used. |
| ambientCG `.blend`, `.usdc`, `.mtlx`, `.tres` (44 files) | 44 | External DCC exchange files (`Blender`, `USD`, `MaterialX`) and default ambientCG `.tres` templates that enable expensive parallax heightmaps unsuitable for mobile GPUs. Replaced by mobile-tuned `res://assets/materials/ambientcg/*.tres`. |
| Pack documentation / preview sheets / `.url` shortcuts (`Preview.png`, `contents.png`, `sample.png`, `Overview.html`, `License.txt`, `*.url`) | 16 | Reference previews and web shortcuts, not runtime game assets. Preserved inside `res://assets/_archives/`. |

## 3. Extracted Assets Reserved for Baking / Future Phases (11 Files)

| Asset Group | Location | Count | Reason |
|---|---|---:|---|
| ambientCG `*_Displacement.jpg` | `res://assets/textures/ambientcg/*/` | 11 | Extracted and imported for completeness, but intentionally **not bound** to mobile `StandardMaterial3D.heightmap_texture` because per-pixel parallax occlusion mapping is unsupported/costly on mid-range mobile GPUs. Reserved for future offline normal/geometry baking if needed. |

## 4. Missing Asset Categories (Not Present in Current Assets)
- **External Audio Packs:** No BGM (cozy Filipino guitar/acoustic loop), street/karinderya ambience, or voice clips were included in the initial archives (4 studio-synthesized WAV cues were generated in Phase 0 for UI/bell/register/sizzle testing).
- **Character Animations for Mint.gg Anime Models:** All 18 Mint `.glb` models are unrigged static meshes; Phase 1 requires rigging key anime characters (starting with `anime-girl-in-t-pose.glb` and `anime-boy-in-t-pose.glb`) to a humanoid skeleton so they can play our shared 30-clip `quaternius_restaurant_anims.tres` library.
- **Custom Filipino Dish Hero Models:** Authentic dishes (e.g., Sinigang, Bulalo, Tortang Talong, Bicol Express, Lumpiang Shanghai, Halo-Halo) currently map to the closest compatible CC0 food meshes; bespoke hero Filipino dish models are slated for Phase 2 polish.
- **VFX Spritesheets / Particle Textures:** Steam wisps, frying oil splatter, and sparkle textures are slated for Phase 1 cooking feedback.

---

## Phase 1 Character Rigging & Animation Honesty Note
- **Mint.gg Anime Characters (17 human models):** Because all 17 Mint `.glb` files contain `0` skeletal joints and `0` embedded animation tracks, `Female_Cashier.tscn`, `Player_Character.tscn`, and Mint-based `Customer_Base.tscn` archetypes currently use smooth procedural `AnimationPlayer` states (`Idle`, `Standing`, `Breathing`, `LookingAround`, `Smiling`, `Talking`, `Waving`, `HandInteraction`, `ServingPreparation`) and automatically upgrade to skeletal playback (`quaternius_restaurant_anims.tres`) once humanoid rigs are added in Blender/AccuRIG.
- **Quaternius Rigged Characters (16 glTFs):** Full 43-joint skeletons playing native skeletal animations (`Idle`, `Walk`, `Sitting_Idle`, `Sitting_Eating`, `Pan_Loop`, `Chop_Loop`, `Idle_Holding`, `Wave`, `Yes`, `No`) are active on `Employee_Base.tscn` and elderly/regular `Customer_Base.tscn` variants.

---

## Phase 3 Missing Custom 3D Ingredient Models Note
- All 71 Filipino ingredients have valid 2D icons and 3D model references mapped to compatible CC0 models from Kenney Food Kit, KayKit Restaurant Bits, Quaternius Sushi Kit, and Quaternius Ultimate Food Pack.
- Specialty regional Filipino ingredients without bespoke CC0 meshes (e.g., *Malunggay leaves*, *Kangkong*, *Sayote*, *Ampalaya*, *Atsuete*, *Bagoong Alamang*, *Dinorado/Glutinous Rice sacks*) currently reuse the closest compatible botanical/jar/bag models and are logged for bespoke Phase 5+ art polish.

---

## Phase 4 Culinary Visual & Animation Honesty Notes
- **Cooking Animations:** Rigged Quaternius characters play native `Chop_Loop`, `Pan_Loop`, and `Assembly_Loop` animations; static Mint anime player models use procedural interaction motion + knife/vessel tween animations until humanoid skeletons are added.
- **Dish Visuals:** All 20 recipes map to distinct compatible CC0 3D models (`food_stew`, `bowl-soup`, `bowl-broth`, `turkey`, `egg-cooked`, `Food_Gyoza`, `Food_Ramen`, `salad`, `pan-stew`, `rice-ball`, `Steak_burned.fbx`). Bespoke hero meshes for regional dishes like *Pinakbet*, *Ginisang Ampalaya*, and *Paksiw na Bangus* remain slated for future art polish.


---

## Phase 5 Notes on Unintegrated / Missing Animations

- **Seated & Eating Skeletal Animations:** As audited in Phases 0–4, the 17 Mint.gg anime human `.glb` models have `0` embedded skeleton bones/clips. Therefore, `CustomerAIAgent` uses clean procedural posture offsets (seated height adjustment facing the table, subtle rhythmic eating/nodding motion, and visible 3D served meal on `TableMealMount`) rather than attaching incompatible skeletons. Quaternius animal rigs retain their 30-clip `AnimationLibrary` where used.
- **Original Archives:** Still preserved untouched in `res://assets/_archives/`.
