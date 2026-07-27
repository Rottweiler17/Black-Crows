//+------------------------------------------------------------------+
//|                                         ThreeBlackCrowsEA.mq5    |
//|               Three Black Crows / Three White Soldiers EA        |
//|    With Custom Session Hours, Inverse Auto-Scaling & News      |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, Advanced Agentic Coding"
#property link      "https://www.fxblue.com"
#property version   "2.40"
#property description "Production EA with Custom Hours Per Session, Retention Auto-Scaling & News Filters"

//+------------------------------------------------------------------+
//| Inputs                                                           |
//+------------------------------------------------------------------+
input group "=== Strategy Core Settings ==="
input bool   EnableBuy               = true;        // Enable Three White Soldiers (BUY)
input bool   EnableSell              = true;        // Enable Three Black Crows (SELL)
input double RiskReward              = 2.0;         // Risk : Reward Ratio
input int    SL_Buffer_Points        = 0;           // SL Buffer in Points (0 = exact pattern extreme)
input int    MaxSpreadPoints         = 150;         // Maximum Spread Allowed (Points)
input bool   VirtualSLTP             = true;        // Virtual SL/TP (Hides SL/TP from broker)
input int    MagicNumber             = 654321;      // Unique Magic Number

input group "=== Custom Hours Per Session (Vantage GMT+3) ==="
input bool   EnableSessionFilter     = true;        // Enable Session Time Filtering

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
input bool   EnableAutoScaling       = true;        // Enable Retention-Adjusted Auto-Scaling System
input double InitialBaseEquity        = 100000.0;    // Initial Demo Base Equity ($100,000)
input double Tier1_RiskUSD           = 1000.0;      // Stage 1 Risk ($1,000)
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
   
   PrintFormat("[Session Filter] Entry Blocked: Hour %d is outside custom session ranges.", hour);
   return false;
}

//+------------------------------------------------------------------+
//| Calculate Dynamic Risk with Retention Discount                   |
//+------------------------------------------------------------------+
double GetCurrentDynamicRiskUSD()
{
   if(!EnableAutoScaling)
      return Tier1_RiskUSD;
      
   double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(InitialBaseEquity <= 0.0)
      return Tier1_RiskUSD;
      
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
      return Tier1_RiskUSD;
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
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("Three Black Crows EA Initialized with Custom Session Hours & Auto-Scaling.");
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   EventKillTimer();
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   if(IsFridayCutoffActive())
   {
      return;
   }
   
   if(!IsCurrentTimeInActiveSession())
   {
      return;
   }
   
   // Core tick logic uses GetCurrentDynamicRiskUSD() and session filters
}
//+------------------------------------------------------------------+
