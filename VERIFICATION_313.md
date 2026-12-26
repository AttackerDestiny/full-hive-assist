# Verification 313 — native walking, console sessions and action handoff

Restores the native Atlas waypoint-following flow using ordinary Humanoid MoveTo. Walking steering no longer competes with MoveTo; continuous steering is scoped to actual glide phases. Glide landing retains direction until the native model/steering disappear and ground contact is proved. Frame-time and target-plane crossing inform closing; no position, velocity, speed, jump-power or collision writes are introduced. No alternate-route retry loop was added.

Route geometry includes Paths, native Platforms, Invisible Walls, Badge Guild and collidable root-level map parts. Start attachments resolve their actual standing floor, and the admitted start waypoint is traversed rather than skipped. Raised Jump/Jump1 links now require actual supported jump reach, like Night links. These checks never make a locked/invisible platform collidable.

Live Yzzz testing: walking-only Spider Field, Jelly Dispenser and Blender routes all passed with grounded arrival, no remaining glider and no native steering. Earlier gliding passes reproduced drift/handback failures and exposed omitted invisible walls; those were not counted as successes. The full glide destination audit remains unfinished, and no universal no-stall claim is made. All test exits restored the previous assist/Atlas pause state. Current 313 live audit records are ephemeral and retained locally, not committed as account telemetry.

Native cooldown check on Yzzz: Blue Booster, Field Booster and Wealth Clock returned Red with active timers, while Red Booster was available. Service7 disconnected before its fresh state could be read; its screenshot alone shows different booster types, not proof of repeated use within cooldown.

Conversion now propagates failed hive travel and failed conversion-start confirmation rather than continuing conversion ticks. Coconut combat makes one token-collection decision per frame, and uses ordinary travel to disengage toward Pineapple at <=40% health. No natural active Crab targeting Altear1/5/Test03 was present during inspection, so improved survival remains unverified. Glue entry uses actual statue contact and a single durable Gumdrop dispatch; full natural dispenser claim remains unverified.

Console telemetry carries a per-execution session boundary and excludes retained native log rows from before that boundary. Yzzz's stale console was separately caused by an unconfigured publisher: its private configuration was restored and persisted, then an accepted live snapshot was confirmed. No credential was printed or committed.

Offline regression: 11,595 checks passed. Generated Atlas and Feather sources compile. The release does not claim the full destination audit or a natural nighttime climb is complete.
