//+------------------------------------------------------------------+
//|                                       BreakOfStructure_Pro.mq4   |
//|                    Zero-Repainting BOS & CHoCH Market Structure  |
//|                                   https://forex-scalping.com     |
//+------------------------------------------------------------------+
#property copyright "Forex-Scalping.com"
#property link      "https://forex-scalping.com"
#property version   "1.00"
#property strict
#property indicator_chart_window
#property indicator_buffers 4

enum ENUM_BREAK_MODE
{
   BREAK_CLOSE = 0, // Candle Close
   BREAK_WICK  = 1  // Wick Break
};

//--- Inputs
input int             InpSwingLen     = 5;                 // Swing Length (Left & Right Bars)
input ENUM_BREAK_MODE InpBreakMode    = BREAK_CLOSE;       // Break Confirmation Mode
input bool            InpShowChoch    = true;              // Distinguish CHoCH (Reversal)
input bool            InpUseAtrFilter = true;              // Use ATR Body Displacement Filter
input int             InpAtrPeriod    = 14;                // ATR Period
input double          InpAtrMult      = 0.3;               // Min Break Candle Body (ATR Mult)
input int             InpMaxLookback  = 600;               // Max Bars to Scan
input int             InpMaxBreaks    = 30;                // Max Stored Structure Breaks
input bool            InpShowActive   = true;              // Show Active Unbroken Swings
input int             InpExtendBars   = 8;                 // Active Swing Extension (Bars)
input color           InpBullBosCol   = clrMediumSeaGreen; // Bullish BOS Color
input color           InpBearBosCol   = clrCrimson;        // Bearish BOS Color
input color           InpBullChochCol = clrDodgerBlue;     // Bullish CHoCH Color
input color           InpBearChochCol = clrDarkOrange;     // Bearish CHoCH Color
input color           InpActiveCol    = clrSlateGray;      // Active Swing Line Color
input bool            InpEnableAlerts = false;             // Enable Popup Alerts

//--- Indicator Buffers (for EA iCustom access)
double BullBosBuf[];
double BearBosBuf[];
double BullChochBuf[];
double BearChochBuf[];

int      g_breakIds[];
int      g_nextId         = 1;
datetime g_lastBarTime    = 0;
string   g_prefix         = "BOSPRO4_";

double   g_activeHigh     = 0.0;
datetime g_activeHighTime = 0;
bool     g_highBroken     = true;

double   g_activeLow      = 0.0;
datetime g_activeLowTime  = 0;
bool     g_lowBroken      = true;

int      g_trend          = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   SetIndexBuffer(0, BullBosBuf);   SetIndexStyle(0, DRAW_NONE); SetIndexLabel(0, "Bullish BOS Level");   SetIndexEmptyValue(0, EMPTY_VALUE);
   SetIndexBuffer(1, BearBosBuf);   SetIndexStyle(1, DRAW_NONE); SetIndexLabel(1, "Bearish BOS Level");   SetIndexEmptyValue(1, EMPTY_VALUE);
   SetIndexBuffer(2, BullChochBuf); SetIndexStyle(2, DRAW_NONE); SetIndexLabel(2, "Bullish CHoCH Level"); SetIndexEmptyValue(2, EMPTY_VALUE);
   SetIndexBuffer(3, BearChochBuf); SetIndexStyle(3, DRAW_NONE); SetIndexLabel(3, "Bearish CHoCH Level"); SetIndexEmptyValue(3, EMPTY_VALUE);

   ResetState();
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, g_prefix);
}

//+------------------------------------------------------------------+
void ResetState()
{
   ObjectsDeleteAll(0, g_prefix);
   ArrayResize(g_breakIds, 0);
   g_nextId         = 1;
   g_lastBarTime    = 0;
   g_activeHigh     = 0.0;
   g_activeHighTime = 0;
   g_highBroken     = true;
   g_activeLow      = 0.0;
   g_activeLowTime  = 0;
   g_lowBroken      = true;
   g_trend          = 0;
}

//+------------------------------------------------------------------+
// Series indexing: older (left) = pivotIdx + k, newer (right) = pivotIdx - k
bool IsSwingHigh(const double &high[], int pivotIdx, int len)
{
   double pivotVal = high[pivotIdx];
   for(int k = 1; k <= len; k++)
   {
      if(pivotVal < high[pivotIdx + k])  return(false); // left side (>=)
      if(pivotVal <= high[pivotIdx - k]) return(false); // right side (>)
   }
   return(true);
}

//+------------------------------------------------------------------+
bool IsSwingLow(const double &low[], int pivotIdx, int len)
{
   double pivotVal = low[pivotIdx];
   for(int k = 1; k <= len; k++)
   {
      if(pivotVal > low[pivotIdx + k])  return(false); // left side (<=)
      if(pivotVal >= low[pivotIdx - k]) return(false); // right side (<)
   }
   return(true);
}

