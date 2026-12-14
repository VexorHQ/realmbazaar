# Security notes — RealmBazaar

Audit pass on 12 Dec 2026, after the v1 deploy to Onyx. Fixes below
are in the v2 code (`r/market/`), redeployed the same day as
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market`
(TX `Xz1f70WtDKvcjn9fEGU4eh8OjqFxRBv6p8ReEUXJoyM=`, height 1810019).
v1 in `deploy/` is superseded and should not be used.

Audit round 2 (13 Dec 2026) shipped as v3:
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar3/market`
(TX `xJfanW4lK98d+qEy2OtfvO1II4EnrItPuWRbltZ0RKo=`, height 1810989).
v3 later went live and its escrow was proven. Audit round 3 shipped
as v4 (`realmbazaar4/market`, TX
`qgqKqlVwa3IijYgZRHoHgXMeNmE3O2ZpcfT26l1FBv0=`, height 1853679),
live on Onyx 14 Dec 2026 with a full escrow run; v4 is official.

## Fixed in v2

| Severity | Finding | Fix |
| --- | --- | --- |
| High | `ClaimAdmin` first-caller-wins: anyone could claim admin in the first block after the package goes live, then mis-settle disputes and pull fees. Init runs in the approver's tx, so caller-capture at init would hand admin to the approver instead. | Admin hardcoded as deployer literal (`designatedAdmin`), set at init; `ClaimAdmin` rejects everyone else. |
| Medium | Anyone could list a realm in someone else's address namespace and sell it. | Address-namespace paths (`gno.land/r/g1.../...`) only listable by that address. |
| Medium | Same realm path could be listed active twice and sold twice. | One active listing per path. |
| Medium | User text reached Render Markdown nearly raw (only `\|`/newline escaped): phishing links/images, HTML, fake "verified" headings. | Full Markdown/HTML escaping for all user fields, description included. |
| Medium | Getters returned pointers into realm state; an importing realm could mutate listing/tx status. | Getters return copies. |
| Low | `FeeFor` overflowed int64 at extreme prices (`price*2`). | `price/50`, plus a max-price cap. |
| Low | Unbounded title/description/comment/dispute text: state bloat, heavy Render. | Length caps on every user input. |
| Low | Verify accepted empty notes and cancelled listings; dispute response could be overwritten repeatedly. | Guards: note required, cancelled not verifiable, one seller response. |

Escrow core checked and left as-is: exact-send buy, sold flag flips
before any payout, buyer-only confirm, CEI ordering in
`ConfirmReceipt`/`ResolveDispute`/`WithdrawFees`, admin cannot reach
escrowed funds (fee balance only), double-buy/double-confirm/
double-resolve all rejected by status checks. 36/36 tests green,
including one regression test per fix above.

Reviews are proof-of-transaction only (buyer/seller of a settled tx,
one each). `SellerReputation` counts buyer ratings only, so a seller
cannot inflate their own score.

## Fixed in v3 (deployed 13 Dec 2026, live 14 Dec)

| Severity | Finding | Fix |
| --- | --- | --- |
| Medium | No escrow timeout: a silent buyer locked the seller's funds forever; the only exits were buyer confirm or an admin-settled dispute. | 14-day deadline stamped at `Buy` (`DeadlineUnix`, block time). Past it, with status still `escrow`, anyone may call `ClaimEscrowTimeout` — funds go to the seller minus fee, never to the caller. Release-to-seller, not auto-refund: realm handover is off-chain, so auto-refund would let a buyer take the handover and the refund. An open dispute (status `disputed`) blocks the claim until the admin settles, so a buyer who disputes in time cannot be timed out. Boundary is `>=` deadline, tested at exactly the deadline and 1 second before. Block time over block height: validator drift is seconds, the window is 14 days; block duration is not a calendar guarantee. |
| Low | Render/search returned every listing; output and scan grew without bound (listing-spam DoS on the home page). | Render pages at 20 (`page/<n>`); `ListingsPage` is O(limit), `SearchListingsPage`/`ListingsByCategoryPage` stop scanning once the page (+1 for `hasMore`) is filled; limit clamped to 50. Unpaginated getters kept for compatibility, documented as unbounded. |

