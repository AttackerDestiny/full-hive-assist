# Feather 1.8.381 — occupied-bee owned-jelly admission

Early-game owned-only Royal Jelly admission uses occupied bees, not unlocked
capacity: below 25 requires one; 25 through 30 requires ten; 31 through 34
requires twenty. At 35 occupied bees the early-game restriction ends. An admitted
batch continues through its last jelly and ends only on actual exhaustion.

Paid rolling-jelly dispatch and refill revalidate the fresh owned-only flag.
Existing hive planner stages remain unchanged; the old 33-bee starter-planner
boundary is separate from this new 35-bee purchasing restriction. Crafting,
protected cells, receipts, purchased-batch exhaustion and reservations remain.

Porcelain Port-O-Hive ownership and equipment remain the existing prerequisite
for paid Baby/Music/Shy quota refills. At 35+ a missing prerequisite is reported
as a purchase block rather than incorrectly labeling the account owned-only.
Funded SSA's separate held-jelly permission and 10,000 refill remain. Its card
says “Using owned jelly” rather than the early-game “Owned jelly only”.

Focused policy, UI, cannon and walking tests passed 176 assertions/checks plus
generated-core compilation. Boundary coverage includes 24/25, 30/31 and 34/35,
invalid counts, batch exhaustion and continued use of a batch's final jelly.
UI tests cover the changed occupied-bee prerequisite wording.

Live 1.8.380 admission observations verified BallTestA with ten occupied bees
and 25 capacity used minimum one; Service4 with 32 occupied bees and 33 capacity
used minimum twenty. Accounts with 36+ occupied bees reported OwnedOnly false.
These are admission-state observations, not fabricated roll outcomes. The final
1.8.381 correction retained the existing planner's starter boundary; final fleet
verification confirmed all nine then-connected allowed clients on 1.8.381.
Itzepicshark was excluded. No existing batch or receipt was cleared for testing.

Source and loader were pushed. Loader 1.4.88 pins core 8a6899c. No Atlas startup,
movement change or rejoin was introduced.
