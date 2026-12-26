# Verification 316 — route geometry and landing handoff

Live Yzzz failures exposed an omitted RoboBearBooth collision model, stricter-than-original ordinary arrival tolerance, ground-height mismatches in native waypoints, and Jump/Jump1 completion while airborne. The candidate includes the booth in path/glide geometry, restores Atlas's original five-stud ordinary tolerance, projects ordinary/stair nodes to actual support and requires grounded completion/recovery for all directed jumps. A single jump request must produce observed takeoff; it is never replayed.

Robo Bear, Gummy Bee statue, Strawberry Dispenser and Rose approaches passed isolated live travel with grounded arrival and no native Glider/SteeringVelocity remaining. The broader 85-destination audit is still running and is not represented as an all-route pass. The audit now includes the production native navigation fallback; inaccessible and unobserved routes remain separate from successful travel.

Natural nighttime inspection on QuackAltear5 showed the last Night edge aimed directly at the rounded HoneyBearWall top, about 24.9 studs above the previous platform with only about 14.6 studs of native jump height. The candidate can resolve a supported reachable lower lip and explicit continuous slope ascent from current raycasts and native MaxSlopeAngle, without changing physics or platform collision. Offline tests cover the geometry and fail closed for missing support/unknown slope capability. A natural full ascent has not yet been observed.

Production generation also removes the remaining local invisible Stick Bug/Tunnel Bear combat platforms. Stick Bug retains its existing grounded field/avoidance branch. No collision writes or locally-created Part platforms survive the production build. Native map geometry remains untouched.

11,622 offline checks passed and generated Atlas/core compile. Natural Glue claim, full Night ascent and Coconut Crab survival verification remain in progress.
