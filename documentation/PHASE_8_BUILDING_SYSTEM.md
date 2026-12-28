# KUSINA KATHA — PHASE 8 BUILDING SYSTEM ARCHITECTURE

```mermaid
flowchart TD
    UI[Build_Mode_UI.tscn] --> RB[RestaurantBuilding Autoload]
    RB --> CAT[FurnitureCatalogManager JSON]
    RB --> VAL[FurniturePlacementController Grid + Collision]
    RB --> ANCHOR[Restaurant_Expansion_Controller in Karinderya_Main]
    RB -->|Dynamic CustomerSeats| P5[Phase 5 DiningTableManager & CustomerSpawner]
    RB -->|Bonus Storage Slots| P3[Phase 3 InventoryManager]
    RB -->|Extra Stove Burners| P4[Phase 4 CookingManager.stove]
    RB -->|Inverter Efficiency| P7[Phase 7 BusinessFinance.electricity]
    RB -->|Purchase & Resale| P6[EconomyManager]
    RB --> SAVE[SaveManager v7 Offline SHA-256]
```
