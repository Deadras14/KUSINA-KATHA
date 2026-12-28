# PHASE 8.7 — STREET SIMULATION REPORT

- **Scene:** `res://scenes/environment/Street_Traffic_Controller.tscn` instantiated in `Karinderya_Main.tscn`.
- **Bounded Mobile-Friendly Entities:** Spawns 2 opposite-lane road vehicles (`Truck.gltf` at `z = 9.6` and `z = 11.4`, looping smoothly across `x = -16..16`) and 2 ambient sidewalk pedestrians (`Rabbit_Green.gltf`, `Rabbit_Bald.gltf` playing skeletal `restaurant/Walk` at `z = 7.45..7.80`, looping across `x = -12.5..12.5`).
- **Entrance Safety:** Strictly outside the customer entrance & spawn zone (`z = 4.35..6.4`), guaranteeing zero doorway obstruction and zero physics overhead.
