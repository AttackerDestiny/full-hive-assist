# Experimental Atlas deobfuscation audit

This is a targeted patched Atlas copy, not a complete semantic reconstruction of the dump. The user authorized its use after repairing nectar field selection and excluding incomplete hatching. The source was supplied as a third-party deobfuscated dump, not as the user's original code.

## Verified corrections in the experimental copy

- Yield before/after all 27 native Setup module loads, and budget six UI construction entry points. A single approved Service1 cold start reached ui-ready with 94 yields; Home controls appeared and Feather proceeded after its scalar-state compatibility fix. This validates that observed startup, not every feature.
- Change `humanoid.health` to the actual `Humanoid.Health` property.
- Replace the Blender missing-material loop's never-initialized iterator locals with `ipairs(missingIngredients)`. The existing list and one-job early return are preserved. An extracted-code test confirms the exact first deficit and empty-list behavior.

## Unresolved missing logic

- `HatchEgg` is explicitly disabled before any action. Its missing original argument/data logic is not reconstructed; Feather retains its own separate hatching.
- Nectar field selection is repaired using the source's actual ordered `tracked.planters` records and `availableFields` access map, preserving all Nectar/Farm In Field gates. It selects the first accessible tracked field; no new nectar targets or planting/harvest priorities are introduced. The planter-added callback ignores unknown fields instead of dereferencing nil. Field-selection/gate fixtures pass; a complete natural planter cycle has not been observed.
- Dump retains compiler/obfuscator-related account-check/decoy branches and `LPH_CRASH` references. These are preserved, not bypassed. Their presence does not establish original-source completeness.
- The live source test logged a dynamic parsing error and token-animation errors. Their complete origins and behavior remain unverified.

## Validation limits

The file compiles. Luau analysis did not complete type inference because the file is too complex; its roughly 5,800 diagnostic lines include unknown Roblox/executor globals and incomplete inference, so they cannot be counted as 5,800 real defects. Never label this file fully audited or all-fixed based on compilation, startup, or a static-warning count.

Tests: `atlas_startup_checkpoint_test.luau`, `atlas_blender_iterator_test.luau`. These are isolated extracted-code tests, not a substitute for natural feature cycles.

Original SHA256: 3C87D9E9213B8EF20CAEA24B13B006873F89B948229151C3BAE19649E84D48A7
Experimental copy SHA256 after audit corrections: C9EEFCACC0A2078E66B77D7530090982B45015588BD8F891BAF3E0E78E619057

