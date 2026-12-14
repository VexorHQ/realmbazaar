# Deploy v4 — Onyx, live 14 Dec 2026

Audit round 3 + English production candidate. 44/44 tests green
(`gno fmt`, `gno lint`, `gno test`, gno v1.8.0).

- Path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar4/market`
- Addpkg TX: `qgqKqlVwa3IijYgZRHoHgXMeNmE3O2ZpcfT26l1FBv0=`, height 1853679,
  gas used 60,035,345 (gas-wanted 80,000,000, gas-fee 1,000,000ugnot,
  max-deposit 100,000,000ugnot).
- Status: `live` via `vm/qpkgmeta_json` (Hazen Onyx RPC), minutes after
  broadcast. Official path switched from v3 to v4.
- Live escrow proof in `../live-escrow-v4/`: listing 1 created and
  admin-verified, buyer funded, 10,000,000 ugnot held in escrow, then
  9,800,000 paid to seller and 200,000 fee retained on ConfirmReceipt,
  plus a proof-of-transaction review. Demo between wallets we control.
- Mainnet: deploy this exact package (`deploy-v4/market/`) only after
  the organizer GNOT grant lands and Junes approves. See
  `../MAINNET-RUNBOOK.md`.
