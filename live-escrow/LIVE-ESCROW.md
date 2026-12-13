# Live escrow proof — RealmBazaar v3 on Onyx (14 Dec 2026)

- qpkgmeta_json: v3 `realmbazaar3/market` status **live** (height
  1810989), v2 `realmbazaar2/market` status **live** (height 1810019),
  via Hazen RPC. Official path switched to v3.
- CreateListing #1 (10,000,000 ugnot): TX
  `PAgI+k2IfpIHdwTFaxvhjzRFJQVEsT4M9RP6pQaOdgk=`, height 1839418
  (`01-createlisting.txt`).
- VerifyListing by admin: landed on-chain — `listing/1` render shows
  verified + admin note. The broadcast response was lost to a
  duplicate-broadcast error (`02-verify.txt`), so no TX hash was
  returned by gnokey; the verified state is the proof.
- Fund buyer `g1zmhwr8rvn7jnsa8ttvst5fqfnvk64hxk3agl2t` with
  15,000,000 ugnot: TX `R75yssW3r58xhs1473d42WO+LV6G14tCQTuF+/YAkoE=`,
  height 1839445 (`03-fund-buyer.txt`). Buyer key in `buyer.key`
  (mode 600, gitignored, never commit).
- Buy (exact 10,000,000 ugnot): TX
  `OdqqHXSKcrdaTmOfn1Su3ulOqaGbGgdgAWLcSlAGVxk=`, height 1839449;
  EscrowHeld 10,000,000, realm balance 10,000,000 (`04-buy.txt`,
  `05-balances-escrow.txt`).
- ConfirmReceipt: TX `Fk5rMWK1t/LmE6m3kCoJTA287m0Ax7Vaad6ynaTrZk4=`,
  height 1839455; payout event realm → seller 9,800,000 ugnot
  (price − 2% fee). Seller 551,171,400 → 560,971,400 (+9,800,000);
  realm retains 200,000 fee; stats volume 10,000,000, escrow 0,
  fees 200,000 (`06-confirm.txt`, `07-balances-after.txt`,
  `08-stats.txt`, `09-tx1-final.txt`).
- Demo between deployer's own seller/buyer wallets, not a
  third-party sale. DoraHacks Build path update + video still need
  Junes's ACC — not done here.
