# Validation · 0.3.0 public preview

The EA and its companion indicator compiled with zero errors. The EA retains one MQL5 Market version-format warning for pre-1.0 metadata; the indicator compiled without warnings.

- 94 production-function checks passed using explicit deterministic adapters. They cover staged preflight, uncertain submissions, position buffers, stop protection, close jobs, lifecycle, timeframe selection, numeric settings and the new configurable checklist.
- 66 native MQL checks passed, including Unicode/delimiter persistence, reset-on-edit, seven locale strings/directions, numeric input, native panel creation/capture bounds and screenshot writes.
- 4 browser checks passed for the English offline report, filters, five report tabs and escaped user context. Synthetic data were used.
- The portable checks were rerun against the packaged source tree.

This is 164 automated checks, not 164 live broker trade tests. Native gallery images were visually reviewed separately; screenshot-file creation alone is not proof of layout quality.

No real account orders were opened, modified or closed during this release verification. Live broker execution, every symbol specification, every display scale, all fonts and linguistic accuracy in every locale are not established by these checks. Core language coverage is documented in the README; fallback diagnostics and report schemas can remain English.
