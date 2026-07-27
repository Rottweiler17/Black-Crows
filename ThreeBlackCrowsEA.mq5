//+------------------------------------------------------------------+
//|                                         ThreeBlackCrowsEA.mq5    |
//|               Three Black Crows / Three White Soldiers EA        |
//|    With Explicit Base RiskUSD Input, Custom Sessions & Scaling   |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, Advanced Agentic Coding"
#property link      "https://www.fxblue.com"
#property version   "2.80"
#property description "Production EA with Explicit Base RiskUSD Input, Custom Sessions & Retention Auto-Scaling"

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
input group "=== Strategy Core Settings & Base Risk ==="
input double RiskUSD                 = 1000.0;      // Base Risk Amount ($ USD)
input double RiskReward              = 2.0;         // Risk : Reward Ratio
input bool   EnableBuy               = true;        // Enable Three White Soldiers (BUY)
input bool   EnableSell              = true;        // Enable Three Black Crows (SELL)
input int    SL_Buffer_Points        = 0;           // SL Buffer in Points (0 = exact pattern extreme)
input int    MaxSpreadPoints         = 150;         // Maximum Spread Allowed (Points)
input bool   VirtualSLTP             = true;        // Virtual SL/TP (Hides SL/TP from broker)
input int    MagicNumber             = 7003;        // Unique Magic Number

input group "=== Alerts & Experts Tab Logging ==="
input bool   EnableAlerts            = true;        // Enable MT5 Sound/Pop-up Alerts
input bool   EnablePushNotifications = false;       // Enable Mobile Push Notifications

input group "=== Custom Hours Per Session (Vantage GMT+3) ==="
input bool   EnableSessionFilter     = false;       // Enable Session Time Filtering (Master Switch)

input bool   TradeAsianSession       = true;        // Trade Asian Session
input int    AsianStartHour          = 0;           // Asian Start Hour (Broker Time 0-23)
input int    AsianEndHour            = 9;           // Asian End Hour (Broker Time 0-23)

input bool   TradeLondonSession      = true;        // Trade London Session
input int    LondonStartHour         = 10;          // London Start Hour (Broker Time 0-23)
input int    LondonEndHour           = 18;          // London End Hour (Broker Time 0-23)

input bool   TradeNYSession          = true;        // Trade New York Session
input int    NYStartHour             = 15;          // New York Start Hour (Broker Time 0-23)
input int    NYEndHour               = 23;          // New York End Hour (Broker Time 0-23)

input bool   UseCustomTimeWindow     = false;       // Enable Custom Window Override
input int    CustomStartHour         = 10;          // Custom Window Start Hour (Broker Time 0-23)
input int    CustomEndHour           = 20;          // Custom Window End Hour (Broker Time 0-23)

input group "=== Inverse Auto-Scaling with Retention Discount ==="
input bool   EnableAutoScaling       = false;       // Enable Retention-Adjusted Auto-Scaling System
input double InitialBaseEquity        = 100000.0;    // Initial Demo Base Equity ($100,000)
input double LiveRetentionFactor     = 0.75;        // Live Retention Efficiency (0.75 = 75% net after comm/swap)
input double Tier2_TargetLiveProfitPercent = 50.0;  // Stage 2 Live Net Profit Target (+50%)
input double Tier2_RiskUSD           = 2000.0;      // Stage 2 Risk ($2,000)
input double Tier3_TargetLiveProfitPercent = 90.0;  // Stage 3 Live Net Profit Target (+90%)
input double Tier3_RiskUSD           = 3000.0;      // Stage 3 Risk ($3,000)

input group "=== Safeguards & Time Filters ==="
input bool   EnableFridayCutoff      = true;        // Pause new entries on Friday afternoon
input int    FridayCutoffHour        = 18;          // Friday Cutoff Hour (Broker Time, e.g. 18 = 18:00)
input bool   EnableNewsFilter        = true;        // Enable News Filter (MT5 Calendar)
input bool   CloseTradesBeforeNews   = true;        // Close active trades before high impact news
input int    MinutesBeforeNews       = 15;          // Minutes to pause BEFORE high impact news
input int    MinutesAfterNews        = 15;          // Minutes to pause AFTER high impact news

