# Feather 1.8.386 — normal walking

The ordinary jump/glide walking controller is removed from Feather runtime
construction, private follower binding and generated production bundle. Saved
preferences cannot reinstall it. Native walking and route-marked ordinary jumps
remain. Red Cannon → Star Hall and required shop flight handlers are separate
travel features and retain their equipment/access checks. Atlas itself is unchanged.

An initial normal-walking audit exposed a ramp-crest handover failure at native
node 3270. Native MoveTo stopped within about two studs, but the five-stud
handover's smoothing check rejected the next steep height transition. Nodes
3270 and 3271 now use the existing precise two-stud 3D approach semantics. No
input replay, alternate controller or physics-property change was added.

Live Service4 completed four legs on 1.8.386: current position → Pine Tree Forest
→ own hive → Jelly Dispenser → own hive. All four reported Method Walk, grounded
arrival and AtlasReleased true, with no GlideJumps reported. Diagnostic item
action counts stayed zero before and after. The initial failed approach remains
recorded as a failure and is not counted as a pass.

Focused offline validation passed 186 assertions/checks plus generated core
compilation. A binding regression test supplies a glide function that would
error if used and confirms the follower receives no glide controller. The
generated core contains neither createWalkGlide nor its ordinary glide module.

Source and loader were pushed. Loader 1.4.93 pins core e0e9016. The final live
fleet read confirmed all nine then-connected allowed clients on 1.8.386.
Itzepicshark was excluded. Pending receipts and existing pause state were
preserved during maintenance. This is not a claim that every route was audited
again without glider walking.
