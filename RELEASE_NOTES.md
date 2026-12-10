# ProfPaden 0.20.44-rc1 — Auctionator price history

ProfPaden now records Auctionator price observations and displays a compact, collapsible 14-day chart inside its buying and selling panes. PadenMarket is not required.

- Daily averages, latest price, percentage change and week-over-week movement; prices use gold, silver and copper.
- Saved history is separated by region, ruleset/realm and faction. Equipment variants remain distinct. Missing days stay blank; available historical low/high ranges are labeled and excluded from averages.
- Settings > AddOns > ProfPaden - Auction history controls visibility and collapse. Native Auctionator purchase/posting controls remain unchanged.
- Includes the installed December profession refresh: 195 recipe corrections and 2,315 source relationships across 276 items, with qualified raid/skinning sources and cache migration.
- Includes the existing disabled-button styling correction.
- Updates the bundled PadenCrates companion to the tested 0.5.1-rc1 build already installed locally: notarization, Honored and Darkmoon planners, plus quantity-aware Darkmoon price estimates. This avoids shipping the older 0.2.1 companion over newer installations.

Validation: 39 history checks passed; buy/sell selection, collapse, settings, persistence and optional PadenMarket coexistence were checked in UIForever. The PadenCrates build retains its 2,128-assertion QA results. Both packaged runtime folders are byte-verified against the tested installed versions.

Limits: the simulator full-scan scenario stalled at 10%; offline full-scan capture tests passed, but live full-scan completion still needs in-game verification. Existing generated media-path static findings are unchanged. This is a release candidate.

Install the asset ending in `-forever.zip` through WowUp's Forever flavor, then reload WoW. Existing SavedVariables are preserved.

[History QA and screenshots](docs/auction-history-2026-12-09/README.md) · [PadenCrates QA](docs/padencrates-0.5.1/QA-0.5.1.md)
