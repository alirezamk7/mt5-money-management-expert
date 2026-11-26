# Build and development

## Source layout

`Source/Alireza/Alireza-v0.3.0.mq5` is the EA entry point. The companion `WaveProfile019.mq5` indicator must be compiled first; its EX5 is embedded as an EA resource.

| Module group | Responsibility |
| --- | --- |
| Types, Storage, PublicPreferences | Shared configuration, canonical snapshots and editable checklist definitions |
| Localization, TranslationCatalog, Fonts023 | Locale selection, cached translations and installed-font selection |
| Panel, UIEngine, Cards023 | Native controls, retained bitmap surfaces, layout and hit regions |
| Trading, Stages, Execution, QuickOrder | Position calculations, preflight and execution routes |
| CloseRules, BulkClose, PendingGroups | Captured close jobs and pending-order groups |
| ToolPanel, ToolDrawing, ChartMath, ManualTools | Chart analysis tools and manual anchors |
| News, NewsActual, NewsIdentity018 | Calendar parsing, result matching and caches |
| Journal, Photos, TradePhotos, Report017 | Context capture, linked images and offline exports |

Numeric module suffixes record when modules were introduced; they remain dependencies of this release.

## Compile

1. Install MetaTrader 5 for Windows and use its MetaEditor.
2. Copy the complete `Source/Alireza` folder into the terminal data directory under `MQL5/Experts/AlirezaPublic`.
3. Open and compile `WaveProfile019.mq5` with F7.
4. Keep the generated `WaveProfile019.ex5` beside the source. Open and compile `Alireza-v0.3.0.mq5`.
5. Use the resulting EA EX5 for installation. The standard `Canvas/Canvas.mqh` dependency comes from MT5.

Compile inside the terminal MQL5 tree so MetaEditor can resolve the local indicator resource. No font archive or separate font installation is required. An MQL5 Market version-format warning may be produced for the pre-1.0 version metadata; this is separate from compilation errors.

`tools/prepare_report_template.py` regenerates `ReportTemplate.mqh` after editing the English HTML report template. Translation source data are in `translations.json`; `tools/generate_catalog.py` rebuilds the embedded catalog without changing persistence identifiers.

## Checks

Run `node tests/run.cjs` with a recent Node.js release. The included checks execute selected production MQL function bodies through explicit JavaScript adapters. They test important state transitions but do not provide a complete MQL runtime or a broker simulator with every broker behavior.

The native documentation harness in `tools/native` is separate from the EA. It uses synthetic prices/account fixtures, does not invoke execution routes, and captures the same production panel functions in MT5. It also exercises Unicode preferences and locale behavior. Running it needs its source include paths adapted to your terminal layout, as explained in `tools/native/README.md`.

Browser report checks are recorded in validation results. Their development harness uses Playwright and Chrome; they are not silently treated as portable Node-only checks.

## Storage and compatibility

Public settings use `ARPublic` terminal-global keys; tool preferences use `ARPublic2`. Local journals live under `Common/Files/AlirezaPublic/<account>_<server-hash>`. The personal edition's root and keys remain separate.

Checklist labels are UTF-8 and delimiter-encoded. Rule definitions persist; entry confirmations reset on startup and each detected new M5 candle. Snapshot/export field names remain English across locales. Keep identifiers stable when adding translations.

The UI uses right-to-left field placement for Persian/Arabic and left-to-right placement elsewhere. Wrapping also handles long CJK runs without spaces. User-authored text is marked as opaque when routed through the UI localization layer.

## Scope of future work

Do not add a strategy plug-in or autonomous entry feature by presenting it as a simple translation change. Such work needs a separate execution design, explicit permissions, state recovery, risk-boundary tests and demo validation.
