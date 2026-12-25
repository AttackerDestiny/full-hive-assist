# Toy readiness and background nectar verification — 1.8.309

Published runtime: `0be5ca4`; loader pin: `06e4554`.

- Both production bundles compile. The offline suite passes 11,567 checks, including native cooldown rejection before routing, changed cooldown rejection before activation, missing Glider rejection, interior-floor projection, reachable terminal selection, and cached planter observation during pending work.
- Live native availability rejected active booster, Wealth Clock, memory-match and Meteor cooldowns on Altear1/5. No cooldown values were fabricated or cleared.
- Test03 had `EquippedParachute=None`. Its Meteor job is now rejected before travel with the equipment reason; a subsequent live sample contained zero Meteor travel log entries and showed ordinary work continuing. This does not claim a successful equipped-Glider Meteor flight; that controller's successful-flight case is isolated-test coverage.
- Live planter proofs included Tacky and Red Clay harvesting on Altear5, Red Clay harvesting on Altear1, subsequent replanting, and Ticket harvesting on Service6. Background observations remain active during SSA funding waits. These short observations do not establish sustained five-nectar uptime.
- Service4 completed a Blue Field Booster visit; Service3 completed a Field Booster visit; Service5 completed a Red Field Booster visit. Natural route errors on other map edges remain separate from toy admission and are not claimed universally fixed.
- Published maintenance preserves pending item receipts and pause state, waits for an existing read-only stats request instead of cancelling it, and verifies a fresh runtime start. Reconnecting sessions are checked individually; raw local diagnostic files are not source.
