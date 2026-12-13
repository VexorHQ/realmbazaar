# Checklist Submit DoraHacks — Gnome Tavern (verifikasi publik 12 Des 2026)

## Yang terverifikasi dari sumber publik

- Halaman resmi: https://dorahacks.io/hackathon/gnome-tavern/detail
  **Tidak bisa dibaca publik dari sini** — fetch ditolak HTTP 405
  (12 Des 2026 ~21:25 WIB). Jadi field form persisnya BELUM
  terverifikasi langsung; daftar di bawah dari sumber sekunder yang
  saling konsisten (devgrantsdaily, DevConnect, Eventbrite) + checklist
  peserta lain yang sudah submit. Verifikasi field wajib dilakukan di
  browser login (akun VexorHQ) sebelum submit — jangan submit buta.
- Deadline: **18 Des 2026 01:00 UTC = 08:00 WIB**. Target submit 17 Des.
- Syarat kualifikasi:
  1. Deploy live di testnet Gno.land (Onyx) + link-nya.
  2. Repo publik berisi realm/package Gno asli.
  3. README.
  4. Video demo proyek yang jalan (checklist peserta lain: maks 3 menit).
  5. Nama proyek tanpa prefix "Gno" / branding resmi — "RealmBazaar" aman.
- Kriteria: technical quality 40%, user appeal 20%, creativity 20%,
  docs & demo 20%.
- Peserta individu/tim s.d. 5, usia ≥18, worldwide kecuali pengecualian
  (daftar persisnya ada di halaman resmi yang belum terbaca).
- Pseudonim boleh; cek identitas hanya untuk pemenang sebelum payout.
- Hadiah upfront: 1st $2.000, 2nd $1.000, 14× Builder Award $500,
  dibayar GNOT. Retention: sumber berbeda-beda — devgrantsdaily bilang
  total pool $40.000 (retention s.d. $30.000), Coinfomania/AlphaGrowth
  bilang total $20.000 (retention s.d. $10.000). Angka retention JANGAN
  dikutip ke mana-mana sebelum halaman resmi terbaca.

## Field form — status

Belum terverifikasi langsung (halaman 405 + form di balik login).
Berdasarkan syarat kualifikasi di atas, siapkan minimal:
nama proyek, deskripsi, link repo publik, link deploy Onyx, link video
demo. Field lain (kategori/track, logo, kontak, wallet payout) baru
ketahuan saat form dibuka di browser login.

## Gap RealmBazaar saat ini (12 Des malam)

- [ ] Package masih `inert` (gpas degraded) — syarat "deploy live +
      link" belum terpenuhi sampai status `live` dan Render bisa dibuka.
- [x] Repo publik: https://github.com/VexorHQ/realmbazaar
      (`deployer.key` tidak ikut, `.gitignore` menutup `*.key`).
- [x] README final siap submit (status inert + escrow belum terbukti
      live ditulis jujur; diperbarui v2: diagram alur dana, 36/36
      test, batasan jujur, SECURITY.md).
- [x] Redeploy v2 selesai 12 Des malam (ACC Junes): path
      `realmbazaar2/market`, TX
      `Xz1f70WtDKvcjn9fEGU4eh8OjqFxRBv6p8ReEUXJoyM=`, height 1810019,
      gas used 42.351.852, saldo 588 → 587 GNOT. Status inert antre
      approver. Link submit/video pakai path v2.
- [ ] Video demo — naskah siap (`VIDEO-SCRIPT.md`), rekam setelah
      package live + escrow demo jalan; checkpoint Junes lihat video
      sebelum submit.
- [ ] Buka form DoraHacks di browser login, catat field wajib persis,
      baru submit. Target 17 Des, deadline 18 Des 08:00 WIB.

## Update 13 Des 2026 — SUBMITTED
- [x] Screening submitted dini hari 13 Des: Build 54285 Under Review,
      video v4 publik https://youtu.be/bHLVi-gFOAA (demo local chain,
      jujur soal package inert). Thumbnail kustom menunggu verifikasi
      telepon Junes.
- [x] Kandidat Inggris 43/43 test ter-push (f887f75 + 46f1d26),
      belum ter-deploy; versi inilah yang ke mainnet.
- [ ] v2/v3 Onyx masih inert (cek segar 13 Des ~15:46 WIB via Hazen).
- [ ] Screening batch GNOT: cutoff 16 Des 08:00, kirim 20:00 WIB.
      Begitu GNOT masuk + ACC Junes: jalankan MAINNET-RUNBOOK.md,
      update Build sebelum deadline 18 Des 08:00 WIB.
