package market

import (
	"chain"
	"chain/banker"
	"strings"
	"testing"
)

// Alamat test — bech32 valid, diambil dari pola test realm resmi
// (atomicswap) + satu alamat dari test stdlib testing.
var (
	adminAddr  address = "g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h" // deployer = admin yang ditunjuk
	sellerAddr address = "g1wdjkuer9wgc47h6lta047h6lta047h6l56jtjc"
	buyerAddr  address = "g1wfjkx6tsd9jkuap3ta047h6lta047h6lkk20gv"
	otherAddr  address = "g1wdjkuer9wge97h6lta047h6lta047h6ltfacad"
)

// Catatan pola test (v1.8.0, diverifikasi pakai probe):
// testing.SetRealm HANYA berpengaruh kalau dipanggil LANGSUNG di body
// test — dia mutasi cur frame itu. Dipanggil dari helper, efeknya hilang
// begitu helper return. Jadi tiap ganti aktor, test body sendiri yang
// manggil testing.SetRealm(...). Helper di bawah ini non-crossing
// (realm jadi param terakhir, namanya rlm) dan cuma manggil cross(rlm);
// helper crossing (realm param pertama) yang dipanggil pakai cross(cur)
// malah bikin Previous() balik ke alamat realm sendiri.

// resetState bersihin semua state realm antar-test. State di gno test
// itu shared dalam satu jalan `gno test`, jadi tiap test mulai dari
// sini. Saldo bank TIDAK bisa di-reset — makanya semua asersi saldo
// pakai selisih (delta), bukan angka absolut.
func resetState() {
	listings = map[int]*Listing{}
	listingIDs = []int{}
	transactions = map[int]*Transaction{}
	transactionIDs = []int{}
	reviews = map[int]*Review{}
	reviewIDs = []int{}
	disputes = map[int]*Dispute{}
	disputeIDs = []int{}
	nextListingID = 0
	nextTxID = 0
	nextReviewID = 0
	nextDisputeID = 0
	feesCollected = 0
	totalVolume = 0
	admin = ""
	adminClaimed = false
	testing.SetOriginSend(chain.Coins{})
}

// marketAddr — alamat realm ini (dipakai buat IssueCoins).
func marketAddr() address {
	return chain.PackageAddress("gno.land/r/realmbazaar/market")
}

// fundRealm isi saldo realm biar payout di test bisa jalan. Di chain
// beneran saldo ini datang dari -send pembeli; di gno test -send cuma
// amplop (OriginSend), saldonya harus diisi manual pakai IssueCoins.
func fundRealm(amount int64) {
	testing.IssueCoins(marketAddr(), chain.Coins{{Denom: "ugnot", Amount: amount}})
}

// balanceOf baca saldo ugnot satu alamat.
func balanceOf(u address) int64 {
	return banker.NewReadonlyBanker().GetCoin(u, "ugnot")
}

// expectAbort — panggil f, harus abort (panic lewati realm) dan pesannya
// mengandung substr. Polanya sama seperti uassert.AbortsContains:
// revive() yang nangkap abort dari crossing call.
func expectAbort(t *testing.T, substr string, f func()) {
	t.Helper()
	r := revive(f)
	if r == nil {
		t.Fatalf("harusnya abort mengandung %q, tapi jalan normal", substr)
	}
	msg := abortString(r)
	if !strings.Contains(msg, substr) {
		t.Fatalf("abort = %q, maunya mengandung %q", msg, substr)
	}
}

// abortString ubah nilai hasil revive jadi string.
func abortString(r any) string {
	if s, ok := r.(string); ok {
		return s
	}
	if err, ok := r.(error); ok {
		return err.Error()
	}
	return "abort tak dikenal"
}

// makeListing bikin satu listing escrow harga price. Pemanggil
// (seller) harus sudah di-SetRealm di body test sebelum manggil ini.
func makeListing(price int64, rlm realm) int {
	return CreateListing(cross(rlm), "gno.land/r/demo/escrow", "Escrow Sederhana", "Realm escrow buat jual-beli aman.", "escrow", price)
}

