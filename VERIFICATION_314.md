# Verification 314 — MoveTo-only glide travel

313's continuous Humanoid Move steering still interfered with the game's ordinary MoveTo controller. 314 removes that steering subscription entirely. Walking and glide travel maintain the original MoveTo destination, while native JumpRequest opens/closes the game's own Glider. A grounded takeoff waits until normal movement has actually aligned character heading; it only reads CFrame.LookVector and never writes rotation. Closing and landing keep MoveTo ownership and preserve the previous generation/cancellation guards.

Live Yzzz candidate proof: Jelly Dispenser (14 waypoints, one observed opening), Blender (17 waypoints, two openings) and Spider Field (34 waypoints, three openings) all arrived grounded with no Glider model and no SteeringVelocity. Previous pause state was restored. These are successful glider-route tests, not just planner admission or scheduled execution. Earlier failed trials were retained locally and were not counted as passes.

The broader 85-destination route audit is in progress. It separately marks inaccessible/locked, portal-item and boss routes, with no item purchases, harvesting or fight dispatch in the audit itself. Natural Night ascent, full Glue claim and improved Coconut Crab survival remain unverified.

Regression: 11,597 offline checks passed; generated Atlas/Feather sources compile. Two new heading tests verify that wrong heading produces no jump request and native heading alignment permits takeoff, without forced rotation.
