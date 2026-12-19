# Break of Structure (BOS) & CHoCH Pro — Multi-Platform Indicator

A clean, **zero-repainting** Market Structure indicator tracking **Break of Structure (BOS)** and **Change of Character (CHoCH)** with identical swing logic across **TradingView (Pine Script v6)**, **MetaTrader 5 (MQL5)**, **MetaTrader 4 (MQL4)**, and **cTrader (C#)**.

Built for intraday price-action scalping and algorithmic integration on Forex majors (EURUSD, GBPUSD), Metals (XAUUSD, XAGUSD), and Indices.

![Break of Structure Pro Preview](screenshots/bos_overview.png)

> **Live Chart Examples, Swing Presets & BOS + FVG Workflow:**
> For EURUSD / XAUUSD swing-length tuning, avoiding liquidity-sweep fakeouts, combining BOS with Fair Value Gaps, and community Q&A, join the **[Forex Scalping BOS indicator discussion](https://forex-scalping.com/viewtopic.php?t=20116)**.

---

## Core Logic & Features

- **Zero Repainting:** Fractal Swing Highs and Swing Lows are confirmed strictly after `SwingLength` closed bars to the right (`left >=` and `right >`), and structure breaks are evaluated exclusively on closed candles.
- **BOS vs. CHoCH Classification:**
  - **BOS (Break of Structure):** Confirmed break in the direction of the prevailing structural trend (trend continuation).
  - **CHoCH (Change of Character):** First confirmed break against the prevailing structural trend (potential reversal; can be toggled off to plot pure BOS only).
- **2 Breakout Confirmation Modes:**
  1. `Candle Close` *(Default)* — requires a full candle body close beyond the swing level, filtering out liquidity sweeps and stop hunts.
  2. `Wick Break` — triggers when high/low pierces the swing level.
- **Optional ATR Displacement Filter:** Filters weak doji breaks by requiring the break candle body `|Close - Open|` to exceed `ATR(14) * Multiplier`.
- **Active Swing Levels:** Optionally projects the currently unbroken Swing High and Swing Low so you see exact upcoming break triggers in real time.
- **EA / cBot Ready:** MT4, MT5, and cTrader versions expose 4 data buffers (`BullBos`, `BearBos`, `BullChoch`, `BearChoch`) for direct `iCustom()` / indicator referencing.

---

## Platform Matrix

| Platform | File | Version / API | Data Buffers (`iCustom` / cBot) | Alerts |
| :--- | :--- | :--- | :---: | :---: |
| **TradingView** | `tradingview/BreakOfStructure_Pro.pine` | Pine Script v6 | N/A | Built-in |
| **MetaTrader 5** | `mt5/BreakOfStructure_Pro.mq5` | MQL5 | 4 buffers (`DRAW_NONE`) | Optional |
| **MetaTrader 4** | `mt4/BreakOfStructure_Pro.mq4` | MQL4 (`#property strict`) | 4 buffers (`DRAW_NONE`) | Optional |
| **cTrader** | `ctrader/BreakOfStructurePro.cs` | cAlgo / .NET 6 | 4 `IndicatorDataSeries` | N/A |

---

## Installation

### TradingView (Pine Script v6)
1. Open [TradingView](https://www.tradingview.com/) and launch **Pine Editor**.
2. Copy the code from `tradingview/BreakOfStructure_Pro.pine` and click **Add to chart**.

### MetaTrader 5 / MetaTrader 4
1. Open `File → Open Data Folder` in your terminal.
2. Copy `BreakOfStructure_Pro.mq5` into `MQL5/Indicators/` (or `BreakOfStructure_Pro.mq4` into `MQL4/Indicators/`).
3. Compile in MetaEditor (`F7`) and attach to any chart.

### cTrader
1. Open **Automate → Indicators → New**.
2. Paste `ctrader/BreakOfStructurePro.cs`, click **Build** (`Ctrl+B`), and add to your chart.

---

## Key Parameters

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `Swing Length` | `5` | Number of bars left & right required to confirm a Swing High / Low. |
| `Break Confirmation` | `Candle Close` | `Candle Close` avoids wick sweeps; `Wick Break` reacts earlier. |
| `Show CHoCH Labels` | `true` | Labels counter-trend breaks as `CHoCH` instead of `BOS`. |
| `Use ATR Body Filter` | `true` | Requires break candle body to exceed `ATR * Multiplier`. |
| `ATR Period / Multiplier` | `14` / `0.3` | Volatility threshold for displacement confirmation. |
| `Show Active Swings` | `true` | Draws dotted horizontal levels for current unbroken Swing High / Low. |
| `Max Stored Breaks` | `30` | Caps drawn structure objects for fast chart performance. |

---

## Related Open-Source Tools
- [Fair Value Gap (FVG) Pro — MT4 / MT5 / cTrader / Pine Script](https://github.com/tucekpav-cloud/fair-value-gap-fvg-indicator-mt4-mt5-ctrader-pinescript)
- [EURUSD Frankfurt Fix Strategy](https://github.com/tucekpav-cloud/eurusd-frankfurt-fix-strategy)
- [XAUUSD / XAGUSD Correlation SMT (Pine Script)](https://github.com/tucekpav-cloud/xauusd-xagusd-correlation-smt-pinescript)
- [XAUUSD Scalping Indicator (Pine Script)](https://github.com/tucekpav-cloud/xauusd-scalping-indicator-pinescript)

---

## License
MIT License — free for personal and commercial use.
