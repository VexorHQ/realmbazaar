# RealmBazaar — status & mainnet runbook (13 Dec 2026)

## Current state (verified fresh, 14 Dec 2026)
- Screening SUBMITTED: DoraHacks Build 54285, Under Review, updated
  14 Dec with v5 (Build update to v5 pending parent). Video public: https://youtu.be/bHLVi-gFOAA.
  Repo: github.com/VexorHQ/realmbazaar
- Onyx v5 `realmbazaar7/market` is LIVE (deploy TX
  `N56u9L6IpJkR8W2QgT5dmBGIHZpaBSuuSvxVGNZ2Ad0=`, height 1853994) and
  escrow is proven end-to-end on v5 (`live-escrow-v7/`): 10 GNOT held,
  9.8 GNOT to seller, 0.2 GNOT fee retained, review recorded,
  verification queue + discovery routes live. 49/49 tests green.
  v6 is the official path and the exact package to deploy to
  mainnet (`deploy-v7/market/`).
- Screening batch: cutoff 16 Dec 08:00 WIB, GNOT ($500) sent
  16 Dec 20:00 WIB to passing builders. Deadline 18 Dec 08:00 WIB.
  Mainnet deployment is mandatory for judging eligibility.

## The moment screening GNOT lands (runbook, ~30 min)
Preconditions: GNOT in deployer wallet
`g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h`, Junes ACC to deploy.
Measured cost ~3.2 GNOT (storage deposit ~3.13 + gas ~0.06),
far under the $500 grant. Do NOT buy GNOT out of pocket.

1. Confirm balance via a mainnet RPC (independent endpoint,
   not a stale explorer): `gnokey query bank/balances/<addr>`.
2. Deploy the exact v6 package from `deploy-v7/market/`:
   `gnokey maketx addpkg -pkgpath gno.land/r/<addr>/realmbazaar/market
   -pkgdir ./deploy-v7/market -gas-fee 1000000ugnot -gas-wanted 80000000
   -broadcast -chainid <mainnet-chain-id> -remote <mainnet-rpc>
   realmbazaar-deployer`
   (exact chain-id/RPC from docs.gno.land at deploy time;
   broadcast via local forwarder if direct TLS fails, as on Onyx.)
3. Mainnet packages are also inert until gpao approves — deploy
   immediately so the approval clock starts; record TX + height.
4. Once live: seed one demo listing, admin-verify it, run one
   escrow buy + confirm end-to-end, prove seller receives
   price − 2% fee on-chain. Screenshot Render pages.
5. Update DoraHacks Build 54285 Details, two lines at the top:
   `Mainnet deployment: <gnoweb link>` and
   `Mainnet realm/package path: <path>`. Save before 18 Dec 08:00 WIB.
6. Update README status table (mainnet path/TX/live proof),
   push, stop the inert-check cron.

## If screening does not pass
No mainnet deploy, no GNOT purchase without explicit Junes ACC.
Onyx v5 stays as the live testnet proof.

## Known weaknesses (honest, unchanged)
- Live demo ran between wallets we control (not third-party adoption).
- Realm control handover is off-chain; escrow holds payment,
  dispute polices the agreement. Single admin.
- Namespace ownership of listed paths is admin-checked, not
  cryptographically proven. 14-day timeout unprovable in-window.
