# Naskah Video Demo RealmBazaar (60–90 detik)

Format: screen-only + TTS. Narasi bahasa Inggris (juri internasional),
petunjuk layar bahasa Indonesia. Target total ±80 detik.
Syarat: package sudah `live` dan escrow demo sudah jalan sekali —
jangan rekam sebelum itu, video harus menunjukkan realm sungguhan.
Batas durasi dari checklist peserta lain: maks 3 menit, jadi 80 detik aman.

Persiapan sebelum rekam:
- Listing demo sudah dibuat + terverifikasi, satu listing kedua belum
  terverifikasi (buat menunjukkan peringatan).
- Wallet buyer kedua siap dengan saldo cukup buat beli listing demo.
- Terminal siap dengan perintah `Buy` + `ConfirmReceipt` (tinggal Enter).
- Tab browser: halaman realm di Onyx (home), `listing/<id>`, `tx/<id>`, `stats`.
- Zoom browser 125–150% supaya teks Render terbaca di video.

---

## Adegan 1 — Masalah + solusi (0:00–0:15, ±15 dtk)

Layar: halaman home RealmBazaar di Onyx, daftar listing terlihat.
Gerakan: scroll pelan sekali.

Narasi:
> "Gno developers finish realms nobody can find. And buyers who do find
> one pay a stranger up front, trusting a description. RealmBazaar fixes
> both, inside one realm."

## Adegan 2 — Listing + verifikasi (0:15–0:32, ±17 dtk)

Layar: klik listing demo terverifikasi → halaman `listing/<id>`:
path realm, harga, fee 2%, catatan verifikasi. Lalu sekilas listing
belum terverifikasi dengan peringatannya (2–3 detik saja).

Narasi:
> "Sellers list a finished realm with its path and price. An admin
> checks the path is live on Onyx and the promised functions exist, then
> marks it verified, with a note, on-chain. Unverified listings show a
> clear warning — read the code before you buy."

Catatan kejujuran: jangan bilang verifikasi otomatis. Kalau mau,
tambah satu kalimat: "A realm can't fetch the web, so verification is
an admin's signature, not a bot." — ambil dari durasi adegan 3.

## Adegan 3 — Beli, dana masuk escrow (0:32–0:45, ±13 dtk)

Layar: terminal, jalankan `Buy` dengan `-send` tepat harga dari wallet
buyer. TX sukses. Pindah ke browser: refresh home — status listing
berubah jadi terjual; buka `tx/<id>` — status escrow, jumlah ditahan.

Narasi:
> "The buyer pays exactly the listed price. The money doesn't go to the
> seller — it sits in escrow inside the realm. The listing flips to
> sold, so nobody can buy it twice."

## Adegan 4 — Konfirmasi/dispute + fee (0:45–1:05, ±20 dtk)

Layar: terminal, jalankan `ConfirmReceipt`. Refresh `tx/<id>`:
status released. Buka `stats`: volume cair + fee terkumpul bertambah.

Narasi:
> "Once the buyer confirms, the seller gets paid — price minus a
> two-percent marketplace fee. Ten thousand ugnot in, ninety-eight
> hundred to the seller, two hundred in fees. If the realm isn't as
> described, the buyer opens a dispute instead, and the admin refunds
> in full or releases the funds. Escrow only ever leaves through those
> two doors."

## Adegan 5 — Penutup + visi (1:05–1:20, ±15 dtk)

Layar: halaman `guide` sekilas, lalu balik ke home. Tampilkan path
realm + baris test 36/36 di terminal (jalankan `gno test ./...` yang
sudah disiapkan, atau screenshot hasil yang jujur dari run terakhir).

Narasi:
> "Listing, verification, escrow, disputes, reputation — one realm, no
> frontend, thirty-six tests green. If realms are going to change
> hands, they need a market with escrow. RealmBazaar is that market,
> on Gno."

---

Total narasi ±185 kata ≈ 75–85 detik di kecepatan TTS normal.
Jangan percepat narasi buat mengejar durasi — potong kalimat adegan 4
kalau kepanjangan.

Yang TIDAK boleh diklaim di video:
- Escrow live "sudah terbukti" sebelum run Onyx sungguhan terekam.
- Verifikasi otomatis / jaminan keamanan realm.
- Angka pengguna/volume organik — listing demo adalah demo, sebut demo.

## Update 13 Des 2026 — video v4 sudah publik
Naskah di atas adalah rencana awal. Video final v4 (62 dtk, UI Inggris
penuh, rekaman gnoweb lokal, overlay FUNDS LOCKED/RELEASED, caption
jujur local demo chain) sudah terupload publik:
https://youtu.be/bHLVi-gFOAA — narasi menyebut 42 tests sesuai rekaman;
kandidat 43 test belum ter-deploy. Rekam ulang hanya bila package
Onyx/mainnet live dan escrow terbukti on-chain sebelum 18 Des.
