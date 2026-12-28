# PHASE 8.9 — EXISTING FEATURE MAP

| System | Existing Location | Phase 8.9 Integration |
|---|---|---|
| 3D Restaurant & Display | `Karinderya_Main.tscn`, `Food_Display_Cabinet.tscn`, `Menu_Sales_Board_3D.tscn` | Preserved + adds `Restaurant_Pet.tscn` & long communal dining support |
| Player & Customization | `player_controller.gd`, `Character_Customization_UI.tscn` | Restored to Mint.gg anime human models (`semi-realistic-anime-girl.glb`, etc.) |
| Customers & Suki/Utang | `customer_ai_agent.gd`, `customer_character_controller.gd`, `utang_suki_manager.gd` | Restored to Mint.gg anime human models + linked to rice stock & cleanliness |
| Cooking & Inventory | `cooking_manager.gd`, `inventory_manager.gd` | Connected directly to new `RiceServingManager` (rice cooker & scooping) |
| Cash Register & Finance | `payment_processor.gd`, `business_finance_manager.gd` | Connected directly to `DailyRoutineManager` & `End_Of_Day_Summary_UI.tscn` |
| Save System | `save_manager.gd` | Upgraded to `SAVE_VERSION = 9` (preserving Phases 0–8.7 data) |
