# Performance Refactor

## Completed

- Removed several `FutureBuilder` rebuild loops
- Moved shared app state to Riverpod
- Added derived-data caching for city discovery in `main.dart`
- Shared favorites and restaurants state across pages
- Reduced repeated sorting and filtering inside build methods

## Current Hotspots

- `main.dart` still contains a large home-screen build tree
- Some large localized maps are still stored as static in-code dictionaries
- Several image-heavy screens rely on network images without central caching strategy

## Refactor Principles

- Compute once, render many
- Keep async loading out of `build`
- Store shared data in providers, not widget state
- Use feature-level state objects for filter and booking flows
- Prefer linearly scanned ranking over full list sort if only one best item is needed

## Next Technical Refactors

- Extract home-screen sections from `main.dart` into widgets
- Add image placeholders and unified loading states to all image surfaces
- Introduce lightweight pagination or segmented loading for very large restaurant catalogs
- Move AI chat prompt processing off the widget tree into a provider or use case
- Add golden benchmarks for expensive list screens