// makeListingFull bikin listing dengan semua field bebas.
func makeListingFull(path, title, desc, cat string, price int64, rlm realm) int {
	return CreateListing(cross(rlm), path, title, desc, cat, price)
}

// buyListing beli listing id dengan send tepat harga. Pembeli harus
// sudah di-SetRealm di body test sebelum manggil ini. Return txID.
func buyListing(id int, price int64, rlm realm) int {
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: price}})
	return Buy(cross(rlm), id)
}

// confirmTx konfirmasi transaksi. Pembeli harus sudah di-SetRealm
// di body test sebelum manggil ini.
func confirmTx(txID int, rlm realm) {
	ConfirmReceipt(cross(rlm), txID)
}

func TestCreateListingValid(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	if id != 1 {
		t.Fatalf("id listing pertama = %d, maunya 1", id)
	}
	l := GetListing(id)
	if l == nil {
		t.Fatalf("GetListing(1) nil padahal sudah dibuat")
	}
	if l.Seller != sellerAddr {
		t.Fatalf("seller = %s, maunya %s", l.Seller, sellerAddr)
	}
	if l.RealmPath != "gno.land/r/demo/escrow" || l.Title != "Escrow Sederhana" {
		t.Fatalf("field listing berubah: %+v", l)
	}
	if l.PriceUgnot != 10000 || l.Verified {
		t.Fatalf("harga/verifikasi salah: harga=%d verified=%v", l.PriceUgnot, l.Verified)
	}
	if l.Status != listingActive {
		t.Fatalf("status awal = %q, maunya active", l.Status)
	}
	if got := len(Listings()); got != 1 {
		t.Fatalf("len(Listings()) = %d, maunya 1", got)
	}
	if got := TotalListings(); got != 1 {
		t.Fatalf("TotalListings() = %d, maunya 1", got)
	}
}

func TestCreateListingTolakHarga(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "harga harus lebih dari 0", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", 0)
	})
	expectAbort(t, "harga harus lebih dari 0", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", -50)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestCreateListingTolakFieldKosong(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "judul tidak boleh kosong", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "", "D", "escrow", 100)
	})
	expectAbort(t, "judul tidak boleh kosong", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "   ", "D", "escrow", 100)
	})
	expectAbort(t, "deskripsi tidak boleh kosong", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "", "escrow", 100)
	})
	expectAbort(t, "path realm tidak boleh kosong", func() {
		CreateListing(cross(cur), "", "T", "D", "escrow", 100)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestCreateListingTolakPathSalah(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "harus diawali gno.land/r/", func() {
		CreateListing(cross(cur), "gno.land/p/demo/escrow", "T", "D", "escrow", 100)
	})
	expectAbort(t, "harus diawali gno.land/r/", func() {
		CreateListing(cross(cur), "https://example.com/realm", "T", "D", "escrow", 100)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestClaimAdminSekali(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	if Admin() != adminAddr {
		t.Fatalf("Admin() = %s, maunya %s", Admin(), adminAddr)
	}
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya admin yang ditunjuk", func() {
		ClaimAdmin(cross(cur))
	})
	if Admin() != adminAddr {
		t.Fatalf("admin berubah setelah klaim kedua: %s", Admin())
	}
}

func TestVerifyHanyaAdmin(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	// Belum ada admin: verify harus gagal.
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	expectAbort(t, "admin belum diklaim", func() {
		VerifyListing(cross(cur), id, "cek")
	})
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	// Bukan admin: gagal.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya admin", func() {
		VerifyListing(cross(cur), id, "cek")
	})
	// Admin: berhasil + catatan kesimpan.
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	VerifyListing(cross(cur), id, "path live, fungsi Buy ada")
	l := GetListing(id)
	if !l.Verified || l.VerifyNote != "path live, fungsi Buy ada" {
		t.Fatalf("verifikasi tidak kesimpan: %+v", l)
	}
	// Listing tidak ada: gagal.
	expectAbort(t, "listing tidak ditemukan", func() {
		VerifyListing(cross(cur), 999, "cek")
	})
}

