# Feather 1.8.319: native tab selection

Yzzz live condition report identified unreadable viciousmax, windymax and mondochicktime slider callbacks. All reported native toggles already agreed with their requested values. The previous binding failure path selected Combat on each condition poll even though the tab selection did not expose a different callback.

Removed automatic tab selection from the condition manager. An unavailable binding retains its error for the exact Stop Everything control lifecycle, avoiding repeated failed discovery. A replaced native anchor clears that binding cache. Other native controls continue to synchronize independently.

Offline: 11,681 checks passed, including missing-slider isolation, idempotent confirmed toggles, no tab selection across 20 polls and cache invalidation on an actual UI replacement.

Live Yzzz: selected Home once using the native tab callback. Over 26 one-second samples, title remained Home; natural condition report time advanced from 1798268233 to 1798268255. Test state passed. Three slider bindings remain unavailable and are reported honestly; this change does not claim to set their values.

Deployment: independent MCP reads confirmed 1.8.319, running assist, enabled FullHiveStatus with WindUI renderer and official Atlas Completed=true on Yzzz450, QuackAltear1, QuackAltear5, QuackTest03 and QuackService1. Service1 initially had another loader active; after a fresh read showed the lock naturally released, guarded maintenance completed. No lock was forcibly cleared and no pending receipt was discarded.
