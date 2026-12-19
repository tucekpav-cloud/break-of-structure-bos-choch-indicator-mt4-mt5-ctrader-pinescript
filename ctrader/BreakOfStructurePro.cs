using System;
using System.Collections.Generic;
using cAlgo.API;
using cAlgo.API.Indicators;

namespace cAlgo
{
    public enum BreakConfirmationMode
    {
        CandleClose,
        WickBreak
    }

    [Indicator(IsOverlay = true, TimeZone = TimeZones.UTC, AccessRights = AccessRights.None)]
    public class BreakOfStructurePro : Indicator
    {
        [Parameter("Swing Length (Left & Right)", DefaultValue = 5, MinValue = 2, MaxValue = 50, Group = "Structure & Filter")]
        public int SwingLength { get; set; }

        [Parameter("Break Confirmation", DefaultValue = BreakConfirmationMode.CandleClose, Group = "Structure & Filter")]
        public BreakConfirmationMode BreakMode { get; set; }

        [Parameter("Distinguish CHoCH", DefaultValue = true, Group = "Structure & Filter")]
        public bool ShowChoch { get; set; }

        [Parameter("Use ATR Body Filter", DefaultValue = true, Group = "Structure & Filter")]
        public bool UseAtrFilter { get; set; }

        [Parameter("ATR Period", DefaultValue = 14, MinValue = 1, Group = "Structure & Filter")]
        public int AtrPeriod { get; set; }

        [Parameter("Min Break Body (ATR Mult)", DefaultValue = 0.3, MinValue = 0.0, Step = 0.1, Group = "Structure & Filter")]
        public double AtrMultiplier { get; set; }

        [Parameter("Show Active Swings", DefaultValue = true, Group = "Visuals & Limits")]
        public bool ShowActiveSwings { get; set; }

        [Parameter("Max Stored Breaks", DefaultValue = 30, MinValue = 5, MaxValue = 200, Group = "Visuals & Limits")]
        public int MaxBreaks { get; set; }

        [Parameter("Bullish BOS Color", DefaultValue = "#26A69A", Group = "Visuals & Limits")]
        public Color BullBosColor { get; set; }

        [Parameter("Bearish BOS Color", DefaultValue = "#EF5350", Group = "Visuals & Limits")]
        public Color BearBosColor { get; set; }

        [Parameter("Bullish CHoCH Color", DefaultValue = "#2962FF", Group = "Visuals & Limits")]
        public Color BullChochColor { get; set; }

        [Parameter("Bearish CHoCH Color", DefaultValue = "#FF9800", Group = "Visuals & Limits")]
        public Color BearChochColor { get; set; }

        [Parameter("Active Swing Color", DefaultValue = "#809598A1", Group = "Visuals & Limits")]
        public Color ActiveSwingColor { get; set; }

        // Exposed data series for cBots
        [Output("Bullish BOS Level", LineColor = "Transparent")]
        public IndicatorDataSeries BullBosSeries { get; set; }

        [Output("Bearish BOS Level", LineColor = "Transparent")]
        public IndicatorDataSeries BearBosSeries { get; set; }

        [Output("Bullish CHoCH Level", LineColor = "Transparent")]
        public IndicatorDataSeries BullChochSeries { get; set; }

        [Output("Bearish CHoCH Level", LineColor = "Transparent")]
        public IndicatorDataSeries BearChochSeries { get; set; }

        private AverageTrueRange _atr;
        private readonly Queue<int> _breakIds = new Queue<int>();
        private int _nextId = 1;
        private int _lastProcessedClosedBar = -1;

        private double _activeHigh = double.NaN;
        private int _activeHighIdx = -1;
        private bool _highBroken = true;

        private double _activeLow = double.NaN;
        private int _activeLowIdx = -1;
        private bool _lowBroken = true;

        private int _trend = 0; // 1 = bull, -1 = bear
        private const string Prefix = "BOSPRO_CT_";

        protected override void Initialize()
        {
            _atr = Indicators.AverageTrueRange(AtrPeriod, MovingAverageType.Simple);
        }

