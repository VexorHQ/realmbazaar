# Deploy log RealmBazaar — Onyx

- Deployer: g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h
- Faucet: saldo 600 GNOT (600000000ugnot) terdeteksi 12 Des 2026 20:54 WIB via RPC Hazen (rpc.onyx resmi timeout lewat proxy VM, gnoweb masih "Unregistered address" saat itu — dana telat terlihat / indexer lambat). Faucet kemudian menolak karena limit (rate-limited per address, docs.gno.land).
- Addpkg sukses: TX HASH ofy3goIm6G3g7NlFWTob0KlmZOOKXvO33D9vTBNUzpY=, height 1807603, gas used 34677065 (percobaan pertama gas-wanted 10M gagal out of gas, TX mdBYhNDTbxFTZaXlRmWUegeCAZp86t8Pul/R99UB0GY=).
- Path: gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar/market
- Status package: inert — "waiting for a package approver to enable it" (qpkgmeta_json). gpas degraded, checker last pass 2026-12-12T05:11:28Z, package belum dikenal gpas.
- Broadcast jalan lewat forwarder lokal 127.0.0.1:26658 -> curl -> RPC Hazen (gnokey TLS langsung gagal lewat proxy VM).
- Berikutnya setelah status live: ClaimAdmin, listing demo, verifikasi, beli escrow live.
