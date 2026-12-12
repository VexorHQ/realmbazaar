# Checklist Deploy MAINNET RealmBazaar — Gnome Tavern

Disusun 13 Des 2026 dari sumber publik (docs.gno.land, halaman realm
mainnet gno.land, blog mainnet) + konteks aturan organizer 11 Des.
**Belum ada deploy mainnet, belum ada GNOT dibeli, deployer.key tidak
disentuh.** Semua langkah eksekusi di bawah menunggu: (1) lolos
screening batch cutoff **16 Des 08:00 WIB**, (2) GNOT $500 dari
organizer masuk (**16 Des 20:00 WIB**), (3) ACC eksplisit Junes per
langkah. Deadline submit **18 Des 08:00 WIB**; juri menilai versi
mainnet sebagai versi final.

Path testnet saat ini (Onyx, inert antre approver):
`gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market`

---

## 1. Keputusan path mainnet

### Rekomendasi: namespace alamat, path identik testnet

```
gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
```

Alasan:

- **Tanpa registrasi.** Docs Gno: siapa pun bisa deploy di namespace
  alamatnya sendiri (`gno.land/r/<g1-addr>/...`), hanya alamat itu
  yang bisa deploy di sana, tidak ada yang perlu didaftarkan
  (docs.gno.land/resources/users-and-teams,
  docs.gno.land/builders/getting-started). Ini juga memenuhi aturan
  organizer: publish mainnet dengan key yang sama seperti testnet.
- **Nol perubahan `gnomod.toml`.** `deploy-v2/market/gnomod.toml`
  sudah berisi path persis ini; module path wajib sama dengan
  `-pkgpath` saat addpkg. Tidak ada risiko typo path permanen dari
  edit file.
- **Jejak audit lurus.** Path testnet = path mainnet; link Onyx,
  README, video, dan Build DoraHacks semua menunjuk string yang sama,
  beda host saja. Juri gampang memverifikasi ini karya yang sama.
- Branding tetap terbaca di segmen `realmbazaar2/market`.

Catatan keputusan (harus diputuskan SEBELUM addpkg, path permanen):
mainnet adalah chain bersih, jadi `realmbazaar/market` (tanpa "2")
secara teknis tersedia dan lebih bersih sebagai nama permanen.
Trade-off-nya: edit `gnomod.toml`, path beda dari testnet/video/
README, risiko salah ketik. Rekomendasi tetap `realmbazaar2/market`
demi konsistensi bukti; ganti hanya bila Junes eksplisit mau.

### Namespace nama — syaratnya, dan kenapa tidak dipakai

- Namespace nama (`gno.land/r/<nama>/...`) **wajib registrasi on-chain
  dulu**; deploy hanya diizinkan bila `r/sys/users` memetakan nama →
  alamat deployer dan nama itu nama terkini alamat tersebut
  (realm `gno.land/r/sys/names` di mainnet).
- Registrasi mandiri hanya untuk format **Open Nym Tier**:
  `nym-[a-z]{5,13}\d{3}` (mis. `nym-vexor123`) lewat
  `gno.land/r/sys/namereg/v0` fungsi `Register`. Stem tidak boleh
  berawalan `gno`/`gi`/`gl` (daftar lengkap di realm) dan tidak boleh
  nama peran terlarang; tabrakan kanonis (l↔i, o↔0) diblokir.
  Harga registrasi: di Onyx tampil 0 ugnot; di mainnet
  `MinRegisterPrice = 0` dan harga aktual diatur GovDAO — **cek
  Render `r/sys/namereg/v0` di mainnet sebelum mengandalkan gratis**.
- Nama vanity seperti `vexor` atau `realmbazaar` **tidak bisa
  registrasi mandiri** — hanya lewat proposal GovDAO
  (`ProposeNewName`). Tidak realistis sebelum 18 Des.
- Hasilnya pun lebih buruk untuk lomba: `gno.land/r/nym-vexor123/...`
  tidak lebih terbaca dari namespace alamat, menambah 1 tx registrasi
  + risiko format/collision, dan memutus kesamaan path testnet.
  **Tidak dipakai.**

