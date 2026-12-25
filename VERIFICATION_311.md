# Verification 311 — Night Memory Match walking

Native Night hop handler previously issued MoveTo and a jump, slept one second, and advanced without verifying support or landing. The production walkers now handle Night as a normal directed jump, commit direction before takeoff, and require proximity plus ground contact before advancing. The fixed handler and Night-specific four-attempt outer travel wrapper are removed from the production build.

Walking geometry now includes Workspace.Platforms alongside the existing map, toys, shops, gates and supports. Each Night edge samples current collidable floor at both ends and checks vertical and horizontal reach against actual Humanoid jump height, WalkSpeed and workspace gravity. Unreadable physics or absent/non-solid platforms reject the route before toy travel. No property is changed to make a platform solid; no position, velocity, collision or character-stat write is introduced.

Focused live native source inspection confirmed LocalPartTools.UpdateNightPlatforms changes the platforms' solidity according to native reveal/night state. On Yzzz450 the upper Night platforms were non-collidable at ClockTime13.65, with actual jump height14.6104 studs; the old graph still admitted a52-waypoint route including a final approximately25-stud rise. The new graph rejected that live route without movement or item actions. This is live proof of admission safety, not a successful natural nighttime ascent. End-to-end nighttime traversal has not been observed because current support/physics do not qualify.

Seven new offline checks cover solid platform admission, daytime/non-solid rejection, actual jump height and horizontal reach, unknown physics, use of the normal jump flow and delayed landing confirmation. Full regression and generated production compile results are recorded below after completion.
`nValidation: 11,589 offline checks passed; generated Atlas and Feather sources compile successfully.
