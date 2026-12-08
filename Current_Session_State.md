# Current Session State & Session Resumption Guide
*Last Updated: July 28, 2026*

This document stores the exact state of our work, settings, data analysis, and discoveries so you can seamlessly continue in any new chat window tomorrow.

---

## 📌 Quick Resumption Instruction for Antigravity

When you start a new chat, simply send:
> *"Hey mate, let's continue where we left off. Read Current_Session_State.md, Strategy_Master_Document.md, and Full_Chat_Transcript.md"*

---

## 📊 Summary of Discoveries & Final Portfolio Sizing (July 28, 2026)

1. **Multi-Pair 10-Dataset Comprehensive Audit:**
   * Analyzed 18,000+ trades across AUDUSD, EURUSD, GBPUSD, USDCAD, and XAUUSD on 1M & 3M timeframes.
   * Proved that **`EVERY_SIGNAL` on 1M** is the absolute net-profit champion for both Forex and Gold!
   * **Forex 1M Net Profit (`EVERY_SIGNAL`):** **+$19,251.22 USD** on a $1,000 USD RAW ECN deposit.
   * **Gold 1M Net Profit (`EVERY_SIGNAL`):** **+$4,106.72 USD** on a 100,000 Cent ($1,000 USD) deposit.
   * **Total Combined Monthly Net Profit:** **+$23,357.94 USD IN HAND** from a $2,000 deposit (+1,167% return in 28 days!).

2. **`ONE_TRADE_PER_SIDE` vs `EVERY_SIGNAL` Audit:**
   * `ONE_TRADE_PER_SIDE` reduced trade volume by 74.6% and saved $8,700+ in commissions, yielding **+$5,492.40 USD** on Forex 1M.
   * `EVERY_SIGNAL` pays more in commissions ($13.4k), BUT generates **+$32,735.74 USD Gross Profit**, delivering **+$13,758.82 USD MORE NET CASH** into your account!

3. **Final Capital Allocation Matrix ($2,000 USD Deposit):**
   * **Forex RAW ECN USD Account ($1,000 USD):** $10 USD risk per trade, `LotSizeMultiplier = 1.0`, `InvertTrades = true`.
   * **Gold Cent Account (100,000 Cent / $1,000 USD):** 1,000 Cent ($10 USD) risk per trade, `LotSizeMultiplier = 0.01`, `InvertTrades = true`, `MaxLots = 5.0`.

7. **Master `RR 1.0` (1:1 Ratio) vs `RR 2.0` (1:2 Ratio) Full July Audit:**
   * Documented dedicated artifact: [RR1_vs_RR2_July_Comparison_Report.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/RR1_vs_RR2_July_Comparison_Report.md).
   * **Receiver Net Profit:** `RR 2.0` generates **+$410,672 USD** vs **+$165,928 USD** on `RR 1.0` (+147.5% increase / +2.47x higher net profit!).
   * **Inverse Win Rate:** `RR 2.0` delivers **71.32% WINS** vs **68.78% WINS** on `RR 1.0`.
   * **Commission Drag:** `RR 1.0` burns **$167,181 USD** in broker commissions due to 2x larger lot sizes, while `RR 2.0` burns only **$83,134 USD**.
   * **Verdict:** `RR 2.0` is the undisputed winner!
   * Updated [fx blue receiver preset.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Live%20data/fx%20blue%20receiver%20preset.set) (both in root and `Live data/` folder):
     * **`InvertTrades = true`** (Mean-reversion inverse execution).
     * **`LotSizeMultiplier = 0.01`** (Scales Demo $1,000 USD risk down to 1,000 Cents / $10 USD risk on Live Cent account, so 4.40 lots on Demo becomes 0.04 lots on Live Cent).
     * **`CentAccount = false`** (Fixes 100x lot multiplication so 0.02 -> 0.02 and 4.40 -> 4.40).
     * **`MaxLots = 5.0`** (Caps lot size on tight 1M candles so no Receiver trade loses > ~$1.6k-$2k).
     * **`Friday_TradingTimes = 00:00-18:00`** (Stops new entries at 18:00 broker time on Fridays to lock in weekly peak profits).
     * **`SL_Buffer_Points = 0`** (Master SL sits right at pattern extreme so Master fails faster and Receiver wins quicker).
     * **`CustomSymbolMappings = XAUUSD+=XAUUSD.pc,EURUSD+=EURUSD.pc,AUDUSD+=AUDUSD.pc`** (Maps Demo Master symbol `+` suffix to Live Cent Receiver `.pc` suffix).
     * **Magic Number Routing Rule:** Match `MagicNumber` on Master EA (e.g. `7002`), Sender (`7002`), and Receiver (`7002` or `0` for universal accept).

