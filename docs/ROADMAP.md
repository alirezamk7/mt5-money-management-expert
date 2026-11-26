# Development roadmap

This page describes proposals. It does not promise delivery dates or present planned features as already implemented.

## First public preview

The 0.3.0 baseline removes private strategy assumptions, adds editable checklist/context labels, provides seven locale choices, reduces font options and documents existing trade-management behavior. Core translations and native-script rendering need community review.

## Near term: make the public edition easier to maintain

- Review terminology and layout with native speakers; extend English fallback diagnostics into every locale.
- Add portable, versioned checklist preset import/export with explicit preview before applying a preset.
- Extend native UI coverage across display scales, panel sizes and supported Windows fonts.
- Improve onboarding for broker specifications, account mode and the distinction between preview and submission.
- Reproduce order-management cases on demo accounts before broadening execution claims.

Acceptance should include recoverable settings, clear state transitions, passing regression checks and documentation that matches the release.

## Later: strategy extensions

A proposed strategy interface would separate a strategy's observations, proposed entries and execution permissions. It should expose what the strategy can read, require user-visible risk constraints, log decisions and support demo evaluation before enabling automated entry.

No plug-in API is shipped in 0.3.0. Compatibility, sandboxing, strategy configuration and failure handling must be designed before third-party strategies are advertised as supported.

## Exploratory: connected workflows

Optional online synchronization, shared presets and external integrations may be evaluated. Current local storage should remain understandable and useful independently. Any connected feature needs an explicit data model and user control over what leaves the terminal.

## What success would look like

A reproducible build, issues that can be demonstrated on demo accounts, clear translations and a documented maintenance process are more useful milestones than unverified claims of profitability, adoption or risk reduction.
