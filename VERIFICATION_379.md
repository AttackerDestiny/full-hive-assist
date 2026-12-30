# Feather 1.8.379

## Jelly Dispenser regression

The floor-rise checks added for the hive-side Red Cannon cave approach were also
being applied to unrelated native graph edges and terminal attachments. A focused
read-only planner comparison reproduced Altear1's exact hive-to-Jelly failure.
The checks are now scoped to the measured cannon cave region. Existing body
rays, floor checks, gate/access decisions and native walking remain in place.

The repaired planner found a 44-waypoint Jelly route. In the same comparison it
still rejected the known bad cannon leg from (-196,4,319) to (-213,12.59,341),
where the actual floor rises about three studs across a single sample.

Live Altear1 completed Hive → Jelly Dispenser → Hive on 1.8.379. All three legs
reported OK, Grounded and AtlasReleased. Jelly arrival was within one stud of
the standing target. Gliders closed before release. BeforeActions and AfterActions
were both zero; the diagnostic did not purchase or roll anything.

## SSA refill phases

The 10,000 refill override previously applied to acquisition only. SSA's borrowed
slot restoration could revert to the ordinary stage amount, including 4,000 at
44 slots. Both acquisition and restoration now use 10,000. Ordinary blue planner
work retains its separate normal amount. Existing batch-exhaustion, receipts,
protected-bee and honey reservation checks are unchanged.

The Jelly rolling card explicitly names an active SSA Mythic hunt or SSA slot
restoration and its 10,000 refill target. This distinguishes that workflow from
the ordinary Buoyant/Tadpole quota planner.

Live Altear5 reported acquisition of Spicy, RefillAmount 10000 and
RefillMode ssa-mythic-10000 on 1.8.379. Restoration is covered by the focused
policy regression test; no natural restoration outcome is claimed from that test.

Focused validation passed 42 assertions/checks and generated core compilation.
The latest fleet read confirmed all nine then-connected allowed clients on
1.8.379. Itzepicshark was excluded. Source and loader were committed and pushed;
loader 1.4.86 pins core b218b63. No Atlas startup, movement hack, item replay or
timed route retry was added. This does not certify every map route.
