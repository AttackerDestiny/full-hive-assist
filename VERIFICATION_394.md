# Feather 1.8.393–394 — Tacky gate and owned equipment upgrades

Tacky Planter requires exact purchased Bubble Mask ownership plus a confirmed
equipped Bubble Mask. Unknown equipment state rejects eligibility. Its original
other prerequisites remain. This explicit condition is not replaced by owned
Diamond Mask or another mask.

Gear queue planning separately records strictly better owned equipment as
superseding lower tiers. The lower item's exact purchased-ownership fact is not
invented. Ordinary dependencies accept the stronger replacement; the explicit
Tacky rule above remains exact. Same-tier colored alternatives do not supersede
each other and opposite guard slots remain independent.

Owned upgrade equipment is serialized with normal assist work. It travels to a
verified native shop, refreshes ownership/target/shop facts after travel, sends
one native ItemPackageEvent Equip and verifies actual equipment from fresh
server stats. It never purchases the item to equip it. Unknown results retain
the receipt without replay. A successfully installed upgrade is recorded for
the execution session, so later temporary Atlas quest equipment changes do not
cause a continuous equip conflict. Unsupported or ambiguous shop bindings do
not authorize an equip action. No teleport, speed, collision or rotation writes.

Focused verification: 889 assertions/checks plus core compilation, including
585 progression-facts checks, 13 equipment selection/dispatch checks and five
Tacky mask-gate checks. Covered copied ownership, native package categories,
safe shop revalidation, target changes during travel, pending requests, unknown
equipment outcomes, one native Equip and preservation of temporary Atlas
equipment changes. The general offline runner also stopped at a collector
cleanup assertion outside these changed gear paths; no full-suite pass claimed.

Core ed2d17c; loader 1.4.101 at fa56d5c. Latest loader dispatched to all allowed
clients in the deployment snapshot. 1.8.394 execution verified on Yzzz450,
RbxGraysonstudioRBLL and BallTestA. Yzzz's live native equipment includes Diamond
Mask, Crimson/Cobalt Guards, Porcelain Dipper/Port-O-Hive and Beekeeper's Boots.
No natural unequipped higher-tier transition has been observed on these clients;
the actual equip transition is verified by controlled adapter tests, not claimed
as a completed live equipment change. Service1/4/08 still hold legacy purchase
uncertainty; Service3/5 have pending read handoffs. Preserve those receipts.
Itzepicshark is excluded from all interaction.
