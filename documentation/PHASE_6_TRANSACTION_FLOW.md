# KUSINA KATHA — PHASE 6 TRANSACTION FLOW

```mermaid
flowchart LR
    A[Phase 5 CustomerOrder Served] --> B[Player Opens 3D Cash_Register]
    B --> C[PaymentProcessor.begin_order_payment]
    C --> D{Payment Method}
    D -->|Cash| E[Customer Tenders Valid Peso Packet]
    E --> F[Player Selects Change Bills/Coins]
    F --> G{ChangeCalculator Validates Exact Match & Drawer Stock}
    G -->|Short / Excess / Missing Denom| F
    G -->|Valid| H[CashDrawerController Atomic Commit]
    D -->|Simulated QR / E-Wallet| I[Offline Digital Confirmation - Drawer Unchanged]
    H --> J[TransactionManager Records COMPLETED + Idempotency Lock]
    I --> J
    J --> K[ReceiptManager Generates KK-DXX-XXXXX Receipt]
    K --> L[OrderManager.settle_order_payment -> EconomyManager + Satisfaction + Reputation]
    L --> M[DailyAccountingManager & SaveManager v5]
```
