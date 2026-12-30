# Feather 1.8.384 — Bronze Star route fleet audit

## Reproduced failures and corrections

The audit reproduced Test03's heading/alignment failure near (-186,7,256).
Focused live raycasts found a collidable Flat Brick under
Workspace.Model.Model, outside the previous named geometry roots. Private
graph collision checks, walking corridors, ordinary glide admission and shop
flight checks now include top-level non-character Models and their descendants.
Models with a direct Humanoid remain excluded from static geometry. Instances,
collisions and character physics are never modified.

A Service4 cannon journey fell short near (60,42,269). The native MoveTo target
is now supplied immediately after observed departure, before the existing
glider-opening interval, allowing native heading alignment during ascent.
Bounded report-only flight samples record actual position, velocity, heading,
ground and glider observations for future failures. There is no activation
retry, timer-based route relaunch or movement-property write.

The no-spend diagnostic formerly checked the Bronze generator's purchase
Requirements before travel, which incorrectly skipped accounts that could walk
there but could not buy another amulet. The explicit StarRoute diagnostic skips
only that generator's own purchase module, while requiring equipped Glider and
actual 25 Bee Gate access. Normal purchase checks remain unchanged. Missing
Glider or access remains a skip, never a successful route result.

## Final live route results

Each account below completed two outward Bronze Star trips and two returns to
its own hive on 1.8.384. Initial trips started at the accounts' actual current
positions; second outward trips began at their owned hive. Every leg reported
grounded arrival and AtlasReleased. Each outward flight used one native cannon
activation and confirmed glider closure.

| Account | Passed legs | Failed legs | Item action count before / after |
| --- | ---: | ---: | --- |
| QuackService1 | 4 | 0 | 0 / 0 |
| QuackService3 | 4 | 0 | 0 / 0 |
| QuackService4 | 4 | 0 | 0 / 0 |
| QuackService5 | 4 | 0 | 0 / 0 |
| QuackService08 | 4 | 0 | 0 / 0 |
| Yzzz450 | 4 | 0 | 0 / 0 |
| QuackAltear5 | 4 | 0 | 0 / 0 |
| QuackTest03 | 4 | 0 | 0 / 0 |

Total: 32 passed legs, no failed legs in this completed latest-build audit.
Earlier failing tests remain failures in the local evidence and are not counted
as passes. This covers the tested live starting approaches and owned-hive returns,
not every theoretical position on the map or future physics condition.

Altear1 was paused by the user during testing. Its queued diagnostic was
cancelled without resuming the assist; it is not counted as a latest-build pass.
BallTestA had no Glider and was correctly denied the cannon route. Its session
also reconnected during testing. Itzepicshark was excluded from all operations.

Focused offline validation passed 185 checks/assertions plus generated-core
compilation, including unnamed-model collision rejection, exclusion of player
characters, early native cannon heading, no-replay launch, grounded landing and
glider-closure checks. No full-suite or all-map-route certification is claimed.

Changes and loader were committed and pushed. Loader 1.4.91 pins core d543bd2.
Every allowed connected client was sent the published loader; reconnecting
sessions were verified separately rather than counted from scheduled execution.
