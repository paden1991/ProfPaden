# Auctionator graph attachment fix — 0.20.45-rc1

December 10, 2026. Forever interface 16001; Auctionator 359 installed and tested. PadenMarket is optional.

## Issue and fix

The previous panel required global frame names and attempted its initial attachment during addon/auction-house events. An Auctionator window created later in the same event could leave the panel uncreated; a window exposed through its parent's child reference instead of a global could leave it invisible. The simulator supplies global aliases, masking the second failure mode in the earlier checks.

The panel now resolves Selling through the auction-house parent and Buying through its shopping-window children, retaining older global references as fallbacks. A single lightweight driver retries attachment while the auction house is visible. It starts before Auctionator's frames exist and defers layout in combat. No price calculations, history storage, purchase or posting actions changed.

The user's saved history already held 7,757 items, with neither disabled nor collapsed set. This established that collection was working. Their exact live UI state could not be captured while they were away from the auction house; these are reproduced attachment defects, not a claim of confirmed live-game root cause.

## Functional evidence

- 23 Lua 5.1 panel checks: late creation without a second event, unnamed parent/child frames, old named frames, both buying panes, tab changes, collapse, disable/re-enable, close/reopen, combat deferral, and optional PadenMarket loaded after panel creation.
- The previous panel fails the new startup regression. In the simulator, removing the Selling global alias hides the old panel while the selling window remains visible; the corrected panel stays visible.
- All 39 history/data regression checks pass. Existing saved history and settings are preserved.
- Only Core.lua (version), ProfPaden.toc (version), and AuctionHistoryPanel.lua change from 0.20.44-rc1. Package installation backs up those files and verifies the complete installed runtime manifest.

## Visual and runtime evidence

UIForever, Forever 1.60.1.70450, Auctionator 359; 1280x720, UI scale 0.71. Pinned API declarations: Forever 1.60.1.71139, d9c22e32cb240afb82bb2ecefbb78ef935333f59. No newer Blizzard API contract is required for this change.

- First auction-house opening attaches after startup. Selling item selection, compact collapse/expand, Shopping item selection and global-alias removal were exercised.
- Heavy Thorium Ore (248815) search captured the simulator's 22s current unit quote and displayed it in Buying. No purchase/post action was performed.
- Selling's 14-day line uses a synthetic fixture solely for visual inspection. The original item history was restored before reload. No sample prices ship in the addon.
- Zero Lua errors during these checks. Native Auctionator calls encountered three simulator gaps: C_AuctionHouse.CancelSell, C_AuctionHouse.GetItemKeySampleLink, C_TooltipInfo.GetItemKey. No shims were added.
- Mouse interaction checked. Existing native toggle remains cursor-accessible; physical controller input and live-game acceptance were not run.

![Selling graph with sample prices](selling-359.jpg)

![Buying with an actual simulator search quote](buying-359.jpg)

![Collapsed panel](collapsed-359.jpg)

In game, reload, open Auctionator **Selling** and select an item; for buying, open **Shopping** and then an item's offers. The graph appears beneath the item listings. Generic result lists with no selected item do not have a graph.

Static validation reports the same 11,835 pre-existing generated media-path findings and one texture warning as 0.20.44. No finding involves the changed files; this is not a clean full-package static pass.

Final package reload with PadenMarket enabled: ProfPaden panel visible, 218-unit listing, disable/re-enable successful, companion preference retained, no leftover visual fixture and zero Lua errors. Original enabled-addon choices restored and temporary QA tab closed.