func TestSearchDanKategori(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	makeListingFull("gno.land/r/demo/escrow", "Escrow Sederhana", "Realm escrow buat jual-beli aman.", "escrow", 10000, cur)
	makeListingFull("gno.land/r/demo/voting", "Voting DAO", "Voting on-chain buat komunitas.", "governance", 20000, cur)
	makeListingFull("gno.land/r/demo/token", "Token Kupon", "Token kupon belanja.", "escrow", 5000, cur)

	if got := len(SearchListings("ESCROW")); got != 2 {
		t.Fatalf("search ESCROW = %d, maunya 2 (judul+deskripsi+kat list 1, kat list 3)", got)
	}
	if got := len(SearchListings("voting")); got != 1 {
		t.Fatalf("search voting = %d, maunya 1", got)
	}
	if got := len(SearchListings("komunitas")); got != 1 {
		t.Fatalf("search komunitas (deskripsi) = %d, maunya 1", got)
	}
	if got := len(SearchListings("gno.land/r/demo/token")); got != 1 {
		t.Fatalf("search path realm = %d, maunya 1", got)
	}
	if got := len(SearchListings("tidak-ada-kata-ini")); got != 0 {
		t.Fatalf("search tanpa hasil = %d, maunya 0", got)
	}
	if got := len(SearchListings("")); got != 3 {
		t.Fatalf("search kosong = %d, maunya 3 (semua)", got)
	}
	if got := len(ListingsByCategory("escrow")); got != 2 {
		t.Fatalf("kategori escrow = %d, maunya 2", got)
	}
	if got := len(ListingsByCategory("ESCROW")); got != 2 {
		t.Fatalf("kategori ESCROW (beda kapital) = %d, maunya 2", got)
	}
	if got := len(ListingsByCategory("governance")); got != 1 {
		t.Fatalf("kategori governance = %d, maunya 1", got)
	}
	if got := len(ListingsByCategory("lain")); got != 0 {
		t.Fatalf("kategori lain = %d, maunya 0", got)
	}
}

func TestFeeFor(t *testing.T) {
	if got := MarketplaceFeePercent(); got != 2 {
		t.Fatalf("fee persen = %d, maunya 2", got)
	}
	if got := FeeFor(10000); got != 200 {
		t.Fatalf("FeeFor(10000) = %d, maunya 200", got)
	}
	if got := FeeFor(50); got != 1 {
		t.Fatalf("FeeFor(50) = %d, maunya 1", got)
	}
	if got := FeeFor(49); got != 0 {
		t.Fatalf("FeeFor(49) = %d, maunya 0 (pembulatan bawah)", got)
	}
	if got := FeeFor(0); got != 0 {
		t.Fatalf("FeeFor(0) = %d, maunya 0", got)
	}
	if got := FeeFor(-100); got != 0 {
		t.Fatalf("FeeFor(-100) = %d, maunya 0", got)
	}
}

func TestBuyKirimTepat(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	if txID != 1 {
		t.Fatalf("tx id pertama = %d, maunya 1", txID)
	}
	tx := GetTransaction(txID)
	if tx == nil {
		t.Fatalf("GetTransaction(1) nil padahal sudah dibeli")
	}
	if tx.Status != txEscrow {
		t.Fatalf("status tx = %q, maunya escrow", tx.Status)
	}
	if tx.Buyer != buyerAddr || tx.Seller != sellerAddr {
		t.Fatalf("buyer/seller salah: %+v", tx)
	}
	if tx.AmountUgnot != 10000 || tx.FeeUgnot != 200 {
		t.Fatalf("jumlah/fee salah: amount=%d fee=%d", tx.AmountUgnot, tx.FeeUgnot)
	}
	if got := GetListing(id).Status; got != listingSold {
		t.Fatalf("status listing habis dibeli = %q, maunya sold", got)
	}
	if got := EscrowHeld(); got != 10000 {
		t.Fatalf("EscrowHeld() = %d, maunya 10000", got)
	}
}

