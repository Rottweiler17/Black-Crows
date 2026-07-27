# Three Black Crows - Inverse Strategy Master Document
*Last Updated: July 22, 2026*

This document serves as the master specification, research archive, mathematical verification, and configuration guide for the **Three Black Crows / Three White Soldiers Inverse Strategy**.

---

## 1. The Core Strategy (The Inverse Edge)
The underlying concept relies on the fact that the **Three Black Crows / Three White Soldiers** pattern on low-timeframe Forex pairs (M1, M3, M5) frequently signals **exhaustion spikes or institutional liquidity sweeps** (fake breakouts) that immediately reverse.

By running the EA on a Demo account (Master) and using a local Trade Copier (FX Blue) to instantly **inverse** the trades onto a Live account (Receiver), you transform a mathematically proven losing strategy into a highly profitable **Mean-Reversion Machine**.

---

## 2. 10.5-Year Cumulative Backtest Proofs

### A. EURUSD 10.5-Year Cumulative Summary (2016 – 2026)
* **Total Trades Analyzed:** 143,667 Trades
* **Inverse Win Rate:** **57.33%**
* **Gross Profit Edge:** +$10,817,557.96
* **Total Execution Drag:** -$4,951,355.15 *($6/lot comm + 0.1 pip slippage)*
* **TRUE NET PROFIT:** **+$5,866,202.81**
* **Max Overall Drawdown:** -$101,400.67 (1.48%)
* **Max Drawdown Duration:** 284.6 Days (9.5 months)
* **Break-Even Slippage:** **0.97 Pips** *(10x safety buffer on VPS)*
* **Max Consecutive Losses:** 19 *(Happened once in 2018)*

### B. AUDUSD 2026 Half-Year Summary (Jan 2026 – July 2026)
* **Total Trades Analyzed:** 7,454 Trades
* **Inverse Win Rate:** **59.59%**
* **TRUE NET PROFIT:** **+$501,406.36** (+50.1% growth in 6.5 months)
* **Max Drawdown:** -$19,367.68 (1.29%)
* **Max Recovery Time:** **10 Days**
* **Asian Session Dominance:** **65% of profits** generated between 00:00 - 08:00 broker time.
* **Break-Even Slippage:** **1.42 Pips** *(14x safety buffer)*

### C. Multi-Pair July 2026 3-Week Verification (GBPUSD, USDCAD, AUDUSD)
* **Total Combined Trades:** 2,106 Trades
* **Combined Inverse Win Rate:** **60.45%**
* **Combined 3-Week Net Profit:** **+$85,335.32**

---

## 3. Account Type & Execution Cost Rules

### ⚠️ Mandate: RAW / ECN / Cent ECN Accounts ONLY
Never trade this strategy on a Standard "Zero Commission" Account.

| Account Type | Commission | Spread / Slippage | Total Drag Per Trade | Annual Impact (7,500 Trades) |
| :--- | :--- | :--- | :--- | :--- |
| **RAW / ECN / Cent ECN** | $6.00 per lot (0.6 pips) | 0.1 pips | **0.7 pips ($7/lot)** | **Keep +$500,000+ Net Profit** |
| **Standard Account** | $0.00 | 1.3 pips (13 points) | **1.3 pips ($13/lot)** | 🛑 **-$450,000 Extra Drag (Wipes out profit)** |

* **EURUSD Break-Even Limit:** 0.97 pips. Standard Account (1.3 pips) turns EURUSD into a losing bot.
* **AUDUSD Break-Even Limit:** 1.42 pips. Standard Account wipes out 90% of AUDUSD profit.

---

## 4. Preset & Input Configurations ($5.00 Risk on Cent Account)

> **Note on Cent Accounts:** $1.00 USD = 100 Cents. To risk **$5.00 USD**, set `RiskUSD = 500.0`.

