# RealmBazaar — status & mainnet runbook (13 Dec 2026)

## Current state (verified fresh)
- Screening SUBMITTED: DoraHacks Build 54285, Under Review.
  Video v4 public: https://youtu.be/bHLVi-gFOAA (62s, English UI,
  honest "local demo chain" caption). Repo: github.com/VexorHQ/realmbazaar
- Onyx v2 `realmbazaar2/market` (height 1810019) and v3
  `realmbazaar3/market` (height 1810989): BOTH still `inert`,
  pending, "waiting for a package approver to enable it"
  (qpkgmeta via Hazen RPC, rechecked 13 Dec 2026 ~15:46 WIB).
  Approver outage is chain-side (gpas degraded since 12 Dec,
  ~265 packages parked); nothing in our code blocks enabling.
- English candidate (43/43 tests, network-neutral Render, user
  escrow view) is pushed to main, NOT yet deployed. It is the
  version to deploy to mainnet, and to Onyx if a fresh path is
  ever needed.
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
2. Deploy the English candidate from `r/market/`:
   `gnokey maketx addpkg -pkgpath gno.land/r/<addr>/realmbazaar/market
   -pkgdir ./r/market -gas-fee 1000000ugnot -gas-wanted 80000000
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
Onyx v2/v3 stay as the testnet proof; monitor approver until
18 Dec 08:00 WIB in case enabling lands before judging.

## Known weaknesses (honest, unchanged)
- Escrow not yet proven on a live public chain (local chain only).
- Realm control handover is off-chain; escrow holds payment,
  dispute polices the agreement. Single admin.
- Namespace ownership of listed paths is admin-checked, not
  cryptographically proven. 14-day timeout unprovable in-window.