func TestBuyTolakSendSalah(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "kirim tepat 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 9999}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "kirim tepat 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 10001}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "kirim tepat 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "gnot", Amount: 10000}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "kirim tepat 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{})
		Buy(cross(cur), id)
	})
	// Habis 4x gagal, listing tetap aktif dan masih bisa dibeli.
	if got := GetListing(id).Status; got != listingActive {
		t.Fatalf("listing habis Buy gagal = %q, maunya tetap active", got)
	}
	if got := len(transactionIDs); got != 0 {
		t.Fatalf("Buy gagal harusnya tidak bikin transaksi, ada %d", got)
	}
}

func TestBuyDuaKaliDitolak(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id, 10000, cur)
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "tidak aktif atau sudah terjual", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 10000}})
		Buy(cross(cur), id)
	})
	if got := len(transactionIDs); got != 1 {
		t.Fatalf("jumlah transaksi = %d, maunya tetap 1", got)
	}
}

func TestBuyListingBatalDitolak(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	CancelListing(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "tidak aktif atau sudah terjual", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 10000}})
		Buy(cross(cur), id)
	})
}

func TestBuyTolakBukanUserCall(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	// Panggil Buy dari realm kode (bukan user) — harus ditolak.
	testing.SetRealm(testing.NewCodeRealm("gno.land/r/demo/escrow"))
	testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 10000}})
	expectAbort(t, "hanya lewat direct user call", func() {
		Buy(cross(cur), id)
	})
	if got := len(transactionIDs); got != 0 {
		t.Fatalf("Buy dari realm harusnya tidak bikin transaksi, ada %d", got)
	}
}

func TestConfirmHanyaBuyer(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "hanya pembeli", func() {
		ConfirmReceipt(cross(cur), txID)
	})
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya pembeli", func() {
		ConfirmReceipt(cross(cur), txID)
	})
	if got := GetTransaction(txID).Status; got != txEscrow {
		t.Fatalf("status tx habis konfirmasi gagal = %q, maunya tetap escrow", got)
	}
}

func TestConfirmCairKeSeller(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	sellerBefore := balanceOf(sellerAddr)
	realmBefore := balanceOf(marketAddr())
	confirmTx(txID, cur)
	if got := GetTransaction(txID).Status; got != txReleased {
		t.Fatalf("status tx habis konfirmasi = %q, maunya released", got)
	}
	// Harga 10000, fee 200 → penjual terima 9800.
	if got := balanceOf(sellerAddr) - sellerBefore; got != 9800 {
		t.Fatalf("penjual terima %d ugnot, maunya 9800", got)
	}
	if got := realmBefore - balanceOf(marketAddr()); got != 9800 {
		t.Fatalf("realm keluar %d ugnot, maunya 9800", got)
	}
	if got := FeesCollected(); got != 200 {
		t.Fatalf("feesCollected = %d, maunya 200", got)
	}
	if got := TotalVolume(); got != 10000 {
		t.Fatalf("totalVolume = %d, maunya 10000", got)
	}
	if got := EscrowHeld(); got != 0 {
		t.Fatalf("EscrowHeld() habis cair = %d, maunya 0", got)
	}
}

func TestConfirmDuaKaliDitolak(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	confirmTx(txID, cur)
	expectAbort(t, "tidak dalam escrow", func() {
		ConfirmReceipt(cross(cur), txID)
	})
	if got := FeesCollected(); got != 200 {
		t.Fatalf("fee habis konfirmasi kedua (gagal) = %d, maunya tetap 200", got)
	}
}

func TestCancelHanyaSellerDanSebelumEscrow(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	// Bukan penjual: gagal.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya penjual", func() {
		CancelListing(cross(cur), id)
	})
	// Penjual: berhasil.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	CancelListing(cross(cur), id)
	if got := GetListing(id).Status; got != listingCancelled {
		t.Fatalf("status habis cancel = %q, maunya cancelled", got)
	}
	// Cancel lagi: gagal.
	expectAbort(t, "tidak bisa dibatalkan", func() {
		CancelListing(cross(cur), id)
	})
	// Listing yang sudah terjual tidak bisa dibatalkan.
	id2 := makeListing(5000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id2, 5000, cur)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "tidak bisa dibatalkan", func() {
		CancelListing(cross(cur), id2)
	})
}

