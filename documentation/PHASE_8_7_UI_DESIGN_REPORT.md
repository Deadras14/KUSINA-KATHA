# PHASE 8.7 — UI DESIGN REPORT

Translated the 3 supplied Filipino karinderya visual references into our existing 3D Godot 4.8 UI design system (`kusina_katha_theme.tres`):
- **Palette:** Warm cream panels (`#FCF5E6`), dark brown borders (`#8C4D24`), amber/orange accents, green confirmation highlights, rounded corners, and large touch-friendly buttons.
- **3D Visibility:** All modals (`Cash_Register_UI`, `Utang_Ledger_UI`, `Character_Customization_UI`) keep the live 3D restaurant visible around their semi-transparent backdrop.
- **Calculator & Sukli Layout:** Integrated directly inside `Cash_Register_UI` without creating a disconnected duplicate register.
- **Itsura Mo Layout:** Mirrors the 4-tab Filipino customization layout (`Ikaw`, `Buhok`, `Damit`, `Dagdag`) paired with a live 3D `SubViewport` turntable preview.
