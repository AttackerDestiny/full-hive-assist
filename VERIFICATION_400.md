# Feather 1.8.400 — SSA gifted targets plus unconditional Mythic stop

Latest human instruction supersedes 1.8.399's empty-list gifted-only choice.
During SSA Mythic discovery acquisition, select every native Rare/Epic/Legendary
bee type, Require Gifted ON, Stop for Higher Rarity ON with threshold Mythic,
Until Rarity OFF and Require Mutation OFF. Basic/Event/Mythic types are not added
to the selected list. Restoration, other stages, protected slots, receipts and
10,000-jelly SSA refill rules retain their established behavior.

The adapter derives targets from the current native bee definitions and confirms
the selected set and every modifier through fresh native UI/settings reads.
Repeated identical setup performs no toggles. The final Royal Jelly dispatch
checks the confirmed set and exact modifiers again; ambiguous state cannot roll.

Native AutoJellyTools.StopsFor was inspected locally. Its higher-rarity branch
returns Always for a qualifying Mythic before the gifted/trait filter. It also
was evaluated against the real configured Test03 settings, returning Always for
Spicy/Mythic with Require Gifted true. This verifies the native stopping rule;
it is not a claimed natural Mythic roll result.

Live Test03 configuration used the production adapter on an idle acquisition
lease with no pending/uncertain action or Atlas movement lease. It confirmed
28 selected lower-rarity types, Gifted true, Higher true, StopRarity Mythic,
UntilRarity false; mutation is rejected by the native reader. Actions stayed0.
No Royal Jelly/item action was issued for this test.

Focused suites:969 checks plus core compilation passed, including native adapter
transitions, exact target selection, repeated-setup deduplication and final SSA
dispatch guard. No full-suite pass claimed.

Core ba10c4a; loader1.4.107 at9fba08d. Dispatched to the allowed connected
snapshot. Final reads verified1.8.400 on Yzzz450, Test03, BallTestA, Altear5,
Service08, Service1 and Service3. Altear1 changed MCP client identity and its
final read timed out; its version is unconfirmed. Itzepicshark excluded.
