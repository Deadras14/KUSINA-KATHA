# PHASE 8.7 — UTANG LEDGER & SUKI LOYALTY REPORT

- **Credit Accounting Integrity:** `UtangSukiManager.record_utang_order(order)` records unpaid credit in `utang_records` and updates customer `utang_balance_centavos` WITHOUT adding cash to `EconomyManager.wallet_centavos` or `PaymentProcessor.drawer`.
- **Repayment Collection:** `collect_utang_repayment(utang_id, amount_centavos, repayment_key)` supports partial (`PARTIAL`) and full (`PAID`) repayments, credits `EconomyManager.add_revenue()` strictly upon actual payment receipt, and blocks duplicate repayments via `repayment_key` idempotency.
- **Business Control:** Players can toggle `Utang: ON / OFF` in `Utang_Ledger_UI.tscn`.
- **Loyalty Tiers:** `New Customer` (0–1 visits), `Returning Customer` (2–3 visits), `Regular Suki` (4–7 visits), `Favorite Customer` (8+ visits).
