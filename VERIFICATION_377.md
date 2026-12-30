# Feather 1.8.377

Feather remains a separate assist loader. No Atlas startup or reload was added.

## Star Hall cannon route

The supplied Atlas source has a directed Red Cannon → Star Hall exit from nodes
2798/2799/2800/2801 to 2489. Feather previously filtered those exits and used its
Mountain Top glide. The private assist graph now admits only this cannon exit,
only for Star Amulet Generator trips, with equipped Glider, verified 25-bee gate
access and the native Toys.ButtonText readiness result. Admission and activation
both revalidate native requirements. Other cannon/teleport exits remain excluded.

The handler uses one native Toys.ButtonEffect activation. It observes departure,
reads the existing Controls.onJumpRequest counter/freefall state and primes the
counter only when it is zero before requesting Open. No private state is written.
Local native SteeringVelocity is opening evidence even when the server-rendered
Glider model is delayed. Closure requires landing with native flight removed.
Landing drift can finish with the same native MoveTo only through a verified clear
ground corridor. No position, velocity, speed, collision or rotation writes were
introduced. There is no cannon replay or timed route relaunch.

Live QuackService4 diagnostic on 1.8.377 passed in about 25 seconds:

- 26 waypoints, StarCannonEligible true.
- StarCannon.Activations 1, Phase landed, Grounded true, GliderClosed true.
- Final generator distance 2.756 studs, actual grounded arrival and AtlasReleased true.
- BeforeActions 0, AfterActions 0. Diagnostic did not purchase an amulet or spend items.

Earlier tests exposed an incorrectly admitted cave lip, a delayed-model opening
check and landing drift. Those failures were retained as failures, not counted as
passes. This is one verified route journey, not a claim that every map route or
starting approach is fixed.

## SSA Mythic refill

Active discovery acquisition leases use 10,000 Royal Jelly per refill. Ordinary
collector recovery and ordinary stage refills retain their existing amounts.
Purchased-batch exhaustion, receipts, honey reservations and ownership rules remain.

Live Altear5 reported an active Spicy acquisition lease, RefillAmount 10000,
RefillMode ssa-mythic-10000 and “saving for 10000 Royal Jelly refill”. Its earlier
Rage cell is the active borrowed-Frosty discovery slot; ordinary collector recovery
does not take that coordinate away from the discovery lease.

## Validation and deployment

Focused offline validation passed 38 assertions/checks across cannon flight,
walking bindings, cannon data and SSA refill; the generated core compiled.
The standard offline runner includes the new flight and refill suites. No full
suite pass is claimed here.

Source and pinned loader were committed and pushed. Loader 1.4.84 pins core
80994e6. Deployment excludes Itzepicshark. Final fleet verification is recorded in
the local diagnostic output; scheduled execution alone is not version proof.
