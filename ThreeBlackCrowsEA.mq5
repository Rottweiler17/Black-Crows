//+------------------------------------------------------------------+
//|                                            ThreeBlackCrowsEA.mq5 |
//|                                      Copyright 2024, Quant Dev   |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Quant Dev"
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\SymbolInfo.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\AccountInfo.mqh>

//==============================
// Trading Mode Enum
//==============================
enum TradeMode
{
   EVERY_SIGNAL = 0,
   ONE_TRADE_PER_SIDE = 1
};

//==============================
// Pattern Candle Count Enum
//==============================
enum EnumCandleCount
{
   CANDLE_COUNT_2 = 2,  // 2 Candles (Two Soldiers / Two Crows)
   CANDLE_COUNT_3 = 3   // 3 Candles (Three Soldiers / Three Crows)
};

//==============================
// Trade Execution Mode Enum
//==============================
enum EnumExecutionMode
{
   EXEC_NORMAL = 0,               // Normal (Signal Direction)
   EXEC_INVERSE_EXACT_MIRROR = 1, // Opposite: Exact FX Blue Mirror (TP=1R, SL=RR*1R, Lot on 1R)
   EXEC_INVERSE_RISK_CAPPED = 2,  // Opposite: RiskUSD Capped on SL (TP=1R, SL=RR*1R, Lot on SL)
   EXEC_INVERSE_SYMMETRIC = 3     // Opposite: Symmetric Flip (SL=1R, TP=RR*1R, Lot on 1R)
};

//==============================
// Risk Management Inputs
//==============================
input double RiskUSD = 100.0;             // Risk per Trade (USD)
input double RiskReward = 2.0;            // Risk : Reward Ratio
input int SL_Buffer_Points = 0;           // SL Buffer (Points)

//==============================
// Trading Inputs
//==============================
input ENUM_TIMEFRAMES TradeTimeframe = PERIOD_CURRENT; // Trading Timeframe
input EnumCandleCount PatternCandleCount = CANDLE_COUNT_2; // Pattern Candle Count (2 or 3 Candles)
input TradeMode Trade_Mode = EVERY_SIGNAL;             // Trading Mode
input bool RestrictOneTradeAtATime = false;            // Restrict Max 1 Active Position (All Sides)
input bool EnableBuy = true;                           // Enable BUY Signals
input bool EnableSell = true;                          // Enable SELL Signals
input EnumExecutionMode ExecutionMode = EXEC_NORMAL;   // Trade Execution Mode (Normal / Opposite)
input bool VirtualSLTP = true;                         // Use Virtual SL/TP (Fix Copier Freeze)
//==============================
// News Filter Inputs
//==============================
input bool EnableNewsFilter = true;        // Enable High Impact News Filter
input bool CloseTradesBeforeNews = true;   // Close open trades before news
input int MinutesBeforeNews = 15;          // Pause before news (minutes)
input int MinutesAfterNews = 15;           // Pause after news (minutes)

//==============================
// Session Filter Inputs
//==============================
input bool EnableSessionFilter = false;    // Enable Session Time Filter
input int SessionStartHour = 10;           // Session Start Hour (0-23 Broker Time)
input int SessionEndHour = 23;             // Session End Hour (0-23 Broker Time)

//==============================
// Trade Settings
//==============================
input long MagicNumber = 123456;          // Magic Number
input int Slippage = 10;                  // Slippage (points)

//--- Objects
CTrade         trade;
CSymbolInfo    symInfo;
CPositionInfo  posInfo;
CAccountInfo   accInfo;

//--- CSV Logging Struct
struct TradeLogData
{
   ulong  ticket;
   string pattern;
   double entryPrice;
   datetime entryTime;
   double rr;
   string session;
   int    spread;
   double slDistance;
   double tpDistance;
};
TradeLogData activeTrades[];

