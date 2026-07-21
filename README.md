# Three Black Crows / Three White Soldiers EA

## Overview
This is a production-ready, fully automated Expert Advisor (EA) for MetaTrader 5 based on the classic **Three Black Crows (Sell)** and **Three White Soldiers (Buy)** candlestick patterns. It features strict pattern-validation rules, dynamic TradingView-style chart visualizations, and extensive CSV logging for post-trade analysis.

---

## Core Features

### 1. Strict Candlestick Recognition
- **No Dojis Allowed:** The EA rigorously checks the body of the candles. If the open price is exactly equal to the close price (a Doji), the pattern is invalidated. 
- **Consecutive Closes:** To qualify, all three candles must have consecutive higher closes (for Buys) or lower closes (for Sells).

### 2. "Opposite Candle" Reset Logic
To prevent the EA from taking multiple consecutive trades during a long, straight trend, a strict reset filter is applied:
- Once a **Buy** trade is placed, the EA **will not** take another Buy setup until at least one **bearish** candle forms.
- Once a **Sell** trade is placed, the EA **will not** take another Sell setup until at least one **bullish** candle forms.
- This state is saved in MT5's Global Variables, meaning the EA remembers the state even if the terminal is restarted or crashes.

### 3. Dynamic Trade Visualization (TradingView Style)
- When a trade is executed, the EA draws semi-transparent, dark-themed **Profit (Green)** and **Loss (Red)** rectangles directly on the chart.
- **Dynamic Tracking:** While the trade is active, these rectangles stretch horizontally with the live price action.
- **Fixed Exit Point:** Once the trade hits Take Profit (TP), Stop Loss (SL), or is closed manually, the rectangles permanently stop tracking and freeze at the exact exit candle, leaving a clean historical footprint of your risk/reward setup.

### 4. Comprehensive CSV Logging
Every closed trade is systematically logged to a CSV file (`BlackCrows_Trades.csv`) located in your MetaTrader 5 `MQL5\Files` directory. The log captures:
- `Ticket`: The MT5 Position Ticket
- `Pattern`: "ThreeWhiteSoldiers" or "ThreeBlackCrows"
- `EntryTime` & `ExitTime`
- `EntryPrice` & `ExitPrice`
- `RR`: The calculated Risk-to-Reward ratio
- `Session`: The trading session (Asian, London, NY, Sydney) when the trade was opened
- `Spread`: The spread at the moment of execution
- `SL_Distance` & `TP_Distance`: Pip/Point distance of targets
- `Outcome`: "Win", "Loss", or "BreakEven"
- `Profit`: The net monetary profit, including swaps and commissions.

*Note: The logging system is highly resilient and will reconstruct closed trade history directly from the broker's deal records if the terminal is restarted mid-trade.*

### 5. Advanced Trade Management
- **Automatic Lot Sizing:** Automatically calculates lot size based on a fixed risk percentage of account equity and the distance to the SL.
- **Automatic SL/TP:** Calculates SL strictly based on the extreme (High/Low) of the 3-candle pattern, and projects TP using a user-defined Risk:Reward ratio.

### 6. On-Chart Dashboard
An unobtrusive dashboard displays:
- Symbol details (Spread, Ask/Bid)
- EA Status (Magic Number, Risk %)
- Live Trade Status (Active Buy/Sell flags)

---

## Setup & Installation