//+------------------------------------------------------------------+
void DrawBreak(datetime startTime, datetime endTime, double level, string text, color col, bool isBull, bool isChoch)
{
   int id = g_nextId++;
   string lnName  = g_prefix + "LN_"  + IntegerToString(id);
   string lblName = g_prefix + "LBL_" + IntegerToString(id);

   ObjectCreate(0, lnName, OBJ_TREND, 0, startTime, level, endTime, level);
   ObjectSetInteger(0, lnName, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, lnName, OBJPROP_COLOR, col);
   ObjectSetInteger(0, lnName, OBJPROP_STYLE, isChoch ? STYLE_DASH : STYLE_SOLID);
   ObjectSetInteger(0, lnName, OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, lnName, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, lnName, OBJPROP_HIDDEN, true);

   ObjectCreate(0, lblName, OBJ_TEXT, 0, endTime, level);
   ObjectSetString(0, lblName, OBJPROP_TEXT, " " + text + " ");
   ObjectSetString(0, lblName, OBJPROP_FONT, "Segoe UI");
   ObjectSetInteger(0, lblName, OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, lblName, OBJPROP_COLOR, col);
   ObjectSetInteger(0, lblName, OBJPROP_ANCHOR, isBull ? ANCHOR_RIGHT_LOWER : ANCHOR_RIGHT_UPPER);
   ObjectSetInteger(0, lblName, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, lblName, OBJPROP_HIDDEN, true);

   int sz = ArraySize(g_breakIds);
   ArrayResize(g_breakIds, sz + 1);
   g_breakIds[sz] = id;

   while(ArraySize(g_breakIds) > InpMaxBreaks)
   {
      int oldId = g_breakIds[0];
      ObjectDelete(0, g_prefix + "LN_"  + IntegerToString(oldId));
      ObjectDelete(0, g_prefix + "LBL_" + IntegerToString(oldId));
      int total = ArraySize(g_breakIds);
      for(int k = 0; k < total - 1; k++)
         g_breakIds[k] = g_breakIds[k + 1];
      ArrayResize(g_breakIds, total - 1);
   }
}

