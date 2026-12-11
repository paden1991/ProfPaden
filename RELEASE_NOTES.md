# ProfPaden 0.20.46-rc1 — Buying price guidance and connected graphs

The 14-day history panel now supports the standard Buy page as well as Auctionator Shopping and Selling. It highlights when a purchase is high against prior observed prices, and all plotted history points connect.

- Quantity-aware commodity estimates include higher price levels when cheap stock runs out. Equipment uses the exact selected buyout, or the lowest eligible offer until one is selected.
- HIGH at 10% above the prior-day reference, red at 25%; BELOW and NEAR AVERAGE provide quieter context. Warnings remain visible when collapsed.
- Requires three prior observed days, including one within three days. Today's price and historical range-only dates are excluded from the reference. Sparse/stale data, incomplete results and unavailable quantities are labeled explicitly.
- Solid lines connect consecutive observations; dashed lines bridge missing days and range-only points without manufacturing samples or changing statistics.
- Settings can hide buying warnings. Saved history and other settings are preserved; PadenMarket is not required. PadenCrates remains 0.5.1-rc1.

Validation: 100 Lua 5.1 functional checks; native Buy and Auctionator Shopping visual/interaction checks with Auctionator 359. The 15-item commodity total matched Auctionator at 3g50s; choosing a higher equipment listing changed its warning to +20%. Visual tests used isolated prior-price fixtures, restored before reload. Existing static media-path findings and simulator API gaps remain documented. Live-game acceptance is pending; no purchase or posting behavior is automated.

Install the `-forever.zip` asset and `/reload`. Select an item in Buy, open its offers in Shopping, or select an item in Selling.

[QA and visual references](https://github.com/paden1991/ProfPaden/tree/v0.20.46-rc1/docs/auction-buy-warning-2026-12-10)