### A. EURUSD Preset (Optimized for 73.41% Win Rate)
* **`RiskUSD`** = `500.0`
* **`RiskReward`** = **`2.0`** *(CRITICAL OPTIMIZATION: Pushes Receiver Win Rate to 73.41% with 46 wins in a row!)*
* **`SL_Buffer_Points`** = `0` *(ZERO buffer: Master SL sits right at pattern extreme, causing Master to fail faster and Receiver to win quicker)*
* **`TradeTimeframe`** = `M3`
* **`VirtualSLTP`** = `true` *(CRITICAL: Prevents broker order freeze Error 10029)*
* **`EnableNewsFilter`** = `true`
* **`CloseTradesBeforeNews`** = `true` (15 mins before/after)
* **`MagicNumber`** = `123456`

### B. GOLD (XAUUSD) Preset
* **`RiskUSD`** = `500.0`
* **`RiskReward`** = `2.0`
* **`SL_Buffer_Points`** = `0` *(ZERO buffer)*
* **`TradeTimeframe`** = `M3`
* **`VirtualSLTP`** = `true`
* **`EnableNewsFilter`** = `true`
* **`MagicNumber`** = `654321` *(MUST be different from EURUSD)*
* **`Slippage`** = `20`

---

## 5. Multi-Terminal & Multi-Channel VPS Architecture

When running multiple Master Senders and Live Receivers on the same VPS, configure **dedicated Channels** in FX Blue to eliminate cross-talk or double copying:

### Channel Setup Matrix (4-Terminal Setup):

| Terminal | Role | Symbol | FX Blue Channel | Magic Number | EA / Copier Settings |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Terminal 1** | Master Sender #1 | EURUSD | `CHANNEL_1` | `123456` | EA Active |
| **Terminal 2** | Live Receiver #1 | EURUSD | `CHANNEL_1` | `123456` | `InvertTrades=true`, `IncludeMagicNumbers=123456` |
| **Terminal 3** | Master Sender #2 | AUDUSD | `CHANNEL_2` | `123459` | EA Active |
| **Terminal 4** | Live Receiver #2 | AUDUSD | `CHANNEL_2` | `123459` | `InvertTrades=true`, `IncludeMagicNumbers=123459` |

### VPS Performance Optimization:
To run 4+ MT5 terminals without RAM/CPU lag:
1. Open MT5 -> **`Tools -> Options -> Charts`**.
2. Set **`Max bars in chart`** = **`5000`**.
3. Restart MT5 terminals (reduces memory usage by 50% per terminal).

---

---

## 6. Live Deployed Account Forward-Test Proofs (July 22–24, 2026)

### A. XAUUSD 1-Minute (1M) 2-Day Deployed Audit ($1,000 Risk/Trade)
* **Total Closed Positions:** 289 Trades
* **Master Demo Account (RR 2.0):** -$82,630.51 Loss (24.91% Win Rate)
* 🏆 **Live Receiver Account (RR 2.0):** **75.09% Win Rate** (217 Wins / 72 Losses)
* **Gross Edge:** +$43,439.83
* **Real Broker Fees Paid:** -$7,682.82 Commissions + -$3,612.87 Overnight Swaps
* 🔥 **TRUE NET PROFIT IN HAND:** **+$32,144.14** (73.9% Profit Retention)
* **Max Drawdown:** **1.48%** ($15,622.06)

### B. XAUUSD 3-Minute (3M) 2-Day Deployed Audit ($1,000 Risk/Trade)
* **Live Receiver RR 1.0 (1:1 Ratio):**
  * Gross Profit: +$6,748.36
  * Broker Fees: -$1,610.22 Commission + -$482.90 Swap
  * **TRUE NET PROFIT:** **+$4,655.24** (69.0% Profit Retention)
* 🏆 **Live Receiver RR 2.0 (1:2 Ratio - Highest Efficiency):**
  * Gross Profit: +$18,649.75
  * Broker Fees: -$1,609.98 Commission + -$610.50 Swap
  * 🔥 **TRUE NET PROFIT:** **+$16,429.27** (**88.1% Profit Retention!**)