//+------------------------------------------------------------------+
void UpdateActiveSwingLines(datetime rightTime)
{
   string hiName = g_prefix + "ACTIVE_HI";
   string loName = g_prefix + "ACTIVE_LO";

   if(!InpShowActive || g_highBroken || g_activeHighTime == 0)
      ObjectDelete(0, hiName);
   else
   {
      if(ObjectFind(0, hiName) < 0)
      {
         ObjectCreate(0, hiName, OBJ_TREND, 0, g_activeHighTime, g_activeHigh, rightTime, g_activeHigh);
         ObjectSetInteger(0, hiName, OBJPROP_RAY_RIGHT, false);
         ObjectSetInteger(0, hiName, OBJPROP_COLOR, InpActiveCol);
         ObjectSetInteger(0, hiName, OBJPROP_STYLE, STYLE_DOT);
         ObjectSetInteger(0, hiName, OBJPROP_WIDTH, 1);
         ObjectSetInteger(0, hiName, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, hiName, OBJPROP_HIDDEN, true);
      }
      else
      {
         ObjectSetInteger(0, hiName, OBJPROP_TIME1,  g_activeHighTime);
         ObjectSetDouble(0,  hiName, OBJPROP_PRICE1, g_activeHigh);
         ObjectSetInteger(0, hiName, OBJPROP_TIME2,  rightTime);
         ObjectSetDouble(0,  hiName, OBJPROP_PRICE2, g_activeHigh);
      }
   }

   if(!InpShowActive || g_lowBroken || g_activeLowTime == 0)
      ObjectDelete(0, loName);
   else
   {
      if(ObjectFind(0, loName) < 0)
      {
         ObjectCreate(0, loName, OBJ_TREND, 0, g_activeLowTime, g_activeLow, rightTime, g_activeLow);
         ObjectSetInteger(0, loName, OBJPROP_RAY_RIGHT, false);
         ObjectSetInteger(0, loName, OBJPROP_COLOR, InpActiveCol);
         ObjectSetInteger(0, loName, OBJPROP_STYLE, STYLE_DOT);
         ObjectSetInteger(0, loName, OBJPROP_WIDTH, 1);
         ObjectSetInteger(0, loName, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, loName, OBJPROP_HIDDEN, true);
      }
      else
      {
         ObjectSetInteger(0, loName, OBJPROP_TIME1,  g_activeLowTime);
         ObjectSetDouble(0,  loName, OBJPROP_PRICE1, g_activeLow);
         ObjectSetInteger(0, loName, OBJPROP_TIME2,  rightTime);
         ObjectSetDouble(0,  loName, OBJPROP_PRICE2, g_activeLow);
      }
   }
}

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   int minBars = MathMax(InpSwingLen * 2 + 2, InpAtrPeriod + 2);
   if(rates_total < minBars)
      return(0);

   bool isFullScan = (prev_calculated == 0);
   bool isNewBar   = (time[0] != g_lastBarTime);

   if(!isFullScan && !isNewBar)
      return(rates_total);

   int maxSafeBar = rates_total - 1 - InpSwingLen * 2;
   int startBar;
   if(isFullScan)
   {
      ResetState();
      ArrayInitialize(BullBosBuf,   EMPTY_VALUE);
      ArrayInitialize(BearBosBuf,   EMPTY_VALUE);
      ArrayInitialize(BullChochBuf, EMPTY_VALUE);
      ArrayInitialize(BearChochBuf, EMPTY_VALUE);

      startBar = MathMin(maxSafeBar, InpMaxLookback);
   }
   else
   {
      startBar = MathMin(maxSafeBar, rates_total - prev_calculated);
      BullBosBuf[0]   = EMPTY_VALUE;
      BearBosBuf[0]   = EMPTY_VALUE;
      BullChochBuf[0] = EMPTY_VALUE;
      BearChochBuf[0] = EMPTY_VALUE;
   }

   for(int i = startBar; i >= 1; i--)
   {
      BullBosBuf[i]   = EMPTY_VALUE;
      BearBosBuf[i]   = EMPTY_VALUE;
      BullChochBuf[i] = EMPTY_VALUE;
      BearChochBuf[i] = EMPTY_VALUE;

      // 1. Check newly confirmed swing at i + InpSwingLen
      int pivotIdx = i + InpSwingLen;
      if(IsSwingHigh(high, pivotIdx, InpSwingLen))
      {
         g_activeHigh     = high[pivotIdx];
         g_activeHighTime = time[pivotIdx];
         g_highBroken     = false;
      }
      if(IsSwingLow(low, pivotIdx, InpSwingLen))
      {
         g_activeLow      = low[pivotIdx];
         g_activeLowTime  = time[pivotIdx];
         g_lowBroken      = false;
      }

      // 2. Evaluate structure break on closed bar i
      double atrVal   = iATR(NULL, 0, InpAtrPeriod, i);
      double bodySize = MathAbs(close[i] - open[i]);
      bool   bodyOk   = (!InpUseAtrFilter || bodySize >= atrVal * InpAtrMult);

      bool bullBreak = !g_highBroken && g_activeHighTime > 0 && bodyOk &&
                       (InpBreakMode == BREAK_CLOSE ? close[i] > g_activeHigh : high[i] > g_activeHigh);
      bool bearBreak = !g_lowBroken && g_activeLowTime > 0 && bodyOk &&
                       (InpBreakMode == BREAK_CLOSE ? close[i] < g_activeLow : low[i] < g_activeLow);

      if(bullBreak)
      {
         bool   isChoch = (InpShowChoch && g_trend == -1);
         color  col     = isChoch ? InpBullChochCol : InpBullBosCol;
         string lbl     = isChoch ? "CHoCH" : "BOS";
         DrawBreak(g_activeHighTime, time[i], g_activeHigh, lbl, col, true, isChoch);

         if(isChoch) BullChochBuf[i] = g_activeHigh;
         else        BullBosBuf[i]   = g_activeHigh;

         g_highBroken = true;
         g_trend      = 1;

         if(!isFullScan && InpEnableAlerts && i == 1)
            Alert(Symbol(), " M", Period(), " — Bullish ", lbl, " confirmed at ", DoubleToString(g_activeHigh, Digits));
      }

      if(bearBreak)
      {
         bool   isChoch = (InpShowChoch && g_trend == 1);
         color  col     = isChoch ? InpBearChochCol : InpBearBosCol;
         string lbl     = isChoch ? "CHoCH" : "BOS";
         DrawBreak(g_activeLowTime, time[i], g_activeLow, lbl, col, false, isChoch);

         if(isChoch) BearChochBuf[i] = g_activeLow;
         else        BearBosBuf[i]   = g_activeLow;

         g_lowBroken = true;
         g_trend     = -1;

         if(!isFullScan && InpEnableAlerts && i == 1)
            Alert(Symbol(), " M", Period(), " — Bearish ", lbl, " confirmed at ", DoubleToString(g_activeLow, Digits));
      }
   }

   datetime activeRightTime = time[0] + PeriodSeconds() * InpExtendBars;
   UpdateActiveSwingLines(activeRightTime);

   g_lastBarTime = time[0];
   return(rates_total);
}
//+------------------------------------------------------------------+