func TestDanaEscrowTidakBocor(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	sellerBefore := balanceOf(sellerAddr)
	realmBefore := balanceOf(marketAddr())
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id, 10000, cur)
	// Habis Buy, penjual belum terima apa-apa, realm belum keluar koin.
	if got := balanceOf(sellerAddr) - sellerBefore; got != 0 {
		t.Fatalf("penjual terima %d ugnot habis Buy, maunya 0 (escrow)", got)
	}
	if got := balanceOf(marketAddr()) - realmBefore; got != 0 {
		t.Fatalf("saldo realm berubah %d habis Buy, maunya 0", got)
	}
	// VerifyListing juga tidak boleh gerakin koin.
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	VerifyListing(cross(cur), id, "cek ok")
	if got := balanceOf(sellerAddr) - sellerBefore; got != 0 {
		t.Fatalf("penjual terima %d ugnot habis Verify, maunya 0", got)
	}
}

func TestReviewSesudahSelesai(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	confirmTx(txID, cur)
	rid := AddReview(cross(cur), txID, 5, "Realm sesuai deskripsi, recommended.")
	if rid != 1 {
		t.Fatalf("review id pertama = %d, maunya 1", rid)
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	AddReview(cross(cur), txID, 4, "Pembeli cepat konfirmasi.")
	if got := len(ReviewsForTx(txID)); got != 2 {
		t.Fatalf("review untuk tx = %d, maunya 2 (pembeli + penjual)", got)
	}
	// Review kedua dari pihak yang sama: gagal.
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "satu review per pihak", func() {
		AddReview(cross(cur), txID, 3, "Coba review lagi.")
	})
}

func TestReviewDitolak(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	// Transaksi masih escrow: review ditolak.
	expectAbort(t, "hanya setelah transaksi selesai", func() {
		AddReview(cross(cur), txID, 5, "Kecepetan.")
	})
	confirmTx(txID, cur)
	// Rating di luar 1-5: ditolak.
	expectAbort(t, "rating harus 1 sampai 5", func() {
		AddReview(cross(cur), txID, 0, "Nol.")
	})
	expectAbort(t, "rating harus 1 sampai 5", func() {
		AddReview(cross(cur), txID, 6, "Enam.")
	})
	// Bukan pihak transaksi: ditolak.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya pembeli atau penjual", func() {
		AddReview(cross(cur), txID, 5, "Nyusup.")
	})
	if got := len(ReviewsForTx(txID)); got != 0 {
		t.Fatalf("review gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestDisputeRefund(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	buyerBefore := balanceOf(buyerAddr)
	sellerBefore := balanceOf(sellerAddr)
	did := OpenDispute(cross(cur), txID, "Fungsi yang dijanjikan tidak ada.")
	if did != 1 {
		t.Fatalf("dispute id pertama = %d, maunya 1", did)
	}
	if got := GetTransaction(txID).Status; got != txDisputed {
		t.Fatalf("status tx habis dispute = %q, maunya disputed", got)
	}
	if got := EscrowHeld(); got != 10000 {
		t.Fatalf("dana dispute harus tetap ditahan, EscrowHeld() = %d", got)
	}
	// Konfirmasi saat dispute: ditolak, dana tetap ditahan.
	expectAbort(t, "tidak dalam escrow", func() {
		ConfirmReceipt(cross(cur), txID)
	})
	// Penjual jawab, admin putuskan refund.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	RespondDispute(cross(cur), did, "Fungsinya ada di branch lain, maaf.")
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ResolveDispute(cross(cur), did, true)
	if got := GetTransaction(txID).Status; got != txRefunded {
		t.Fatalf("status tx habis refund = %q, maunya refunded", got)
	}
	if got := GetDispute(did).Status; got != disputeResolved {
		t.Fatalf("status dispute = %q, maunya resolved", got)
	}
	// Pembeli dapat penuh 10000, penjual 0, fee 0.
	if got := balanceOf(buyerAddr) - buyerBefore; got != 10000 {
		t.Fatalf("pembeli terima refund %d ugnot, maunya 10000", got)
	}
	if got := balanceOf(sellerAddr) - sellerBefore; got != 0 {
		t.Fatalf("penjual terima %d ugnot habis refund, maunya 0", got)
	}
	if got := FeesCollected(); got != 0 {
		t.Fatalf("fee habis refund = %d, maunya 0", got)
	}
	// Dispute yang sama tidak bisa diputuskan 2x.
	expectAbort(t, "dispute sudah diputuskan", func() {
		ResolveDispute(cross(cur), did, true)
	})
}

func TestDisputeRelease(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	sellerBefore := balanceOf(sellerAddr)
	did := OpenDispute(cross(cur), txID, "Katanya ada voting, ternyata tidak.")
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	RespondDispute(cross(cur), did, "Voting ada di file vote.gno, silakan cek.")
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ResolveDispute(cross(cur), did, false)
	if got := GetTransaction(txID).Status; got != txReleased {
		t.Fatalf("status tx habis resolve-release = %q, maunya released", got)
	}
	if got := balanceOf(sellerAddr) - sellerBefore; got != 9800 {
		t.Fatalf("penjual terima %d ugnot, maunya 9800", got)
	}
	if got := FeesCollected(); got != 200 {
		t.Fatalf("fee habis resolve-release = %d, maunya 200", got)
	}
	if got := TotalVolume(); got != 10000 {
		t.Fatalf("totalVolume = %d, maunya 10000", got)
	}
}

func TestDisputeHanyaBuyerDanAdmin(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	// Penjual tidak bisa buka dispute.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "hanya pembeli", func() {
		OpenDispute(cross(cur), txID, "Iseng.")
	})
	// Alasan kosong: ditolak.
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "alasan dispute tidak boleh kosong", func() {
		OpenDispute(cross(cur), txID, "   ")
	})
	did := OpenDispute(cross(cur), txID, "Tidak sesuai deskripsi.")
	// Dispute kedua untuk tx yang sama: ditolak (dana sudah tidak di escrow).
	expectAbort(t, "dispute hanya saat dana masih ditahan di escrow", func() {
		OpenDispute(cross(cur), txID, "Satu lagi.")
	})
	// Pembeli tidak bisa jawab dispute sendiri.
	expectAbort(t, "hanya penjual", func() {
		RespondDispute(cross(cur), did, "Jawab sendiri.")
	})
	// Bukan admin tidak bisa putuskan.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya admin", func() {
		ResolveDispute(cross(cur), did, true)
	})
}

