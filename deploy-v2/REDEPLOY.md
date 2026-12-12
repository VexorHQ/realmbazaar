# Redeploy v2 — MENUNGGU ACC JUNES, JANGAN DEPLOY TANPA ITU

Alasan: v1 on-chain punya ClaimAdmin first-caller (front-run risk).
v2 hardcode admin deployer + hardening lain (lihat ../SECURITY.md).

Path baru: gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
Estimasi gas: deploy v1 memakai 34.677.065 gas, biaya total ±12 GNOT
(600 -> 588). Saldo deployer 588 GNOT, cukup jauh.
Risiko path baru: link submit/video harus pakai path v2; v1 inert
tetap ada di chain (tidak bisa dihapus), jelaskan di README mana
yang resmi. Approver yang sama: v2 juga akan inert sampai gpas pulih,
jadi redeploy sebelum approver pulih tidak mempercepat live — tapi
mengantre di belakang 265 package lain. Keputusan timing di Junes.

Perintah (setelah ACC, lewat forwarder Hazen seperti v1, lihat
../deploy/DEPLOY-LOG.md): gnokey maketx addpkg -pkgpath
"gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market"
-pkgdir deploy-v2/market -gas-wanted 50000000 -chainid onyx-1 ...

## Hasil redeploy (12 Des 2026 malam, ACC Junes)

- Addpkg v2 sukses: TX HASH Xz1f70WtDKvcjn9fEGU4eh8OjqFxRBv6p8ReEUXJoyM=,
  height 1810019, gas used 42351852 (gas-wanted 50000000, gas-fee 1000000ugnot).
- Saldo deployer 588 -> 587 GNOT, sequence 4.
- Status qpkgmeta_json: inert, pending true, "waiting for a package
  approver to enable it", max_deposit 100000000ugnot. Antre gpas.
- Broadcast lewat forwarder lokal 127.0.0.1:26658 -> RPC Hazen, sama v1.
- Path v2 adalah path final submit/video. v1 digantikan karena
  front-run ClaimAdmin.
