# Live escrow proof — RealmBazaar v5 on Onyx (14 Dec 2026)

Official path: `gno.land/r/g1jmflhjjdt0jgdkfay048sg5uhjmmwkr6xhkn7h/realmbazaar5/market`
(status `live`, deploy TX `N56u9L6IpJkR8W2QgT5dmBGIHZpaBSuuSvxVGNZ2Ad0=`,
height 1853994).

1. CreateListing #1 (live v4 realm, 10,000,000 ugnot): TX
   `mfrKYeWjnvHQu2N4G3IeRhhah5c+nMpFe8ETfLGW47c=`, height 1854036.
2. RequestVerification through the public queue: TX
   `lYPRhtSgYY2M3HeNt15QDlRpJKnxcMnWdSuhMmHZvN4=`, height 1854038.
3. VerifyListing by admin (queue entry cleared): TX
   `vPoAcL+pI3crzksLDA0TXs2Edivxe8bP2d6LoY7sbog=`, height 1854040.
4. Fund buyer with 12,000,000 ugnot: TX
   `3il8ZWL+IraQq9RsJp+fHnmaNGC9Z1ULMGsDsJ9goUs=`, height 1854054.
5. Buy (exact 10,000,000 ugnot): TX
   `GhhmEp5Dz6l7sA2I5WRK2/J7CcSye2fb2fbo6tVHTVI=`, height 1854057.
6. ConfirmReceipt: TX `lZJwinqA+/lC3hFgp1hKSI6FB5akZiRUJ8ub7As/x50=`,
   height 1854059 — seller balance 518,912,500 → 528,712,500 ugnot
   (+9,800,000 exactly), realm retains the 200,000 ugnot fee.
7. Proof-of-transaction review (5 stars): TX
   `rOck5lQGdCDyfXx2La2DLn2mb9mH9Ur/zZxFJFT0Qvs=`, height 1854061.
8. Seeded for browsing: listing 2 (v3 realm, tools, active) TX
   `M425G0AT7yPbEAs3qiBghLvId5nzW9Z7m0axkIXJQG0=` and listing 3
   (v2 realm, marketplace, active) TX
   `Pjs9I4OJP48ty055oI2BN7FoIC8r40DzzzCy6v49zDc=`; a verification
   request for listing 2 is pending in the public queue (a duplicate
   request was correctly rejected on-chain).

Render verified via RPC: home (3 listings, sold 1, volume
10,000,000, escrow held 0), `active`, `category/tools`,
`verification-queue`, `seller/<address>` (reputation 1 released,
buyer rating 5/5), `stats` (escrow audit consistent: true).

Demo between wallets we control, not a third-party sale. Verification
is admin-checked, escrow holds payment only, realm handover is
off-chain.
