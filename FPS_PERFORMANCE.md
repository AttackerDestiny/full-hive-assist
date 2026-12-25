# Feather UltraFPS

UltraFPS is enabled by default in Feather1.8.302. It remains headless and uses the current Atlas walking/farming workflow.

It sets graphics quality toLevel01 where supported, reduces shadows/reflections/Lighting post-effects and terrain water rendering, and removes static-part shadow/reflection costs. A deduplicated4000-instance queue handles streamed parts; a normal poll processes at most64parts/128writes. Initial enumeration and restoration yield every128entries. Original render values are restored on unload only when they still match Feather's applied value.

Verified native BSS visual preferences are also applied once per setting/session: HideOtherBeesON, PollenTextOFF, AbbreviatePollenON (nativePollenTextLargefalse), ReduceStrobingVFXON. These native preferences persist in the game; unload does not claim to recreate other players' removed native bee models. Your own bees remain present. Music, trading, OS settings, frame-cap unlockers and server selection are unchanged.

The optimizer does not delete textures/game objects, disable gameplay emitters, forceClockTime, alter materials/collisions/movement, change token/planter data, or add automatic rejoins. The uploaded1.txt was used as reference; its separate UI, blanket emitter stripping and forced-day suggestions were not adopted because of the project's headless/Atlas-compatibility requirements.

To disable on the next normal load while preserving other overrides:

```lua
local e=getgenv()
e.FullHiveConfig=e.FullHiveConfig or{}
e.FullHiveConfig.UltraFPS=false
```

Then load Feather normally. Restore native BSS visual preferences through its own System menu if desired. UltraFPS is also accepted in account-scoped saved Feather preferences. Render settings that another script/user changed after Feather applied them are preserved during restoration.

Verification:11521offline checks passed, including bounded queue/budget/yielding restoration, listener ownership, native exact setting values and no-replay behavior. All11connectednon02sessions verified302running/FPSEnabled/noReportError. Yzzz nativeAtlasFarmtrue,45ownFlyingBees preserved, nativewalking observed. BlueberryDispenser→Hive travel passed without item actions. Short frame samples are recorded in artifacts but do not establish a guaranteed FPS gain or completely stall-free navigation.

## Live inspection caution

Yzzz450 is cloudphone3; the Service fleet was seen on cloudphone14. Roblox MCP remote-spy operationlist injected Cobalt on Arceus and caused thread-not-yieldable errors on RetrievePlayerStats. Closing Cobalt normally restored the exact unchanged call immediately. Do not reopen that debugger for routine checks; use compact native cache/source reads. No RPC retry layer or production rejoin was added to hide that tooling fault.
