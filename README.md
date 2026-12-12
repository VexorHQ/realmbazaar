# RealmBazaar

A marketplace realm for buying and selling finished Gno realms, with the
payment held in escrow inside the realm until the buyer confirms.

Built for the Gnome Tavern Hackathon 2026 (DoraHacks × Gno.land).
Independent entry — not affiliated with or endorsed by Gno.land.

## Status (13 Dec 2026)

- Deployed to the Onyx testnet (`onyx-1`). The official path is v2:
  - Realm path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market`
  - Deploy (addpkg) TX hash: `Xz1f70WtDKvcjn9fEGU4eh8OjqFxRBv6p8ReEUXJoyM=`, height 1810019
  - Deployer: `g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h`
  - Web: https://onyx.testnets.gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
- The first deploy (v1, `realmbazaar/market`, TX
  `ofy3goIm6G3g7NlFWTob0KlmZOOKXvO33D9vTBNUzpY=`, height 1807603) is
  superseded and should not be used: its first-caller `ClaimAdmin`
  could be front-run the moment the package goes live (see below).
  It stays on-chain inert and cannot be removed; v2 replaces it.
- The package is currently **`inert`** — "waiting for a package approver
  to enable it" (`vm/qpkgmeta_json`). The gpas approver service was
  degraded when we deployed, so the realm cannot be called or rendered
  yet. This is an infrastructure wait, not a code change: nothing in the
  realm needs to change for it to go live.
- Because of that, the live escrow flow (demo listing → verify → buy →
  confirm → payout) is **not proven on Onyx yet**. It is proven
  locally: **43/43 tests green** on the next-version candidate in
  `r/market/` (see below), 42/42 on the deployed v3 code, 36/36 on
  the deployed v2 (`gno test`, plus clean `gno fmt` / `gno lint`),
  and Render was checked over HTTP via `gnodev` (home, guide, stats,
  and the candidate `user/<address>` view, all 200). We will update
  this section with the live transaction
  hashes once the package is enabled — we are not claiming a live
  escrow run we have not done.
- **v3 deployed (13 Dec 2026):** audit round 2 added a 14-day escrow
  timeout (`ClaimEscrowTimeout`, see below) and paginated browsing
  (`ListingsPage` / `SearchListingsPage` / `ListingsByCategoryPage`,
  Render route `page/<n>`, 20 per page). Broadcast as v3:
  `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar3/market`,
  TX `xJfanW4lK98d+qEy2OtfvO1II4EnrItPuWRbltZ0RKo=`, height 1810989,
  gas used 51,984,423, 42/42 tests green. v3 is also `inert` in the
  same approver queue. **v2 remains the official submission path
  until v3 is enabled**; the no-timeout limitation below still
  applies to v2.
- **Next-version candidate (not deployed):** `r/market/` now carries
  fully English Render strings (home/listing/tx/stats/guide, status
  and verification labels, Render error pages; the verified mark
  reads "Verified — an admin checked this realm path is live and the
  promised functions exist.") plus a read-only `user/<address>` view
  of open escrows grouped Active / Disputed / Timed out. No escrow
  logic, fee, or numbers changed. **43/43 tests green** locally, and
  Render was verified over HTTP via `gnodev`. This candidate is
  **not** the official path: it needs a redeploy and the maintainer's
  approval before it replaces anything — v2 remains the official
  submission path and v3 stays in the approver queue, both `inert`.
  One honest leftover: transaction panic messages are still in
  Indonesian in this candidate; translating them is a separate
  string-only change.
- **v2 hardening (deployed 12 Dec 2026):** an audit pass after the v1
  deploy found that v1's `ClaimAdmin` (first caller wins) could be
  front-run the moment the package goes live. v2 hardcodes the admin
  as the deployer address, caps price/input sizes, rejects listings
  in someone else's address namespace, blocks duplicate active
  listings, escapes user text in Render, and returns copies from
  getters. The v1 source is kept untouched in `deploy/` for
  comparison; the exact v2 package broadcast is in `deploy-v2/`.

## Why

Trading a finished realm today is OTC: a chat thread, a stranger's
description, and payment up front with no recourse if the realm is not
what was promised — or does not exist at all. Sellers have the mirror
problem: finished realms nobody can find, and no reputation that
carries from one sale to the next.

RealmBazaar puts the listing, the verification mark, seller
reputation, and the money in one realm. The buyer's payment sits in
escrow, and it only moves when the buyer confirms receipt or an admin
settles a dispute:

```
Buyer --Buy(exact price)--> [ Escrow in realm ] --ConfirmReceipt--> Seller (price - 2%)
                                  |
                                  +--OpenDispute--> Admin decides:
                                  |                   refund Buyer in full, or
                                  |                   release to Seller (price - 2%)
                                  +--WithdrawFees--> Admin (collected 2% fees only)