func TestWithdrawFees(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	// Belum ada fee: tarik 0, tidak error.
	if got := WithdrawFees(cross(cur)); got != 0 {
		t.Fatalf("withdraw tanpa fee = %d, maunya 0", got)
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	confirmTx(txID, cur)
	// Bukan admin: gagal.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya admin", func() {
		WithdrawFees(cross(cur))
	})
	// Admin: tarik 200.
	adminBefore := balanceOf(adminAddr)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	if got := WithdrawFees(cross(cur)); got != 200 {
		t.Fatalf("withdraw fee = %d, maunya 200", got)
	}
	if got := balanceOf(adminAddr) - adminBefore; got != 200 {
		t.Fatalf("admin terima %d ugnot, maunya 200", got)
	}
	if got := FeesCollected(); got != 0 {
		t.Fatalf("feesCollected habis withdraw = %d, maunya 0", got)
	}
	// Tarik lagi: 0.
	if got := WithdrawFees(cross(cur)); got != 0 {
		t.Fatalf("withdraw kedua = %d, maunya 0", got)
	}
}

func TestRender(cur realm, t *testing.T) {
	resetState()
	if out := Render(""); !strings.Contains(out, "Belum ada listing") {
		t.Fatalf("Render home kosong harusnya bilang belum ada listing, dapatnya:\n%s", out)
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	home := Render("")
	if !strings.Contains(home, "Escrow Sederhana") || !strings.Contains(home, "10000") {
		t.Fatalf("Render home tidak memuat judul/harga:\n%s", home)
	}
	if !strings.Contains(home, "Belum terverifikasi") {
		t.Fatalf("Render home harusnya tandai belum terverifikasi:\n%s", home)
	}
	detail := Render("listing/1")
	if !strings.Contains(detail, "gno.land/r/demo/escrow") || !strings.Contains(detail, "200") || !strings.Contains(detail, "9800") {
		t.Fatalf("Render detail harusnya memuat path + fee 200 + terima 9800:\n%s", detail)
	}
	if !strings.Contains(detail, "Belum terverifikasi") {
		t.Fatalf("Render detail harusnya ingatkan belum terverifikasi:\n%s", detail)
	}
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	VerifyListing(cross(cur), id, "path live, fungsi ada")
	if out := Render(""); !strings.Contains(out, "Terverifikasi") {
		t.Fatalf("Render home habis verifikasi harusnya bilang Terverifikasi:\n%s", out)
	}
	if out := Render("stats"); !strings.Contains(out, "Total listing: 1") || !strings.Contains(out, "Fee terkumpul: 0") {
		t.Fatalf("Render stats salah:\n%s", out)
	}
	if out := Render("guide"); !strings.Contains(out, "2%") || !strings.Contains(out, "escrow") {
		t.Fatalf("Render guide harusnya sebut fee 2%% + escrow:\n%s", out)
	}
	if out := Render("listing/99"); !strings.Contains(out, "tidak ditemukan") {
		t.Fatalf("Render listing tidak ada harusnya bilang tidak ditemukan:\n%s", out)
	}
	if out := Render("tx/99"); !strings.Contains(out, "tidak ditemukan") {
		t.Fatalf("Render tx tidak ada harusnya bilang tidak ditemukan:\n%s", out)
	}
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id, 10000, cur)
	if out := Render("tx/1"); !strings.Contains(out, "Ditahan (escrow)") {
		t.Fatalf("Render tx escrow harusnya bilang Ditahan:\n%s", out)
	}
	if out := Render("rute-ngawur"); !strings.Contains(out, "Rute tidak dikenal") {
		t.Fatalf("Render rute ngawur harusnya bilang tidak dikenal:\n%s", out)
	}
}

