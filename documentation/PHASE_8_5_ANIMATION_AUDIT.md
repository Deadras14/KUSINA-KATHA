# PHASE 8.5 — ANIMATION AUDIT REPORT

- **Root Cause Fixed:** Mint.gg `.glb` meshes have `0` bones, causing gliding locomotion.
- **Reusable Controller:** Added `res://scripts/characters/character_animation_controller.gd` (`CharacterAnimationController`).
- **Player (`PlayerController` + `PlayerAnimationController`):** Switched default active visual to 43-bone rigged `quaternius_chef/*.gltf` bound to `quaternius_restaurant_anims.tres` (30 clips). Verified transitions `IDLE` (`Idle`) ↔ `WALKING` (`Walk`, velocity-scaled) ↔ `RUNNING` (`Run`, velocity-scaled) ↔ `CARRYING` (`Idle_Holding`/`Walk_Holding`) ↔ `INTERACTING` (`Assembly_Loop`) with `0.16s` blending.
- **Customers (`CustomerCharacterController`):** All 11 presets mapped to 43-bone rigged `quaternius_normal/*.gltf` playing `Idle`, `Walk`, `Yes` (Talking/Ordering), `Wave` (Paying), `Sitting_Idle`, and `Sitting_Eating` with `0.16s` blending.
- **Staff (`EmployeeCharacterController`):** Cook (`Panda.gltf`) and Server (`Rabbit_Blond.gltf`) patrol kitchen/counter stations with real `Walk` + `Pan_Loop` / `Idle_Holding` skeletal clips.
