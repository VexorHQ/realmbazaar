# RealmBazaar — judging map

One version to evaluate: **v7 live on Onyx**
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market`
· https://onyx.testnets.gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market
· video https://youtu.be/bHLVi-gFOAA · repo https://github.com/VexorHQ/realmbazaar

## Technical quality (40%)
- Real Gno realm, stdlib only: listings, exact-send escrow, 2% fee,
  buyer confirm, dispute + seller response + admin settlement,
  14-day timeout (disputes must open before the deadline),
  proof-of-transaction reviews and seller reputation, search/category,
  pagination, newest-first Render, `user/<address>` escrow view,
  lifecycle events, O(1) sold/escrow counters, public verification
  queue, seller `UpdatePrice`, `AuditTotals` invariant getter,
  buyer offers with accepted-offer reservation, lifecycle route.
- Three audit rounds (`SECURITY.md`): admin front-running, namespace
  ownership, duplicate/same-seller-resale, Markdown injection, getter
  copy isolation, fee overflow, timeout boundary, late-dispute freeze.
- 49/49 tests green; live escrow proven on v7 via accepted offer with TX hashes and exact
  balances (`live-escrow-v7/LIVE-ESCROW.md`).

## User appeal (20%)
- Finished realms are tradable today only OTC with payment up front.
  RealmBazaar gives discovery (`active`/`verified`/`category/<name>`
  routes, seller storefronts, search/newest), a public verification
  queue, a verification
  mark with an on-chain note, reputation that cannot be bought, and
  payment that only moves on confirmation, dispute settlement, or the
  disclosed deadline. Sellers get a public storefront; buyers see fee,
  deadline, verification status, and seller history before paying.

## Creativity (20%)
- A marketplace whose inventory is finished Gno realms themselves,
  implemented as a realm: listing, verification record, escrow,
  dispute, and reputation all live in one on-chain program with its
  own Render UI — no separate frontend or backend to trust.

## Documentation & demo (20%)
- README (architecture, trust model, how to run locally, limitations),
  DEMO.md (reproducible walkthrough), SECURITY.md (audit rounds),
  MAINNET-RUNBOOK.md, LICENSE (MIT), live receipts, and a 62-second
  English demo video.

## Honest limits
Verification is admin-checked (a realm cannot HTTP-fetch), escrow
holds payment only, realm handover is off-chain, the admin is a single
hardcoded address (multisig/DAO is the roadmap), and the live demo ran
between wallets we control. Mainnet deployment follows the organizer
GNOT grant after screening; the runbook is prepared (~30 minutes).