        public override void Calculate(int index)
        {
            int minIdx = Math.Max(SwingLength * 2 + 1, AtrPeriod + 1);
            if (index < minIdx)
                return;

            int closedIdx = index - 1;

            // Process each closed bar strictly once (zero repainting)
            if (closedIdx > _lastProcessedClosedBar)
            {
                _lastProcessedClosedBar = closedIdx;

                BullBosSeries[closedIdx] = double.NaN;
                BearBosSeries[closedIdx] = double.NaN;
                BullChochSeries[closedIdx] = double.NaN;
                BearChochSeries[closedIdx] = double.NaN;

                // 1. Register newly confirmed fractal swing
                int pivotIdx = closedIdx - SwingLength;
                if (IsSwingHigh(pivotIdx))
                {
                    _activeHigh = Bars.HighPrices[pivotIdx];
                    _activeHighIdx = pivotIdx;
                    _highBroken = false;
                }
                if (IsSwingLow(pivotIdx))
                {
                    _activeLow = Bars.LowPrices[pivotIdx];
                    _activeLowIdx = pivotIdx;
                    _lowBroken = false;
                }

                // 2. Evaluate displacement & breakout
                double bodySize = Math.Abs(Bars.ClosePrices[closedIdx] - Bars.OpenPrices[closedIdx]);
                bool bodyOk = !UseAtrFilter || bodySize >= _atr.Result[closedIdx] * AtrMultiplier;

                bool bullBreak = !_highBroken && !double.IsNaN(_activeHigh) && bodyOk &&
                                 (BreakMode == BreakConfirmationMode.CandleClose
                                     ? Bars.ClosePrices[closedIdx] > _activeHigh
                                     : Bars.HighPrices[closedIdx] > _activeHigh);

                bool bearBreak = !_lowBroken && !double.IsNaN(_activeLow) && bodyOk &&
                                 (BreakMode == BreakConfirmationMode.CandleClose
                                     ? Bars.ClosePrices[closedIdx] < _activeLow
                                     : Bars.LowPrices[closedIdx] < _activeLow);

                if (bullBreak)
                {
                    bool isChoch = ShowChoch && _trend == -1;
                    Color col = isChoch ? BullChochColor : BullBosColor;
                    string lbl = isChoch ? "CHoCH" : "BOS";
                    DrawBreak(_activeHighIdx, closedIdx, _activeHigh, lbl, col, true, isChoch);

                    if (isChoch) BullChochSeries[closedIdx] = _activeHigh;
                    else         BullBosSeries[closedIdx]   = _activeHigh;

                    _highBroken = true;
                    _trend = 1;
                }

                if (bearBreak)
                {
                    bool isChoch = ShowChoch && _trend == 1;
                    Color col = isChoch ? BearChochColor : BearBosColor;
                    string lbl = isChoch ? "CHoCH" : "BOS";
                    DrawBreak(_activeLowIdx, closedIdx, _activeLow, lbl, col, false, isChoch);

                    if (isChoch) BearChochSeries[closedIdx] = _activeLow;
                    else         BearBosSeries[closedIdx]   = _activeLow;

                    _lowBroken = true;
                    _trend = -1;
                }
            }

            UpdateActiveSwings(index);
        }

        private bool IsSwingHigh(int pivotIdx)
        {
            double val = Bars.HighPrices[pivotIdx];
            for (int k = 1; k <= SwingLength; k++)
            {
                if (val < Bars.HighPrices[pivotIdx - k])  return false;
                if (val <= Bars.HighPrices[pivotIdx + k]) return false;
            }
            return true;
        }

        private bool IsSwingLow(int pivotIdx)
        {
            double val = Bars.LowPrices[pivotIdx];
            for (int k = 1; k <= SwingLength; k++)
            {
                if (val > Bars.LowPrices[pivotIdx - k])  return false;
                if (val >= Bars.LowPrices[pivotIdx + k]) return false;
            }
            return true;
        }

        private void DrawBreak(int startIdx, int endIdx, double level, string text, Color col, bool isBull, bool isChoch)
        {
            int id = _nextId++;
            string lnName = Prefix + "LN_" + id;
            string lblName = Prefix + "LBL_" + id;

            Chart.DrawTrendLine(lnName, startIdx, level, endIdx, level, col, 1, isChoch ? LineStyle.Lines : LineStyle.Solid);

            var txt = Chart.DrawText(lblName, text, endIdx, level, col);
            txt.HorizontalAlignment = HorizontalAlignment.Right;
            txt.VerticalAlignment = isBull ? VerticalAlignment.Bottom : VerticalAlignment.Top;
            txt.FontSize = 9;

            _breakIds.Enqueue(id);
            while (_breakIds.Count > MaxBreaks)
            {
                int oldId = _breakIds.Dequeue();
                Chart.RemoveObject(Prefix + "LN_" + oldId);
                Chart.RemoveObject(Prefix + "LBL_" + oldId);
            }
        }

        private void UpdateActiveSwings(int currentIdx)
        {
            string hiName = Prefix + "ACTIVE_HI";
            string loName = Prefix + "ACTIVE_LO";

            if (!ShowActiveSwings || _highBroken || _activeHighIdx < 0)
                Chart.RemoveObject(hiName);
            else
                Chart.DrawTrendLine(hiName, _activeHighIdx, _activeHigh, currentIdx, _activeHigh, ActiveSwingColor, 1, LineStyle.Dots);

            if (!ShowActiveSwings || _lowBroken || _activeLowIdx < 0)
                Chart.RemoveObject(loName);
            else
                Chart.DrawTrendLine(loName, _activeLowIdx, _activeLow, currentIdx, _activeLow, ActiveSwingColor, 1, LineStyle.Dots);
        }
    }
}
