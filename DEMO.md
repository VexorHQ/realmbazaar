# RealmBazaar — reproducible demo walkthrough

Five minutes, one realm, no frontend. Everything below runs against
the live Onyx deployment; the same steps work locally with `gnodev`
(see README "Run it locally").

Live realm (v6):
https://onyx.testnets.gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market

## 1. Browse (no wallet needed)

Open the realm home, then:

- `active` — only listings you can buy right now
- `verified` — active listings an admin has checked
- `category/<name>` — one category, newest first
- `seller/<address>` — a seller storefront with reputation
- `verification-queue` — the public queue of pending admin checks
- `stats` — totals plus the escrow audit invariant
  (`open transactions sum == counter, consistent: true`)
- `guide` — the rules, fee, and deadline in plain English

## 2. List a realm (seller)

```sh
gnokey maketx call \
  -pkgpath "gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar7/market" \
  -func "CreateListing" \
  -args "gno.land/r/<you>/<your-realm>" -args "My realm" \
  -args "What it does" -args "tools" -args "10000000" \
  -gas-fee 1000000ugnot -gas-wanted 20000000 \
  -chainid "onyx-1" -remote "<onyx rpc>" <your-key>
```

Expected: `ListingCreated` event, listing appears on `active` as
**Not verified**. Reprice any time before a sale with `UpdatePrice`.

## 3. Request verification (seller → admin)

Call `RequestVerification(listingID, message)`. The request appears
in the public `verification-queue`. An admin checks the realm path is
live and the promised functions exist (a realm cannot HTTP-fetch, so
this check is honestly manual), then calls `VerifyListing(id, note)`;
the listing shows **Verified** with the note and leaves the queue.

## 4. Buy into escrow (buyer)

Call `Buy(listingID)` with `-send "<price>ugnot"` — exactly the
price. Expected: `EscrowFunded` event, listing flips to **Sold**,
`tx/<id>` shows the amount, the 2% fee, and the 14-day deadline.
The seller has received nothing yet.

## 5. Settle

- Happy path: buyer calls `ConfirmReceipt(txID)` → seller receives
  price − 2% (10,000,000 → 9,800,000 ugnot), realm retains the fee.
- Problem: buyer calls `OpenDispute(txID, reason)` **before** the
  deadline → funds freeze, seller may `RespondDispute`, admin
  `ResolveDispute` refunds in full or releases minus fee.
- Silence: after 14 days with no confirmation and no dispute,
  anyone calls `ClaimEscrowTimeout(txID)` → funds release to the
  seller, never to the caller.

## 6. Review and reputation

After settlement, buyer and seller each leave one
`AddReview(txID, rating, comment)`. Only transaction parties can
review, and `SellerReputation` counts buyer ratings only — a seller
cannot inflate their own score. It shows on the listing page and the
seller storefront.

## Proof already on-chain

`live-escrow-v7/` records the full run on v6 (listing →
verification request → verify → buy → confirm → review) with TX
hashes and exact balances. It ran between wallets we control — a
demo, not third-party adoption. Verification is admin-checked,
escrow holds payment only, and realm handover is off-chain.

v7 offer path: `MakeOffer` on a listing, seller `AcceptOffer` (listing reserved
3 days at the offer price), reserved buyer `Buy` with exact send, then confirm.
See `offers/<listing-id>` and `lifecycle` Render routes.