//--- Global Variables
datetime       lastProcessedBarTime = 0;
string         gvarName = "";
datetime       lastHistoryCheckTime = 0;
string         gvarHistory = "";
bool           wait_for_bullish = false;
bool           wait_for_bearish = false;
string         gvarWaitBullish = "";
string         gvarWaitBearish = "";

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   symInfo.Name(_Symbol);
   symInfo.Refresh();

   trade.SetExpertMagicNumber(MagicNumber);
   trade.SetDeviationInPoints(Slippage);
   
   // Handle FOK vs IOC filling modes depending on broker
   if(symInfo.TradeExecution() == SYMBOL_TRADE_EXECUTION_EXCHANGE || 
      symInfo.TradeExecution() == SYMBOL_TRADE_EXECUTION_MARKET)
     {
      trade.SetTypeFilling(ORDER_FILLING_IOC);
     }
   else
     {
      trade.SetTypeFilling(ORDER_FILLING_FOK);
     }

   ENUM_TIMEFRAMES timeframe = (TradeTimeframe == PERIOD_CURRENT) ? _Period : TradeTimeframe;
   
   // Unique Global Variable Name to persist processed time across restarts
   gvarName = "LastSignal_" + _Symbol + "_" + IntegerToString(timeframe) + "_" + IntegerToString(MagicNumber);
   gvarHistory = "LastHist_" + _Symbol + "_" + IntegerToString(MagicNumber);
   gvarWaitBullish = "WaitBullish_" + _Symbol + "_" + IntegerToString(timeframe) + "_" + IntegerToString(MagicNumber);
   gvarWaitBearish = "WaitBearish_" + _Symbol + "_" + IntegerToString(timeframe) + "_" + IntegerToString(MagicNumber);

   if(GlobalVariableCheck(gvarWaitBullish))
      wait_for_bullish = (bool)GlobalVariableGet(gvarWaitBullish);
   if(GlobalVariableCheck(gvarWaitBearish))
      wait_for_bearish = (bool)GlobalVariableGet(gvarWaitBearish);

   if(GlobalVariableCheck(gvarName))
     {
      lastProcessedBarTime = (datetime)GlobalVariableGet(gvarName);
      Print("Loaded last processed bar time from GlobalVariable: ", TimeToString(lastProcessedBarTime));
     }
     
   if(GlobalVariableCheck(gvarHistory))
     {
      lastHistoryCheckTime = (datetime)GlobalVariableGet(gvarHistory);
     }
   else
     {
      lastHistoryCheckTime = TimeCurrent();
     }

   CreateDashboard();
   
   // Clean up any old trade drawings
   ObjectsDeleteAll(0, "Trade_");

   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   RemoveDashboard();
  }

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   // Update Dashboard every tick
   UpdateDashboard();
   
   if(EnableNewsFilter && CloseTradesBeforeNews && IsNewsTime())
     {
      CloseAllPositions();
     }
   
   ManageVirtualSLTP();
   
   CheckClosedTrades();
   
   if(!symInfo.RefreshRates())
      return;

   // Ensure we only process logic exactly once per new closed bar
   if(IsNewBar())
     {
      ProcessSignals();
     }
  }

