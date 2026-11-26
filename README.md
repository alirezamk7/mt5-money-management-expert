<div align="center">

![Alireza — MT5 Trade & Risk Manager](docs/assets/project-banner.svg)

### Your rules. A clearer trading workflow.

**Plan risk · Review your checklist · Keep emotions visible · Learn from your journal**

[Get started](#get-started) · [User guide](docs/USER_GUIDE.md) · [Screenshot gallery](docs/SCREENSHOTS.md) · [Detailed HTML guide](docs/PROJECT_OVERVIEW.html) · [Roadmap](docs/ROADMAP.md) · [Build from source](docs/DEVELOPMENT.md)

**[View Project Website](https://alirezamk7.github.io/mt5-money-management-expert/)** · [Read the user guide](docs/USER_GUIDE.md)

**Public preview 0.3.0** · **MQL5 / Windows / MetaTrader 5** · **MIT license**

</div>

## A trading workspace built around your own process

Alireza is an open-source MetaTrader 5 assistant for discretionary traders who want their trade plan, position sizing, checklist, chart references and journal in one place.

You define the conditions. You record the market context. You review your emotional state and planned risk before deciding whether to send an order. The public edition starts with a blank entry checklist rather than a bundled private strategy.

The goal is a more deliberate, reviewable workflow: fewer scattered steps, clearer decisions and a record of what the trader actually checked. Financial outcomes and reductions in trading mistakes have not been established by the software checks; the project makes no profitability claims.

![The English checklist rendered natively in MetaTrader 5](docs/assets/02-checklist-custom-en.png)

*Native MT5 documentation capture with synthetic prices and example rules. The screenshot does not show a real account or demonstrate broker execution.*

## At a glance

| Your task | What Alireza provides |
| --- | --- |
| Follow your own entry process | Seven editable M5 conditions, initially blank and unchecked |
| Record the broader market | Three configurable context fields on H1, H4 and D1 |
| Notice emotional pressure | Emotion tags, a pause/review reminder and written notes |
| Plan a position | Percentage, cash or lot-based sizing with stop, target and margin estimates |
| Enter in stages | One, two or three stages, with explicit confirmation for remaining market-plan legs |
| Manage an existing trade | Fixed stops, R-step, ATR, swing trailing and cost-aware break-even estimates |
| Use chart references | EMA, trendlines, Fibonacci, structure, zones, POC and session tools |
| Review the calendar | Weekly news retrieval and MT5 actual-value matching when data are available |
| Learn from recorded decisions | Local notes, linked screenshots and English HTML / CSV reports |
| Work in a familiar interface | Seven locale choices, three font options and ten color themes |

## A simple daily workflow

1. **Define your rules.** Add your own conditions in Settings → Checklist. Change the market-field labels if needed.
2. **Review the situation.** Record H1, H4 and D1 observations, complete the current M5 checklist and note how you feel.
3. **Plan and inspect.** Choose the risk model, stop, target and stages. Review the calculated volume and preview lines.
4. **Act deliberately.** Confirm the intended order. Quick BUY/SELL are immediate submission paths when trading is enabled.
5. **Review afterward.** Use the journal, recorded context and linked screenshots to examine your process.

### Your strategy stays yours

There is no predefined trend/reversal profile or private set of weighted entry rules in this edition. The checklist uses seven user-defined labels. Empty labels do not contribute to its completion percentage, and editing a rule clears its previous confirmation.

All confirmations begin empty. They also reset when a new M5 candle is detected so an old answer is not silently reused for a new situation. Completion measures **how many of your configured conditions are checked**; it does not estimate the probability of a profitable trade.

For the broader context, Channel, RSI and Trend are the three initial labels. They can be renamed. Each is recorded separately for H1, H4 and D1 as Not set, Bullish, Bearish or Neutral. These observations are manual. Renaming a field clears its previous answers across all three timeframes.

| Configure your checklist | Configure your market fields |
| --- | --- |
| ![Editable entry rules](docs/assets/04-checklist-settings-en.png) | ![Editable market context](docs/assets/11-context-settings-en.png) |

### Make emotions part of the review

Focused, tired, rushed, greed, revenge trading and fear of missing out are available tags. Selecting a negative state displays a reminder to pause and review the plan. Notes provide space to explain the situation in your own words.

Emotion reminders are advisory. They do not diagnose a trader, automatically resize a position or block an order. Emotion tags remain separate from checklist completion, making later review possible without pretending that a tag proves what caused a result.

![Emotion reminders, notes and checklist capture](docs/assets/03-emotions-en.png)

### See the plan before submission

The order panel calculates estimated volume, stop risk, target profit and margin. Percentage and cash modes derive volume from the planned stop distance; fixed-lot mode uses the selected allocation. The existing preflight routines check volume steps, minimum sizes, stop direction and available margin.

For a staged market entry, the first confirmation sends the first leg. The remaining entry, stop and target lines remain in preview until explicitly confirmed. Independent stage stops require a hedging account in the current implementation. Multiple broker submissions are not atomic: acceptance, partial fills and uncertain outcomes must still be handled separately.

Quick order is intentionally distinct from the planning flow. Clicking BUY or SELL can submit immediately when the terminal and account permit it. Checklist and emotion reminders are not execution locks.

| Plan a new order | Review quick-order controls |
| --- | --- |
| ![English planned-order panel](docs/assets/06-new-order-en.png) | ![English quick-order panel](docs/assets/07-quick-order-en.png) |

### Keep management explicit

Select a position to apply its stop-management model, timeframe and independent buffer. Fixed, R-step, ATR and swing modes have different data requirements. R-step needs recoverable initial risk. The tightening routines do not deliberately loosen an already more protective stop.

Account-wide closing commands, configured profit/loss rules and the daily-loss threshold have the scopes described in the [user guide](docs/USER_GUIDE.md). Cost-aware break-even remains an estimate; actual costs, slippage and final fills can differ.

### Use tools as references, not promises

Chart tools include EMA, trendlines, Fibonacci, POC, higher-timeframe candles, FVG, IFVG, BOS, CHoCH, order blocks, RSI three-push divergence, supply/demand, key levels and sessions. EMA periods are selectable by source timeframe. Fibonacci and trendline anchors can be adjusted manually.

Structure and zone drawings follow the definitions in the code. They can differ from a discretionary analyst's interpretation. POC can fall back to labelled bar or M1-bar approximations when verified tick coverage is unavailable. A drawing is an analytical reference, not an instruction to trade.

![Trading-tool controls](docs/assets/08-trading-tools-en.png)

### Review a local journal

The journal combines available deal history with the context recorded by the panel. Notes and screenshots can be linked to positions. Manual positions can receive a clearly labelled post-entry capture; the application does not reconstruct unrecorded historical entry conditions.

Each HTML / CSV export has its own dated folder. The report includes filters, tables, linked images and deal-based result curves. Historical floating equity, MAE, MFE and historical margin load remain unavailable when they were not recorded.

![English offline report with explicitly synthetic example data](docs/assets/report-summary-en.png)

*The report above uses two synthetic example positions. It illustrates the interface, not trading performance.*

## Get started

1. Begin in MetaTrader 5 on Windows with a demo account.
2. Copy [Alireza-v0.3.0.ex5](Install/Alireza-v0.3.0.ex5) into the terminal data folder under `MQL5/Experts/AlirezaPublic`.
3. Refresh Navigator and attach the EA to a chart.
4. Choose the interface language in Settings → General.
5. Define your own conditions in Settings → Checklist.
6. Review the settings and the execution paths before enabling trading.

The interface can be reviewed with Algo Trading disabled. Order submission and stop changes require the corresponding terminal/account permissions. Automatic screenshots are initially off.

For calendar retrieval, add `https://nfs.faireconomy.media` to the MT5 WebRequest allowlist. News titles, numerical values and coverage depend on the provider and MT5. Missing coverage is not evidence that no news exists. The public distribution contains no historical provider-feed snapshot or hard-coded actual releases.

Full installation and workflow details are in the [user guide](docs/USER_GUIDE.md). The [project website](https://alirezamk7.github.io/mt5-money-management-expert/) presents the visual overview, workflow, screenshots and roadmap. The [offline HTML guide](docs/PROJECT_OVERVIEW.html) can also be downloaded with the repository and opened in a browser. GitHub displays this README directly below the file list.

## Languages and appearance

**English · فارسی · العربية · 简体中文 · Français · हिन्दी · Español**

Persian and Arabic use right-to-left field placement; other locales use left-to-right placement. User-authored rules and notes are retained as Unicode text and are not automatically translated when the UI language changes.

This first localization preview translates core navigation, checklists, market states, emotions and common controls. Some less common diagnostics fall back to English. Report labels and export schemas are English. Native-speaker review of terminology is welcome; complete translation coverage and professional linguistic certification are not claimed.

Font choices are Automatic, Tahoma and Segoe UI. Automatic selects an appropriate installed font for the script. No proprietary font files or font-memory DLL imports are required. The optional Windows report-folder opening feature is separate; its path remains available to copy when DLL imports are disabled.

## What has been checked

| Verification | Result and boundary |
| --- | --- |
| EA and companion indicator | Compiled with zero errors; EA retains the pre-1.0 MQL5 Market version-format warning |
| Production-function checks | 94 checks with explicit deterministic adapters |
| Native MQL checks | 66 checks covering preferences, locales, input handling, controls and capture bounds |
| Browser report checks | 4 checks for rendering, filters, five tabs and escaped context |
| Total | **164 automated checks passed** |

These checks do not establish live-broker execution, profitability, risk reduction, every contract specification or every display/font combination. Documentation screenshots use synthetic prices and account fixtures. See the [validation record](docs/VALIDATION.md) and [test report](TEST_REPORT.json) for the scope.

Local account data are stored under `Common/Files/AlirezaPublic`, separated by account/server. The public edition has a separate settings namespace from the personal 0.2.x edition. Your journal and account screenshots are not part of the public source distribution.

## Where the project is going

| Stage | Focus | Status |
| --- | --- | --- |
| Configurable public baseline | Editable rules, risk workflow, emotions, tools and journaling | Available in 0.3.0 |
| Broader usability | Translation review, clearer onboarding, preset exchange and wider display testing | Planned |
| Strategy extensions | A documented interface for separately validated strategy adapters | Design proposal |
| Connected workflows | Optional integrations and synchronization with explicit data controls | Exploratory |

**Strategy plug-ins, online synchronization and fully automated strategy entries are future directions. They are not shipped in 0.3.0.** Current automation is limited to the configured management routines described in the guide. Any later automated entry system needs explicit permissions, risk boundaries, recovery behavior and demo validation.

The aim is a globally usable project that people can adapt to their own process and help improve. Progress should be demonstrated through reproducible builds, concrete issues, reviewed changes and accurate documentation. See the [roadmap](docs/ROADMAP.md).

## Build and contribute

Editable source is in `Source/Alireza`. Compile `WaveProfile019.mq5` first, then `Alireza-v0.3.0.mq5`, inside the terminal's MQL5 tree. The standard Canvas library comes from MetaTrader and is not copied into this repository. [Development instructions](docs/DEVELOPMENT.md) explain module boundaries and testing.

Useful contributions include reproducible demo cases, translation corrections, accessibility/layout improvements, clearer guides and regression fixes. Include the version, expected behavior and minimal reproduction in an issue. Remove account identifiers and private information from shared logs and screenshots.

The project is maintained by [alirezamk7](https://github.com/alirezamk7). Codex assisted with implementation, regression investigation and documentation. Local development history is not presented as a past public Git history or as evidence of adoption. Independent public usage metrics are not yet available.

## License

[MIT](LICENSE). Source can be used, modified and redistributed under that license's terms. MetaTrader, broker services and data providers remain separate products with their own terms. No proprietary font archive, terminal executable or MT5 standard-library source is distributed. See [third-party notices](THIRD_PARTY_NOTICES.md).

The software is provided without a promise of profitability, loss prevention or compatibility with every broker.
