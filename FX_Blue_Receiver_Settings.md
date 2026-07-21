# FX Blue Receiver - Required Settings
*Save this document to ensure your trade copier is always configured correctly for the Inverse Strategy.*

To ensure the Receiver account perfectly inverses the trades and uses the **exact same lot size** as the Master account, you must change the following settings in your FX Blue TradeCopy Receiver properties.

### 1. Order Management (Inverting the Trade)
Scroll down to the **`s_Orders` (Order management)** section:
* **`InvertTrades`** = **`true`**
*(This ensures a BUY on the Master becomes a SELL on the Live).*

### 2. Lot Sizing Modes (Forcing Exact Lots)
By default, FX Blue tries to adjust lot sizes based on account balances. To stop this and force it to copy the exact lot size, scroll down to the **`s_Lots` (Lot sizing modes)** section and configure it exactly like this:
* **`UseRiskFactor`** = **`0.0`**
* **`LotSizeMultiplier`** = **`1.0`**

*(Make sure UseFixedLotSize, EquityPerLot, and BalancePerLot are also all set to `0.0`).*

### Why are these settings critical?
If `UseRiskFactor` is set to `1.0` (the default), FX Blue will see that the Live account is making profit while the Demo account is losing money. Because the Live account has more equity, it will start slightly increasing the lot size on the Live account (e.g., copying 8.47 lots as 8.49 lots). Setting `LotSizeMultiplier` to `1.0` forces a perfect 1-to-1 copy, keeping your risk mathematically pure.