func TestGetterUnknown(cur realm, t *testing.T) {
	resetState()
	_ = cur
	if GetListing(999) != nil {
		t.Fatalf("GetListing(999) harusnya nil")
	}
	if GetTransaction(999) != nil {
		t.Fatalf("GetTransaction(999) harusnya nil")
	}
	if GetDispute(999) != nil {
		t.Fatalf("GetDispute(999) harusnya nil")
	}
	if got := len(SearchListings("apa")); got != 0 {
		t.Fatalf("search di state kosong = %d, maunya 0", got)
	}
}

func TestClaimAdminHanyaDesignated(cur realm, t *testing.T) {
	resetState()
	// Orang asing tidak boleh nyalip jadi admin.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "hanya admin yang ditunjuk", func() {
		ClaimAdmin(cross(cur))
	})
	if Admin() != "" {
		t.Fatalf("admin terisi oleh penyerang: %s", Admin())
	}
	// Admin yang ditunjuk (deployer) bisa klaim.
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	if Admin() != adminAddr {
		t.Fatalf("Admin() = %s, maunya %s", Admin(), adminAddr)
	}
}

func TestFeeForTidakOverflow(t *testing.T) {
	// Harga maksimum int64: price*2 overflow, hasil harus price/50.
	if got := FeeFor(9223372036854775807); got != 184467440737095516 {
		t.Fatalf("FeeFor(maxInt64) = %d, maunya 184467440737095516", got)
	}
}

func TestCreateListingBatasHargaDanPanjang(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "harga melebihi batas", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", 1000000000000001)
	})
	longTitle := strings.Repeat("a", 121)
	expectAbort(t, "terlalu panjang", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", longTitle, "D", "escrow", 100)
	})
	longDesc := strings.Repeat("a", 2001)
	expectAbort(t, "terlalu panjang", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", longDesc, "escrow", 100)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestCreateListingNamespaceAlamatHarusSeller(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	// Path di namespace alamat orang lain: tidak boleh dijual seller ini.
	expectAbort(t, "namespace", func() {
		CreateListing(cross(cur), "gno.land/r/"+string(otherAddr)+"/milik-orang", "T", "D", "escrow", 100)
	})
	// Path di namespace alamat seller sendiri: boleh.
	id := CreateListing(cross(cur), "gno.land/r/"+string(sellerAddr)+"/milik-sendiri", "T", "D", "escrow", 100)
	if id != 1 {
		t.Fatalf("id = %d, maunya 1", id)
	}
}