---

## 2. Estimasi biaya

Ukuran package v2 yang akan di-deploy (terukur lokal 13 Des):

| File | Byte |
|---|---:|
| `deploy-v2/market/market.gno` | 31.168 |
| `deploy-v2/market/gnomod.toml` | 95 |
| **Total** | **31.263** |

(File test `market_test.gno` 34.832 byte ada di `r/market/`, bukan di
`deploy-v2/` — tidak ikut ter-upload.)

Tarif publik (docs.gno.land/resources/storage-deposit +
getting-started):

- **Storage deposit: 100 ugnot/byte** (parameter global, diatur
  GovDAO; 1 GNOT = 10 KB). Deposit terkunci selama data ada; source
  package tidak bisa dihapus, jadi deposit source praktis permanen.
- **Gas fee floor: 1 ugnot per 1.000 gas**; `-gas-fee` adalah fee
  total flat, harus ≥ gas-wanted/1.000 ugnot. Cek tarif live:
  `gnokey query auth/gasprice -remote https://rpc.gno.land/`.
- Cap deposit bawaan chain (`default_deposit`) 100.000.000 ugnot
  (100 GNOT); `-max-deposit` menaikkan/menurunkan cap itu.

Estimasi deploy (batas atas kasar, byte terhitung chain bisa beda
dari byte source — angka pasti dari simulasi/receipt):

| Komponen | Hitungan | GNOT |
|---|---|---:|
| Storage deposit | 31.263 byte × 100 ugnot | ≈ 3,13 |
| Gas fee addpkg | gas used testnet v2 42.351.852 → wanted 60 jt → fee 60.000 ugnot | 0,06 |
| **Total deploy** | | **≈ 3,2 GNOT** |

Bandingkan GNOT screening $500: harga GNOT publik 12 Des 2026 sekitar
$0,040–0,044 (sumber sekunder: holder.io/CoinGecko; kurs konversi
organizer belum diketahui). $500 ≈ **11.000–12.500 GNOT**. Biaya
deploy ≈ 3,2 GNOT ≈ **$0,13**, yaitu <0,03% dari dana screening.
Bahkan bila byte terhitung 10× source, tetap <1%. **Biaya bukan
kendala; yang mengikat adalah waktu approver (bagian 5).**

Anggaran sesudah deploy (semua dari GNOT screening, dana asli):
listing demo + escrow kecil (bagian 3 langkah 7) cukup ≤0,1 GNOT
termasuk gas beberapa tx call + deposit state listing/transaksi.
Sisanya (>99%) tetap di wallet deployer — lihat risiko saldo sisa.

---

## 3. Langkah deploy persis (eksekusi nanti, atas ACC Junes)

Prasyarat sebelum langkah 1:

- [ ] Screening lolos + GNOT $500 **sudah masuk** ke alamat deployer
      `g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h` (cek saldo, catat
      jumlah persis + tx masuknya). Belum masuk = jangan deploy,
      jangan beli GNOT sendiri tanpa keputusan Junes.
- [ ] **Patch wording jaringan di source.** `market.gno` v2 menyebut
      "Onyx" di teks Render yang dilihat pengguna (baris 846, 942)
      dan komentar (17, 468). Di mainnet itu salah jaringan dan path
      permanen — ganti jadi "mainnet gno.land" sebelum addpkg, lalu
      jalankan ulang test lokal (36/36) + fmt/lint. Konsekuensi:
      source mainnet beda tipis dari testnet v2 (hanya wording);
      catat bedanya di README/Build supaya juri tidak mengira beda
      logika. Bila Junes memilih source identik persis, terima teks
      "Onyx" permanen di mainnet — tidak direkomendasikan.
- [ ] Bekukan source final: hash file, ukuran byte, dan path tujuan
      dicatat; tidak ada edit sesudah simulasi lolos.
