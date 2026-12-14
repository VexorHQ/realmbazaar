# Live escrow proof — RealmBazaar v4 on Onyx (14 Dec 2026)

Official path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar4/market`
(status `live`, deploy TX `qgqKqlVwa3IijYgZRHoHgXMeNmE3O2ZpcfT26l1FBv0=`,
height 1853679).

1. CreateListing #1 (live v3 realm, 10,000,000 ugnot): TX
   `ayRyuDeMHyNmMPuQYiC3xl7mq5C0VnGqiqsveNxjhCo=`, height 1853705,
   event `ListingCreated` (`01-createlisting.txt`).
2. VerifyListing by admin: TX
   `npvoxendlesNmroWuFWmpjpvB9ClctlR2mtYNwqKtnc=`, height 1853709,
   event `ListingVerified` (`02-verify.txt`).
3. Fund buyer `g1zmhwr8rvn7jnsa8ttvst5fqfnvk64hxk3agl2t` with
   12,000,000 ugnot: TX `Zyh9z21NzRBNdXf46OoIDxX5Ftwrk8NJhrpJzGq+Czc=`,
   height 1853712 (`03-fund-buyer.txt`).
4. Buy (exact 10,000,000 ugnot): TX
   `NsSQhjSMjOuGs/OB6so40eLq2c7xhhR3wcztk0EccWc=`, height 1853715,
   event `EscrowFunded`; `tx/1` showed Held in escrow with deadline
   (`05-buy.txt`, `06-tx-escrow.txt`).
5. ConfirmReceipt: TX `lqC/PAb91uhlzOYNS0chI/yJPbjD6YDcV/rD9Ggjxg0=`,
   height 1853718, event `EscrowReleased`; seller balance
   537,891,600 → 547,691,600 ugnot (+9,800,000 exactly), realm retains
   200,000 fee, stats: sold 1, volume 10,000,000, escrow held 0,
   fees awaiting withdrawal 200,000, total fees 200,000
   (`07-confirm.txt`, `08-after.txt`).
6. Proof-of-transaction review (5 stars): TX
   `1rNmTLfwozpEeXkdLJd6LCqQSLyP0CbjjsKM/pGS/24=`, height 1853721
   (`09-review.txt`).

Demo between wallets we control, not a third-party sale. Verification
is admin-checked, escrow holds payment only, realm handover is
off-chain.
