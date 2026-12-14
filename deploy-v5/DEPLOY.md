# Deploy v5 — Onyx, live 14 Dec 2026

Verification queue + discovery/storefront routes + seller
`UpdatePrice` + `AuditTotals` invariant, on top of v4. 46/46 tests
green (`gno fmt`, `gno lint`, `gno test`, gno v1.8.0).

- Path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar5/market`
- Addpkg TX: `N56u9L6IpJkR8W2QgT5dmBGIHZpaBSuuSvxVGNZ2Ad0=`, height
  1853994, gas used 71,518,129 (gas-wanted 90,000,000, gas-fee
  1,000,000ugnot, max-deposit 100,000,000ugnot).
- Status: `live` via `vm/qpkgmeta_json` (Hazen Onyx RPC), ~1 minute
  after broadcast. Official path switched from v4 to v5.
- Live escrow proof in `../live-escrow-v5/`: listing created,
  verification requested through the public queue and admin-verified,
  buyer funded, 10,000,000 ugnot held in escrow, then 9,800,000 paid
  to seller and 200,000 fee retained on ConfirmReceipt, plus a
  proof-of-transaction review and seeded active listings.
- Mainnet: deploy this exact package (`deploy-v5/market/`) only after
  the organizer GNOT grant lands and Junes approves. See
  `../MAINNET-RUNBOOK.md`.