//+------------------------------------------------------------------+
//| Manage Virtual SL and TP                                         |
//+------------------------------------------------------------------+
void ManageVirtualSLTP()
  {
   if(!VirtualSLTP) return;
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket > 0 && PositionGetInteger(POSITION_MAGIC) == MagicNumber && PositionGetString(POSITION_SYMBOL) == _Symbol)
        {
         long posId = PositionGetInteger(POSITION_IDENTIFIER);
         string vslName = "VSL_" + IntegerToString(posId);
         string vtpName = "VTP_" + IntegerToString(posId);
         
         if(GlobalVariableCheck(vslName) && GlobalVariableCheck(vtpName))
           {
            double vsl = GlobalVariableGet(vslName);
            double vtp = GlobalVariableGet(vtpName);
            
            double currentPrice = 0;
            long type = PositionGetInteger(POSITION_TYPE);
            if(type == POSITION_TYPE_BUY)
              {
               currentPrice = symInfo.Bid();
               if((vsl > 0 && currentPrice <= vsl) || (vtp > 0 && currentPrice >= vtp))
                 {
                  if(trade.PositionClose(ticket))
                    {
                     GlobalVariableDel(vslName);
                     GlobalVariableDel(vtpName);
                    }
                 }
              }
            else if(type == POSITION_TYPE_SELL)
              {
               currentPrice = symInfo.Ask();
               if((vsl > 0 && currentPrice >= vsl) || (vtp > 0 && currentPrice <= vtp))
                 {
                  if(trade.PositionClose(ticket))
                    {
                     GlobalVariableDel(vslName);
                     GlobalVariableDel(vtpName);
                    }
                 }
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Close all open positions managed by this EA                      |
//+------------------------------------------------------------------+
void CloseAllPositions()
  {
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket > 0 && PositionGetInteger(POSITION_MAGIC) == MagicNumber && PositionGetString(POSITION_SYMBOL) == _Symbol)
        {
         if(trade.PositionClose(ticket))
           {
            Print("Closed position ", ticket, " due to High Impact News Filter.");
            long posId = PositionGetInteger(POSITION_IDENTIFIER);
            GlobalVariableDel("VSL_" + IntegerToString(posId));
            GlobalVariableDel("VTP_" + IntegerToString(posId));
           }
        }
     }
  }


//+------------------------------------------------------------------+
//| Checks for a new bar                                             |
//+------------------------------------------------------------------+
bool IsNewBar()
  {
   static datetime lastBarTime = 0;
   ENUM_TIMEFRAMES timeframe = (TradeTimeframe == PERIOD_CURRENT) ? _Period : TradeTimeframe;
   
   datetime currentBarTime = (datetime)SeriesInfoInteger(_Symbol, timeframe, SERIES_LASTBAR_DATE);
   if(currentBarTime == 0) return false;
   
   if(lastBarTime != currentBarTime)
     {
      lastBarTime = currentBarTime;
      return true;
     }
     
   return false;
  }

//+------------------------------------------------------------------+
//| Check for high impact news                                       |
//+------------------------------------------------------------------+
bool IsNewsTime()
  {
   if(!EnableNewsFilter) return false;
   
   static datetime lastCheck = 0;
   static bool isNews = false;
   
   // Check only once per minute to save CPU
   if(TimeCurrent() - lastCheck < 60) return isNews;
   
   lastCheck = TimeCurrent();
   isNews = false;
   
   datetime now = TimeCurrent();
   datetime from = now - (MinutesAfterNews * 60);
   datetime to = now + (MinutesBeforeNews * 60);
   
   string baseCurr = StringSubstr(_Symbol, 0, 3);
   string quoteCurr = StringSubstr(_Symbol, 3, 3);
   
   MqlCalendarValue values[];
   
   // Check Base Currency
   if(CalendarValueHistory(values, from, to, NULL, baseCurr))
     {
      for(int i = 0; i < ArraySize(values); i++)
        {
         MqlCalendarEvent ev;
         if(CalendarEventById(values[i].event_id, ev))
           {
            if(ev.importance == CALENDAR_IMPORTANCE_HIGH) 
              {
               isNews = true;
               return true;
              }
           }
        }
     }
     
   // Check Quote Currency
   if(CalendarValueHistory(values, from, to, NULL, quoteCurr))
     {
      for(int i = 0; i < ArraySize(values); i++)
        {
         MqlCalendarEvent ev;
         if(CalendarEventById(values[i].event_id, ev))
           {
            if(ev.importance == CALENDAR_IMPORTANCE_HIGH)
              {
               isNews = true;
               return true;
              }
           }
        }
     }
     
   return false;
  }

//+------------------------------------------------------------------+
//| Process trading signals on candle close                          |
//+------------------------------------------------------------------+
void ProcessSignals()
  {
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || !AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))
      return;

   ENUM_TIMEFRAMES timeframe = (TradeTimeframe == PERIOD_CURRENT) ? _Period : TradeTimeframe;
   datetime currentBarTime = (datetime)SeriesInfoInteger(_Symbol, timeframe, SERIES_LASTBAR_DATE);

   // Protect against duplicate trades on the same bar
   if(currentBarTime <= lastProcessedBarTime)
      return;
      
   // Skip trading if within High Impact News Window
   if(EnableNewsFilter && IsNewsTime())
      return;

   // Skip trading if outside configured Session Hours
   if(EnableSessionFilter)
     {
      MqlDateTime dt;
      TimeToStruct(TimeCurrent(), dt);
      if(dt.hour < SessionStartHour || dt.hour >= SessionEndHour)
         return;
     }

   int candleCount = (int)PatternCandleCount;
   if(candleCount < 2) candleCount = 2;

   double open[], high[], low[], close[];
   ArrayResize(open, candleCount);
   ArrayResize(high, candleCount);
   ArrayResize(low, candleCount);
   ArrayResize(close, candleCount);
   
   // Array is populated oldest to newest: open[0] is oldest, open[candleCount-1] is newest CLOSED bar
   if(CopyOpen(_Symbol, timeframe, 1, candleCount, open) < candleCount ||
      CopyHigh(_Symbol, timeframe, 1, candleCount, high) < candleCount ||
      CopyLow(_Symbol, timeframe, 1, candleCount, low) < candleCount ||
      CopyClose(_Symbol, timeframe, 1, candleCount, close) < candleCount)
     {
      Print("Failed to copy price data");
      return;
     }

   int newestIdx = candleCount - 1;

   // Reset opposite candle wait flags based on the most recently closed candle
   if(close[newestIdx] > open[newestIdx])
     {
      if(wait_for_bullish)
        {
         wait_for_bullish = false;
         GlobalVariableSet(gvarWaitBullish, 0);
        }
     }
   else if(close[newestIdx] < open[newestIdx])
     {
      if(wait_for_bearish)
        {
         wait_for_bearish = false;
         GlobalVariableSet(gvarWaitBearish, 0);
        }
     }

   string buyPatternName = (candleCount == 2) ? "TwoWhiteSoldiers" : "ThreeWhiteSoldiers";
   string sellPatternName = (candleCount == 2) ? "TwoBlackCrows" : "ThreeBlackCrows";

   if(EnableBuy && !wait_for_bearish && DetectBullishPattern(open, close, candleCount))
     {
      if(ExecuteSignal(POSITION_TYPE_BUY, low, candleCount, buyPatternName))
        {
         lastProcessedBarTime = currentBarTime;
         GlobalVariableSet(gvarName, (double)lastProcessedBarTime);
         wait_for_bearish = true;
         GlobalVariableSet(gvarWaitBearish, 1);
         UpdateDashboard(1);
        }
     }
   else if(EnableSell && !wait_for_bullish && DetectBearishPattern(open, close, candleCount))
     {
      if(ExecuteSignal(POSITION_TYPE_SELL, high, candleCount, sellPatternName))
        {
         lastProcessedBarTime = currentBarTime;
         GlobalVariableSet(gvarName, (double)lastProcessedBarTime);
         wait_for_bullish = true;
         GlobalVariableSet(gvarWaitBullish, 1);
         UpdateDashboard(2);
        }
     }
  }

