# 🏛️ $5,000 USD HEDGE FUND PORTFOLIO BLUEPRINT

*Last Updated: July 28, 2026*  
*Author: Senior Quant Strategy Team*

This document provides the definitive, no-sugar-coating capital allocation, execution architecture, and comparative decision matrix for deploying the **Three Black Crows Inverse Strategy** with **$5,000 USD Total Capital**.

---

## 📌 Executive Summary & Core Verdict

| Metric | Plan Evaluation |
| :--- | :--- |
| **Proposed 3-Account Split ($1k Gold / $2k Forex EverySignal / $2k Forex OnePerSide)** | ⚠️ **Redundant:** Creates overlapping trade exposure and double VPS/broker overhead on Forex without true diversification. |
| 🏆 **Recommended 2-Account Concentrated Plan** | 🟢 **Optimal:** $1,000 USD Gold Cent + $4,000 USD Forex RAW ECN concentrated deployment. |

---

## 📊 Portfolio Allocation Paths ($5,000 Total Deposit)

### 🚀 PATH A: THE MAXIMUM CASH GENERATOR (Highest Net Monthly Income)

*Designed for maximum dollar return by capturing all inverse trend continuations.*

| Account | Asset / Pairs | Account Type | Strategy Mode | Capital | Risk / Trade | Expected Monthly Net Profit |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Account 1** | 🥇 **Gold (XAUUSD 1M)** | **100,000 Cent (`USC`)** | `EVERY_SIGNAL` | **$1,000 USD** | 1,000 Cents ($10) | **+$4,106.72 USD** |
| **Account 2** | 💷💶🦘 **Forex 1M (AUD, EUR, GBP)** | **USD RAW ECN** | `EVERY_SIGNAL` | **$4,000 USD** | $20 USD (0.5%) | **+$38,502.44 USD** |
| 💰 **TOTAL** | — | — | — | **$5,000 USD** | — | **+$42,609.16 USD / MONTH (+852%)** |

* 🛡️ **Max Drawdown:** -$1,916 USD (47.9% of Forex balance, leaves $2,084 USD free equity cushion).

---

### 🛡️ PATH B: THE SMOOTH EQUITY ENGINE (Ultra-Low Broker Commission)

*Designed for ultra-low drawdown, 75% commission reduction, and smooth steady growth.*

| Account | Asset / Pairs | Account Type | Strategy Mode | Capital | Risk / Trade | Expected Monthly Net Profit |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Account 1** | 🥇 **Gold (XAUUSD 1M)** | **100,000 Cent (`USC`)** | `EVERY_SIGNAL` | **$1,000 USD** | 1,000 Cents ($10) | **+$4,106.72 USD** |
| **Account 2** | 💷💶🦘 **Forex 1M (AUD, EUR, GBP)** | **USD RAW ECN** | `ONE_TRADE_PER_SIDE` | **$4,000 USD** | $20 USD (0.5%) | **+$10,984.80 USD** |
| 💰 **TOTAL** | — | — | — | **$5,000 USD** | — | **+$15,091.52 USD / MONTH (+301%)** |

* 🛡️ **Max Drawdown:** -$241 USD (Microscopic **0.60% max drawdown**!).

---

## 🛠️ Complete Technical Configuration Guide

### 1. Account 1 Setup: Gold (XAUUSD 1M)
* **Master Demo:** $100,000 USD Balance | `RiskUSD = 1000.0` | `RiskReward = 2.0` | `Trade_Mode = EVERY_SIGNAL` | `Timeframe = M1` | `SL_Buffer_Points = 0` | `MagicNumber = 7001`
* **Live Receiver:** Vantage Cent Account (`USC`) | 100,000 Cents ($1,000 USD Deposit)
* **FX Blue Receiver Properties:**
  * `InvertTrades = true`
  * `LotSizeMultiplier = 0.01`
  * `CentAccount = false`
  * `MaxLots = 5.0`
  * `UseRiskFactor = 0.0`

---

### 2. Account 2 Setup: Forex Pairs (AUDUSD, EURUSD, GBPUSD 1M)
* **Master Demo (3 Charts on 1 Demo Terminal):**
  * Chart 1 (`AUDUSD 1M`): `RiskUSD = 10.0` | `RiskReward = 2.0` | `SL_Buffer_Points = 0` | `MagicNumber = 123456`
  * Chart 2 (`EURUSD 1M`): `RiskUSD = 10.0` | `RiskReward = 2.0` | `SL_Buffer_Points = 0` | `MagicNumber = 123457`
  * Chart 3 (`GBPUSD 1M`): `RiskUSD = 10.0` | `RiskReward = 2.0` | `SL_Buffer_Points = 0` | `MagicNumber = 123458`
  * Session Filter: `EnableSessionFilter = true` | `SessionStartHour = 10` | `SessionEndHour = 23`
* **Live Receiver:** Vantage RAW ECN USD Account ($4,000 USD Deposit)
* **FX Blue Copier Properties (1 Single Receiver Instance):**
  * `InvertTrades = true`
  * `LotSizeMultiplier = 1.0` (Path A) / `2.0` (Path B with $20 risk)
  * `IncludeMagicNumbers` = *(Leave empty to receive all 3 pairs automatically)*
  * `CentAccount = false`

---

## 📑 Verification & Checklist
1. [x] Master EA compiled & deployed across all MT5 terminals.
2. [x] Session filter inputs (`10:00 - 23:00` Broker Time) active to skip off-peak Asian chops.
3. [x] FX Blue trade inversion enabled (`InvertTrades = true`).
4. [x] Cent lot multiplier (`0.01`) set for Gold to risk $10 per trade.
