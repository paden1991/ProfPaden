# ProfPaden Auctionator history — 0.20.44-rc1

Implemented December 9, 2026 for Forever, Interface 16001. This is a self-contained ProfPaden module; Auctionator is its only price-provider dependency. PadenMarket and external collectors are not required.

## Behavior

- Stores observations in `ProfPadenDB.auctionHistory`, partitioned by region, regional ruleset / realm, and faction. Retains today plus the previous 13 UTC calendar days.
- Registers a separate Auctionator DB-update callback. Reads current prices and ages through its public v1 API, batches cache processing, and never relabels an old cached price as a newly scanned price. Existing database version 8 / decoded version 2 is recognized; unknown versions are left alone.
- Captures complete commodity and equipment searches through Auctionator's AH result notifications. Uses minimum eligible buyout per item, normalizing stacks. Equipment links and Auctionator item groups remain distinct from base commodity IDs.
- Captures completed replicate full scans through the public `C_AuctionHouse` result API, in batches. Repeated scans at unchanged prices are retained. Cache update notifications also retain current-day snapshots; concurrent cache walks coalesce a pending reread instead of launching competing work.
- Imports available historical daily low/high ranges only after calibrating the stored dates against three matching public price/age results. Those ranges are visually distinct and excluded from averages and growth. No fabricated dates or gap filling.
- Daily points average recorded minimum asking prices. Actual scan observations take precedence over cache samples for the same day. The 14-day mean gives each covered day equal weight. Change compares the first and last observed daily means; week/week compares the latest seven calendar days to the preceding seven, requiring at least three observed days in each. Missing days remain gaps.
- Latest and average prices use gold/silver/copper. Point tooltips show daily average, low/high and observation count. Asking prices do not establish completed sales or guaranteed profit.
- The 146-unit panel lives inside Auctionator Selling and both commodity/equipment buying panes. Listings reserve its space; native price entry, quantity, posting and purchase behavior remain owned by Auctionator. Collapse reduces it to 26 units; disabling restores original list anchors.
- Settings > AddOns > **ProfPaden - Auction history** offers visibility and collapsed preferences. Collection continues while the panel is hidden. English fallback is provided for all locales; translations were not added.
- If the older PadenMarket panel is installed, ProfPaden temporarily coordinates its layout while active. Its saved enabled preference is preserved; disabling the ProfPaden panel restores the older panel. This is optional compatibility, not a dependency.

## Functional evidence

`tools/verify_auction_history.py`: **39/39 Lua 5.1 checks passed** (`functional-results.json`). Covers initialization without PadenMarket, commodity/equipment isolation, same-price captures, stale cache timestamps, restart deduplication, historical range separation, averages/change/week calculations, expiration, cross-market isolation, complete-versus-partial results, stack normalization, full-scan capture, and unsupported database versions.

The three changed/new Lua files compile under Lua 5.1. Package/TOC comparison confirms only four runtime files differ from the installed 0.20.43-rc1 baseline: Core.lua, ProfPaden.toc and the two new history modules. The December profession-data refresh is unchanged.

Full package static validator: 11,835 pre-existing generated media-path findings and one texture warning, matching the preceding release's findings. **Zero findings reference the four changed runtime files.** This is not a clean full-package static pass. Full output: `static-checks.json`.

## Simulator evidence

UIForever Forever 1.60.1.70450, Auctionator 351, 1280x720 game canvas / UI scale 0.71. Bundled API declarations queried at Forever 1.60.1.71139, commit `d9c22e32cb240afb82bb2ecefbb78ef935333f59`. Public APIs and running frame/event metadata were used; Auctionator implementation source was not read or copied.

- Verified startup, price-provider registration and actual buy/sell item selection with PadenMarket and its TSM addon disabled.
- Commodity search recorded 22s for Heavy Thorium Ore. Equipment search recorded 16g36s for the exact Rune Sword auction group (`auction:15216:51:0:0`). No purchase/post operation was submitted by this module.
- Rendered 14-day fixture graphs in both Buying and Selling. The final 146-unit buy panel clears the Buy Now button; the earlier external docking and 158-unit buy layout were rejected during QA.
- Actual collapse/expand clicks worked. Buying listing returned to 348 units after switching away; disabling the selling panel restored its native 368 units.
- Settings category opened and both controls reflected current saved values.
- Observations and collapsed preference survived reload. The simulator resets its clock on reload: a stored exact quote was initially 10 seconds ahead of its reset clock and correctly filtered from the chart until time caught up. The saved timestamp and price were confirmed intact.
- With both addons enabled, ProfPaden alone was visible and listing height was 218. Disabling ProfPaden restored PadenMarket and height 206. Re-enabling ProfPaden restored 218. PadenMarket's saved enabled setting remained true throughout.
- Final package startup and compatibility run: zero Lua errors and zero missing APIs. Earlier native Auctionator interactions reported simulator-only missing APIs (commodity/buy flow and CancelSell); no production shims were added.
- The simulator's summary full scan stalled at 10%. End-to-end full-scan completion is **not verified in the simulator**; complete replicate capture is covered by offline Lua tests. Real server scanning, live-game persistence, combat/taint and physical controller hardware acceptance remain **not run**.

Buttons and point tooltips are mouse/controller-cursor accessible (tooltips also activate on click). Collapse uses a native button and disables in combat; the graph is decorative and adds no key bindings. No hardware-controller acceptance is claimed.

## Visual references

- `buy-fixture.jpg`: final 14-day buy panel, synthetic prices for display testing.
- `sell-fixture.jpg`: selling chart reference.
- `collapsed.jpg`: actual collapse interaction.
- Functional receipts and installation manifests are retained in the local release workspace.

Fixtures were isolated from SavedVariables and removed before final reload. Restored initial enabled-addon choices and Player workspace; reset the temporary browser viewport and closed the temporary test tab. No synthetic price feed is included in the package or installed SavedVariables.

## GitHub package

The release bundles ProfPaden 0.20.44-rc1 and the already-installed, verified PadenCrates 0.5.1-rc1 to avoid downgrading the existing companion. Both runtime folders are byte-checked against their tested packages and installed copies. WowUp assets end in `-forever.zip`. SavedVariables are not packaged.
