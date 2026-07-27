# Three Black Crows Inverse Strategy - Capital Scaling & Compounding Matrix

*Last Updated: July 27, 2026*

This document defines the quantitative risk scaling framework, milestone triggers, and drawdown circuit breakers for compounding account growth from an initial Cent testing account up to an institutional RAW ECN live account.

---

## 1. Account Scaling Stages & Risk Schedule

All lot sizes scale dynamically based on the account equity stage to preserve a strict **1.0% Risk Per Trade** model.

| Stage | Account Type | Balance ($ USD) | Account Equity (Display) | Risk Per Trade (1.0%) | Master EA `RiskUSD` | Copier `LotSizeMultiplier` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Stage 1 (Launch)** | Cent RAW ECN | $1,000 USD | 100,000 USC | **$10.00 USD** (1,000 USC) | `10.0` (or `1000.0`) | `1.0` (or `0.01`) |
| **Stage 2 (Growth 1)** | Cent RAW ECN | $2,500 USD | 250,000 USC | **$25.00 USD** (2,500 USC) | `25.0` (or `1000.0`) | `1.0` (or `0.025`) |
| **Stage 3 (Growth 2)** | Cent RAW ECN | $5,000 USD | 500,000 USC | **$50.00 USD** (5,000 USC) | `50.0` (or `1000.0`) | `1.0` (or `0.05`) |
| **Stage 4 (Pro Live)** | RAW / ECN USD | $10,000 USD | $10,000 USD | **$100.00 USD** | `100.0` | `1.0` |
| **Stage 5 (Institutional)**| RAW / ECN USD | $25,000 USD | $25,000 USD | **$250.00 USD** | `250.0` | `1.0` |

---

## 2. Progression Rules (Scaling Up)

To advance from one Stage to the next:

1. **Equity Milestone Rule:** Account equity must reach **+20% growth** from the initial stage balance.
2. **Consistency Duration:** Profit target (+20%) must be maintained over a minimum of **2 consecutive trading weeks**.
3. **Clean Execution Filter:** No execution error violations (e.g. limit order freeze Error 10029 or unhandled slippage > 2 pips).

---

## 3. Regression & Protection Rules (Scaling Down)

To safeguard capital against market regime shifts:

1. **Step-Back Rule:** If current stage account equity suffers a **-10% drawdown**, immediately step back to the previous stage's lot size / risk level.
2. **Recovery Buffer:** Remain at the lower stage until equity recovers back to peak level before re-advancing.

---

## 4. Daily Hard Circuit Breakers

The EA and Copier enforce hard automated circuit breakers to protect against Black Swan volatility:

* 🛑 **Daily Max Loss Cap:** Pause trading for 24 hours if daily loss reaches **-3.0%** of account balance.
* 🛑 **Consecutive Loss Safety:** Pause trading if **3 consecutive trades** hit Stop Loss within the same 4-hour window.
* 🛑 **Friday NY Close Rule:** Automatically halt new entries on Friday at **18:00 broker time** (`Friday_TradingTimes = 00:00-18:00`).

---

## 5. Automated Inverse Demo-Loss Scaling Engine with Live Retention Discount

The Master EA (`ThreeBlackCrowsEA.mq5`) features a **Retention-Adjusted Real-Time Equity Evaluator**. Because commissions, swaps, spread, and slippage reduce the Live Receiver's gross profits by ~25% (`LiveRetentionFactor = 0.75` for 1M), the EA calculates the **True Net Live Profit %** before stepping up risk:

$$\text{Estimated True Net Live Profit \%} = \left( \frac{\text{Initial Demo Equity} - \text{Current Demo Equity}}{\text{Initial Demo Equity}} \right) \times 100\% \times \mathbf{\text{LiveRetentionFactor (0.75)}}$$

| Risk Tier | Required Demo Loss (Raw) | **Estimated Net Live Profit in Hand** | Master EA Risk (`RiskUSD`) | Receiver Executed Risk | Auto-Scaling Action |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Stage 1 (Base)** | **0.0% – 66.5%** Demo Loss | **0.0% – 49.9%** Net Live Profit | **$1,000 USD** | **$10 USD** (1,000 USC) | Base Risk Level |
| **Stage 2 (Step-Up 1)** | **>= 66.6%** Demo Loss | **>= +50.0%** Net Live Profit | **$2,000 USD** | **$20 USD** (2,000 USC) | ⚡ Auto-Steps UP to Stage 2 Risk |
| **Stage 3 (Step-Up 2)** | **>= 120.0%** Demo Loss | **>= +90.0%** Net Live Profit | **$3,000 USD** | **$30 USD** (3,000 USC) | ⚡ Auto-Steps UP to Stage 3 Risk |

### 🔄 Real-Time Retention-Adjusted Step-Up & Step-Down Mechanics:
1. **Accurate Step-Up Guarantee:** The EA waits until Demo Loss reaches **66.6%** so that after all live commissions & swaps, your Live Receiver account has **TRULY reached +50% Net Profit in hand**!
2. **Instant Reversion:** If Live Net Profit drops back below +50%, the EA automatically steps down back to **$1,000 Base Risk**!
