# Feather 1.8.322: assist-only walking and planter removal

Removed the instantiated planter adapter, background observer, planter dispatch, planter/nectar UI, and bundled planter modules from Feather. Runtime facts explicitly exclude planter purchases/preparation. Old AutoPlanters saved/session values are ignored and no longer persisted as supported preferences. Existing planted actors are never cancelled. The prior native Auto Planters lease is restored through normal old-runtime cleanup before replacement.

The reported Bamboo/Pineapple/FeatherPlanterApproach trips were planter jobs. Live failures additionally exposed reliance on unresolvable official Atlas private function names. Feather now uses only waypoint DATA extracted from the user-supplied atlas_v1.0.lua. The assist planner/follower runs during its own verified jobs; Atlas continues normal farming. This is not execution of Atlas source. Only supported native walk/jump/descent edges are admitted; no reconstructed cannon/teleport handlers are used.

Removed timed 2/10/30/60 movement recovery. Actual travel failure releases the Atlas lease and requires a physically changed approach before new travel. Condition registration no longer installs native action hooks or pauses farming. Native flight must land before assist ownership is acquired. The exact verified initial Atlas pause state is restored; false is not replaced by a stale cached true value.

The supplied source and live Controls script explain the ordinary-jump failure: onJumpRequest owns parachute handling, while native Humanoid.Jump supplies grounded takeoff. The corrected controller uses both without speed, position, velocity, jump-power or collision changes.

Offline: build/compilation and 11,680 checks passed. Includes removed planter dispatch/purchases, data-only walking binding without private function discovery, native settings management, receipt preservation and observed-origin recovery.

Live Yzzz: hive trip in 1.8.321 passed at 1798269157 with native walk/glide arrival and AtlasReleased=true; Actions=0, RoyalJellyUsed=0. Initial jelly trip exposed missing grounded jump takeoff and failed safely with Atlas released. With the 1.8.322 correction, jelly trip passed at 1798269393, including observed normal jump, grounded arrival and AtlasReleased=true; Actions=0, RoyalJellyUsed=0. Final 1.8.322 return-to-hive trip also passed at 1798269442 across 36 waypoints, with actual native landing, AtlasReleased=true, Actions=0 and RoyalJellyUsed=0. Afterward Atlas was released and Feather resumed passive Star Egg honey funding.

Final fleet reads confirmed 1.8.322 running and PlanterManager=false/PlanterLease=false on Yzzz450, QuackTest03, QuackAltear1, QuackAltear5 and QuackService1/2/3/4/5/6/7 (11 clients). Native Atlas retains its UI and farming controller. Loading records remain active during synchronous runtime execution; deployment is verified from independent version/state reads, not merely scheduled execution.
