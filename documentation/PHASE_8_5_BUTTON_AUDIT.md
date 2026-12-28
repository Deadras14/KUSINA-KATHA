# PHASE 8.5 — BUTTON AUDIT REPORT

| UI / Screen | Button / Control | Signal & Callback | Verified Result |
|---|---|---|---|
| `Restaurant_HUD` | `BtnKitchenPanelToggle` (`Kitchen`) | `pressed` -> `open_cooking_modal("chicken_adobo")` | Opens real `Cooking_UI` |
| `Restaurant_HUD` | `BtnOrdersQuick` (`Orders`) & `CustomerDialoguePanel` | `pressed` / click -> `open_dialogue_modal()` | Opens live `Customer_Dialogue` |
| `Restaurant_HUD` | `BtnRegisterQuick` (`Register`) | `pressed` -> `open_cash_register_modal()` | Opens `Cash_Register_UI` |
| `Restaurant_HUD` | `BtnInventory` (`Inventory`) | `pressed` -> `open_inventory_modal(&"ALL")` | Opens `Inventory_UI` |
| `Restaurant_HUD` | `BtnRestaurant` (`Restaurant`) | `pressed` -> `close_all_modals()` | Returns to restaurant view |
| `Restaurant_HUD` | `BtnUpgrade` (`Upgrade`) | `pressed` -> `open_business_modal("Overview")` | Opens `Business_Management_UI` |
| `Restaurant_HUD` | `BtnMarket` (`Market`) | `pressed` -> `open_market_modal(&"wet_market")` | Opens `Supplier_Market` |
| `Restaurant_HUD` | `BtnSettings` (`Build`) | `pressed` -> `open_build_mode_modal("Furniture Catalog")` | Opens `Build_Mode_UI` |
| `Restaurant_HUD` | `KitchenInteractionPanel` (`BtnWash`/`BtnChop`/`BtnCook`/`BtnPlate`) | `pressed` -> `open_cooking_modal("chicken_adobo")` | All 4 enabled & responsive |
| `Cooking_UI` | `BtnStartRecipe`, `BtnWashIng`..`BtnCookAction`, `BtnPlateDish`, `BtnCancelRecipe` | Connected to `CookingManager` with recipe-aware method & visible error feedback | Verified end-to-end cooking & plating |
