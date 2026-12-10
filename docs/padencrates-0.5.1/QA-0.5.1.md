# PadenCrates 0.5.1-rc1 â€” price depth correction

December 7, 2026. Target: Forever, interface 16001.

The previous Darkmoon estimate multiplied the lowest cached unit price by the entire shopping quantity. The planner now totals each available price level for complete commodity search results, excluding the player's own listings. Results expire after 60 seconds and clear after purchases and auction-house transitions. No searches or purchases are initiated by this adapter.

Incomplete, expired, or unavailable live results fall back to a clearly marked `~` lowest-price estimate. Insufficient live stock excludes that route. These quotes are observations, not price reservations; Auctionator's final purchase confirmation remains authoritative. Noncommodity items retain cached estimates.

Price-only changes no longer re-enable export of an identical shopping list. The Darkmoon catalog also corrects Rugged Armor Kit to item 15564 and its recipe; item 8173 is Thick Armor Kit and is not this turn-in.

## Functional verification

- Lua 5.1 suite: 2,128 assertions passed, including 34 new depth-pricing assertions. [Machine-readable results](tests/results.json).
- Screenshot ladder fixture: 480 items at increasing price levels total **1,628,957 copper (162g 89s 57c)**, compared with the old lowest-price estimate of 1,485,600 copper. The last price bucket is only partially consumed.
- Tests cover sorting, partial buckets, insufficient stock, own listings, malformed data, complete versus partial results, expiration, auction-house closure, purchase invalidation, fallback pricing, export identity, and corrected item IDs.
- Static validator: one TOC, 15 Lua references, no validation errors.
- Production ZIP integrity and file manifest checked; no test fixture shipped.

## Simulator verification

UIForever build 1.60.1.70450; 1280 x 720 game canvas, UI scale 0.71. The dedicated QA package supplied synthetic price levels to the production calculation and UI. This verifies arithmetic and presentation, not real server event delivery.

- [Live quantity total](tests/depth-live-total.jpg): 162g 89s 57c, corrected Rugged Armor Kit, readable labels and no overlap.
- [Cached estimate and disabled export](tests/depth-cached-disabled.jpg): `~148g56s`, explicit lowest-price label, unchanged list remains disabled; Auctionator displays Rugged Armor Kit x480.
- Actual Auctionator shopping-list export succeeded in the simulator.
- Restored the fixture-free production ZIP and reloaded: `PRODUCTION_ONLY_PASS`, zero errors and zero missing APIs. Console evidence is retained in the local release workspace.

## Installation and limits

Guarded installer checks source and prior installed hashes, backs up changed files, and verifies installed files against the release manifest. It never edits SavedVariables. The installed files were reverified for this bundled release.

Real-client commodity event delivery, purchase execution, and Darkmoon turn-ins still require in-game confirmation after `/reload`. No purchases were performed during this QA.
