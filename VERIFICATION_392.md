# Feather 1.8.392 — purchase continuation, roof landing and material status

## Changes

ItemPackageEvent and other mutation requests now wait for their original server
response rather than throwing at an arbitrary 45/180-second deadline. No second
request, retry loop or assumed outcome is introduced. The response completion
and accepted flag remain attached to the durable request; normal operation-specific
inventory/receipt validation still runs before clearing uncertainty. Egg purchases
also copy their inventory, honey and purchase-counter baseline before dispatch.
The UI identifies the outstanding request and elapsed wait. This removes the
client timeout error; it cannot force an unresponsive game server to reply.

Service5's recorded cannon flight landed grounded at approximately (71.49,
66.62,269.96), about 35 horizontal studs before the native (103,63,285)
waypoint. The old handler rejected this before considering a walk. The new
handler admits a grounded roof handoff only within 45 horizontal / 6 vertical
studs and with the existing body-width clearance and continuous-floor proof.
It uses the observed standing height, one native MoveTo, actual grounded arrival
and closed native glider proof. Obstacles, unsupported floors and distant/low
landings still reject. No movement property writes or repeat cannon inputs.

Super Material Farm projects the current native recipe craft deficits into its
status. It shows selected field, fruit, target material deficit, required recipe
input and missing input. Paused status retains planning information without
claiming farming is active. All counts come from the existing material planner;
status projection performs no remote calls, purchases or field changes.

## Verification

Focused suites: 286 assertions/checks plus core compilation; feather_info: 69
checks. Includes a simulated 120-second original purchase response, copied
baseline, exactly one request and retained receipt until separate validation;
35-stud supported roof handoff and blocked landing rejection; paused material
intent and exact Red Extract / Strawberry quantities. No full-suite pass claimed.

The live Service server geometry returned true for the exact failed landing's
body/floor corridor to the new standing endpoint. A new four-leg Bronze/Hive
audit was requested on Service5, but remains behind its existing server stats
request. Lady3's independent same-build audit has verified the first Bronze
arrival (one cannon activation, grounded, glider closed) and hive return, both
with Atlas released. Lady3 then disconnected from MCP before the second round
trip could be observed. No four-leg completion or action-count result is claimed.

Published core a70b2f9, loader 1.4.99 at 26016d2. Dispatch scheduled once on
all seven connected allowed clients. Actual 1.8.392 execution verified on
Service5, Yzzz450 and Lady3zrastreamsskate. Service1/4/08 have legacy unresolved
ItemPackageEvent receipts lacking the new purchase baseline; they cannot be
cleared or replayed without proof. Service3's pending read blocks its handoff.
These are deployment blockers, not successful upgrades. Itzepicshark excluded.