//+------------------------------------------------------------------+
//| Build SL, TP, lot size and execute normal or opposite trade      |
//+------------------------------------------------------------------+
bool ExecuteSignal(ENUM_POSITION_TYPE signalType, double &extremes[], int candleCount, string patternName)
  {
   bool isInverse = (ExecutionMode != EXEC_NORMAL);
   ENUM_POSITION_TYPE execType = signalType;
   if(isInverse)
      execType = (signalType == POSITION_TYPE_BUY) ? POSITION_TYPE_SELL : POSITION_TYPE_BUY;

   if(!CanOpenTrade(execType))
      return false;

   double normalEntry = (signalType == POSITION_TYPE_BUY) ? symInfo.Ask() : symInfo.Bid();
   double normalSL    = CalculateStopLoss(signalType, normalEntry, extremes, candleCount);
   double oneR        = MathAbs(normalEntry - normalSL);

   double execEntry = normalEntry;
   double execSL    = normalSL;
   double execTP    = 0.0;
   double lotDist   = oneR;
   string comment   = patternName;

   if(!isInverse)
     {
      execTP = CalculateTakeProfit(execType, execEntry, execSL);
     }
   else
     {
      execEntry = (execType == POSITION_TYPE_BUY) ? symInfo.Ask() : symInfo.Bid();
      comment   = "INV_" + patternName;

      double safeRR = (RiskReward > 0.0) ? RiskReward : 1.0;
      double slDist = oneR;
      double tpDist = oneR;

      if(ExecutionMode == EXEC_INVERSE_SYMMETRIC)
         tpDist = oneR * safeRR;
      else
         slDist = oneR * safeRR; // EXEC_INVERSE_EXACT_MIRROR & EXEC_INVERSE_RISK_CAPPED

      double minDistance = GetMinDistance();
      if(execType == POSITION_TYPE_BUY)
        {
         execSL = NormalizeDouble(MathMin(execEntry - slDist, symInfo.Bid() - minDistance), _Digits);
         execTP = NormalizeDouble(MathMax(execEntry + tpDist, symInfo.Bid() + minDistance), _Digits);
        }
      else
        {
         execSL = NormalizeDouble(MathMax(execEntry + slDist, symInfo.Ask() + minDistance), _Digits);
         execTP = NormalizeDouble(MathMin(execEntry - tpDist, symInfo.Ask() - minDistance), _Digits);
        }

      if(execSL <= 0.0 || execTP <= 0.0)
        {
         Print("Trade skipped: Calculated inverse SL/TP price is invalid");
         return false;
        }

      lotDist = (ExecutionMode == EXEC_INVERSE_EXACT_MIRROR) ? oneR : MathAbs(execEntry - execSL);
     }

   double lot = CalculateLotSizeByDistance(lotDist);
   if(lot <= 0.0)
     {
      Print("Trade skipped: Required lot size is below broker minimum (risk exceeds RiskUSD)");
      return false;
     }

   if(!OpenTrade(execType, lot, execEntry, execSL, execTP, comment))
      return false;

   double actualSLDist = MathAbs(execEntry - execSL);
   double actualTPDist = MathAbs(execEntry - execTP);
   double actualRR = (actualSLDist > 0.0) ? NormalizeDouble(actualTPDist / actualSLDist, 2) : RiskReward;
   LogTradeEntry(trade.ResultOrder(), comment, execEntry, execSL, execTP, actualRR);

   return true;
  }

//+------------------------------------------------------------------+
//| Detect Bullish Pattern (Two or Three White Soldiers)             |
//+------------------------------------------------------------------+
bool DetectBullishPattern(double &open[], double &close[], int count)
  {
   // Array: [0] Oldest -> [count-1] Newest
   for(int i = 0; i < count; i++)
     {
      // Must be strictly bullish. This condition naturally rejects Open == Close (Dojis)
      if(close[i] <= open[i]) return false; 
     }

   // Consecutive strictly higher closes
   for(int i = 1; i < count; i++)
     {
      if(close[i] <= close[i-1]) return false;
     }

   return true;
  }

//+------------------------------------------------------------------+
//| Detect Bearish Pattern (Two or Three Black Crows)                |
//+------------------------------------------------------------------+
bool DetectBearishPattern(double &open[], double &close[], int count)
  {
   for(int i = 0; i < count; i++)
     {
      // Must be strictly bearish. This condition naturally rejects Open == Close (Dojis)
      if(close[i] >= open[i]) return false;
     }

   // Consecutive strictly lower closes
   for(int i = 1; i < count; i++)
     {
      if(close[i] >= close[i-1]) return false;
     }

   return true;
  }

//+------------------------------------------------------------------+
//| Legacy Aliases for Three-Candle Pattern Detection                |
//+------------------------------------------------------------------+
bool DetectThreeWhiteSoldiers(double &open[], double &close[])
  {
   return DetectBullishPattern(open, close, 3);
  }

bool DetectThreeBlackCrows(double &open[], double &close[])
  {
   return DetectBearishPattern(open, close, 3);
  }

//+------------------------------------------------------------------+
//| Get Minimum Broker Distance                                      |
//+------------------------------------------------------------------+
double GetMinDistance()
  {
   long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   long freezeLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
   long minPoints = MathMax(stopsLevel, freezeLevel);
   if (minPoints == 0) minPoints = 10; // Default minimum safety points
   
   // Add 10 points buffer to be absolutely safe from dynamic spread/freeze changes
   return (minPoints + 10) * _Point;
  }