```

## Architecture

```mermaid
flowchart LR
    Seller -->|CreateListing| Realm["RealmBazaar realm<br/>listings, escrow, disputes, reviews"]
    Buyer -->|Buy: exact price in ugnot| Realm
    Realm -->|ConfirmReceipt / escrow timeout: price - 2%| Seller
    Realm -->|dispute refund: full price| Buyer
    Admin -->|VerifyListing, ResolveDispute, WithdrawFees| Realm
    Admin -.->|checks off-chain: path is live,<br/>promised functions exist| Listed["Listed realm<br/>gno.land/r/..."]
    Seller -.->|lists| Listed
```

Three actors, one realm. Sellers and buyers need no role or account
beyond their Gno address; the realm itself holds the escrowed funds
and enforces every release rule in code. The admin exists because of
one hard limit: **a Gno realm cannot HTTP-fetch**, so the realm
cannot go and check whether a listed realm path is live or whether
its promised functions exist. Verification is therefore an admin's
signature, not a bot — an admin checks the path off-chain, then
records the mark and a note on-chain with `VerifyListing`. The same
admin settles disputes and withdraws collected fees, and nothing
else: even a compromised admin cannot redirect escrowed funds to
itself (see "The admin" below, and the multisig/DAO roadmap under
"What's next" for removing the single-admin point).

## How it works

Anyone can list and anyone can buy — there are no seller/buyer roles.
Your Gno address is your identity.

1. **List** — seller calls
   `CreateListing(realmPath, title, description, category, priceUgnot)`.
   Price must be > 0 and the path must start with `gno.land/r/`.
2. **Verify** — the admin checks the realm path is live and the
   promised functions exist, then marks the listing with
   `VerifyListing(id, note)`. See the honesty note below.
3. **Buy** — buyer calls `Buy(listingID)` sending exactly the price in
   ugnot. Wrong amount, wrong denom, no send, a second buy, or a
   cancelled listing are all rejected. The listing flips to `sold`
   immediately, so it cannot be bought twice. The money stays in the
   realm — it does not go to the seller yet.
4. **Confirm** — buyer calls `ConfirmReceipt(txID)`. Only the buyer can.
   The seller receives the price minus the marketplace fee.
5. **Dispute** — if the realm is not as described, the buyer calls
   `OpenDispute(txID, reason)`, the seller answers with
   `RespondDispute(disputeID, response)`, and the admin settles with
   `ResolveDispute(disputeID, refundBuyer)`: full refund to the buyer
   (no fee taken) or release to the seller (fee taken).
6. **Review** — after a transaction settles either way, buyer and seller
   can each leave one `AddReview(txID, rating 1–5, comment)`. Only the
   two parties to a settled transaction can review it (proof of
   transaction), so random addresses cannot spam ratings.
   `SellerReputation(seller)` aggregates released/refunded counts and
   buyer ratings from on-chain history — reputation that cannot be
   bought or transferred, shown on every listing page.
7. **Cancel** — seller can `CancelListing(id)`, but only before anyone
   has bought it.

Escrowed funds leave the realm through exactly three doors in the
current code: `ConfirmReceipt`, `ResolveDispute`, and
`ClaimEscrowTimeout`. The timeout is **14 days from `Buy`**: if the
buyer neither confirms nor opens a dispute within that window, anyone
can call `ClaimEscrowTimeout(txID)` and the funds release to the
seller (minus the 2% fee) — the caller cannot redirect them. The
direction is deliberate: handing over a realm is off-chain (admin
rights, repo, docs), so an automatic refund would let a buyer receive
the handover, stay silent, and get their money back too. An open
dispute freezes the timeout completely until the admin settles, and
the deadline is shown on the `tx/<id>` page and in `guide`, so the
buyer knows the window up front. The clock is block time
(`time.Now()`), not block height — Onyx block duration is not a
calendar promise. **The deployed v2 package predates this**: on v2
there is still no deadline and a silent buyer locks funds until
someone acts. The timeout ships in v3 (`realmbazaar3/market`, deployed 13 Dec, inert in the approver queue).

### Fee

**2% of the price**, integer division, taken only when funds release to
the seller: `FeeFor(price) = price / 50` (identical to `price * 2 / 100`,
without the int64 overflow at extreme prices). Example: price
10,000 ugnot → fee 200, seller receives 9,800. A dispute refund returns
the full 10,000 to the buyer. Collected fees sit in the realm until the
admin pulls them with `WithdrawFees`. The admin cannot touch escrowed
funds — `WithdrawFees` only reaches the fee balance.

### Verification, honestly

`VerifyListing` is an admin's signature, not an automated check. A Gno
realm cannot HTTP-fetch, so the realm itself cannot go look at another
realm's live page. The admin checks manually — path live,
promised functions present — then records the mark and a note on-chain.
Unverified listings can still be bought, but Render shows a clear
warning telling the buyer to open the realm path and read the code
first. Verification means "this path exists and does roughly what the
listing says", not "this realm is safe or bug-free". Read the code
before you buy; the listing page says so too.

### The admin

One admin, hardcoded in the code as the deployer address
(`designatedAdmin`) and set from initialization. An earlier
first-caller `ClaimAdmin` design was dropped in the v2 audit: anyone
watching the chain could have claimed admin in the first block after
the package went live, then settled disputes in their own favour and
pulled the fees. Realm initialization runs inside the approver's
transaction on Onyx, so the admin cannot be captured from the caller
at init either — a literal is the honest option. `ClaimAdmin` remains
only as a compatibility stub that rejects everyone except the
designated admin, and the admin is already set, so it always rejects.

The admin exists for three things only: `VerifyListing`,
`ResolveDispute`, `WithdrawFees`. Trading itself needs no role. This
is still a centralization point — a dishonest or compromised admin can
mis-settle a dispute and mark fake listings verified — and a
multisig/DAO admin is the obvious post-hackathon step. What the admin
cannot do, even compromised, is take escrowed funds directly:
`WithdrawFees` only reaches the collected-fee balance, and escrow
leaves only to the buyer (refund) or seller (release) of that
transaction.

## Browsing (Render)

The realm renders its own UI as Markdown — no separate frontend:

| Route | What you get |
| --- | --- |
| *(empty)* | Home page 1: totals + listing table (price, status, verification, seller), 20 per page |
| `page/<n>` | Home page n (v3; v2 renders all listings on one page) |
| `listing/<id>` | Detail: path, price, fee split, verification note, buy instructions, transaction history |
| `tx/<id>` | Transaction: status, escrow amount, dispute + reviews |
| `user/<address>` | Open escrows for one address (as buyer or seller), grouped Active / Disputed / Timed out — next-version candidate only, not in deployed v2/v3 |
| `stats` | Listings, sold count, released volume, escrow held, fees, admin |
| `guide` | How to sell/buy, the 2% fee, and the verification warning |

Search helpers for callers: `SearchListings(keyword)`,
`ListingsByCategory(category)`, and the paginated variants
`ListingsPage(offset, limit)`, `SearchListingsPage(keyword, offset,
limit)`, `ListingsByCategoryPage(category, offset, limit)` (limit
clamped to 50, each returns the page plus `hasMore`; search/category
scans stop once the page is filled). The unpaginated getters remain
for compatibility but return everything — new callers should page.
Plus getters (`GetListing`,
`GetTransaction`, `GetDispute`, `ReviewsForTx`, `EscrowHeld`,
`FeesCollected`, `TotalVolume`, …).

## Calling it

With `gnokey` against Onyx (once the package is live), the shape is:

```sh
gnokey maketx call \
  -pkgpath "gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market" \
  -func "CreateListing" \
  -args "gno.land/r/<you>/<your-realm>" -args "My realm" \
  -args "What it does" -args "tools" -args "10000" \
  -gas-fee 1000000ugnot -gas-wanted 20000000 \
  -chainid "onyx-1" -remote "<onyx rpc>" <your-key>