4. **Phase 2 Next Stage Roadmap & Optimization Plan:**
   * **Multi-Pair Portfolio Expansion:** Deploy EURUSD M3 (73.4% win rate) & AUDUSD M3 (65% Asian session dominance) alongside XAUUSD M3.
5. **2-Candle & 3-Candle Configurable Engine (August 2026):**
   * Added `input EnumCandleCount PatternCandleCount = CANDLE_COUNT_2;` into [ThreeBlackCrowsEA.mq5](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/ThreeBlackCrowsEA.mq5).
   * Supports both **2-Candle** (Two Soldiers / Two Crows) and **3-Candle** (Three Soldiers / Three Crows) momentum patterns.
   * Dynamically adapts price buffers, pattern validation, extreme SL point calculation, dashboard display, and CSV trade logs.
   * Successfully compiled with 0 errors and deployed binaries across all 6 MT5 terminals on the system.
6. **Built-In Opposite Trade Execution Feature (December 8, 2026):**
   * Replaced the two-step toggle (`InvertTrades` + `InverseMode`) with a single unified dropdown `input EnumExecutionMode ExecutionMode = EXEC_NORMAL;` (`Trade Execution Mode (Normal / Opposite)`) in [ThreeBlackCrowsEA.mq5](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/ThreeBlackCrowsEA.mq5) so selecting any Opposite mode activates inversion automatically without a separate `true/false` switch.
   * Supports 4 selectable options directly in the EA Inputs dropdown:
     0. `EXEC_NORMAL`: Normal (Signal Direction).
     1. `EXEC_INVERSE_EXACT_MIRROR`: Opposite — Exact FX Blue Mirror (`TP = 1R`, `SL = RiskReward * 1R`, Lot sized on `1R`).
     2. `EXEC_INVERSE_RISK_CAPPED`: Opposite — Mirror with `RiskUSD` capped on SL (`TP = 1R`, `SL = RiskReward * 1R`, Lot sized on actual `SL`).
     3. `EXEC_INVERSE_SYMMETRIC`: Opposite — Symmetric Flip (`SL = 1R`, `TP = RiskReward * 1R`, Lot sized on `1R`).
   * Updated chart dashboard (`lbl_ExecMode`, `lbl_LastPattern`, `RemoveDashboard` cleanup) and CSV logging (`INV_` prefix + actual executed RR).
   * Compiled with `0 errors, 0 warnings` and deployed `ThreeBlackCrowsEA.ex5` and `BlackCrows.ex5` across all 6 MT5 terminals.

---

## 📁 Key File Locations

* 📑 **Master Specification:** [Strategy_Master_Document.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Strategy_Master_Document.md)
* 💬 **Full Chat Log:** [Full_Chat_Transcript.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Full_Chat_Transcript.md)
* 📈 **1M Live Audit Report:** [Live_XAUUSD_1M_Performance_Audit.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Live_XAUUSD_1M_Performance_Audit.md)
* ⚙️ **Updated Receiver Preset:** [fx blue receiver preset.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Live%20data/fx%20blue%20receiver%20preset.set)
* ⚡ **1-Click Audit Executable:** `audit_weekly_performance.exe` (Standalone Windows Executable - Zero Python Required)
* 📊 **Weekly Audit Script:** [audit_weekly_performance.py](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/audit_weekly_performance.py)
* 🌐 **HTML Visual Dashboard:** [Trading_Analysis_Dashboard.html](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Trading_Analysis_Dashboard.html) (Interactive Visual Charts & Cards)
* 📈 **Weekly Audit Report:** [Weekly_Audit_Report.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Weekly_Audit_Report.md)
* 🛡️ **Capital Scaling Matrix:** [Capital_Scaling_Matrix.md](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Capital_Scaling_Matrix.md)
* ⚙️ **Compiled EA Binary:** `BlackCrows.ex5` (Compiled executable binary - Updated across all MT5 terminals)
* 💻 **MQL5 EA Source Code:** [ThreeBlackCrowsEA.mq5](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/ThreeBlackCrowsEA.mq5) (Includes 2-Candle / 3-Candle Engine, Custom Start/End Hours & Retention Auto-Scaling)
* 📑 **Multi-Pair Receiver Presets:**
  * [Receiver_EURUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_EURUSD_M3_RR2.0.set) (`CHANNEL_1`)
  * [Receiver_AUDUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_AUDUSD_M3_RR2.0.set) (`CHANNEL_2`)
  * [Receiver_XAUUSD_M3_RR2.0.set](file:///d:/Trading/Entry%20Model%20Bot/Black%20Crows/Receiver_XAUUSD_M3_RR2.0.set) (`CHANNEL_3`)

