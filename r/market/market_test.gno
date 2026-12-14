package market

import (
	"chain"
	"chain/banker"
	"strings"
	"testing"
	"time"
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
	verifyRequests = map[int]*VerificationRequest{}
	verifyReqIDs = []int{}
	nextListingID = 0
	nextTxID = 0
	nextReviewID = 0
	nextDisputeID = 0
	nextVerifyReqID = 0
	nextOfferID = 0
	feesCollected = 0
	totalFees = 0
	totalVolume = 0
	soldCount = 0
	escrowHeld = 0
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
	expectAbort(t, "price must be more than 0", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", 0)
	})
	expectAbort(t, "price must be more than 0", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", -50)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestCreateListingTolakFieldKosong(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "title must not be empty", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "", "D", "escrow", 100)
	})
	expectAbort(t, "title must not be empty", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "   ", "D", "escrow", 100)
	})
	expectAbort(t, "description must not be empty", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "", "escrow", 100)
	})
	expectAbort(t, "realm path must not be empty", func() {
		CreateListing(cross(cur), "", "T", "D", "escrow", 100)
	})
	if got := len(Listings()); got != 0 {
		t.Fatalf("listing gagal harusnya tidak tersimpan, ada %d", got)
	}
}

func TestCreateListingTolakPathSalah(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "valid gno.land/r/", func() {
		CreateListing(cross(cur), "gno.land/p/demo/escrow", "T", "D", "escrow", 100)
	})
	expectAbort(t, "valid gno.land/r/", func() {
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
	expectAbort(t, "only the designated admin", func() {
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
	expectAbort(t, "admin not claimed yet", func() {
		VerifyListing(cross(cur), id, "cek")
	})
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	// Bukan admin: gagal.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the marketplace admin", func() {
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
	expectAbort(t, "listing not found", func() {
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
	expectAbort(t, "send exactly 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 9999}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "send exactly 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "ugnot", Amount: 10001}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "send exactly 10000 ugnot", func() {
		testing.SetOriginSend(chain.Coins{{Denom: "gnot", Amount: 10000}})
		Buy(cross(cur), id)
	})
	expectAbort(t, "send exactly 10000 ugnot", func() {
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
	expectAbort(t, "not active or already sold", func() {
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
	expectAbort(t, "not active or already sold", func() {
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
	expectAbort(t, "only allowed via a direct user call", func() {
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
	expectAbort(t, "only the buyer", func() {
		ConfirmReceipt(cross(cur), txID)
	})
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the buyer", func() {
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
	expectAbort(t, "not in escrow", func() {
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
	expectAbort(t, "only the seller", func() {
		CancelListing(cross(cur), id)
	})
	// Penjual: berhasil.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	CancelListing(cross(cur), id)
	if got := GetListing(id).Status; got != listingCancelled {
		t.Fatalf("status habis cancel = %q, maunya cancelled", got)
	}
	// Cancel lagi: gagal.
	expectAbort(t, "cannot be cancelled", func() {
		CancelListing(cross(cur), id)
	})
	// Listing yang sudah terjual tidak bisa dibatalkan.
	id2 := makeListing(5000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id2, 5000, cur)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "cannot be cancelled", func() {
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
	// VerifyListing sebelum Buy tidak boleh gerakin koin.
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	VerifyListing(cross(cur), id, "cek ok")
	if got := balanceOf(sellerAddr) - sellerBefore; got != 0 {
		t.Fatalf("penjual terima %d ugnot habis Verify, maunya 0", got)
	}
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id, 10000, cur)
	// Habis Buy, penjual belum terima apa-apa, realm belum keluar koin.
	if got := balanceOf(sellerAddr) - sellerBefore; got != 0 {
		t.Fatalf("penjual terima %d ugnot habis Buy, maunya 0 (escrow)", got)
	}
	if got := balanceOf(marketAddr()) - realmBefore; got != 0 {
		t.Fatalf("saldo realm berubah %d habis Buy, maunya 0", got)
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
	expectAbort(t, "one review per party", func() {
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
	expectAbort(t, "only allowed after the transaction settles", func() {
		AddReview(cross(cur), txID, 5, "Kecepetan.")
	})
	confirmTx(txID, cur)
	// Rating di luar 1-5: ditolak.
	expectAbort(t, "rating must be between 1 and 5", func() {
		AddReview(cross(cur), txID, 0, "Nol.")
	})
	expectAbort(t, "rating must be between 1 and 5", func() {
		AddReview(cross(cur), txID, 6, "Enam.")
	})
	// Bukan pihak transaksi: ditolak.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the buyer or seller", func() {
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
	expectAbort(t, "not in escrow", func() {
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
	expectAbort(t, "dispute already resolved", func() {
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
	expectAbort(t, "only the buyer", func() {
		OpenDispute(cross(cur), txID, "Iseng.")
	})
	// Alasan kosong: ditolak.
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "dispute reason must not be empty", func() {
		OpenDispute(cross(cur), txID, "   ")
	})
	did := OpenDispute(cross(cur), txID, "Tidak sesuai deskripsi.")
	// Dispute kedua untuk tx yang sama: ditolak (dana sudah tidak di escrow).
	expectAbort(t, "only be opened while funds are held in escrow", func() {
		OpenDispute(cross(cur), txID, "Satu lagi.")
	})
	// Pembeli tidak bisa jawab dispute sendiri.
	expectAbort(t, "only the seller", func() {
		RespondDispute(cross(cur), did, "Jawab sendiri.")
	})
	// Bukan admin tidak bisa putuskan.
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the marketplace admin", func() {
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
	expectAbort(t, "only the marketplace admin", func() {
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
	if out := Render(""); !strings.Contains(out, "No listings yet") {
		t.Fatalf("Render home kosong harusnya bilang belum ada listing, dapatnya:\n%s", out)
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	home := Render("")
	if !strings.Contains(home, "Escrow Sederhana") || !strings.Contains(home, "10000") {
		t.Fatalf("Render home tidak memuat judul/harga:\n%s", home)
	}
	if !strings.Contains(home, "Not verified") {
		t.Fatalf("Render home harusnya tandai belum terverifikasi:\n%s", home)
	}
	detail := Render("listing/1")
	if !strings.Contains(detail, "gno.land/r/demo/escrow") || !strings.Contains(detail, "200") || !strings.Contains(detail, "9800") {
		t.Fatalf("Render detail harusnya memuat path + fee 200 + terima 9800:\n%s", detail)
	}
	if !strings.Contains(detail, "Not verified") {
		t.Fatalf("Render detail harusnya ingatkan belum terverifikasi:\n%s", detail)
	}
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	VerifyListing(cross(cur), id, "path live, fungsi ada")
	if out := Render(""); !strings.Contains(out, "Verified") {
		t.Fatalf("Render home habis verifikasi harusnya bilang Verified:\n%s", out)
	}
	if out := Render("listing/1"); !strings.Contains(out, "Verified — an admin checked this realm path is live and the promised functions exist.") {
		t.Fatalf("Render detail habis verifikasi harusnya memuat teks verifikasi produksi persis:\n%s", out)
	}
	if out := Render("stats"); !strings.Contains(out, "Total listings: 1") || !strings.Contains(out, "Fees awaiting withdrawal: 0") {
		t.Fatalf("Render stats salah:\n%s", out)
	}
	if out := Render("guide"); !strings.Contains(out, "2%") || !strings.Contains(out, "escrow") || !strings.Contains(out, "For sellers") || !strings.Contains(out, "For buyers") {
		t.Fatalf("Render guide harusnya sebut fee 2%% + escrow:\n%s", out)
	}
	if out := Render("listing/99"); !strings.Contains(out, "not found") {
		t.Fatalf("Render listing tidak ada harusnya bilang tidak ditemukan:\n%s", out)
	}
	if out := Render("tx/99"); !strings.Contains(out, "not found") {
		t.Fatalf("Render tx tidak ada harusnya bilang tidak ditemukan:\n%s", out)
	}
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	buyListing(id, 10000, cur)
	if out := Render("tx/1"); !strings.Contains(out, "Held in escrow") {
		t.Fatalf("Render tx escrow harusnya bilang Ditahan:\n%s", out)
	}
	if out := Render("rute-ngawur"); !strings.Contains(out, "Unknown route") {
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
	expectAbort(t, "only the designated admin", func() {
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
	expectAbort(t, "price exceeds the maximum", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", "T", "D", "escrow", 1000000000000001)
	})
	longTitle := strings.Repeat("a", 121)
	expectAbort(t, "too long", func() {
		CreateListing(cross(cur), "gno.land/r/demo/escrow", longTitle, "D", "escrow", 100)
	})
	longDesc := strings.Repeat("a", 2001)
	expectAbort(t, "too long", func() {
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
	expectAbort(t, "active listing already exists", func() {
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
	expectAbort(t, "verification note must not be empty", func() {
		VerifyListing(cross(cur), id, "   ")
	})
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	CancelListing(cross(cur), id)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	expectAbort(t, "only an active listing can be verified", func() {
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
	expectAbort(t, "already answered by the seller", func() {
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
	if out := Render("listing/1"); !strings.Contains(out, "Seller reputation") {
		t.Fatalf("Render detail harusnya tampilkan reputasi penjual:\n%s", out)
	}
}

// --- Ronde audit 2: tenggat escrow + pagination ---
// time.Now() di mesin test Gno dibekukan, jadi tenggat digeser manual
// lewat field tx (pola yang sama dipakai test atomicswap resmi).

func TestTenggatEscrowDipasangSaatBuy(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	tx := GetTransaction(txID)
	if tx.DeadlineUnix <= 0 {
		t.Fatalf("DeadlineUnix tidak dipasang saat Buy: %d", tx.DeadlineUnix)
	}
	if got := EscrowTimeoutSeconds(); got != 14*24*60*60 {
		t.Fatalf("EscrowTimeoutSeconds() = %d, maunya 14 hari", got)
	}
	// Belum lewat tenggat: klaim ditolak, dana tetap ditahan.
	expectAbort(t, "escrow deadline has not passed yet", func() {
		ClaimEscrowTimeout(cross(cur), txID)
	})
	// Satu detik sebelum tenggat: tetap ditolak (boundary).
	transactions[txID].DeadlineUnix = time.Now().Unix() + 1
	expectAbort(t, "escrow deadline has not passed yet", func() {
		ClaimEscrowTimeout(cross(cur), txID)
	})
	if got := EscrowHeld(); got != 10000 {
		t.Fatalf("EscrowHeld() habis klaim dini gagal = %d, maunya 10000", got)
	}
}

func TestKlaimTenggatCairKeSeller(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	// Tepat di tenggat (==, boundary >=): boleh cair. Pemanggil pihak
	// ketiga — dana tetap ke penjual, bukan ke pemanggil.
	transactions[txID].DeadlineUnix = time.Now().Unix()
	sellerBefore := balanceOf(sellerAddr)
	otherBefore := balanceOf(otherAddr)
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	ClaimEscrowTimeout(cross(cur), txID)
	if got := GetTransaction(txID).Status; got != txReleased {
		t.Fatalf("status tx habis klaim tenggat = %q, maunya released", got)
	}
	if got := balanceOf(sellerAddr) - sellerBefore; got != 9800 {
		t.Fatalf("penjual terima %d ugnot, maunya 9800 (10000 - fee 200)", got)
	}
	if got := balanceOf(otherAddr) - otherBefore; got != 0 {
		t.Fatalf("pemanggil pihak ketiga terima %d ugnot, maunya 0", got)
	}
	if got := FeesCollected(); got != 200 {
		t.Fatalf("fee habis klaim tenggat = %d, maunya 200", got)
	}
	if got := TotalVolume(); got != 10000 {
		t.Fatalf("totalVolume habis klaim tenggat = %d, maunya 10000", got)
	}
	// Klaim kedua + konfirmasi pembeli sesudahnya: ditolak.
	expectAbort(t, "not in escrow", func() {
		ClaimEscrowTimeout(cross(cur), txID)
	})
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	expectAbort(t, "not in escrow", func() {
		ConfirmReceipt(cross(cur), txID)
	})
}

func TestDisputeMembekukanTenggat(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	OpenDispute(cross(cur), txID, "Realm tidak sesuai deskripsi.")
	// Tenggat lewat pun, dispute terbuka memblokir klaim tenggat.
	transactions[txID].DeadlineUnix = 1
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "not in escrow", func() {
		ClaimEscrowTimeout(cross(cur), txID)
	})
	if got := EscrowHeld(); got != 10000 {
		t.Fatalf("dana dispute harus tetap ditahan, EscrowHeld() = %d", got)
	}
}

func TestPaginationListing(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	for i := 1; i <= 55; i++ {
		makeListingFull("gno.land/r/demo/realm"+itoaTest(i), "Realm "+itoaTest(i), "Deskripsi realm.", "tools", 100, cur)
	}
	page, hasMore := ListingsPage(0, 20)
	if len(page) != 20 || !hasMore || page[0].ID != 1 || page[19].ID != 20 {
		t.Fatalf("halaman 1 salah: len=%d hasMore=%v", len(page), hasMore)
	}
	page, hasMore = ListingsPage(40, 20)
	if len(page) != 15 || hasMore || page[0].ID != 41 {
		t.Fatalf("halaman terakhir salah: len=%d hasMore=%v", len(page), hasMore)
	}
	// Offset di luar jangkauan: kosong, bukan panik.
	page, hasMore = ListingsPage(1000, 20)
	if len(page) != 0 || hasMore {
		t.Fatalf("offset luar jangkauan: len=%d hasMore=%v, maunya 0/false", len(page), hasMore)
	}
	// Limit raksasa dipotong ke maxPageLimit (50).
	page, hasMore = ListingsPage(0, 1000)
	if len(page) != 50 || !hasMore {
		t.Fatalf("limit harus dipotong 50: len=%d hasMore=%v", len(page), hasMore)
	}
	// Limit <= 0 jadi pageSize, offset negatif jadi 0.
	page, _ = ListingsPage(-5, 0)
	if len(page) != 20 || page[0].ID != 1 {
		t.Fatalf("clamp offset/limit salah: len=%d", len(page))
	}
}

func TestPaginationSearchDanKategori(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	for i := 1; i <= 30; i++ {
		cat := "tools"
		if i%3 == 0 {
			cat = "game"
		}
		makeListingFull("gno.land/r/demo/r"+itoaTest(i), "Kupon Realm "+itoaTest(i), "Deskripsi.", cat, 100, cur)
	}
	// Search "kupon" cocok 30: halaman 20 + 10.
	page, hasMore := SearchListingsPage("KUPON", 0, 20)
	if len(page) != 20 || !hasMore {
		t.Fatalf("search halaman 1: len=%d hasMore=%v, maunya 20/true", len(page), hasMore)
	}
	page, hasMore = SearchListingsPage("kupon", 20, 20)
	if len(page) != 10 || hasMore {
		t.Fatalf("search halaman 2: len=%d hasMore=%v, maunya 10/false", len(page), hasMore)
	}
	page, hasMore = SearchListingsPage("tidak-ada", 0, 20)
	if len(page) != 0 || hasMore {
		t.Fatalf("search tanpa hasil: len=%d hasMore=%v", len(page), hasMore)
	}
	// Kategori game = 10 listing (i kelipatan 3).
	page, hasMore = ListingsByCategoryPage("GAME", 0, 4)
	if len(page) != 4 || !hasMore {
		t.Fatalf("kategori halaman 1: len=%d hasMore=%v, maunya 4/true", len(page), hasMore)
	}
	page, hasMore = ListingsByCategoryPage("game", 8, 4)
	if len(page) != 2 || hasMore {
		t.Fatalf("kategori halaman terakhir: len=%d hasMore=%v, maunya 2/false", len(page), hasMore)
	}
}

func TestRenderPagination(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	for i := 1; i <= 25; i++ {
		makeListingFull("gno.land/r/demo/p"+itoaTest(i), "JudulUnik"+itoaTest(i), "Deskripsi.", "tools", 100, cur)
	}
	home := Render("")
	if !strings.Contains(home, "JudulUnik25") || !strings.Contains(home, "JudulUnik6") || strings.Contains(home, "JudulUnik5<") {
		t.Fatalf("Render halaman 1 harusnya memuat listing terbaru 25-6:\n%s", home)
	}
	if !strings.Contains(home, "Page 1 of 2") || !strings.Contains(home, "page/2") {
		t.Fatalf("Render halaman 1 harusnya ada navigasi ke page/2:\n%s", home)
	}
	page2 := Render("page/2")
	if !strings.Contains(page2, "JudulUnik5") || !strings.Contains(page2, "JudulUnik1") || strings.Contains(page2, "JudulUnik25") {
		t.Fatalf("Render page/2 harusnya memuat listing 5-1")
	}
	if out := Render("page/99"); !strings.Contains(out, "does not exist") {
		t.Fatalf("Render page/99 harusnya bilang tidak ada:\n%s", out)
	}
	if out := Render("page/0"); !strings.Contains(out, "Invalid page number") {
		t.Fatalf("Render page/0 harusnya bilang tidak valid:\n%s", out)
	}
	if out := Render("page/abc"); !strings.Contains(out, "Invalid page number") {
		t.Fatalf("Render page/abc harusnya bilang tidak valid:\n%s", out)
	}
}

// TestRenderUserEscrows — view escrow per user (Active/Disputed/Timed
// out), read-only. Tenggat digeser manual seperti test tenggat lain.
func TestRenderUserEscrows(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	buyerView := Render("user/" + string(buyerAddr))
	if !strings.Contains(buyerView, "Open escrows: 1") || !strings.Contains(buyerView, "Active: 1") || !strings.Contains(buyerView, "Buyer") || !strings.Contains(buyerView, "Active — held in escrow") {
		t.Fatalf("view buyer harusnya 1 escrow Active:\n%s", buyerView)
	}
	sellerView := Render("user/" + string(sellerAddr))
	if !strings.Contains(sellerView, "Seller") || !strings.Contains(sellerView, "Active: 1") {
		t.Fatalf("view seller harusnya memuat peran Seller + Active:\n%s", sellerView)
	}
	if out := Render("user/" + string(otherAddr)); !strings.Contains(out, "No open escrows") {
		t.Fatalf("view pihak ketiga harusnya kosong:\n%s", out)
	}
	if out := Render("user/bukan-alamat"); !strings.Contains(out, "Invalid address") {
		t.Fatalf("view alamat ngawur harusnya ditolak:\n%s", out)
	}
	// Tepat di tenggat: Timed out, belum cair.
	transactions[txID].DeadlineUnix = time.Now().Unix()
	if out := Render("user/" + string(buyerAddr)); !strings.Contains(out, "Timed out: 1") || !strings.Contains(out, "Timed out — releasable to the seller") {
		t.Fatalf("view sesudah tenggat harusnya Timed out:\n%s", out)
	}
	// Dispute sebelum tenggat membekukan: status Disputed.
	transactions[txID].DeadlineUnix = time.Now().Unix() + 3600
	OpenDispute(cross(cur), txID, "Realm tidak sesuai deskripsi.")
	if out := Render("user/" + string(buyerAddr)); !strings.Contains(out, "Disputed: 1") || !strings.Contains(out, "Disputed — funds held") {
		t.Fatalf("view sesudah dispute harusnya Disputed:\n%s", out)
	}
}

func TestAuditRound3DeadlineDanRelist(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	if SoldCount() != 1 || EscrowHeld() != 10000 {
		t.Fatalf("counter salah: sold=%d escrow=%d", SoldCount(), EscrowHeld())
	}
	// Tepat di deadline dispute sudah terlambat; klaim timeout yang berlaku.
	transactions[txID].DeadlineUnix = time.Now().Unix()
	expectAbort(t, "disputes must be opened before the deadline", func() {
		OpenDispute(cross(cur), txID, "Terlambat.")
	})
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	ClaimEscrowTimeout(cross(cur), txID)
	if EscrowHeld() != 0 || FeesAwaitingWithdrawal() != 200 || TotalFeesCollected() != 200 {
		t.Fatalf("accounting cair salah: escrow=%d awaiting=%d totalFees=%d", EscrowHeld(), FeesAwaitingWithdrawal(), TotalFeesCollected())
	}
	// Penjual yang sama tidak boleh menjual path yang sama lagi.
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "already sold this realm path", func() {
		makeListing(10000, cur)
	})
	// Path tidak kanonis dan kategori kosong ditolak.
	expectAbort(t, "valid gno.land/r/", func() {
		makeListingFull("gno.land/r/demo", "Judul", "Deskripsi.", "tools", 100, cur)
	})
	expectAbort(t, "category must not be empty", func() {
		makeListingFull("gno.land/r/demo/valid", "Judul", "Deskripsi.", "  ", 100, cur)
	})
}

func TestVerificationQueueLifecycle(cur realm, t *testing.T) {
	resetState()
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the seller", func() { RequestVerification(cross(cur), id, "check") })
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	rid := RequestVerification(cross(cur), id, "please check")
	if rid != 1 || len(PendingVerificationRequests()) != 1 {
		t.Fatalf("queue salah rid=%d pending=%d", rid, len(PendingVerificationRequests()))
	}
	expectAbort(t, "already pending", func() { RequestVerification(cross(cur), id, "again") })
	if !strings.Contains(Render("verification-queue"), "please check") {
		t.Fatalf("queue render tidak memuat request")
	}
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	VerifyListing(cross(cur), id, "live, functions exist")
	if len(PendingVerificationRequests()) != 0 {
		t.Fatalf("queue harus kosong sesudah verify")
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "already verified", func() { RequestVerification(cross(cur), id, "again") })
}

func TestUpdatePriceDanDiscovery(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	id2 := makeListingFull("gno.land/r/demo/game", "Game Realm", "A game.", "game", 5000, cur)
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "only the seller", func() { UpdatePrice(cross(cur), id, 1) })
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	UpdatePrice(cross(cur), id, 12000)
	if GetListing(id).PriceUgnot != 12000 {
		t.Fatalf("harga tidak berubah")
	}
	expectAbort(t, "price must be more than 0", func() { UpdatePrice(cross(cur), id, 0) })
	if !strings.Contains(Render("active"), "Game Realm") || !strings.Contains(Render("category/game"), "Game Realm") {
		t.Fatalf("discovery render gagal")
	}
	if strings.Contains(Render("category/game"), "Escrow Sederhana") {
		t.Fatalf("category bocor listing lain")
	}
	if !strings.Contains(Render("seller/"+sellerAddr.String()), "Escrow Sederhana") {
		t.Fatalf("storefront gagal")
	}
	page, _ := ListingsBySellerPage(sellerAddr, 0, 50)
	if len(page) != 2 || page[1].ID != id2 {
		t.Fatalf("seller page salah %d", len(page))
	}
	// Harga snapshot escrow: beli di harga baru, reprice sesudah sold ditolak.
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 12000, cur)
	if GetTransaction(txID).AmountUgnot != 12000 {
		t.Fatalf("snapshot harga salah")
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "only an active listing can be repriced", func() { UpdatePrice(cross(cur), id, 1) })
	openSum, held, ok := AuditTotals()
	if !ok || openSum != 12000 || held != 12000 {
		t.Fatalf("audit invariant salah %d %d %v", openSum, held, ok)
	}
	if !strings.Contains(Render("stats"), "consistent: true") {
		t.Fatalf("stats audit tidak tampil")
	}
}

// itoaTest — strconv.Itoa tanpa import tambahan di file test.
func itoaTest(n int) string {
	if n == 0 {
		return "0"
	}
	digits := ""
	for n > 0 {
		digits = string(rune('0'+n%10)) + digits
		n /= 10
	}
	return digits
}

func TestDeliveryRevokePriceFilter(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	ClaimAdmin(cross(cur))
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	makeListingFull("gno.land/r/demo/cheap", "Cheap Realm", "Cheap.", "tools", 100, cur)
	RequestVerification(cross(cur), id, "check")
	testing.SetRealm(testing.NewUserRealm(adminAddr))
	VerifyListing(cross(cur), id, "live")
	expectAbort(t, "already verified", func() { VerifyListing(cross(cur), id, "again") })
	RevokeVerification(cross(cur), id)
	if GetListing(id).Verified {
		t.Fatalf("revoke failed")
	}
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	RequestVerification(cross(cur), id, "recheck")
	page, _ := ListingsByPricePage(1000, 20000, 0, 50)
	if len(page) != 1 || page[0].ID != id {
		t.Fatalf("price filter wrong %d", len(page))
	}
	if !strings.Contains(Render("price/1000-20000"), "Escrow Sederhana") {
		t.Fatalf("price render failed")
	}
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 10000, cur)
	if len(PendingVerificationRequests()) != 0 {
		t.Fatalf("queue must clear on buy")
	}
	expectAbort(t, "only the seller", func() { MarkDelivered(cross(cur), txID, "done") })
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	MarkDelivered(cross(cur), txID, "handover complete")
	expectAbort(t, "already marked", func() { MarkDelivered(cross(cur), txID, "again") })
	if GetTransaction(txID).DeliveredUnix == 0 || !strings.Contains(Render("tx/"+itoaTest(txID)), "handover complete") {
		t.Fatalf("delivery not recorded/rendered")
	}
	// Delivery does not release funds.
	if GetTransaction(txID).Status != txEscrow {
		t.Fatalf("delivery must not release escrow")
	}
}

func TestOffersReservationLifecycle(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	expectAbort(t, "own listing", func() { MakeOffer(cross(cur), id, 8000, "mine") })
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	offerID := MakeOffer(cross(cur), id, 8000, "  fair price  ")
	expectAbort(t, "pending offer", func() { MakeOffer(cross(cur), id, 8100, "again") })
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	otherOffer := MakeOffer(cross(cur), id, 8200, "higher")
	expectAbort(t, "only the seller", func() { AcceptOffer(cross(cur), offerID) })
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	AcceptOffer(cross(cur), offerID)
	l := GetListing(id)
	if l.PriceUgnot != 8000 || l.ReservedBuyer != buyerAddr || GetOffer(otherOffer).Status != offerRejected {
		t.Fatalf("accept/reserve wrong: %+v other=%s", l, GetOffer(otherOffer).Status)
	}
	expectAbort(t, "reserved", func() { UpdatePrice(cross(cur), id, 9000) })
	expectAbort(t, "reserved", func() { CancelListing(cross(cur), id) })
	testing.SetRealm(testing.NewUserRealm(otherAddr))
	expectAbort(t, "reserved for the buyer", func() { buyListing(id, 8000, cur) })
	if !strings.Contains(Render("offers/"+itoaTest(id)), "fair price") || !strings.Contains(Render("lifecycle"), "Trust boundary") {
		t.Fatalf("offers/lifecycle render failed")
	}
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	txID := buyListing(id, 8000, cur)
	if GetTransaction(txID).AmountUgnot != 8000 || GetTransaction(txID).FeeUgnot != 160 {
		t.Fatalf("escrow must snapshot accepted offer price")
	}
	// Terminal invariants: repeated settle/review paths reject.
	ConfirmReceipt(cross(cur), txID)
	expectAbort(t, "not in escrow", func() { ConfirmReceipt(cross(cur), txID) })
	expectAbort(t, "not in escrow", func() { ClaimEscrowTimeout(cross(cur), txID) })
	expectAbort(t, "only be opened while", func() { OpenDispute(cross(cur), txID, "late") })
	AddReview(cross(cur), txID, 5, "great")
	expectAbort(t, "one review", func() { AddReview(cross(cur), txID, 5, "again") })
	if _, _, ok := AuditTotals(); !ok {
		t.Fatalf("audit totals inconsistent after offer sale")
	}
}

func TestOfferExpiryWithdrawRejectAndLateDelivery(cur realm, t *testing.T) {
	resetState()
	fundRealm(1000000)
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	id := makeListing(10000, cur)
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	offerID := MakeOffer(cross(cur), id, 7000, "bid")
	offers[offerID].ExpiresUnix = time.Now().Unix()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "expired", func() { AcceptOffer(cross(cur), offerID) })
	RejectOffer(cross(cur), offerID)
	expectAbort(t, "only a pending", func() { RejectOffer(cross(cur), offerID) })
	testing.SetRealm(testing.NewUserRealm(buyerAddr))
	offer2 := MakeOffer(cross(cur), id, 7500, "bid2")
	WithdrawOffer(cross(cur), offer2)
	if GetOffer(offer2).Status != offerWithdrawn {
		t.Fatalf("withdraw failed")
	}
	txID := buyListing(id, 10000, cur)
	transactions[txID].DeadlineUnix = time.Now().Unix()
	testing.SetRealm(testing.NewUserRealm(sellerAddr))
	expectAbort(t, "deadline has passed", func() { MarkDelivered(cross(cur), txID, "late") })
}