```

`Buy` is the same call with `-func "Buy" -args "<listingID>"` and
`-send "<price>ugnot"` — exactly the price, no more, no less.

## Tests

```sh
export GNOROOT="$HOME/.gno/gno" PATH="$HOME/.gno/bin:$PATH"
cd r/market
gno fmt -w . && gno lint . && gno test -v .
```

Latest local run (13 Dec 2026, gno v1.8.0): **43 passed, 0 failed**
(`ok . 15.68s`), `gno fmt` and `gno lint` clean. That is the
next-version candidate; the deployed v3 package is the same suite
minus the candidate's user-escrow-view test (42/42), and deployed v2
is 36/36.

43 tests in `r/market/market_test.gno` cover: listing validation
(price, empty fields, bad path), admin claim-once, verify-only-admin,
search + category filter, fee math, buy with exact send and rejection
of under/over/wrong-denom/no send, double-buy and cancelled-listing
rejection, non-user-call rejection, confirm-only-buyer, payout of
9,800 on a 10,000 price with the 200 fee recorded, double-confirm
rejection, cancel rules, escrow funds not leaking on buy/verify,
reviews (parties only, settled only, rating 1–5, one per party),
dispute refund vs release, dispute permissions, fee withdrawal, all
Render routes, and unknown-ID getters. The v2 audit added tests for:
admin front-running, fee overflow at maxInt64, price/input-size caps,
address-namespace ownership, duplicate active listings, verification
guards, one-shot dispute responses, Markdown/HTML injection in Render,
getter copy isolation, and seller reputation. Audit round 2 added:
timeout set at buy, early-claim rejection (including 1 second before
the deadline), claim exactly at the deadline by a third party paying
the seller (not the caller), dispute freezing the timeout, and
pagination bounds for listings/search/category/Render. The
next-version candidate adds: English Render strings asserted exactly
(including the production verification sentence), and the
`user/<address>` escrow view across Active, Timed out (exactly at
the deadline), Disputed, empty, and invalid-address cases.

Two v1.8.0 testing notes that cost us time, left here for the next
person: `testing.SetRealm` must be called directly in the test body
(calling it from a helper loses the effect when the helper returns),
and helpers that call crossing functions must be non-crossing with the
realm as the last parameter. Details are in the header comment of
`market_test.gno`.

## Run it locally

Step by step (verified 13 Dec 2026 with gno v1.8.0):

1. Install the Gno toolchain (`gno`, `gnodev`, `gnokey`, `gnoweb`)
   and point the environment at it. In this project's environment
   that is:

   ```sh
   export GNOROOT="$HOME/.gno/gno" PATH="$HOME/.gno/bin:$PATH"
   gno version   # v1.8.0
   ```

   Adjust the paths if your toolchain lives elsewhere.
2. Clone this repo and enter the realm package (the directory with
   `gnomod.toml`; its module path is `gno.land/r/realmbazaar/market`):

   ```sh
   cd gnome-marketplace/r/market
   ```
3. Run the test suite first — expect **43 passed, 0 failed**:

   ```sh
   gno fmt -w . && gno lint . && gno test -v .
   ```
4. Start the local node with the web interface (`gnoweb` is served
   by `gnodev` itself; no separate process needed):

   ```sh
   gnodev local -web-listener 127.0.0.1:8898
   ```

   Leave it running. If port 8898 or the default node RPC port
   26657 is taken, pick others, e.g.
   `-web-listener 127.0.0.1:8899 -node-rpc-listener 127.0.0.1:26658`.
   First start takes a few seconds while packages load.
5. Open the realm in a browser (Render routes follow the colon):

   - Home: http://127.0.0.1:8898/r/realmbazaar/market
   - Guide: http://127.0.0.1:8898/r/realmbazaar/market:guide
   - Stats: http://127.0.0.1:8898/r/realmbazaar/market:stats
   - Your escrows: http://127.0.0.1:8898/r/realmbazaar/market:user/<your-g1-address>
   - A listing: http://127.0.0.1:8898/r/realmbazaar/market:listing/1
     (a clean "Listing not found" until someone creates listing 1)

   All of these returned HTTP 200 with the English candidate strings
   in our check.
6. To exercise calls locally, use the `gnokey maketx call` shape
   under "Calling it" with `-pkgpath "gno.land/r/realmbazaar/market"`,
   `-chainid "dev"`, and `-remote "http://127.0.0.1:26657"` against
   a `gnodev` premine/default account. Note the admin is hardcoded
   to the deployer address, so `VerifyListing` / `ResolveDispute` /
   `WithdrawFees` only succeed from that address; listing, buying,
   confirming, and disputing work from any local account.
7. Stop with Ctrl-C. Local state is a throwaway dev chain — nothing
   here touches Onyx or mainnet.

## Layout

- `r/market/market.gno` — the realm: v3 logic (v2 hardening + escrow timeout + pagination) plus the next-version candidate (English Render, `user/<address>` escrow view); stdlib only
- `r/market/market_test.gno` — 43 tests
- `deploy/` — the exact v1 package that was broadcast + deploy log
- `deploy-v2/` — the exact v2 package that was broadcast + redeploy notes
- `deploy-v3/` — the exact v3 package that was broadcast + redeploy notes
- `SECURITY.md` — audit findings, fixes, and known limitations

Stdlib-only is deliberate for now: this build environment could not
fetch `gno.land/p/...` packages (TLS through its proxy), so the realm
imports nothing beyond the standard library. It also avoids `fmt`
(not in `gnovm/stdlibs`; `gno lint` rejects it) and uses
`strconv`/`strings` instead.

## What's next

1. When the approver recovers and v2 goes live: demo listing,
   verification, and a full live escrow run on the v2 path; hashes
   land in this README.
2. Demo video (script already written, screen-only + narration).
3. ~~Deploy the v3 candidate~~ Done 13 Dec (`realmbazaar3/market`, TX `xJfanW4lK98d+qEy2OtfvO1II4EnrItPuWRbltZ0RKo=`); switch the official path to v3 once the approver queue is healthy and it is enabled. The English-Render candidate in `r/market/` likewise needs a redeploy and the maintainer's approval before it can become an official path; until then v2 is official and v3 remains `inert`.
4. **Multisig/DAO dispute admin** — the mitigation for today's
   single hardcoded admin, in two steps. First, point the admin at
   an m-of-n multisig realm: the same three functions
   (`VerifyListing`, `ResolveDispute`, `WithdrawFees`) then need
   several independent signers, so one compromised key can neither
   mark a fake listing verified nor mis-settle a dispute alone.
   Second, if volume justifies it, a DAO-elected dispute panel with
   a public verification queue. The escrow rules do not change in
   either step: funds still leave only to that transaction's buyer
   (refund) or seller (release), never to the admin.
5. An on-chain **Request Verification** queue (sellers request a
   check, the admin/panel works the queue publicly instead of
   off-chain messages). Deliberately not in the current candidate:
   new state plus spam controls deserve their own audit round.
6. Categories beyond the current free-form tag (normalized to
   lowercase; suggested: `defi`, `social`, `tooling`, `governance`,
   `game`), and counters/indexes for the aggregates that still
   iterate (see Known limitations).

## Known limitations

- **Ownership transfer is not enforced on-chain.** Gno realms have no
  transferable owner in this design; buying a listing escrows the
  payment, and handing over whatever control the seller has (admin
  rights in the sold realm, repo, docs) is an off-chain agreement the
  dispute process exists to police. A wrapper-token (GRC-721) design
  was considered and rejected for v1: wrapping a path does not move
  control of the realm at that path.
- **Named namespaces** (`gno.land/r/demo/...`) cannot be proven to
  belong to the seller inside the realm; only address namespaces
  (`gno.land/r/g1.../...`) are enforced. Named listings rely on admin
  verification.
- **No escrow timeout on the deployed v2.** A silent buyer locks funds
  until they act or a dispute is settled. Fixed in v3
  (14-day `ClaimEscrowTimeout`), deployed 13 Dec and inert in the
  approver queue. Even with the
  timeout, a buyer who sleeps through the whole 14 days without
  disputing loses the escrow — that is the stated trade-off, shown in
  `guide` before they buy.
- **Aggregates still iterate.** Pagination bounds Render/search
  output, but `SoldCount`, `EscrowHeld`, `SellerReputation`, and the
  duplicate-active-listing check still scan all records. Fine at
  hackathon scale; counters/indexes are the next step, deliberately
  not added in the same change as the timeout (extra accounting state
  is its own audit surface).
- **Single admin** (see above).
