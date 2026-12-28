# PHASE 8.9 — PET REPORT

- **Optional Neighborhood Pet ("Bantay"):** `res://scenes/characters/Restaurant_Pet.tscn` (`RestaurantPetController`) instantiated in `Karinderya_Main.tscn`.
- **Food-Safety Boundary:** Strictly clamped to `x in [1.8..4.6]`, `z in [2.25..3.95]` (dining/patio corner), NEVER entering kitchen/cooking stations (`z < 1.2`).
- **Forgiving Care:** `feed_pet()`, `refill_water()`, `pet_interact()`, `clean_pet_area()`, optional `pet_enabled` toggle, and Save v9 persistence.