> **Key Discovery (1M vs 3M):** 3M generates 80% lower commission drag than 1M ($1,610 comm vs $7,682 comm), allowing you to keep **88.1 cents of every dollar earned**!

---

## 7. FX Blue Trade Copier Core Settings & Risk Safeguards

On all Live Receiver instances, configure:

| Parameter | Recommended Setting | Purpose / Safeguard |
| :--- | :--- | :--- |
| **`InvertTrades`** | **`true`** | **CRITICAL:** Turns Master BUYs into Receiver SELLs, and Master SELLs into Receiver BUYs. |
| **`MaxLots`** | **`5.0`** | **CRITICAL SAFEGUARD:** Caps lot size to prevent oversized $3.5k+ loss spikes on tight 1M candles. |
| **`Friday_TradingTimes`** | **`00:00-18:00`** | **PROTECTION RULE:** Pauses new entries at 18:00 broker time on Fridays to lock in weekly peak profits before NY market close. |
| **`CustomSymbolMappings`** | `XAUUSD+=XAUUSD.pc,EURUSD+=EURUSD.pc,AUDUSD+=AUDUSD.pc` | **SYMBOL MAPPING:** Maps Demo Master symbol suffix (`+`) to Live Cent Receiver symbol suffix (`.pc`). |
| **`TradeAllOrdersAtMarket`** | **`true`** | Forces market execution, preventing MT5 limit order rejection Error 10006. |
| **`LotSizeMultiplier`** | **`1.0`** | Forces strict 1-to-1 exact lot size copying. |
| **`UseFixedLotSize`** | `0.0` | Ensures copier does not override EA's dynamic risk lot sizing. |
| **`UseRiskFactor`** | `0.0` | Disabled. |
| **`AllowSlippagePips`** | `2.0` | Prevents execution if broker slippage exceeds 2 pips during high impact news. |

---

## 8. Multi-Pair Deployment Suite & Phase 2 Infrastructure

* 📑 **Master & Receiver Presets:**
  * [Master_EURUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Master_EURUSD_M3_RR2.0.set) | [Receiver_EURUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_EURUSD_M3_RR2.0.set) (`CHANNEL_1`)
  * [Master_AUDUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Master_AUDUSD_M3_RR2.0.set) | [Receiver_AUDUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_AUDUSD_M3_RR2.0.set) (`CHANNEL_2`)
  * [Master_XAUUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Master_XAUUSD_M3_RR2.0.set) | [Receiver_XAUUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_XAUUSD_M3_RR2.0.set) (`CHANNEL_3`)
* 📊 **Automated Performance Audit Script:** [audit_weekly_performance.py](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/audit_weekly_performance.py)
* 📈 **Weekly Audit Report Output:** [Weekly_Audit_Report.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Weekly_Audit_Report.md)
* 🛡️ **Capital Scaling & Risk Framework:** [Capital_Scaling_Matrix.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Capital_Scaling_Matrix.md)

---

## 9. Session-Based Entry Controls (Vantage Markets GMT+3 Clock)

The Master EA features session time window controls aligned to your broker's **GMT+3 (EET)** server clock:

| Trading Session | Global Time (UTC) | **Vantage Broker Server Time (GMT+3)** | Pair Allocation Strategy |
| :--- | :--- | :--- | :--- |
| 🌏 **Asian Session** | 21:00 - 06:00 UTC | **00:00 - 09:00 Broker Time** | **AUDUSD M3** (Range-bound mean-reversion dominance) |
| 🇬🇧 **London Session** | 07:00 - 15:00 UTC | **10:00 - 18:00 Broker Time** | **EURUSD M3**, **AUDUSD M3**, **XAUUSD M3** |
| 🇺🇸 **New York Session** | 12:00 - 20:00 UTC | **15:00 - 23:00 Broker Time** | **EURUSD M3**, **XAUUSD M3** |
| 🔥 **London/NY Overlap** | 12:00 - 15:00 UTC | **15:00 - 18:00 Broker Time** | **XAUUSD M3** (`CustomStartHour=10`, `CustomEndHour=20`) |