- [ ] Pastikan key yang dipakai = key testnet yang sama (alamat di
      atas). Jangan tampilkan/print isi key di mana pun.

Langkah:

1. **Cek path belum terpakai + parameter live** (read-only):
   ```
   gnokey query vm/qpkgmeta_json -data "gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market" -remote https://rpc.gno.land/
   gnokey query auth/gasprice -remote https://rpc.gno.land/
   gnokey query params/vm:p:default_deposit -remote https://rpc.gno.land/
   gnokey query params/vm:p:code_submission_policy -remote https://rpc.gno.land/
   ```
   Syarat lanjut: status `absent`. Bila `inert`/`live`, STOP —
   path sudah terisi, jangan addpkg ulang.
2. **Simulasi addpkg** (tanpa broadcast) untuk ukuran gas + deposit
   persis, dengan flag yang sama seperti langkah 3 + `-simulate only`
   (sesuai docs gas fees). Catat gas used + storage delta simulasi;
   sesuaikan `-gas-wanted` = gas used × ~1,4 dan `-max-deposit` =
   deposit simulasi × ~1,5 (dibulatkan).
3. **Broadcast addpkg mainnet** (satu-satunya tx deploy; permanen):
   ```
   gnokey maketx addpkg \
     -pkgpath "gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market" \
     -pkgdir deploy-v2/market \
     -gas-wanted 60000000 -gas-fee 60000ugnot \
     -max-deposit 5000000ugnot \
     -chainid gnoland-1 -remote https://rpc.gno.land/ \
     <key-deployer>
   ```
   - `-gas-wanted 60000000`: gas used addpkg v2 di Onyx 42.351.852;
     60 jt memberi margin ~42%. Fee 60.000 ugnot = floor
     1 ugnot/1.000 gas; naikkan bila `auth/gasprice` live lebih
     tinggi. Fee yang tidak terpakai tidak kembali — jangan
     menaikkan gas-wanted berlebihan.
   - `-max-deposit 5000000ugnot` (5 GNOT): menutup 50.000 byte
     terhitung, ~60% di atas estimasi source 31.263 byte. Cap ini
     juga yang dicatat chain untuk package inert dan membatasi
     deposit saat approver meng-enable. Bila simulasi menunjukkan
     deposit >5 GNOT, naikkan cap sesuai simulasi ×1,5 — jangan
     broadcast dengan cap yang akan membuat enable gagal.
   - Tanpa `-send`: realm tidak perlu saldo awal.
   - Catat: tx hash, height, gas used, storage delta/fee, saldo
     sebelum–sesudah.
4. **Verifikasi status package** (ulangi sampai berubah):
   ```
   gnokey query vm/qpkgmeta_json -data "<path>" -remote https://rpc.gno.land/
   ```
   - `inert` = tx sukses tapi package **belum live** (menunggu
     approver gpao, bagian 5). Ini bukan kegagalan; jangan addpkg
     lagi, jangan ubah path.
   - `live` = lanjut langkah 5. Catat creator + height dari respons.
5. **Verifikasi Render + source** sesudah live:
   - Buka https://gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
     — home Render tampil, admin = alamat deployer, statistik nol.
   - `gnokey query vm/qrender -data "<path>:" -remote https://rpc.gno.land/`
     dan route `guide`/`stats`; cek teks jaringan sudah "mainnet"
     (bukan Onyx) dan tidak ada teks testnet tersisa.
   - Tab Source di gnoweb = source final yang dibekukan (bandingkan
     hash/isi dengan lokal).
6. **Listing demo mainnet** (dana asli kecil, hati-hati):
   - `CreateListing` untuk realm milik sendiri (realm menolak listing
     namespace alamat orang lain) — pakai path market itu sendiri
     atau realm demo milik deployer; judul jelas berlabel demo
     hackathon, harga kecil persis **10.000 ugnot (0,01 GNOT)**.
   - `VerifyListing(id, note)` oleh admin dengan catatan jujur:
     listing demo oleh deployer sendiri untuk bukti alur mainnet.
   - Gas call: mulai `-gas-wanted 10000000 -gas-fee 10000ugnot`,
     sesuaikan dari simulasi; tiap call juga mengunci deposit state
     kecil (listing/transaksi) dari pemanggil.
