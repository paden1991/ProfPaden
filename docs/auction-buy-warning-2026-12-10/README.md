# Buying guidance and connected history — 0.20.46-rc1

December 10, 2026. WoW Forever interface 16001; Auctionator 359. PadenMarket is not required.

## Buying price guidance

The existing history panel now also appears in the standard auction-house **Buy** commodity and equipment panes. Auctionator **Shopping** retains its buying panel, and **Selling** keeps its existing layout. The native Buy panel is a compact 110 units high, with native buy/bid controls left accessible. Collapsing retains the price-warning header.

- Commodities: fills the selected quantity from current available price levels, excluding the player's own quantity. The estimate includes higher listings when cheaper stock is exhausted. The exact total is retained; displayed unit prices round upward to the copper, matching Auctionator.
- Equipment: compares the lowest eligible buyout until a listing is selected, then compares that exact auction's per-item buyout. Own/account-owned and bid-only offers are excluded. If the selected auction disappears, the panel reports it unavailable instead of substituting a cheaper offer.
- **HIGH** at 10% above the prior-day reference; amber below 25%, red at 25% or more. **BELOW** at least 10% under; **NEAR AVERAGE** between those thresholds. The header includes the percentage difference for high/below prices.
- The reference equally weights observed daily averages from the prior 13 calendar days. At least three observed prior days are required, with one within three days. Today's price cannot dilute its own warning. Range-only dates are excluded; sparse/stale histories receive a neutral label instead of a recommendation.
- Missing/partial results, invalid quantities, insufficient supply and disappeared offers do not receive misleading price signals. Quotes refresh when quantity, selected auction or search results change.
- Settings > AddOns > ProfPaden - Auction history includes **Highlight high buying prices**. Collection continues when the panel or warnings are hidden. No purchase, bid or posting action is automated.

Native auction result events now feed history as well as Auctionator database updates/full scans. Saved histories remain separated by region, ruleset/realm and faction.

## Connected graph points

All plotted observations connect in chronological order. Consecutive observed dates use solid green segments; gaps and historical range-only points use dashed segments, with range connections muted. Connecting them does not create new observations or change averages. Historical low/high ranges remain distinct from observed averages.

## Functional evidence

100 Lua 5.1 checks pass: 39 existing history checks, 29 buying-price checks and 32 panel/graph checks. They cover depth pricing, own-stock exclusion, partial/insufficient results, selected expensive offers, vanished auctions, quantity/selection refresh, baseline coverage/freshness, threshold boundaries, current-day exclusion, raw event capture, native/global/unnamed panes, original-anchor restoration, combat deferral, collapse, optional companion coexistence, graph connections and copper rounding.

The full static validator reports the same 11,835 pre-existing generated media-path findings and one warning as the previous release. No finding concerns the changed files; this is not a clean full-package static pass. Changed Lua files compile under Lua 5.1. Final installation preserves SavedVariables and verifies the runtime manifest.

## Visual and simulator evidence

UIForever Forever 1.60.1.70450, Auctionator 359, 1280x720 at UI scale 0.71; PadenMarket disabled for the main checks. Source declarations used the bundled Forever 1.60.1.71139 pin d9c22e32cb240afb82bb2ecefbb78ef935333f59; runtime frame metadata supplied selection/quantity references.

- Native Buy commodity selection via actual search and clicks: Heavy Thorium Ore (248815), 10 at 22s plus 5 at 26s. One costs 22s; fifteen cost 3g50s, averaging 23s34c displayed per item. Against a synthetic 20s prior baseline, the warning changes from +10% to +17% as quantity changes.
- Native equipment pane tested with its existing SetItemKey/SetDisplayMode methods because the simulator's native browse search did not return Rune Sword. Actual row clicks changed the comparison from the 16g36s lowest offer (Near average) to the 18g03s selected offer (High +20%) against a synthetic 15g reference.
- Auctionator Shopping search and actual row clicks independently verified the same equipment selection and high warning. Commodity quantity changes matched Auctionator's exact 3g50s total.
- Sparse prior observations at days 1, 3, 6, 10 and 13 visibly connect. Native and Auctionator panel layouts preserve buy/bid buttons and item lists. Collapse keeps the warning visible.
- Synthetic histories were isolated from SavedVariables and restored before reload. No fixtures ship as game data. No purchase/bid/post was executed.
- Mouse/keyboard actions exercised. Physical controller input, live-server execution and end-to-end full-scan completion remain unverified. Native simulator API gaps are recorded separately from Lua errors.

![Standard Buy equipment: selected expensive offer](native-equipment-high.jpg)

![Auctionator Shopping: selected expensive offer](shopping-selected-high.jpg)

![Warning retained when collapsed](collapsed-warning.jpg)

Reload WoW after installation. Select an item in **Buy**, open its offers in Auctionator **Shopping**, or select an item in **Selling**. Generic search results without a selected item do not show a graph.

![Auctionator Shopping: quantity-aware price and connected sparse history](shopping-quantity-high.jpg)

Final-package reload: zero Lua errors. Simulator lacks C_AuctionHouse.GetItemKeySampleLink and C_TooltipInfo.GetItemKey. All six original addon enable choices and the non-fullscreen view were restored after testing.