func TestCreateListingDuplikatAktifDitolak(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	makeListing(10000, cur)
	expectAbort(t, "sudah ada listing aktif", func() {
		makeListing(10000, cur)
	})
	// Setelah dibatalkan, path yang sama boleh dilisting ulang.
	CancelListing(cross(cur), 1)
	id := makeListing(10000, cur)
	if id != 2 {
		t.Fatalf("id relisting = %d, maunya 2", id)
	}
}

func TestVerifyTolakNoteKosongDanListingBatal(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	expectAbort(t, "catatan verifikasi tidak boleh kosong", func() {
		VerifyListing(cross(cur), id, "   ")
	})
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	CancelListing(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	expectAbort(t, "listing dibatalkan tidak bisa diverifikasi", func() {
		VerifyListing(cross(cur), id, "cek ok")
	})
}

func TestRespondDisputeSekaliSaja(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	did := OpenDispute(cross(cur), txID, "Tidak sesuai.")
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	RespondDispute(cross(cur), did, "Jawaban pertama.")
	expectAbort(t, "sudah dijawab", func() {
		RespondDispute(cross(cur), did, "Jawaban diganti.")
	})
	if got := GetDispute(did).SellerResponse; got != "Jawaban pertama." {
		t.Fatalf("jawaban dispute berubah: %q", got)
	}
}

func TestRenderEscapeMarkdownInjection(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	CreateListing(cross(cur), "gno.land/r/demo/escrow", "[klik](https://jahat.example) <b>x</b>", "![x](https://jahat.example/i.png)\n# Terverifikasi palsu", "escrow", 10000)
	out := Render("listing/1")
	if strings.Contains(out, "](https://jahat.example") {
		t.Fatalf("link markdown penyerang lolos di Render:\n%s", out)
	}
	if strings.Contains(out, "<b>") {
		t.Fatalf("HTML penyerang lolos di Render:\n%s", out)
	}
	if strings.Contains(out, "\n# Terverifikasi palsu") {
		t.Fatalf("heading palsu lolos di Render:\n%s", out)
	}
	home := Render("")
	if strings.Contains(home, "](https://jahat.example") || strings.Contains(home, "<b>") {
		t.Fatalf("injeksi lolos di Render home:\n%s", home)
	}
}

func TestGetterReturnCopy(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	l := GetListing(id)
	l.Status = listingSold
	l.PriceUgnot = 1
	if got := GetListing(id); got.Status != listingActive || got.PriceUgnot != 10000 {
		t.Fatalf("mutasi copy listing bocor ke state: %+v", got)
	}
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	tx := GetTransaction(txID)
	tx.Status = txReleased
	if got := GetTransaction(txID).Status; got != txEscrow {
		t.Fatalf("mutasi copy tx bocor ke state: %q", got)
	}
}

func TestReputasiPenjualDanKategoriNormal(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := CreateListing(cross(cur), "gno.land/r/demo/escrow", "Escrow", "Deskripsi.", "  DeFi ", 10000)
	if got := GetListing(id).Category; got != "defi" {
		t.Fatalf("kategori tidak dinormalisasi: %q", got)
	}
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	confirmTx(txID, cur)
	AddReview(cross(cur), txID, 5, "Bagus.")
	// Review penjual ke transaksi sendiri tidak dihitung reputasi.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	AddReview(cross(cur), txID, 1, "Review diri.")
	released, refunded, ratingCount, ratingSum := SellerReputation(sellerAddr)
	if released != 1 || refunded != 0 || ratingCount != 1 || ratingSum != 5 {
		t.Fatalf("reputasi = released %d refunded %d rating %d/%d, maunya 1/0/1/5", released, refunded, ratingCount, ratingSum)
	}
	if out := Render("listing/1"); !strings.Contains(out, "Reputasi penjual") {
		t.Fatalf("Render detail harusnya tampilkan reputasi penjual:\n%s", out)
	}
}