1. Place `ThreeBlackCrowsEA.mq5` into your MetaTrader 5 `MQL5\Experts\` directory.
2. Open MetaEditor and click **Compile** (F7).
3. Open your MT5 Terminal, navigate to the **Navigator** panel under **Expert Advisors**.
4. Drag and drop the EA onto any chart.
5. Make sure **Allow Algo Trading** is checked in the EA settings and MT5 toolbar.

---

## Inputs & Parameters

- `EnableBuy`: Allow the EA to take Three White Soldier setups (Default: `true`).
- `EnableSell`: Allow the EA to take Three Black Crows setups (Default: `true`).
- `VirtualSLTP`: Hides the hard Stop Loss and Take Profit from the broker, managing them internally. Crucial for Trade Copiers to prevent "Order Frozen" (10029) errors on inverse trades (Default: `true`).
- `EnableNewsFilter`: Automatically pauses trading before and after High Impact (Red Folder) news using MT5's built-in Economic Calendar (Default: `true`).
- `CloseTradesBeforeNews`: Automatically closes all open positions exactly when the `MinutesBeforeNews` window begins (Default: `true`).
- `MinutesBeforeNews`: Minutes to pause before a high impact news event (Default: `15`).
- `MinutesAfterNews`: Minutes to pause after a high impact news event (Default: `15`).
- `RiskUSD`: Fixed dollar amount to risk per trade (Default: `$100.0`).
- `RiskReward`: Multiplier for Take Profit distance based on the calculated Stop Loss distance (Default: `2.0`).
- `SL_Buffer_Points`: The Stop Loss buffer in Points. Scales perfectly to all symbols (Forex, Gold, Indexes). For example, 50 points on EURUSD = 5 pips. 50 points on XAUUSD (2 decimals) = $0.50 (Default: `50`).
- `MaxSpread`: Maximum allowable spread (in points) to execute a trade.
- `TradeTimeframe`: Choose a specific timeframe for the EA to analyze, or use `PERIOD_CURRENT` to run on the chart's active timeframe.
- `MagicNumber`: A unique ID for the EA's trades, allowing it to co-exist with other bots.

---

## Log Retrieval
To view your exported trade data:
1. In MetaTrader 5, go to **File -> Open Data Folder**.
2. Navigate to `MQL5\Files`.
3. Open `BlackCrows_Trades.csv` using Excel or Google Sheets.

---

## FX Blue Trade Copier Settings (Inverse Copying Setup)

When copying trades from your Master account to an Inverse account using the **FX Blue Trade Copier**, the Bid/Ask spread difference will naturally cause entry price differences. To prevent the Receiver from generating pending orders (which get rejected by the broker with MT5 error `10006`), make sure to configure the **FX Blue - TradeCopy Receiver** input settings as follows:

### Recommended Setup (Direct Market Execution)
This ensures trades are copied immediately at the current market price without placing rejected limit orders.

| Parameter | Recommended Value | Description |
| :--- | :--- | :--- |
| **`InvertTrades`** | `true` | Enables inverse copying (Master Buy -> Receiver Sell, Master Sell -> Receiver Buy). |
| **`TradeAllOrdersAtMarket`** | `true` | **CRITICAL:** Forces the Receiver to execute entries as market orders immediately, ignoring price deviations and avoiding rejected limit orders. |

### Alternative Setup (With Slippage Protection)
Use this if you want to block trades if the price has slipped too much, but note that it may miss some trades if the spread/slippage exceeds the threshold.

| Parameter | Value | Description |
| :--- | :--- | :--- |
| **`TradeAllOrdersAtMarket`** | `false` | Enables slippage checking. |
| **`PlaceLimitOrderIfSlipped`** | `false` | **CRITICAL:** Prevents the copier from placing limit orders (like `Sell-limit` or `Buy-limit`) which get rejected with Error `10006`. |
| **`AllowSlippagePips`** | `15.0` to `20.0` | Higher value to account for the spread difference on Gold (XAUUSD) when flipping directions. |

### Common Errors Addressed
* **`MT5 error code #10006 (order rejected)` on `Sell-limit`/`Buy-limit`:** Occurs when `PlaceLimitOrderIfSlipped` is `true` and the limit order is placed too close to the current price (violating the broker's Stops Level).
* **`MT5 error code #10029 (order frozen on/by broker server)`:** Occurs when the Receiver tries to close an inversed trade exactly when the Master hits SL/TP, causing the Receiver price to be trapped inside the broker's Freeze Level. **Fix:** Ensure `VirtualSLTP = true` in the Master EA settings to hide the SL/TP and prevent the broker from freezing the trade.
* **`Unable to determine the position ID for ticket...`:** A downstream warning that occurs when the Master closes a trade, but the Receiver can't close it because the entry order was previously rejected or frozen.