//+------------------------------------------------------------------+
//| Calculate Stop Loss                                              |
//+------------------------------------------------------------------+
double CalculateStopLoss(ENUM_POSITION_TYPE type, double entryPrice, double &extremes[], int count)
  {
   double sl = 0;
   double minDistance = GetMinDistance();
   
   if(type == POSITION_TYPE_BUY)
     {
      // Lowest Low of the pattern candles - SL_Buffer_Points
      double lowest = extremes[0];
      for(int i = 1; i < count; i++)
        {
         if(extremes[i] < lowest) lowest = extremes[i];
        }
      sl = lowest - (SL_Buffer_Points * _Point);
      
      // Enforce broker minimum distance (for BUY, order closes at Bid)
      double maxAllowedSL = symInfo.Bid() - minDistance;
      if(sl > maxAllowedSL) sl = maxAllowedSL;
     }
   else if(type == POSITION_TYPE_SELL)
     {
      // Highest High of the pattern candles + SL_Buffer_Points
      double highest = extremes[0];
      for(int i = 1; i < count; i++)
        {
         if(extremes[i] > highest) highest = extremes[i];
        }
      sl = highest + (SL_Buffer_Points * _Point);
      
      // Enforce broker minimum distance (for SELL, order closes at Ask)
      double minAllowedSL = symInfo.Ask() + minDistance;
      if(sl < minAllowedSL) sl = minAllowedSL;
     }
     
   return NormalizeDouble(sl, _Digits);
  }

//+------------------------------------------------------------------+
//| Calculate Take Profit                                            |
//+------------------------------------------------------------------+
double CalculateTakeProfit(ENUM_POSITION_TYPE type, double entry, double sl)
  {
   double slDistance = MathAbs(entry - sl);
   double tp = 0;
   double minDistance = GetMinDistance();
   
   if(type == POSITION_TYPE_BUY)
     {
      tp = entry + (slDistance * RiskReward);
      double minAllowedTP = symInfo.Bid() + minDistance;
      if(tp < minAllowedTP) tp = minAllowedTP;
     }
   else if(type == POSITION_TYPE_SELL)
     {
      tp = entry - (slDistance * RiskReward);
      double maxAllowedTP = symInfo.Ask() - minDistance;
      if(tp > maxAllowedTP) tp = maxAllowedTP;
     }
      
   return NormalizeDouble(tp, _Digits);
  }

//+------------------------------------------------------------------+
//| Calculate Lot Size based on fixed Risk USD and SL distance       |
//+------------------------------------------------------------------+
double CalculateLotSizeByDistance(double slDistance)
  {
   if(slDistance <= 0) return 0.0;
   
   double tickValue = symInfo.TickValue();
   double tickSize = symInfo.TickSize();
   
   if(tickSize == 0 || tickValue == 0)
     {
      Print("Invalid TickSize or TickValue. Cannot calculate lot size.");
      return 0.0;
     }
     
   double lossPerLot = (slDistance / tickSize) * tickValue;
   if(lossPerLot == 0) return 0.0;
   
   double calculatedLot = RiskUSD / lossPerLot;
   
   // If the calculated lot size is smaller than the minimum allowed lot size,
   // the actual risk at the minimum lot (0.01) would exceed RiskUSD.
   if(calculatedLot < symInfo.LotsMin())
     {
      return 0.0;
     }
   
   // Normalize lot size to broker step
   double lotStep = symInfo.LotsStep();
   if(lotStep > 0)
     {
      calculatedLot = MathFloor(calculatedLot / lotStep) * lotStep;
     }
   
   // Apply min/max boundaries
   calculatedLot = MathMax(calculatedLot, symInfo.LotsMin());
   calculatedLot = MathMin(calculatedLot, symInfo.LotsMax());
   
   // Final normalization to round off floating point anomalies
   calculatedLot = NormalizeDouble(calculatedLot, 2);
   
   return calculatedLot;
  }

//+------------------------------------------------------------------+
//| Calculate Lot Size based on fixed Risk USD                       |
//+------------------------------------------------------------------+
double CalculateLotSize(double entryPrice, double stopLossPrice)
  {
   return CalculateLotSizeByDistance(MathAbs(entryPrice - stopLossPrice));
  }

//+------------------------------------------------------------------+
//| Check if we can open a trade based on Trading Mode               |
//+------------------------------------------------------------------+
bool CanOpenTrade(ENUM_POSITION_TYPE type)
  {
   int buyCount = 0, sellCount = 0;
   CountPositions(buyCount, sellCount);
   
   // Independent position filter: Max 1 trade active across both sides
   if(RestrictOneTradeAtATime && (buyCount + sellCount) >= 1) return false;
   
   if(Trade_Mode == EVERY_SIGNAL) return true;
   
   if(Trade_Mode == ONE_TRADE_PER_SIDE)
     {
      if(type == POSITION_TYPE_BUY && buyCount >= 1) return false;
      if(type == POSITION_TYPE_SELL && sellCount >= 1) return false;
     }
     
   return true;
  }

