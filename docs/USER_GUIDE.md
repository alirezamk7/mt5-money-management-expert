# User guide · Public preview 0.3.0

## 1. First session

Start on a demo account with automated trading disabled while reviewing the interface. The first launch uses English, an automatic font, an empty seven-slot M5 checklist and unset market observations. It does not import the original author's personal rules. Existing 0.2.x preferences are not read into this public edition.

General settings contain language, color theme, font size, risk reminders, cost estimates, stage allocation, RSI alerts, screenshot options and news time offset. A UTC offset of zero is the public default; configure the display for your location.

## 2. Your checklist

Open Settings → Checklist. Enter up to seven rules, each limited to 160 characters. A blank slot remains a placeholder and contributes no points. Labels are saved locally; closing and reopening the terminal restores them. Check marks are session/candle observations, not saved confirmations of future market conditions.

When a new M5 candle is detected, all seven entry confirmations are cleared. The trader must review the new situation. Changing a label also clears that label's confirmation immediately. Switching the UI language leaves the entered rules intact.

The completion score is the percentage of configured rules currently checked. With no rules configured, the score is zero and a Settings reminder is shown. The value is not a weighted strategy score, probability estimate or permission to trade. Order routes remain advisory with respect to the checklist.

“Reset M5 checks” clears the confirmations. “Clear context, emotions and notes” also clears the market observations, emotion tags and note text; it does not erase saved rule definitions or historical journal records.

## 3. Market observations

The three initial field labels are Channel, RSI and Trend. You can replace them with other short labels in Settings, up to 64 characters each. Each label has an independent observation on H1, H4 and D1.

Not set means the observation has not been recorded. Bullish, bearish and neutral are the three meaningful choices. The application does not compute these checklist observations from indicators. Renaming a field clears its previous answers on every timeframe, avoiding a checked answer for a newly defined question.

## 4. Emotion tags and notes

Focused is the positive reference tag. Tired, rushed, greed, revenge trading and fear of missing out show a visible pause/review reminder when selected. Multiple tags can be recorded. These reminders do not prevent clicking BUY or SELL and do not automatically resize an order.

Write notes in the language you prefer. A checklist capture can save a chart screenshot and the current context. A capture linked to an existing position is a current observation; only a context recorded during submission describes what the panel recorded at entry.

## 5. Planned orders

Choose direction, order type, stage count and risk model. Set the base stop and optional point buffer, then review the final stop distance. In percentage and cash modes, volume is calculated from estimated stop risk and normalized to the broker's volume step. Fixed-lot mode starts from the selected volume.

The panel can derive stops from a confirmed swing or ATR. Targets can be manual or a selected reward/risk multiple. Preview lines let you review entry, stop and target before confirming. Changing a live preview does not change an already submitted broker order unless a separate management action explicitly does so.

For a staged market order, only the first stage is initially submitted. Review the remaining stage lines and explicitly submit them afterward. Invalid minimum volumes hold the remaining plan. Combined preflight checks do not make multiple broker submissions atomic; one stage can be accepted while another fails.

An unknown submission outcome locks further preparation until the user checks account history and acknowledges it. Do not interpret a timeout as proof that an order was rejected.

## 6. Quick orders and position management

Quick BUY and SELL submit immediately when permitted. They use the quick-order volume, stop mode, point buffer and reward/risk fields. Review these before clicking.

Select an open position to set its management mode and timeframe. Fixed, R-step, ATR and swing modes have different data requirements. R-step requires recoverable initial risk. Existing protective stops are not deliberately loosened by the tightening routines. Cost-aware break-even is an estimate; commissions, swap, spread, slippage and final fills can change realized results.

Bulk-close commands act on the scope displayed on the button. Automatic profit/loss rules capture the open positions present at the trigger. Later positions and pending orders are outside that captured job. The daily-loss routine and its subsequent-entry warning are described by the actual account-wide values shown in the panel.

## 7. Tools and calendar

Tools are enabled separately by timeframe. EMA periods can be selected per source timeframe. Some drawings depend on confirmed pivots or sufficient historical data. Missing drawings can indicate unavailable data rather than the absence of a market pattern. POC approximations are labelled.

News requires the configured WebRequest allowlist. Actual values are matched against MT5 calendar data when available. Missing, delayed, ambiguous and unmatched results remain explicit states. No news for a filter and missing calendar coverage are different conditions.

## 8. Journal and reports

Choose a start and end date, or keep the end date at today. Generate the report and open `report.html` in a browser. Copy the path if the Windows folder-opening feature is unavailable. Reports need JavaScript for charts and filters; CSV remains accessible separately.

Each report is independent. It can contain exported deals, screenshot indexes, copies of linked images and available raw journal files. Actual account data remain on your computer. Report headings and export schemas use English; your rule labels and notes retain Unicode text.

Deal-based curves do not reconstruct historical floating equity. Unavailable metrics are identified rather than fabricated. Aggregated netting positions can combine multiple entries and reversals; inspect deal CSV for transaction-level detail.

## 9. Reporting a problem

Include the public version, MT5 build, demo symbol, account mode, selected management settings and a minimal reproduction. Do not include passwords or tokens. Redact account numbers, private trade details and unrelated windows from screenshots. A translation correction should quote the current label and proposed text, with the affected locale.