7. **Escrow demo mainnet** (bukti alur dana, jumlah mikro):
   - Pembeli = alamat kedua milik Junes (jangan beli listing sendiri
     dari alamat penjual bila realm menolak/menyesatkan bukti);
     danai alamat pembeli secukupnya saja: harga 10.000 ugnot +
     gas/deposit call (~0,05 GNOT total cukup; jangan kirim lebih).
   - `Buy(id)` dengan `-send 10000ugnot` persis → cek `EscrowHeld()`
     naik dan Render `tx/<id>` berstatus escrow.
   - `ConfirmReceipt(txID)` oleh pembeli → penjual terima 9.800
     ugnot, fee 200 ugnot tertahan; cek saldo + `FeesCollected()`.
   - Berhenti di situ. Jangan demo dispute/refund dengan dana asli
     kecuali Junes eksplisit mau; jangan `WithdrawFees` hanya untuk
     200 ugnot (gas > nilai) kecuali sekalian bukti — keputusan Junes.
   - Catat semua tx hash mainnet untuk Build/README/video.
8. **Perbarui README repo** dengan path/link/tx mainnet + status live
   (atau inert bila masih menunggu) secara jujur, lalu push.

Bila approver belum meng-enable mendekati deadline: submit tetap
dengan link mainnet + status inert ditulis jujur di Build (tx addpkg
sukses = deployment terkirim; enable di luar kendali peserta), dan
perbarui Build begitu live. Jangan deploy path kedua untuk "mencoba
lagi" — path permanen dan membingungkan juri.

---

## 4. Update Build DoraHacks

- [ ] Details Build **diawali dua baris persis ini** (baris pertama
      dan kedua, tanpa teks sebelum keduanya):
      ```
      Mainnet deployment: https://gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
      Mainnet realm/package path: gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar2/market
      ```
- [ ] Field form mainnet diisi link + path yang sama persis (salin
      dari dua baris di atas, jangan ketik ulang).
- [ ] Isi Details sesudah dua baris itu: ringkasan RealmBazaar, link
      repo publik, link Onyx testnet (sebagai bukti pengembangan,
      bukan versi final), tx addpkg mainnet + status live/inert apa
      adanya, tx demo escrow mainnet, video demo.
- [ ] Cek pratinjau Build: dua baris pertama tidak terpotong/terubah
      formatter, link mainnet bisa diklik dan membuka Render live
      (atau halaman inert yang benar).
- [ ] Submit/update final sebelum **18 Des 08:00 WIB**; target internal
      17 Des supaya ada ruang bila form bermasalah. Checkpoint Junes
      melihat Build + video sebelum submit final.
- [ ] Sesudah submit: screenshot/bukti Build tersimpan; jangan edit
      path/link lagi kecuali status berubah inert → live (update
      status saja, dua baris pertama tidak berubah).

---

## 5. Risiko

- **Path permanen, tidak bisa diubah/dihapus.** Package path mainnet
  immutable; addpkg di path yang sudah terisi ditolak, source tidak
  bisa dihapus, deposit source tidak kembali. Salah path/salah
  source = permanen; perbaikan hanya path baru (mis. `realmbazaar3/`)
  yang memutus konsistensi bukti. Karena itu: bekukan source, patch
  wording Onyx, simulasi, dan cek `absent` sebelum broadcast.
- **Mainnet juga inert + approver.** Terkonfirmasi publik: mainnet
  `gnoland-1` menjalankan `code_submission_policy = inert` sejak
  block 1; `MsgAddPackage` pasca-genesis **diparkir** (tx sukses ≠
  live) sampai approver gpao (package-approvals oracle) yang terdanai
  mengirim `MsgEnablePackage`. Jadi risiko antre approver yang sama
  seperti Onyx berlaku di mainnet, dan SLA enable tidak diketahui.
  Mitigasi: deploy **segera** sesudah GNOT screening masuk 16 Des
  20:00 WIB (jendela ±36 jam ke deadline), pantau `qpkgmeta_json`,
  siapkan Build versi status-inert-jujur sebagai cadangan. Init realm
  berjalan di tx enable approver — admin hardcode literal membuat ini
  aman (admin tidak jatuh ke approver).
