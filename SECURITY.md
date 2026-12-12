# Security notes — RealmBazaar

Audit pass on 12 Dec 2026, after the v1 deploy to Onyx. Fixes below
are in the v2 code (`r/market/`), redeployed the same day as
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market`
(TX `Xz1f70WtDKvcjn9fEGU4eh8OjqFxRBv6p8ReEUXJoyM=`, height 1810019).
Both packages are still `inert` (approver service degraded); v1 in
`deploy/` is superseded and should not be used.

Audit round 2 (13 Dec 2026) shipped as v3:
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar3/market`
(TX `xJfanW4lK98d+qEy2OtfvO1II4EnrItPuWRbltZ0RKo=`, height 1810989).
v3 is also `inert` in the approver queue; v2 remains the official
path until v3 is enabled.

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

## Fixed in v3 (deployed 13 Dec 2026, inert in approver queue)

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
  until they act. Fixed in v3 above, deployed and pending approver enable.
- Single admin (verify/dispute/fees). Multisig/DAO admin is the
  post-hackathon step; rent-to-own/trial was rejected as scope creep
  with no enforcement mechanism for "returning" a realm.
- Pagination bounds Render/search output (v3), but
  `SoldCount`/`EscrowHeld`/`SellerReputation`/duplicate-listing check
  still iterate all records, and deep search pages still scan from the
  start (no index). Fine at hackathon scale; counters/indexes next,
  kept out of the timeout change on purpose.
