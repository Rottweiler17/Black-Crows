# Recommended Pairs for Three Black Crows Inverse Strategy

*Document Date: July 22, 2026*  
*Author: Quant Research Team*

---

## 1. Executive Summary & Strategy Selection Criteria

The **Three Black Crows / Three White Soldiers** EA operates by identifying 3 consecutive directional candles on lower timeframes (M1, M3, M5). On short timeframes, these patterns frequently signal **buyer/seller exhaustion or institutional liquidity sweeps** (fake breakouts), which immediately reverse.

By running the EA on a Demo Master account and inverting all trades via FX Blue onto a Live Receiver account, you convert a strategy that naturally fails into a high-win-rate **Mean-Reversion Machine**.

### Key Criteria for Ideal Inverse Pairs:
1. **High Mean-Reversion Propensity:** Pairs that frequently fake out on lower timeframe breakouts and return to the mean.
2. **Tight Spreads (< 1.0 Pip):** High trade frequency requires low transaction costs so execution drag does not erode the edge.
3. **High Liquidity / Low Slippage:** Major FX pairs with deep order books during London & NY sessions.

---

## 2. Tier 1: Prime Candidates (Highest Recommended Priority)

### 🥇 1. GBPUSD (Cable)
* **Market Personality:** Highly aggressive liquidity sweeps above session highs and below session lows. 3-candle breakout patterns trap retail traders at extremes before violently snapping back into the range.
* **Expected Edge:** Very High
* **Average ECN Spread:** 0.2 – 0.5 pips
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **60** *(6 pips buffer to handle GBP volatility)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **123457**

---

### 🥇 2. USDCAD (The Loonie)
* **Market Personality:** Quantitatively recognized as one of the most mean-reverting currency pairs in existence. Over 80% of intraday price action is choppy and range-bound. 3-candle momentum pushes fail at a exceptionally high frequency.
* **Expected Edge:** High & Exceptionally Consistent
* **Average ECN Spread:** 0.3 – 0.6 pips
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **50** *(5 pips buffer)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **123458**

---

### 🥇 3. AUDUSD (Aussie)
* **Market Personality:** Exhibits smooth, highly structured range behavior during Asian and early European sessions. Short-term 3-candle momentum runs exhaust quickly and return to session VWAP.
* **Expected Edge:** High
* **Average ECN Spread:** 0.2 – 0.5 pips
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **40** *(4 pips buffer)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **123459**

---

## 3. Tier 2: Secondary High Win-Rate Crosses

### 🥈 4. EURGBP
* **Market Personality:** Ultra-range bound pair. Rarely trends strongly on M1-M5 without immediate retracements. 
* **Expected Edge:** High Inverse Win Rate (Lower trade frequency, higher trade quality).
* **Average ECN Spread:** 0.4 – 0.8 pips
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **30** *(3 pips buffer)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **123460**

---

### 🥈 5. EURJPY
* **Market Personality:** Excellent volatility during London/NY overlap. Fast 3-candle spikes trap breakout traders before reversing.
* **Expected Edge:** Moderate-High
* **Average ECN Spread:** 0.4 – 0.8 pips
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **60** *(6 pips buffer)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **123461**

---

## 4. Tier 3: Commodities (Special Handling Required)

### 🥉 6. XAUUSD (Gold)
* **Market Personality:** Extreme stop-hunting behavior. 3-candle momentum spikes frequently trap breakout traders. However, Gold moves in large point swings.
* **Expected Edge:** High Return, Higher Volatility
* **Average Spread:** 10 – 25 points (1.0 – 2.5 pips equivalent)
* **Recommended Settings:**
  * `TradeTimeframe`: **M3**
  * `SL_Buffer_Points`: **500** *($5.00 gold move / 50 pips equivalent)*
  * `RiskReward`: **1.0**
  * `MagicNumber`: **654321**
  * `Slippage`: **20**

---

## 5. Pairs to AVOID (Do Not Trade)

| Avoid Category | Pair Examples | Mathematical Rationale for Avoidance |
| :--- | :--- | :--- |
| **Exotic Pairs** | USDTRY, USDZAR, EURTRY, USDMXN | Wide spreads (5–20 pips) and low liquidity will create massive execution drag that destroys the inverse edge. |
| **High-Trend Crypto** | BTCUSD, ETHUSD, SOLUSD | Strong continuous momentum causes 3-candle breakouts to *keep* trending, causing the Master to win and Receiver to lose. |
| **Low-Liquidity Minor Crosses** | GBPNZD, EURAUD, CADCHF | Wider spreads (> 1.5 pips) reduce the net profit after commissions. |

---

## 6. Multi-Pair Deployment Checklist

When deploying multiple pairs simultaneously on your Master/Receiver setup, strictly observe the following rules:

1. **Unique Magic Numbers:** Every chart running the EA **MUST** have a unique `MagicNumber`. Never reuse the same Magic Number across two pairs.
2. **Virtual SL/TP Enabled:** Ensure `VirtualSLTP = true` is active on all instances so your broker does not freeze close orders.
3. **News Filter Active:** Keep `EnableNewsFilter = true` active to pause trading 15 minutes before Red Folder news on all pairs.
4. **FX Blue Receiver Settings:** Keep the Trade Copier settings fixed across all pairs:
   * `InvertTrades` = `true`
   * `UseRiskFactor` = `0.0`
   * `LotSizeMultiplier` = `1.0`