- **Admin hardcode deployer, tanpa jalur ganti admin.** `designatedAdmin`
  = alamat deployer, tidak ada transfer admin sesudah deploy.
  Kehilangan key = kehilangan VerifyListing/ResolveDispute/
  WithdrawFees selamanya (jual-beli + escrow tetap jalan; dana escrow
  tetap hanya keluar ke buyer/seller). Key bocor = admin palsu bisa
  verifikasi listing tipuan, memutuskan dispute, menarik fee — tapi
  tidak bisa mengambil escrow langsung. Jaga key seperti dana asli
  karena sekarang memang mengendalikan dana asli + sisa GNOT $500.
- **Saldo GNOT sisa besar.** Deploy + demo hanya memakai ~3,3 GNOT
  dari ±11.000–12.500 GNOT screening; >99% tersisa di wallet deployer
  yang key-nya juga admin realm. Risiko: key sama memegang dana +
  admin. Keputusan Junes sesudah submit: pindahkan sisa ke wallet
  terpisah yang aman (sisakan buffer kecil untuk gas admin), atau
  tahan sampai pengumuman hadiah bila organizer mensyaratkan saldo
  tetap — **cek syarat organizer sebelum memindahkan apa pun**;
  jangan jual/transfer sebelum jelas tidak melanggar aturan screening.
- **Harga/kurs tidak pasti.** Estimasi GNOT $500 memakai harga publik
  sekunder 12 Des; jumlah GNOT aktual ditentukan organizer. Semua
  anggaran di checklist ini dalam GNOT, jadi tetap valid berapa pun
  kursnya; verifikasi jumlah masuk sebelum deploy.
- **Deposit state tumbuh oleh pengguna.** Tiap listing/transaksi/
  review mengunci deposit dari pemanggilnya; spam listing di mainnet
  dibayar spammer sendiri, tapi Render/statistik bisa membengkak.
  Batas input v2 (judul/deskripsi/komentar) sudah membatasi ukuran
  per item; tidak ada moderasi hapus listing orang lain — terima
  sebagai batasan v1 dan tulis jujur bila ditanya juri.
- **Escrow tanpa auto-release.** Pembeli diam = dana tertahan sampai
  ada aksi (confirm/dispute). Di mainnet ini dana asli pengguna;
  guide realm sudah menyatakan trade-off ini — pastikan teks guide
  mainnet tetap menyatakannya sesudah patch wording.

---

## Sumber publik

- Namespace alamat vs nama, mainnet `gnoland-1`, RPC:
  https://docs.gno.land/builders/getting-started/ dan
  https://docs.gno.land/resources/users-and-teams/
- Aturan namespace + registrasi nama:
  https://gno.land/r/sys/names$help ,
  https://gno.land/r/sys/namereg/v0$help ,
  https://gno.land/r/sys/namereg/v0$source
- Storage deposit 100 ugnot/byte, `-max-deposit`, `default_deposit`:
  https://docs.gno.land/resources/storage-deposit/
- Flag addpkg + contoh receipt:
  https://docs.gno.land/users/interact-with-gnokey/
- Mainnet inert sejak block 1, gpao approver:
  https://gno.land/r/gnoland/blog:p/gnoland-1
- `qpkgmeta_json` live/inert/absent: praktik publik peserta mainnet
  (goodfirstissue.org/moul/gno-contracts issue 177) + metadata
  `max_deposit` inert di
  https://docs.gno.land/resources/configuring-gno-projects/
- Harga GNOT 12 Des 2026 (sekunder): https://holder.io/coins/gnot/rate/
