# Feather 1.8.396–398 — Star Hall flight reach and native handoff

## Observed failure and correction

The human's 1.8.395 screenshots showed Bronze and Silver failures. Live Service3
and Service08 traces confirmed the shared Star Hall handler opened the glider
too low. Service3 opened around (-150,131,191), then reached x60 below the roof
and slid down the same vertical wall to ground near y14. This is a flight reach
failure, not a safe grounded roof handoff. The earlier 1.8.392 handoff change
could not fix it; earlier successful trips did not establish universal coverage.

Native Parachutes.GetStat("Glider","Speed") and GetStat("Glider","Float") returned
70 and -24. The old opening projects arrival near y38.46. Live collision rays
hit Workspace.Part at approximately (61.34,53.70,269.52), matching the recorded
failed flight. A higher observed position (-118,170,146) projects arrival y80.49;
the center/side/lower-body rays were clear in the same live map.

The fixed 0.75-second opening wait is removed. After one observed native cannon
launch, ordinary MoveTo supplies heading while the handler waits for actual
position to project a landing above the target with body clearance. It reads
native glider speed/descent and checks five collision rays, including upper and
lower body. Only then does it send the native glider input. It still proves
grounded arrival, closed glider and supported walking connection. No repeated
cannon, route relaunch, movement property write or new retry/backup loop.

The airborne corridor explicitly omits floor-support tests; this mode is used
only for the native flight. Ordinary walking retains its original floor checks,
vertical limits and range. Landing is verified separately.

## Verification

The first live retest cleared the wall on both accounts. Service08's Silver
trip then failed the walking handoff at (109.14,67.76,289.60), toward the verified
standing target (103,65.46,285). The handoff rejected any airborne frame during
the supported native walk. It now allows transient native step/air frames while
in transit and requires actual ground plus closed glider at final completion.
It still uses one MoveTo, the original finite walk budget and prior body/floor
proof; no added jump or repeated input.

The repeated Bronze audit also exposed a route-start race after a Jelly trip:
the search captured a start near y51 and the character had fallen to y32.95
before the search failed. Native walking had not settled before graph capture.
The existing native landing observer is now shared with the walking handoff,
including reused leases. After verified Atlas pause, the previous native goal
is cancelled with MoveTo(current position), one physics heartbeat is observed,
and actual grounded/closed-glider support is revalidated before capturing the
new route start. No position/velocity write or timed route retry is introduced.

Focused suites: 908 checks plus core compilation passed. New checks cover the
recorded low-FPS ascent positions (reject opening at 131/150, admit at170), one
cannon/open/close pair, five body rays, ordinary walking isolation and a clear
centerline with blocked foot clearance, and a transient airborne walking frame
followed by proven grounded completion, and supported handoff before graph
capture. No full-suite pass claimed.

Final core 8d03d4a; loader 1.4.105 at84edc39. The latest loader was dispatched to
all allowed connected clients. Service3 and Service08 are running1.8.398. The
first audit correctly rejected Service3's unmet Silver native requirements;
those requirements were not bypassed. Final repeated no-spend tests completed:

| Account | Journey | Result |
| --- | --- | --- |
| Service3 | Bronze → own hive → Bronze → own hive | 4/4 grounded, Atlas released |
| Service08 | Silver → own hive → Silver → own hive | 4/4 grounded, Atlas released |

All four flights used one cannon activation and confirmed closed glider. The
observed opening heights were approximately166.3–168.6 with projected arrival
75.8–77.95. Actual generator arrival distances were3.13–3.15 studs. Both Silver
flights recorded WalkAirborneObserved=true and still finished grounded, directly
exercising the handoff correction. Service3's first journey followed its normal
Jelly Dispenser trip and passed after the unsettled-start fix. Both audits kept
Actions0→0; they performed no item purchases, rolls or amulet activations.

Final fleet read confirmed all nine then-connected allowed clients running
1.8.398, with no unresolved mutation flags. Normal assist jobs resumed afterward;
AtlasOwned may legitimately be true again during their next serialized job.
This verifies these repeated Bronze/Silver journeys, not every game route or
every future load/map condition. Itzepicshark was excluded throughout.
