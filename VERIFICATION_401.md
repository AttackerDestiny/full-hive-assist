# Feather 1.8.401 — collector recovery admission boundary

Yzzz's confirmed recovery result at (3,7) was followed by another hunt using
the recovered collector. Its 100-jelly purchase record omitted Recovery, and
the purchased-refill fast path treated any positive remainder as a general
hunting admission. Closing only FullHiveJellyBatch was insufficient because
FullHivePurchasedJellyBatch could immediately admit the same inventory again.

Recovery purchases now retain their budget class. Legacy small batches at
higher capacity are classified conservatively. When recovery objectives are
complete and the task/receipts permit closure, both admission paths recognize
ClosedRecovery. The confirmed purchase record and unused inventory remain;
neither a receipt nor Royal Jelly is discarded. Leftovers cannot start another
normal/Mythic hunt as a recovery-funded batch. They count toward the next full,
properly funded normal refill. Ordinary admitted normal refills still remain
usable until exhausted, with no premature repeat purchase.

This is an explicit boundary between a completed recovery job and the next
normal refill, rather than forcing recovery leftovers to be wasted on a repaired
collector merely to drain the small batch. No retry/backup loop, timed lock,
slot protection bypass or fabricated outcome was added. Pending/uncertain and
Star receipts prevent closing recovery admission. SSA settings/refill rules,
protected bees and normal replacement objectives otherwise remain unchanged.

Focused suites:988 checks plus core compilation passed. Nineteen new checks
cover new/legacy recovery records, normal collector task completion despite
inherited Mythic goals, closed-record non-resurrection, retained inventory,
full normal re-admission, continued normal-batch consumption and pending-action
closure rejection. No full-suite pass claimed.

Live Yzzz: old worker was stopped cooperatively without clearing receipts, then
resumed on1.8.401. It bought its recovery deficit and obtained a normal Bubble
with22 Royal Jelly consumed. The100 batch closed with78 remaining. A subsequent
read still had Bubble,78 Royal Jelly and Actions2, with no pending/uncertain
action and no new roll task. Status: Collector recovery complete; waiting for a
full10000-jelly hunt batch. The cell was not rolled again during observation.

Core162ac68; loader1.4.108 at95d5e30. Dispatched to allowed connected clients.
Reads verified1.8.401 on Yzzz and nine other clients. A changing Lady3 session
initially reported1.8.400; its later live session was also confirmed1.8.401 with
no uncertain receipt. Itzepicshark excluded throughout.