Sibling-function check for the new payout path: `ConfirmReceipt`,
`ClaimEscrowTimeout`, and `ResolveDispute` all guard on status, set
status + accounting before `payOut` (CEI), and pay only the
transaction's buyer/seller. `WithdrawFees` still reaches only the fee
balance. 42/42 tests green (6 new).

Residual timeout risk, stated plainly: a buyer who neither confirms
nor disputes for 14 days loses the escrow even if the realm was bad —
the deadline is disclosed in `guide`, on the listing page, and on
`tx/<id>` before that can happen. A seller who delivers nothing and
waits out a sleeping buyer also collects; that is the same trade-off
every timed escrow makes, and the dispute window is the buyer's
protection.

## Known limitations (not fixed)

- Ownership/control transfer of the sold realm is an off-chain
  agreement; the realm escrows payment and polices it via disputes.
  A GRC-721 wrapper was rejected: wrapping a path does not move
  control of the realm at that path.
- Named namespaces cannot be ownership-proven in-realm; they rely on
  admin verification.
- No escrow timeout **on deployed v2**: a silent buyer locks funds
  until they act. Fixed in v3/v4; use v4.
- Single admin (verify/dispute/fees). Multisig/DAO admin is the
  post-hackathon step; rent-to-own/trial was rejected as scope creep
  with no enforcement mechanism for "returning" a realm.
- Pagination bounds Render/search output. v4 made `SoldCount` and
  `EscrowHeld` O(1) counters; `SellerReputation`, duplicate-listing
  checks, and deep search pages still scan records (no index yet).

## Fixed in v4 (audit round 3, live 14 Dec 2026)

| Severity | Finding | Fix |
| --- | --- | --- |
| Medium | A buyer could open a dispute after the 14-day deadline, before anyone claimed the timeout, freezing escrow indefinitely and contradicting the guide. | `OpenDispute` rejects at/after `DeadlineUnix`; boundary tested. |
| Medium | The same seller could relist and sell the same realm path again after a completed sale. | Same-seller relist of a sold path is rejected. |
| Low | Verification badge could be added after sale, influencing an escrow already funded. | `VerifyListing` only accepts active listings. |
| Low | Non-canonical paths (`gno.land/r/demo`, spaces, empty segments, traversal) and empty categories were accepted; listing creation was not restricted to direct user calls. | Canonical path validation, required category, trimmed fields, direct-user-call guard. |
| Low | `FeesCollected` dropped after withdrawal, so the label overstated lifetime fees; sold/escrow aggregates iterated all records. | `FeesAwaitingWithdrawal` + lifetime `TotalFeesCollected`, O(1) counters, saturating accounting, lifecycle events. |

44/44 tests green. Live v4 escrow: 10,000,000 ugnot held, then
9,800,000 paid to seller and 200,000 fee retained (receipts in
`live-escrow-v4/`; demo between wallets we control).

## Added in v5 (live 14 Dec 2026)

Verification queue (`RequestVerification`): seller-only, direct user
call, active + unverified listings only, one pending request per
listing, message length-capped, cleared on verify and on cancel —
no stale queue entries. `UpdatePrice`: seller-only, active listings
only, same price bounds as creation; escrow snapshots the price at
`Buy`, so repricing can never alter a funded transaction.
Discovery/storefront Render routes are read-only, escape all user
text, and bound rows to `maxPageLimit`. `AuditTotals` is a read-only
invariant (open escrow sum vs counter); it scans transactions, so it
is an audit tool, not a hot path. 49/49 tests green. Live v6 escrow:
10,000,000 ugnot held, 9,800,000 paid to seller, 200,000 fee retained
(receipts in `live-escrow-v7/`; demo between wallets we control).

## Audit round 4 (v6)
Sibling-function check: `UpdatePrice`/`MarkDelivered` require direct user calls; `VerifyListing` rejects already-verified; Buy clears pending verification queue (stale queue bug fixed); delivery marking cannot release funds; revoke only active verified listings. Live v6 escrow receipts in `live-escrow-v7/`.

Audit round 4 (v7): accepted-offer reservation blocks other buyers, reprice and
cancel; expired offers cannot be accepted; delivery cannot be marked after the
escrow deadline; terminal transitions (double confirm/timeout/dispute/review)
reject. 49/49 tests.
