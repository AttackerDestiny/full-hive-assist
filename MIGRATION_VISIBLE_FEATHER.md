# Visible Feather migration

Baseline interface: a27835e6830dca3f0c45bd860c03792aa9a1e164.
Walking and assist modules: 6ac95b2ac4b46dea57940b3fe18e99c2448dc9d6.

Feather retains the visible WindUI window, settings, route and hive views. Native walking, gliding, access guards, progression, planter/nectar and receipt logic remain from the newer assist. Removed obsolete Tween/speed controls cannot re-enable unsupported movement.

Production start.luau loads official Atlas and the published Feather core. It never loads artifacts/atlas_headless.lua. The runtime does not depend on the headless registry, and the build excludes feather_quiet_hud.luau. Archived headless artifacts remain reference files only.

Verification: Luau compilation and 11,675 isolated checks passed before deployment. Natural route coverage and live item outcomes are not inferred from these checks.
