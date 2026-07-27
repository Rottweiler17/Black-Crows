# FX Blue Receiver - Complete Setup Guide

*Last Updated: July 22, 2026*

This guide contains the exact settings required to run FX Blue Personal Trade Copier safely for the Three Black Crows Inverse Strategy, including single-pair and multi-terminal/multi-channel setups.

---

## 1. Core Order Management Settings (Inverting the Trade)

In the FX Blue Receiver EA properties, configure:

| Parameter | Setting | Rationale |
| :--- | :--- | :--- |
| **`InvertTrades`** | **`true`** | **CRITICAL:** Turns Master BUYs into Receiver SELLs, and Master SELLs into Receiver BUYs. |
| **`CustomSymbolMappings`** | `XAUUSD+=XAUUSD.pc,EURUSD+=EURUSD.pc,AUDUSD+=AUDUSD.pc` | Maps Master symbol suffix (`+`) to Receiver Cent account symbol suffix (`.pc`). |
| **`UseRiskFactor`** | **`0.0`** | Disables auto-risk scaling based on equity growth. |
| **`LotSizeMultiplier`** | **`1.0`** | **CRITICAL:** Forces a strict 1-to-1 exact lot size copy from Master to Receiver. |
| **`UseFixedLotSize`** | `0.0` | Ensures copier does not override EA's dynamic risk lot sizing. |
| **`EquityPerLot`** | `0.0` | Disabled. |
| **`BalancePerLot`** | `0.0` | Disabled. |

---

## 2. Multi-Terminal & Multi-Channel Routing (Zero Conflict Setup)

When running multiple Master Senders and Live Receivers on the same VPS, assign dedicated channel names so trades do not cross-talk or double copy:

### Multi-Pair Channel Matrix:

| Channel Name | Pair / EA | Sender Terminal | Receiver Terminal | Magic Number Filter |
| :--- | :--- | :--- | :--- | :--- |
| **`CHANNEL_1`** | EURUSD | Terminal 1 | Terminal 2 | `IncludeMagicNumbers = 123456` |
| **`CHANNEL_2`** | AUDUSD | Terminal 3 | Terminal 4 | `IncludeMagicNumbers = 123459` |
| **`CHANNEL_3`** | GOLD (XAUUSD) | Terminal 5 | Terminal 6 | `IncludeMagicNumbers = 654321` |

### Steps:
1. On **Sender EA #1**, set `Channel = CHANNEL_1`.
2. On **Receiver EA #1**, set `Channel = CHANNEL_1` and `IncludeMagicNumbers = 123456`.
3. On **Sender EA #2**, set `Channel = CHANNEL_2`.
4. On **Receiver EA #2**, set `Channel = CHANNEL_2` and `IncludeMagicNumbers = 123459`.

---

## 3. Recommended Receiver EA Safeguards

* **`MaxSlippagePips`** = **`2.0`** *(Prevents execution if broker slippage exceeds 2 pips during fast news spikes).*
* **`CheckMargin`** = **`true`** *(Prevents copier from attempting orders if free margin is too low).*

---

## 4. One (1) Demo Master to Multiple (2+) Live Receivers

FX Blue supports **1-to-Many broadcasting** natively. A single Demo Master Sender can broadcast signals to 2 or more Live Receiver accounts simultaneously:

1. **Master Demo Terminal:** Run 1 FX Blue Sender on e.g. `Channel = Shiva RR2.0 1M`.
2. **Live Receiver Terminal #1:** Attach FX Blue Receiver set to `Channel = Shiva RR2.0 1M`.
3. **Live Receiver Terminal #2:** Attach FX Blue Receiver set to `Channel = Shiva RR2.0 1M` (same channel!).

Both Live accounts will receive the signal at the exact same millisecond and execute inversed trades independently!

---

## 5. Cross-VPS Copying (Terminals on Different VPS Computers)

If your Live Receiver terminal is on a **different VPS or PC**, use the **FX Blue Internet Trade Copier** (free from FX Blue):

1. **FX Blue Account:** Register a free account on [fxblue.com](https://www.fxblue.com) (e.g. Username: `ShivaTrader`).
2. **VPS #1 (Demo Master):** Attach **FX Blue Internet Trade Copier - Transmitter**.
   * `Username` = `ShivaTrader`
   * `Password` = `YourPassword`
   * `Channel` = `Shiva_Gold`
3. **VPS #2 (Live Receiver):** Attach **FX Blue Internet Trade Copier - Receiver**.
   * `Username` = `ShivaTrader`
   * `Password` = `YourPassword`
   * `Channel` = `Shiva_Gold`
   * `InvertTrades` = `true`

> 💡 **Recommendation:** For 1M/3M Gold trading, keeping Sender and Receiver on the **SAME VPS** using Personal Copier (< 1 ms latency) is preferred. Use Internet Copier when multi-VPS deployment is required.
