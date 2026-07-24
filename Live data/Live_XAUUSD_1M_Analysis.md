# Cumulative Inverse Strategy Analysis
### Analyzed 4 backtest files.
---
## 1. Core Cumulative Metrics
* **Total Trades Executed:** 1158 *(Wins: 12 / Losses: 1146)*
* **Inverse Win Rate:** 1.04 %
* **Gross Edge (Before Costs):** +$4186.9
* **Total Execution Drag:** -$35938.98
  * *(Commissions: -$30804.84 | Slippage Assumed: -$5134.14)*
* **TRUE NET PROFIT:** +$-31752.08
* **Maximum Overall Drawdown:** -$33976.97 (3.39 %)
* **Maximum Drawdown Duration (Recovery Time):** 1.8 days

## 2. Risk & Performance Ratios
* **Average Winning Trade:** +$520.24
* **Average Losing Trade:** -$33.15
* **Maximum Consecutive Wins:** 3
* **Maximum Consecutive Losses:** 629 *(Crucial for psychology)*

## 3. Advanced Quantitative Metrics
### Streak Distribution
| Streak Length | Win Streaks Count | Loss Streaks Count |
| :--- | :--- | :--- |
| **1 in a row** | 5 | 0 |
| **2 in a row** | 2 | 2 |
| **3 in a row** | 1 | 1 |
| **5 in a row** | 0 | 1 |
| **19 in a row** | 0 | 1 |
| **23 in a row** | 0 | 1 |
| **93 in a row** | 0 | 1 |
| **370 in a row** | 0 | 1 |
| **629 in a row** | 0 | 1 |

## 4. Slippage Sensitivity Analysis
* **Current Slippage Assumed:** 0.1 pips
* **BREAK-EVEN SLIPPAGE:** **-0.52 pips**
*If average slippage on the VPS exceeds -0.52 pips per trade, this strategy will begin losing money overall.*
* **Asian Session (00:00 - 08:00):** +$-9720.07
* **London Session (08:00 - 15:00):** +$-11109
* **New York Session (15:00 - 23:00):** +$-10923.01

## 6. Monthly Breakdown
| Month | Trades | Wins | Losses | Net Profit | Max Drawdown | Gross Edge | Execution Drag |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **2026-07** | 1158 | 12 | 1146 | +$-31752.08 | -$33976.97 (3.39 %) | +$4186.9 | -$35938.98 |

## 7. Yearly Breakdown
| Year | Trades | Wins | Losses | Net Profit | Max Drawdown | Gross Edge | Execution Drag |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **2026** | 1158 | 12 | 1146 | +$-31752.08 | -$33976.97 (3.39 %) | +$4186.9 | -$35938.98 |

## 8. Day of the Week Breakdown
* **Thursday:** +$-14930.22 (Max DD: 1.71 %)
* **Friday:** +$-16821.86 (Max DD: 1.71 %)
