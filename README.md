# RealmBazaar

A marketplace realm for buying and selling finished Gno realms, with the
payment held in escrow inside the realm until the buyer confirms.

Built for the Gnome Tavern Hackathon 2026 (DoraHacks × Gno.land).
Independent entry — not affiliated with or endorsed by Gno.land.

## Status (14 Dec 2026) — v7 LIVE on Onyx, escrow proven end-to-end

- **Official path is v7, `live`** (`vm/qpkgmeta_json` status `live`,
  checked 14 Dec 2026 via the Hazen Onyx RPC):
  - Realm path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market`
  - Deploy (addpkg) TX: `O4kVeoz/7Q0TJvOcz1M2xnpamaZewmX0H6MaL8oWmkM=`, height 1854371
  - Web: https://onyx.testnets.gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market
  - Demo video: https://youtu.be/bHLVi-gFOAA · Walkthrough: `DEMO.md`
  - v6 adds, on top of v5: seller `MarkDelivered` delivery acknowledgement (timestamped note, does not release funds), admin `RevokeVerification`, price-range discovery (`price/<min>-<max>` + `ListingsByPricePage`), and queue cleanup on Buy. v5 added: a public on-chain **verification queue**
    (`RequestVerification` → `verification-queue` Render route, cleared
    by `VerifyListing`/cancel), **discovery routes** (`active`,
    `verified`, `category/<name>`, seller storefront
    `seller/<address>` + `ListingsBySellerPage`), seller
    **`UpdatePrice`** (active only; escrow snapshots price at Buy),
    and an **`AuditTotals`** invariant getter (open escrow sum vs
    counter, shown in `stats`). **49/49 tests green** (`gno fmt`,
    `gno lint`, `gno test`, gno v1.8.0).
- **Live escrow run on v7 (ask 12,000,000, accepted offer 10,000,000) (14 Dec 2026), price 10,000,000 ugnot:**
  listing 1 (the live v5 realm) created, verification requested, verified, revoked, re-requested and re-verified, buyer funded, seller marked delivery,
  `Buy` held exactly 10,000,000 ugnot in escrow, and
  `ConfirmReceipt` paid the seller **9,800,000 ugnot**
  (473,613,300 → 483,413,300) with the 200,000 ugnot fee retained,
  followed by a proof-of-transaction 5-star review. One seeded active listing and one pending verification request remain visible for
  browsing. Full receipts: `live-escrow-v7/`. This is a demo between
  wallets we control, not a third-party sale.
- Earlier live versions remain on-chain for comparison: v5, v4
  `realmbazaar4/market` (escrow also proven), v3, v2, and superseded
  v1 (first-caller `ClaimAdmin` could be front-run; do not use).
  Use v7.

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
someone acts. The timeout ships in v3 and v4 (`realmbazaar7/market` is the official live path). A dispute must be opened before the deadline; at or after it, the timeout claim is the applicable path.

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
| `page/<n>` | Home page n, newest first (v4; v2 renders all listings on one page) |
| `listing/<id>` | Detail: path, price, fee split, verification note, buy instructions, transaction history |
| `tx/<id>` | Transaction: status, escrow amount, dispute + reviews |
| `active` / `verified` | Discovery: buyable listings / admin-checked active listings (v5) |
| `category/<name>` | One category, newest first (v5) |
| `seller/<address>` | Seller storefront: reputation + listings (v5) |
| `verification-queue` | Public queue of pending admin checks (v5) |
| `user/<address>` | Open escrows for one address (as buyer or seller), grouped Active / Disputed / Timed out |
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
  -pkgpath "gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar3/market" \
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

Latest local run (14 Dec 2026, gno v1.8.0): **49 passed, 0 failed**
(`ok . 15.68s`), `gno fmt` and `gno lint` clean. That is the
deployed v6 package in `deploy-v7/`; deployed v5 was 46/46, v4 44/44, v3 42/42 and v2
was 36/36.

49 tests in `r/market/market_test.gno` cover: listing validation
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
v4 adds: English Render strings asserted exactly (including the
production verification sentence), the `user/<address>` escrow view,
newest-first Render pagination, and audit round 3 (dispute at the
deadline rejected, same-seller relist after sale rejected, canonical
path/category validation, O(1) counters and fee accounting). v5 adds:
verification-queue lifecycle (seller-only, one pending, cleared on
verify), `UpdatePrice` authorization + escrow price snapshot,
discovery/storefront Render routes, and the `AuditTotals` invariant.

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
3. Run the test suite first — expect **49 passed, 0 failed**:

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

   All of these returned HTTP 200 with the English v5 strings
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

- `r/market/market.gno` — the v7 realm (offers/reservation + lifecycle + v6: verification queue + discovery/storefront routes + `UpdatePrice` + `AuditTotals`); stdlib only
- `r/market/market_test.gno` — 49 tests
- `deploy/` — the exact v1 package that was broadcast + deploy log
- `deploy-v2/` — the exact v2 package that was broadcast + redeploy notes
- `deploy-v3/` — the exact v3 package that was broadcast + redeploy notes
- `deploy-v4/` — the exact v4 package that was broadcast + deploy notes
- `deploy-v7/` — the exact v6 package that was broadcast + deploy notes
- `live-escrow-v4/` — v4 live escrow receipts
- `live-escrow-v7/` — v6 live escrow receipts
- `DEMO.md` — reproducible five-minute walkthrough
- `LICENSE` — MIT
- `SECURITY.md` — audit findings, fixes, and known limitations

Stdlib-only is deliberate for now: this build environment could not
fetch `gno.land/p/...` packages (TLS through its proxy), so the realm
imports nothing beyond the standard library. It also avoids `fmt`
(not in `gnovm/stdlibs`; `gno lint` rejects it) and uses
`strconv`/`strings` instead.

## What's next

1. ~~When the approver recovers: demo listing, verification, and a
   full live escrow run~~ Done 14 Dec 2026 on v3 — see Status.
2. Demo video (script already written, screen-only + narration).
3. ~~Deploy the English candidate and switch the official path~~
   Done: v5 deployed and live on Onyx 14 Dec, escrow proven; v5 is
   the official path and the version to deploy to mainnet.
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
5. ~~An on-chain **Request Verification** queue~~ Done in v5:
   sellers request a check, the queue is public at
   `verification-queue`, one pending request per listing.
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
- **No escrow timeout on v2.** A silent buyer locks funds
  until they act or a dispute is settled. Fixed in v3/v4/v5
  (14-day `ClaimEscrowTimeout`) — use v5. Even with the
  timeout, a buyer who sleeps through the whole 14 days without
  disputing loses the escrow — that is the stated trade-off, shown in
  `guide` before they buy.
- **Some aggregates still iterate.** `SoldCount` and `EscrowHeld`
  are O(1) counters since v4 and Render/search output is paginated, but
  `SellerReputation`, duplicate-listing checks, and deep search pages
  still scan records. Indexes are the next step at larger scale.
- **Single admin** (see above).