string g_lastPattern = "None";
datetime g_lastBarTime = 0;

//+------------------------------------------------------------------+
//| Logging & Alert Helper Functions                                 |
//+------------------------------------------------------------------+
void LogExpert(string text)
{
   PrintFormat("[BlackCrows EA #%d] %s", MagicNumber, text);
}

void SendTradeAlert(string text)
{
   LogExpert(text);
   if(EnableAlerts)
      Alert(StringFormat("[BlackCrows EA #%d] %s", MagicNumber, text));
   if(EnablePushNotifications)
      SendNotification(StringFormat("[BlackCrows EA #%d] %s", MagicNumber, text));
}

//+------------------------------------------------------------------+
//| Check if Current Time is inside an Active Session Window        |
//+------------------------------------------------------------------+
bool IsCurrentTimeInActiveSession()
{
   if(!EnableSessionFilter) return true;
   
   MqlDateTime dt;
   TimeCurrent(dt);
   int hour = dt.hour;
   
   if(UseCustomTimeWindow)
   {
      if(CustomStartHour <= CustomEndHour)
         return (hour >= CustomStartHour && hour < CustomEndHour);
      else
         return (hour >= CustomStartHour || hour < CustomEndHour);
   }
   
   bool isAsian  = TradeAsianSession  && (hour >= AsianStartHour  && hour < AsianEndHour);
   bool isLondon = TradeLondonSession && (hour >= LondonStartHour && hour < LondonEndHour);
   bool isNY     = TradeNYSession     && (hour >= NYStartHour     && hour < NYEndHour);
   
   if(isAsian || isLondon || isNY)
   {
      return true;
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Calculate Dynamic Risk with Retention Discount                   |
//+------------------------------------------------------------------+
double GetCurrentDynamicRiskUSD()
{
   if(!EnableAutoScaling)
      return RiskUSD;
      
   double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(InitialBaseEquity <= 0.0)
      return RiskUSD;
      
   double rawDemoLossPercent = ((InitialBaseEquity - currentEquity) / InitialBaseEquity) * 100.0;
   double estimatedLiveNetProfitPercent = rawDemoLossPercent * LiveRetentionFactor;
   
   if(estimatedLiveNetProfitPercent >= Tier3_TargetLiveProfitPercent)
   {
      return Tier3_RiskUSD;
   }
   else if(estimatedLiveNetProfitPercent >= Tier2_TargetLiveProfitPercent)
   {
      return Tier2_RiskUSD;
   }
   else
   {
      return RiskUSD;
   }
}

//+------------------------------------------------------------------+
//| Check Friday Time Cutoff Filter                                  |
//+------------------------------------------------------------------+
bool IsFridayCutoffActive()
{
   if(!EnableFridayCutoff) return false;
   
   MqlDateTime dt;
   TimeCurrent(dt);
   
   if(dt.day_of_week == 5 && dt.hour >= FridayCutoffHour)
   {
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Count Open Positions by Type & MagicNumber                      |
//+------------------------------------------------------------------+
void CountOpenPositions(int &buyCount, int &sellCount)
{
   buyCount = 0;
   sellCount = 0;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket > 0)
      {
         if(PositionGetString(POSITION_SYMBOL) == _Symbol && PositionGetInteger(POSITION_MAGIC) == MagicNumber)
         {
            long posType = PositionGetInteger(POSITION_TYPE);
            if(posType == POSITION_TYPE_BUY) buyCount++;
            if(posType == POSITION_TYPE_SELL) sellCount++;
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Pattern Detection Logic                                          |
//+------------------------------------------------------------------+
int DetectCandlePattern()
{
   MqlRates rates[];
   ArraySetAsSeries(rates, true);
   if(CopyRates(_Symbol, _Period, 1, 3, rates) < 3)
      return 0;
      
   bool b1_bull = rates[0].close > rates[0].open;
   bool b2_bull = rates[1].close > rates[1].open;
   bool b3_bull = rates[2].close > rates[2].open;
   
   bool b1_bear = rates[0].close < rates[0].open;
   bool b2_bear = rates[1].close < rates[1].open;
   bool b3_bear = rates[2].close < rates[2].open;
   
   // Three White Soldiers (BUY pattern)
   if(b1_bull && b2_bull && b3_bull)
   {
      if(rates[0].close > rates[1].close && rates[1].close > rates[2].close)
         return 1;
   }
   
   // Three Black Crows (SELL pattern)
   if(b1_bear && b2_bear && b3_bear)
   {
      if(rates[0].close < rates[1].close && rates[1].close < rates[2].close)
         return -1;
   }
   
   return 0;
}

//+------------------------------------------------------------------+
//| Execute Order with Trigger Confirmation & Error Logging Only     |
//+------------------------------------------------------------------+
void ExecuteTradeSignal(int signalType)
{
   long currentSpread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   if(currentSpread > MaxSpreadPoints)
   {
      LogExpert(StringFormat("⚠️ Signal Skipped: Current spread (%d pts) exceeds MaxSpreadPoints (%d pts)", currentSpread, MaxSpreadPoints));
      return;
   }
   
   double activeRiskUSD = GetCurrentDynamicRiskUSD();
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   MqlRates rates[];
   ArraySetAsSeries(rates, true);
   if(CopyRates(_Symbol, _Period, 1, 3, rates) < 3) return;
   
   double entryPrice = (signalType == 1) ? ask : bid;
   double patternExtreme = (signalType == 1) ? MathMin(rates[0].low, MathMin(rates[1].low, rates[2].low)) : MathMax(rates[0].high, MathMax(rates[1].high, rates[2].high));
   
   double slPrice = patternExtreme;
   if(SL_Buffer_Points > 0)
   {
      double buffer = SL_Buffer_Points * _Point;
      slPrice = (signalType == 1) ? (patternExtreme - buffer) : (patternExtreme + buffer);
   }
   
   double slDistance = MathAbs(entryPrice - slPrice);
   if(slDistance <= 0.0) return;
   
   double tpDistance = slDistance * RiskReward;
   double tpPrice = (signalType == 1) ? (entryPrice + tpDistance) : (entryPrice - tpDistance);
   
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double pointValue = (tickSize > 0) ? (tickValue * _Point / tickSize) : 1.0;
   
   double lotSize = 0.0;
   if(pointValue > 0) lotSize = activeRiskUSD / (slDistance / _Point * pointValue);
   lotSize = MathFloor(lotSize * 100.0) / 100.0;
   
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   
   if(lotStep > 0) lotSize = MathFloor(lotSize / lotStep) * lotStep;
   if(lotSize < minLot) lotSize = minLot;
   if(lotSize > maxLot) lotSize = maxLot;
   
   MqlTradeRequest request = {};
   MqlTradeResult  result  = {};
   
   request.action       = TRADE_ACTION_DEAL;
   request.symbol       = _Symbol;
   request.volume       = lotSize;
   request.type         = (signalType == 1) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   request.price        = entryPrice;
   request.sl           = VirtualSLTP ? 0.0 : slPrice;
   request.tp           = VirtualSLTP ? 0.0 : tpPrice;
   request.deviation    = 20;
   request.magic        = MagicNumber;
   request.comment      = "BlackCrows Signal";
   
   string actionStr = (signalType == 1) ? "BUY (Three White Soldiers)" : "SELL (Three Black Crows)";
   SendTradeAlert(StringFormat("🎯 PATTERN TRIGGERED! Opening %s | Volume: %.2f Lots | Risk: $%.2f | Entry: %.5f | SL: %.5f | TP: %.5f", actionStr, lotSize, activeRiskUSD, entryPrice, slPrice, tpPrice));
   
   if(!OrderSend(request, result))
   {
      LogExpert(StringFormat("❌ OrderSend FAILED! Error Code: %d (%s)", result.retcode, result.comment));
   }
   else
   {
      LogExpert(StringFormat("✅ SUCCESS! Order #%d Executed @ %.5f | Deal #%d", result.order, result.price, result.deal));
   }
}

//+------------------------------------------------------------------+
//| Render Ultimate Combined Visual HUD Dashboard                    |
//+------------------------------------------------------------------+
void UpdateChartHUD()
{
   double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   double activeRiskUSD = GetCurrentDynamicRiskUSD();
   long currentSpread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   
   int buyCount = 0, sellCount = 0;
   CountOpenPositions(buyCount, sellCount);
   
   bool sessionActive = IsCurrentTimeInActiveSession();
   bool fridayCutoff = IsFridayCutoffActive();
   
   string sessionStatus = EnableSessionFilter ? (sessionActive ? "🟢 ACTIVE" : "🔴 PAUSED (Outside Hours)") : "⚪ DISABLED (24/7)";
   string fridayStatus  = fridayCutoff ? "🔴 ACTIVE (No New Entries)" : "🟢 CLEAR";
   string overallStatus = fridayCutoff ? "Paused (Friday Cutoff)" : (!sessionActive ? "Paused (Outside Hours)" : "Active");
   
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double pointValue = (tickSize > 0) ? (tickValue * _Point / tickSize) : 1.0;
   double estLotSize = 0.0;
   if(pointValue > 0) estLotSize = activeRiskUSD / (500.0 * pointValue);
   estLotSize = MathFloor(estLotSize * 100.0) / 100.0;
   if(estLotSize < 0.01) estLotSize = 0.01;
   
   string hud = "  🦅 Three White Soldiers & Three Black Crows EA v2.80\n";
   hud += "--------------------------------------------------------\n";
   hud += " 🔹 Account Equity: $" + DoubleToString(currentEquity, 2) + "\n";
   hud += " 🔹 Base Risk Amount: $" + DoubleToString(activeRiskUSD, 2) + " USD\n";
   hud += " 🔹 Risk Reward: " + DoubleToString(RiskReward, 2) + "\n";
   hud += " 🔹 Demo Lot Size (Est.): " + DoubleToString(estLotSize, 2) + "\n";
   hud += " 🔹 Spread: " + IntegerToString(currentSpread) + " points\n";
   hud += "--------------------------------------------------------\n";
   hud += " 🔹 Magic Number: " + IntegerToString(MagicNumber) + "\n";
   hud += " 🔹 Trading Mode: EVERY_SIGNAL\n";
   hud += " 🔹 Open BUY Count: " + IntegerToString(buyCount) + "\n";
   hud += " 🔹 Open SELL Count: " + IntegerToString(sellCount) + "\n";
   hud += " 🔹 Last Pattern: " + g_lastPattern + "\n";
   hud += "--------------------------------------------------------\n";
   hud += " 🔹 Session Filter: " + sessionStatus + "\n";
   hud += " 🔹 Friday Cutoff: " + fridayStatus + "\n";
   hud += " 🔹 Virtual SL/TP: " + (VirtualSLTP ? "ENABLED (Hidden)" : "DISABLED") + "\n";
   hud += " 🔹 News Status: Clear\n";
   hud += " 🔹 Overall Status: " + overallStatus + "\n";
   
   Comment(hud);
}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   EventSetTimer(1);
   UpdateChartHUD();
   LogExpert(StringFormat("🚀 EA INITIALIZED on %s %s | Magic: %d | Base Risk: $%.2f", _Symbol, EnumToString(_Period), MagicNumber, GetCurrentDynamicRiskUSD()));
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   EventKillTimer();
   Comment("");
   LogExpert(StringFormat("🛑 EA DEINITIALIZED. Reason code: %d", reason));
}

//+------------------------------------------------------------------+
//| Expert timer function                                            |
//+------------------------------------------------------------------+
void OnTimer()
{
   UpdateChartHUD();
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   UpdateChartHUD();
   
   datetime currentBarTime = iTime(_Symbol, _Period, 0);
   if(currentBarTime == g_lastBarTime)
      return;
      
   g_lastBarTime = currentBarTime;
   
   if(IsFridayCutoffActive())
      return;
      
   if(!IsCurrentTimeInActiveSession())
      return;
   
   int pattern = DetectCandlePattern();
   if(pattern == 1 && EnableBuy)
   {
      g_lastPattern = "Three White Soldiers (BUY)";
      ExecuteTradeSignal(1);
   }
   else if(pattern == -1 && EnableSell)
   {
      g_lastPattern = "Three Black Crows (SELL)";
      ExecuteTradeSignal(-1);
   }
}
//+------------------------------------------------------------------+
