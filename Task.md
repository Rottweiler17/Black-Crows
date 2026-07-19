# ROLE

Act as a Senior MQL5 Quant Developer and Software Architect.

Build a production-grade MetaTrader 5 Expert Advisor using clean architecture, modular programming, and best coding practices.

The EA must be optimized for live trading, avoid duplicate calculations, handle terminal restarts safely, and compile without warnings or errors.

Do NOT simplify any requirement.

---

# PROJECT NAME

Three White Soldiers & Three Black Crows Professional EA

---

# OBJECTIVE

Develop a MetaTrader 5 Expert Advisor that trades only the following candlestick reversal patterns:

- Three White Soldiers → BUY
- Three Black Crows → SELL

Every trade must be completely independent.

No Grid.
No Martingale.
No Recovery.
No Averaging.
No Basket TP.
No Basket SL.

---

# INPUT PARAMETERS

```cpp
//==============================
// Risk Management
//==============================
input double RiskUSD = 100.0;

//==============================
// Risk Reward
//==============================
input double RiskReward = 2.0;

//==============================
// Stop Loss Buffer (Gold Price)
//==============================
input double SL_Buffer_USD = 0.50;

//==============================
// Trading Timeframe
//==============================
input ENUM_TIMEFRAMES TradeTimeframe = PERIOD_CURRENT;

//==============================
// Trading Mode
//==============================
enum TradeMode
{
   EVERY_SIGNAL = 0,
   ONE_TRADE_PER_SIDE = 1
};

input TradeMode Trade_Mode = EVERY_SIGNAL;

//==============================
// Enable Directions
//==============================
input bool EnableBuy = true;
input bool EnableSell = true;

//==============================
// Trade Settings
//==============================
input long MagicNumber = 123456;
input int Slippage = 10;
```

---

# STRATEGY

The EA trades ONLY the following candlestick patterns.

1. Three White Soldiers
2. Three Black Crows

No other strategy.

---

# BUY ENTRY

Detect a valid Three White Soldiers pattern.

Rules

- Three consecutive bullish candles.
- Each candle closes above the previous candle.
- Candle bodies must be meaningful (ignore doji/small body candles).
- Pattern becomes valid ONLY after the third candle has CLOSED.

Immediately after confirmation:

Open a BUY trade.

---

# SELL ENTRY

Detect a valid Three Black Crows pattern.

Rules

- Three consecutive bearish candles.
- Each candle closes below the previous candle.
- Candle bodies must be meaningful.
- Pattern becomes valid ONLY after the third candle has CLOSED.

Immediately open a SELL trade.

---

# ENTRY EXECUTION

The EA must use ONLY CLOSED candles.

Never evaluate unfinished candles.

Never repaint.

Never trade before candle close.

One signal per completed candle.

---

# STOP LOSS

## BUY

Find the Lowest Low among all three candles.

Formula

SL = Lowest Low of the pattern - SL_Buffer_USD

Example

Lowest Low = 3380.20

Buffer = 0.50

SL = 3379.70

---

## SELL

Find the Highest High among all three candles.

Formula

SL = Highest High of the pattern + SL_Buffer_USD

Example

Highest High = 3385.40

Buffer = 0.50

SL = 3385.90

---

# LOT SIZE CALCULATION

The user specifies a fixed dollar risk.

Example

RiskUSD = $100

The EA must automatically calculate the lot size using:

- Entry Price
- Stop Loss Price
- Tick Value
- Tick Size
- Contract Size

The actual monetary loss at Stop Loss must equal the specified RiskUSD.

Lot size must respect:

- Minimum Lot
- Maximum Lot
- Lot Step

Normalize lot size according to broker specifications.

---

# TAKE PROFIT

Take Profit is based on Risk : Reward.

Formula

TP Distance = SL Distance × RiskReward

BUY

TP = Entry + (SL Distance × RiskReward)

SELL

TP = Entry - (SL Distance × RiskReward)

---

# TRADING MODES

The EA must support two independent trading modes.

---

## MODE 1

EVERY_SIGNAL

Every valid signal must be traded.

Example

SELL

↓

SELL

↓

BUY

↓

BUY

↓

SELL

Every signal opens a new trade.

