# PHASE 8.7 — IMPLEMENTATION REPORT
## Complete Filipino Karinderya Simulator Experience (3D Preserved)

- **3D Preservation:** All 3D Karinderya architecture, rigged 43-bone characters, 3D cooking stations, lighting, and PBR materials from Phases 0–8.5 are 100% preserved.
- **Filipino Dialogue Database (`res://data/dialogue/customer_dialogue.json`):** Natural Tagalog/Taglish ordering, suki, waiting, utang request, utang repayment, and satisfaction lines.
- **Calculator Cash Register & Sukli (`Cash_Register_UI.tscn` + `cash_register_ui.gd`):** Added functional Calculator keypad (`0–9`, `00`, `C`, `⌫`, `=`) computing `Change = Received − Total` in integer centavos (e.g. `₱500 − ₱163 = ₱337`), plus `Palista sa Utang` and `Utang Ledger` buttons.
- **Utang & Suki Loyalty (`UtangSukiManager` Autoload + `Utang_Ledger_UI.tscn`):** Tracks customer profiles, loyalty tiers (`New Customer` → `Returning Customer` → `Regular Suki` → `Favorite Customer`), credit recording (strictly excluded from cash until repaid), partial & full repayments with duplicate-repayment protection, and toggleable credit mode.
- **Live 3D Menu & Daily Sales Chalkboard (`Menu_Sales_Board_3D.tscn`):** Mounted inside `Karinderya_Main.tscn`, displaying live `ARAW`, `BENTA`, custom menu prices, availability, and real dish sold counts.
- **"Itsura mo" 3D Character Customization (`Character_Customization_UI.tscn`):** Live rotatable/zoomable `SubViewport` 3D preview of the actual rigged `Player_Character`, `Ikaw` / `Buhok` / `Damit` / `Dagdag` tabs, real EconomyManager purchase/equip, and Save v8 persistence.
- **3D Neighborhood Street Life (`Street_Traffic_Controller.tscn`):** Bounded passing vehicles on the road (`z = 9.6..11.4`) and walking sidewalk pedestrians (`z = 7.45..7.80`), strictly clear of the restaurant entrance.
- **Save v8 (`SaveManager`):** Persists Utang ledger, Suki profiles, custom menu prices, restaurant identity, and daily dish sales alongside Phases 0–8.5 data.
