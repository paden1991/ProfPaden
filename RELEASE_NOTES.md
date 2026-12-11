# ProfPaden 0.20.45-rc1 — Auctionator graph attachment fix

Fixes two attachment failure paths that could leave the 14-day price graph invisible: Auctionator frames created after ProfPaden handles auction-house opening, and frames exposed through their parent instead of global names.

- Retries attachment while the auction house is open; resolves Selling and both Buying panes through live frame references.
- Keeps compact collapse/expand, original list restoration and combat deferral. PadenMarket remains optional.
- Preserves existing price history, settings and price calculations. Bundled PadenCrates remains 0.5.1-rc1.

Validation: 23 panel regression checks, 39 history checks, and visual/interaction checks with installed Auctionator 359 in UIForever. Selling graph, Buying quote capture, collapse and unnamed-frame selection verified; zero Lua errors. The Selling screenshot uses isolated sample prices, removed before reload. Existing static media-path findings and simulator API gaps remain documented. Live-game confirmation remains pending.

Install the asset ending in `-forever.zip`, then `/reload`. Select an item in Auctionator **Selling**, or open its offers in **Shopping**. The graph is beneath the item listings; generic search results without an item selected do not have a graph.

[QA and screenshots](https://github.com/paden1991/ProfPaden/tree/v0.20.45-rc1/docs/auction-history-fix-2026-12-10)
