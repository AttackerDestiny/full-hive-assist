# Feather 1.8.378 — Bronze Star route follow-up

Two failures remained in the 1.8.377 live reports:

- Service4 attempted to walk from the lower hive-side ground onto the raised
  Black Bear Cave approach, then stopped at step 8/15.
- Service5 landed near (93.46, 65.11, 279.42), about eleven studs from the cannon
  waypoint. The handler rejected grounded arrival because horizontal distance
  had not reached its six-stud flight threshold.

Walking graph edges and endpoint attachments now validate intermediate floor
rise against actual horizontal spacing and native slope allowance. A vertical
lip cannot be admitted merely because its upper wedge has a walkable normal.
Existing supported jump routes remain the way to cross such lips.

The cannon handler accepts an early grounded landing only within fifteen studs
with a clear native walking connection. It then completes the same grounded
MoveTo. Obstructed or distant landings still fail closed. There is no activation
replay, timed journey restart, movement-property write or collision bypass.

## Live verification

Service4 diagnostic passed on 1.8.378 in about 23 seconds, 23 waypoints:
one cannon activation, grounded arrival, closed glider, final distance 2.841
studs and AtlasReleased true. BeforeActions and AfterActions were both zero.

Service5's production route reached the generator and its native cached stats
confirmed a Bronze Star Amulet. A separate diagnostic then passed in about 22
seconds, 25 waypoints: one cannon activation, grounded arrival, closed glider,
final distance 2.746 studs and AtlasReleased true. Its diagnostic action count
remained two before and after; those existing production actions were not
diagnostic purchases. A later read confirmed actual ground and no native
SteeringVelocity. New background work may acquire Atlas after diagnostic release.

Focused offline verification passed forty assertions/checks across cannon,
walking bindings, cannon data and SSA refill; generated core compilation passed.
The two new cases cover a clear early grounded landing and an obstructed early
landing. No full-suite or all-map-route pass is claimed.

Loader 1.4.85 pins core d910173. Changes were pushed and dispatched to the allowed
connected clients. The final live fleet read confirmed six connected clients on
1.8.378; other sessions had disconnected. Itzepicshark was excluded throughout.
