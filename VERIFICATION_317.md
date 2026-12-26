# Verification 317 — native contact and navigation floor coordinates

The Yzzz Glue test reached the statue but the old overlap check never confirmed contact, so it correctly used no Gumdrop and left Glue/stock/cooldown unchanged. Native EggTypes.Gumdrops.UseEffect checks a recent GummyBeeTouchTime. The replacement observes the statue's real Touched signal and GetTouchingParts, bound to the current character, before the one native jump. Observation disconnects on success, timeout or character failure. A collider need not penetrate the statue to count as actual contact. Existing one-Gumdrop receipt and exact stock/arrival proof remain authoritative.

The longer route audit also exposed the coordinate difference between Roblox Pathfinding floor waypoints and the follower's Humanoid-root landing check. Navigation waypoints now become standing points at floor +3; jump reach still uses floor-to-floor rise. Access checks use those actual standing segments. No position/velocity/speed/collision changes or failed-jump retries are introduced.

11,628 offline checks passed, including native contact ownership/disconnect cases, grounded Jump/Jump1 handoff, missing Night support, rounded-wall support, booth geometry and navigation standing-height assertions. Full live route/Glue/Night/Crab verification remains in progress; no complete-cycle success is inferred from compilation or fixtures.