//+------------------------------------------------------------------+
//| Count active positions for this EA                               |
//+------------------------------------------------------------------+
void CountPositions(int &buyCount, int &sellCount)
  {
   buyCount = 0;
   sellCount = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket > 0)
        {
         if(PositionGetInteger(POSITION_MAGIC) == MagicNumber && PositionGetString(POSITION_SYMBOL) == _Symbol)
           {
            if(PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) buyCount++;
            else if(PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL) sellCount++;
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Execute Trade with logging                                       |
//+------------------------------------------------------------------+
bool OpenTrade(ENUM_POSITION_TYPE type, double lot, double price, double sl, double tp, string comment)
  {
   bool result = false;
   
   double actual_sl = VirtualSLTP ? 0.0 : sl;
   double actual_tp = VirtualSLTP ? 0.0 : tp;
   
   if(type == POSITION_TYPE_BUY)
      result = trade.Buy(lot, _Symbol, price, actual_sl, actual_tp, comment);
   else
      result = trade.Sell(lot, _Symbol, price, actual_sl, actual_tp, comment);
      
   if(result)
     {
      ulong orderId = trade.ResultOrder();
      if(VirtualSLTP)
        {
         GlobalVariableSet("VSL_" + IntegerToString(orderId), sl);
         GlobalVariableSet("VTP_" + IntegerToString(orderId), tp);
        }
      PrintFormat("Trade Opened -> Type: %s | Entry: %f | SL: %f | TP: %f | Lot: %f | Risk: $%.2f",
                  (type == POSITION_TYPE_BUY ? "BUY" : "SELL"), price, sl, tp, lot, RiskUSD);
     }
   else
     {
      PrintFormat("Trade Rejected -> Type: %s | Reason: %s (Error: %d)",
                  (type == POSITION_TYPE_BUY ? "BUY" : "SELL"), trade.ResultRetcodeDescription(), trade.ResultRetcode());
     }
     
   return result;
  }

//+------------------------------------------------------------------+
//| GUI: Create Chart Dashboard                                      |
//+------------------------------------------------------------------+
void CreateDashboard()
  {
   string font = "Arial";
   int size = 10;
   color clr = clrWhite;
   int x = 20;
   int y = 20;
   int gap = 20;
   
   CreateLabel("lbl_Title", "Three White Soldiers & Three Black Crows EA", x, y, font, 12, clrGold); y += gap*2;
   CreateLabel("lbl_Mode", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_ExecMode", "", x, y, font, size, clrAqua); y += gap;
   CreateLabel("lbl_Risk", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_RR", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_LotSize", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_Spread", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_Magic", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_BuyCount", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_SellCount", "", x, y, font, size, clr); y += gap;
   CreateLabel("lbl_LastPattern", "Last Pattern: None", x, y, font, size, clrOrange); y += gap;
   CreateLabel("lbl_News", "News Status: Checking...", x, y, font, size, clrAqua); y += gap;
   CreateLabel("lbl_Status", "Status: Active", x, y, font, size, clrLime);
  }

//+------------------------------------------------------------------+
//| GUI: Helper to create text labels                                |
//+------------------------------------------------------------------+
void CreateLabel(string name, string text, int x, int y, string font, int size, color clr)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
      ObjectSetString(0, name, OBJPROP_FONT, font);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, size);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
  }

//+------------------------------------------------------------------+
//| GUI: Update Dashboard Values                                     |
//+------------------------------------------------------------------+
void UpdateDashboard(int lastPattern = 0)
  {
   int buyCount = 0, sellCount = 0;
   CountPositions(buyCount, sellCount);
   
   string modeStr = (Trade_Mode == EVERY_SIGNAL) ? "EVERY_SIGNAL" : "ONE_TRADE_PER_SIDE";
   string execStr = "Normal (Signal Direction)";
   if(ExecutionMode == EXEC_INVERSE_EXACT_MIRROR) execStr = "Opposite (Exact Mirror 1R Lot)";
   else if(ExecutionMode == EXEC_INVERSE_RISK_CAPPED) execStr = "Opposite (RiskUSD Capped on SL)";
   else if(ExecutionMode == EXEC_INVERSE_SYMMETRIC) execStr = "Opposite (Symmetric Flip)";
   
   ObjectSetString(0, "lbl_Mode", OBJPROP_TEXT, "Trading Mode: " + modeStr);
   ObjectSetString(0, "lbl_ExecMode", OBJPROP_TEXT, "Execution: " + execStr);
   ObjectSetString(0, "lbl_Risk", OBJPROP_TEXT, StringFormat("Risk USD: $%.2f", RiskUSD));
   ObjectSetString(0, "lbl_RR", OBJPROP_TEXT, StringFormat("Risk Reward: %.2f", RiskReward));
   
   double currentBid = symInfo.Bid();
   double sampleSL = currentBid - (SL_Buffer_Points * _Point); // Just for demo calculation on dashboard
   double sampleLot = CalculateLotSize(currentBid, sampleSL);
   
   ObjectSetString(0, "lbl_LotSize", OBJPROP_TEXT, StringFormat("Demo Lot Size (Current Price): %.2f", sampleLot));
   ObjectSetString(0, "lbl_Spread", OBJPROP_TEXT, StringFormat("Spread: %d points", symInfo.Spread()));
   ObjectSetString(0, "lbl_Magic", OBJPROP_TEXT, StringFormat("Magic Number: %d", MagicNumber));
   ObjectSetString(0, "lbl_BuyCount", OBJPROP_TEXT, StringFormat("Open BUY Count: %d", buyCount));
   ObjectSetString(0, "lbl_SellCount", OBJPROP_TEXT, StringFormat("Open SELL Count: %d", sellCount));
   
   string candlePatternStr = (PatternCandleCount == CANDLE_COUNT_2) ? "2-Candle" : "3-Candle";
   bool isInverse = (ExecutionMode != EXEC_NORMAL);
   string buyActionStr  = isInverse ? "INV SELL" : "BUY";
   string sellActionStr = isInverse ? "INV BUY" : "SELL";
   if(lastPattern == 1) ObjectSetString(0, "lbl_LastPattern", OBJPROP_TEXT, "Last Pattern: " + candlePatternStr + " White Soldiers (" + buyActionStr + ")");
   else if(lastPattern == 2) ObjectSetString(0, "lbl_LastPattern", OBJPROP_TEXT, "Last Pattern: " + candlePatternStr + " Black Crows (" + sellActionStr + ")");
   
   if(EnableNewsFilter)
     {
      if(IsNewsTime())
         ObjectSetString(0, "lbl_News", OBJPROP_TEXT, "News Status: PAUSED (Red Folder)");
      else
         ObjectSetString(0, "lbl_News", OBJPROP_TEXT, "News Status: Clear");
     }
   else
     {
      ObjectSetString(0, "lbl_News", OBJPROP_TEXT, "News Status: Disabled");
     }
   
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| GUI: Remove Dashboard                                            |
//+------------------------------------------------------------------+
void RemoveDashboard()
  {
   ObjectDelete(0, "lbl_Title");
   ObjectDelete(0, "lbl_Mode");
   ObjectDelete(0, "lbl_ExecMode");
   ObjectDelete(0, "lbl_Risk");
   ObjectDelete(0, "lbl_RR");
   ObjectDelete(0, "lbl_LotSize");
   ObjectDelete(0, "lbl_Spread");
   ObjectDelete(0, "lbl_Magic");
   ObjectDelete(0, "lbl_BuyCount");
   ObjectDelete(0, "lbl_SellCount");
   ObjectDelete(0, "lbl_LastPattern");
   ObjectDelete(0, "lbl_News");
   ObjectDelete(0, "lbl_Status");
   ChartRedraw();
  }
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Determine Trading Session based on Hour                          |
//+------------------------------------------------------------------+
string GetSession(datetime time)
  {
   MqlDateTime dt;
   TimeToStruct(time, dt);
   int h = dt.hour;
   if(h >= 0 && h < 8) return "Asian";
   if(h >= 8 && h < 15) return "London";
   if(h >= 15 && h < 22) return "New York";
   return "Sydney";
  }

//+------------------------------------------------------------------+
//| Log trade entry to memory for CSV export                         |
//+------------------------------------------------------------------+
void LogTradeEntry(ulong ticket, string pattern, double entry, double sl, double tp, double rr)
  {
   int size = ArraySize(activeTrades);
   ArrayResize(activeTrades, size + 1);
   activeTrades[size].ticket = ticket;
   activeTrades[size].pattern = pattern;
   activeTrades[size].entryPrice = entry;
   activeTrades[size].entryTime = TimeCurrent();
   activeTrades[size].rr = rr;
   activeTrades[size].session = GetSession(TimeCurrent());
   activeTrades[size].spread = symInfo.Spread();
   activeTrades[size].slDistance = MathAbs(entry - sl);
   activeTrades[size].tpDistance = MathAbs(entry - tp);
  }

//+------------------------------------------------------------------+
//| Check for closed trades to write to CSV                          |
//+------------------------------------------------------------------+
void CheckClosedTrades()
  {
   if(lastHistoryCheckTime == 0) lastHistoryCheckTime = TimeCurrent();
   
   datetime now = TimeCurrent();
   if(HistorySelect(lastHistoryCheckTime, now))
     {
      int total = HistoryDealsTotal();
      for(int i = 0; i < total; i++)
        {
         ulong dealTicket = HistoryDealGetTicket(i);
         if(dealTicket > 0)
           {
            long entryType = HistoryDealGetInteger(dealTicket, DEAL_ENTRY);
            if(entryType == DEAL_ENTRY_OUT || entryType == DEAL_ENTRY_INOUT)
              {
               if(HistoryDealGetInteger(dealTicket, DEAL_MAGIC) == MagicNumber &&
                  HistoryDealGetString(dealTicket, DEAL_SYMBOL) == _Symbol)
                 {
                  ulong posTicket = HistoryDealGetInteger(dealTicket, DEAL_POSITION_ID);
                  ProcessTradeClosure(posTicket, dealTicket);
                 }
              }
           }
        }
     }
     
   lastHistoryCheckTime = now;
   GlobalVariableSet(gvarHistory, (double)lastHistoryCheckTime);
  }

//+------------------------------------------------------------------+
//| Process trade closure and write to CSV                           |
//+------------------------------------------------------------------+
void ProcessTradeClosure(ulong posTicket, ulong exitDealTicket)
  {
   GlobalVariableDel("VSL_" + IntegerToString(posTicket));
   GlobalVariableDel("VTP_" + IntegerToString(posTicket));
   
   string pattern = "Unknown";
   double entryPrice = 0;
   datetime entryTime = 0;
   double rr = RiskReward;
   string session = "Unknown";
   int spread = 0;
   double slDist = 0;
   double tpDist = 0;
   
   // Try to find in activeTrades memory
   int foundIdx = -1;
   for(int i = 0; i < ArraySize(activeTrades); i++)
     {
      if(activeTrades[i].ticket == posTicket)
        {
         pattern = activeTrades[i].pattern;
         entryPrice = activeTrades[i].entryPrice;
         entryTime = activeTrades[i].entryTime;
         rr = activeTrades[i].rr;
         session = activeTrades[i].session;
         spread = activeTrades[i].spread;
         slDist = activeTrades[i].slDistance;
         tpDist = activeTrades[i].tpDistance;
         foundIdx = i;
         break;
        }
     }
     
   // Fallback to history if not in memory (e.g. EA was restarted)
   if(foundIdx == -1)
     {
      if(HistorySelectByPosition(posTicket))
        {
         for(int j = 0; j < HistoryDealsTotal(); j++)
           {
            ulong dt = HistoryDealGetTicket(j);
            if(HistoryDealGetInteger(dt, DEAL_ENTRY) == DEAL_ENTRY_IN)
              {
               entryPrice = HistoryDealGetDouble(dt, DEAL_PRICE);
               entryTime = (datetime)HistoryDealGetInteger(dt, DEAL_TIME);
               session = GetSession(entryTime);
               ulong orderTicket = HistoryDealGetInteger(dt, DEAL_ORDER);
               if(orderTicket > 0)
                 {
                  pattern = HistoryOrderGetString(orderTicket, ORDER_COMMENT);
                  double sl = HistoryOrderGetDouble(orderTicket, ORDER_SL);
                  double tp = HistoryOrderGetDouble(orderTicket, ORDER_TP);
                  if(sl > 0) slDist = MathAbs(entryPrice - sl);
                  if(tp > 0) tpDist = MathAbs(entryPrice - tp);
                 }
               break;
              }
           }
        }
     }
     
   double exitPrice = HistoryDealGetDouble(exitDealTicket, DEAL_PRICE);
   datetime exitTime = (datetime)HistoryDealGetInteger(exitDealTicket, DEAL_TIME);
   double profit = HistoryDealGetDouble(exitDealTicket, DEAL_PROFIT) + HistoryDealGetDouble(exitDealTicket, DEAL_SWAP) + HistoryDealGetDouble(exitDealTicket, DEAL_COMMISSION);
   string outcome = (profit > 0) ? "Win" : (profit < 0 ? "Loss" : "BreakEven");
   
   WriteToCSV(posTicket, pattern, entryTime, exitTime, entryPrice, exitPrice, rr, session, spread, slDist, tpDist, outcome, profit);
   
   // Remove from activeTrades memory
   if(foundIdx != -1)
     {
      for(int i = foundIdx; i < ArraySize(activeTrades) - 1; i++)
        {
         activeTrades[i] = activeTrades[i+1];
        }
      ArrayResize(activeTrades, ArraySize(activeTrades) - 1);
     }
  }

//+------------------------------------------------------------------+
//| Write details to CSV                                             |
//+------------------------------------------------------------------+
void WriteToCSV(ulong ticket, string pattern, datetime entryTime, datetime exitTime, 
                double entryPrice, double exitPrice, double rr, string session, 
                int spread, double slDist, double tpDist, string outcome, double profit)
  {
   string filename = "BlackCrows_Trades.csv";
   int handle = FileOpen(filename, FILE_CSV|FILE_READ|FILE_WRITE|FILE_ANSI, ",");
   if(handle != INVALID_HANDLE)
     {
      if(FileSize(handle) == 0)
        {
         FileWrite(handle, "Ticket", "Pattern", "EntryTime", "ExitTime", "EntryPrice", "ExitPrice", 
                           "RR", "Session", "Spread", "SL_Distance", "TP_Distance", "Outcome", "Profit");
        }
      FileSeek(handle, 0, SEEK_END);
      FileWrite(handle, IntegerToString(ticket), pattern, TimeToString(entryTime), TimeToString(exitTime),
                DoubleToString(entryPrice, _Digits), DoubleToString(exitPrice, _Digits),
                DoubleToString(rr, 2), session, IntegerToString(spread),
                DoubleToString(slDist, _Digits), DoubleToString(tpDist, _Digits),
                outcome, DoubleToString(profit, 2));
      FileClose(handle);
      Print("Trade ", ticket, " logged to CSV successfully. Outcome: ", outcome, " Profit: ", profit);
     }
   else
     {
      Print("Failed to open CSV for writing. Error: ", GetLastError());
     }
  }