Unlimited independent positions.

Every trade must have:

Own Entry

Own SL

Own TP

Own Lot Size

Own Ticket

No interaction between trades.

---

## MODE 2

ONE_TRADE_PER_SIDE

Maximum

1 BUY

1 SELL

Example

SELL already open

↓

New SELL signal

↓

Ignore

BUY signal

↓

Allow BUY

Result

1 BUY

1 SELL

If BUY closes

Another BUY is allowed.

If SELL closes

Another SELL is allowed.

---

# TRADE MANAGEMENT

Every position is independent.

Do NOT

Average positions

Merge trades

Modify another trade

Use Basket TP

Use Basket SL

Use Recovery

Use Martingale

Use Grid

Use Trailing Stop

Use Break Even

Use Partial Close

Only manage the trade that belongs to its own ticket.

---

# EXECUTION ENGINE

Use the MQL5 CTrade class.

Before sending any order validate:

- Trading Allowed
- AutoTrading Enabled
- Market Open
- Margin Available
- Spread
- Freeze Level
- Stop Level
- Volume
- Valid Prices

Normalize all prices.

Normalize lot sizes.

Handle ECN brokers correctly.

Retry gracefully if temporary execution errors occur.

---

# NEW BAR DETECTION

Pattern detection must happen ONLY once per completed candle.

Never detect multiple times on the same bar.

Implement a robust IsNewBar() function.

---

# DUPLICATE SIGNAL PROTECTION

Never place duplicate trades from the same signal.

Store the processed candle time.

If MT5 restarts, the EA must continue safely without reopening already processed signals.

---

# MAGIC NUMBER

Manage ONLY trades belonging to this EA.

Ignore

Manual trades

Other Expert Advisors

Different Magic Numbers

---

# LOGGING

Create professional logging.

Print:

Pattern Detected

Trade Opened

Trade Rejected

Reason

Entry Price

Stop Loss

Take Profit

Lot Size

Risk Amount

Risk Reward

Trading Mode

Error Codes

---

# CODE STRUCTURE

Use a modular architecture.

Suggested functions

OnInit()

OnTick()

OnDeinit()

IsNewBar()

DetectThreeWhiteSoldiers()

DetectThreeBlackCrows()

CalculateStopLoss()

CalculateTakeProfit()

CalculateLotSize()

CanOpenTrade()

OpenBuy()

OpenSell()

ManageTrades()

LogMessage()

Use helper functions wherever possible.

Avoid duplicate logic.

---

# PERFORMANCE

Only evaluate the latest completed candles.

Never scan unnecessary history.

Avoid nested loops wherever possible.

Minimize CPU usage.

Suitable for running on multiple charts simultaneously.

---

# BROKER COMPATIBILITY

Support:

- MT5 Hedging Accounts
- MT5 Netting Accounts
- ECN Brokers
- Standard Brokers
- 3-digit Brokers
- 5-digit Brokers
- Raw Spread Accounts

---

# CHART DASHBOARD

Display an on-chart dashboard showing:

EA Name

Current Trading Mode

Risk USD

Risk Reward

Calculated Lot Size

Current Spread

Magic Number

Open BUY Count

Open SELL Count

Last Detected Pattern

Trading Status

---

# ORDER COMMENTS

BUY

ThreeWhiteSoldiers

SELL

ThreeBlackCrows

---

# ERROR HANDLING

Implement robust error handling.

Gracefully handle:

Invalid Stops

Off Quotes

Requotes

No Money

Trade Context Busy

Server Busy

Price Changed

Market Closed

Log every error with descriptive messages.

---

# CODING STANDARDS

Requirements:

- Strict MQL5 standards
- Clean Object-Oriented Design
- Professional variable naming
- Modular reusable functions
- Extensive comments
- No hardcoded values except defaults
- Easily extendable architecture
- Zero compiler warnings
- Zero runtime warnings
- Production-ready quality

---

# FINAL DELIVERABLE

Provide:

1. Complete `.mq5` source code.
2. Well-structured and fully commented implementation.
3. Zero compile warnings or errors.
4. Modular architecture.
5. Production-ready Expert Advisor suitable for live trading.
6. Follow every requirement exactly as specified without omitting or simplifying any feature.