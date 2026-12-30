# Feather 1.8.391 — stats latency, monitoring and status clarity

## Root causes

Routine waiting paths requested complete server stats even though the native
ClientStatCache and Feather's existing replicated-fact worker already updated
hive/inventory facts. Refill admission also requested fresh server stats before
it knew whether funds could support a purchase. These redundant reads increased
waiting without making the UI more current.

Separately, the 45-second read deadline threw while Service3 had a durable
Bronze Star ToyEvent receipt awaiting confirmation. The error handler correctly
retained that receipt, but stopped the assist. It was a read deadline, not proof
that the preceding item action had failed.

## Changes

Routine refill admission and waiting use the existing bounded-age cache monitor.
Active roll tasks, Basic locks and discovery leases no longer force remote reads
for passive monitoring. Cache monitoring is still blocked during pending or
uncertain requests and Star workflows. Actual purchase dispatch and spending
retain their fresh server validation and copied no-replay receipts.

Read-only InvokeServer waits resume only from the original response; they no
longer have a synthetic deadline. This uses one existing continuation and one
request, not a retry loop or replacement request. Mutation response deadlines
remain unchanged. If the server never answers, fresh validation remains blocked;
cached observations cannot authorize an uncertain item outcome.

The UI shows outstanding server-read elapsed seconds and its validation reason.
Existing replicated-fact subscriptions and 0.2-second local comparisons remain;
no per-frame remote reads or whole-world scans were introduced. Server/network
latency cannot be made instantaneous by this client change.

The refill line no longer says “Using owned jelly” at 35+ bees. SSA may still
spend held unreserved jelly under its separate existing permission, and its
10,000 refill target remains. Recovery status explicitly shows Baby/Music/Shy
counts or the active SSA/Post-Star ownership reason. Live Test03 had three Baby,
four Music and one Shy plus an active Spicy borrowing lease, not the new 4/4/3
ordinary recovery trigger. No protected lease was discarded to force recovery.

## Verification

Service3's stopped receipt was inspected without replaying ToyEvent. A separate
read-only server observation confirmed exactly 26 → 27 generator uses and an
incoming Bronze Star Amulet with Mods. The original matching receipt was then
recorded reconciled with NoReplay, and Service3 resumed on 1.8.390. Its next item
receipt was handled normally; no synthetic completed outcome was assigned.

Service1's 1.8.390 monitor sample showed 30 local cache monitor reads and only
one additional complete-stat request over 46.13 seconds. Replicated inventory
revisions and meaningful wakes continued. This is a short live observation,
not a universal latency or FPS guarantee.

Focused suites passed 225 assertions/checks and core compilation; the dedicated
feather_info scheduler suite passed 69 tests. New cases cover an indefinite
read-only wait, exactly-once completion, cache monitoring with active tasks,
fresh validation during receipts and cache-age expiration. No full-suite pass
is claimed.

Source and loader were committed and pushed. Loader 1.4.98 pins core 60bc9ec.
At the first final fleet read ten of eleven allowed clients were on 1.8.391;
Service3 was safely completing its existing read on 1.8.390. Itzepicshark was
excluded. Latest deployment status is reported separately from scheduling.
Feature management stays temporarily disabled and normal walking remains.
