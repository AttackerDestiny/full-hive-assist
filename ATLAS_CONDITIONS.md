# Toy readiness and travel (1.8.309)

Every toy reads native ButtonText before travel and again before activation. Native requirement/cooldown failures reject the task before movement. Route admission uses actual gates and equipment; enabling Red Cannon from discovery does not supply a Glider. Cannon exits that open a glider require an actually equipped Glider. Shop interaction targets project downward from inside their volume, avoiding roofs. Native cooldowns are never fabricated from failed travel.

# Conditional Atlas controls

Feather evaluates native ClientStatCache facts every10 seconds and changes settings through the exact native UI callbacks. Bindings are cached. It skips uncertain/item requests, human pause and Feather movement ownership. A readonly stats request does not block passive settings. Discovered species are unique; occupied bees and bee levels come from actual hive cells. Equipment is not changed.

| Control | Enabled condition / value |
|---|---|
| Use Jump Shortcuts | Humanoid JumpPower >=75 |
| Use Red Cannon | >=25 discovered bee species |
| Auto Wealth Clock | >=5 discovered species |
| Auto Sprout Summoner | >=8 discovered Legendary species |
| Auto Meteor Shower | >=3 discovered Mythic species |
| Auto Mega / Night Memory Match | >=30 occupied cells |
| Auto Extreme Memory Match | >=35 occupied cells |
| Repeatable Auto Polar Bear | >=30 occupied cells |
| Main Auto Black Bear | Turn off after claimed Quest Of Legends |
| Main Auto Panda Bear | Turn off after claimed Royal Rumble |
| Main Auto Science Bear | Turn off while The Power Of Information is active or already claimed |
| Repeatable Auto Brown Bear | Turn off after75 native QuestPoolCounts claims (Brown Bear / Brown Bear2) |
| Main Auto Spirit Bear | Turn off after claimed Sway Away |
| Auto Kill King Beetle | >=12 bees at level6 or higher |
| Auto Kill Tunnel Bear | >=15 bees at level9 or higher |
| Auto Kill Vicious Bee | >=10 occupied cells |
| Auto Kill Windy Bee | >=30 occupied cells |
| Vicious / Windy Max Level | Ten bees at level7/8/9/10/11 or higher give8/9/10/11/12; owned Vicious at9/10/11+ overrides to10/11/12. Below these levels, conservative max1. |
| Auto Kill Mondo Chick | >=15 bees at level8 or higher |
| Mondo timer |2 minutes; Vicious8/9/10/11/12+ gives8/11/12/13/15 minutes |
| Collect Mondo Chick Loot | Force off at35 occupied cells; leave earlier preference alone |
| Farm Puffshrooms / High Level Priority | >=32 occupied cells |
| Maintain100x Blessing | >=42 occupied cells |
| Feather Moon Amulet generation | Exact purchased Cobalt Guard AND Crimson Guard AND Diamond Mask AND Petal Belt; recheck after travel |

All threshold switches are explicitly off below their threshold. Quest stop rules do not force unfinished quest switches on. Completed native claim history proves its automatic quest reward; current egg/petal stock is not required, since rewards may already have been spent. Live Quest Of Legends definition verified Diamond egg reward1. Numeric settings invoke native slider input callbacks, check the saved value and visible value, and never edit config/upvalues directly.

# Native actions and slow-server handling

* NPC selection now checks physical route admission before choosing a claim job. Admission is cached by actual support and access/settings, without a timed retry or cooldown. An admitted job travels, checks proximity, logs once and invokes the native interaction once. The removed cooldown is not a route fix; unreachable Honey Bee cannon edges remain excluded.
* Delayed native toy activation is checked again against the exact toy platform at dispatch. A callback queued at a booster cannot activate it after moving elsewhere.
* Native Gummy entry approaches the GummyModel standing surface, waits for actual ground support and the translated Gumdrop prompt, uses one Gumdrop, and requires both its actual inventory delta and lair arrival. An unconfirmed receipt is retained without another Gumdrop attempt.
* Cold Atlas hive claiming uses the exact native Hives activatable/platform, physical proximity and fresh ownership; it does not compare a localized button with the English Claim Hive string. Honeycomb.Value must actually exist.
* Slow Feather RetrievePlayerStats stays pending until the same callback completes, or human stop. No overlapping request/cached mutation proof is fabricated. Existing item uncertainty still blocks.

`artifacts/atlas_actions_live.luau` installs the exact owned native guards without another Atlas or rejoin. `atlas_conditions_bridge.luau` supports only the already-running277 controller while its original readonly stats request remains pending; it copies verified helpers, does not alter their upvalues, and retires when that runtime changes.

# Verification and limits

The current offline suite passes **11,417 checks**. Six new checks execute the actual runtime installer against mocked native pause callbacks: normal/running, already paused, installation failure and blocked pending work. They reject rolling-lease acquisition or release during installation. The published loader1.3.25 pins core1.8.281, which installs native action guards without acquiring rolling settings or causing an unnecessary cleanup stats RPC.

Live Service2 guard test at1798090382: exact hooked Wealth Clock callback invoked437 studs away, SkippedToys0->1, state rejected-before-native-dispatch. This proves an intentionally late callback is rejected, not a naturally observed booster cycle. Service2 also completed38/38 fresh stats reads at that observation.

Current Service1/2/3/4/5/6/7/08/9/11 sessions have been individually observed running core281 after maintenance, each with a new StartedAt and no reported control-confirmation errors. The complete final evidence is recorded in FULL_HIVE_TEST_LOG.md; a scheduled execution alone is not deployment proof. Cloudphone14 independently showed ten running Service windows. Phone13 and16 remain unreachable.

Altear1 and5 actually transitioned from unclaimed starts to owned hives on cold Atlasad69f7a. Altear5 was intentionally rejoined for a second test, claimed Hive3 and eventually completed fresh stats reads; its executor did not run the queued test continuation and initially loaded280 again. A separate281 maintenance completed using the existing serialized handoff, preserving the original pending read. Runtime/report/UI281 and StartedAt1798090742 were verified; the new first read remains pending without another cleanup error. Do not describe this as a verified281 cold start.

Altear1 and Test03 still require exact original-settings cleanup reconciliation before a full update. Yzzz retains a planter-outcome uncertainty and was not restarted or replayed. QuackTest02 remains excluded. A natural Gummy Lair entry and an actual in-range booster reward cycle still need live verification. User authorizes intentional test rejoins; production source must contain no automatic rejoins. Do not add retry loops, timed backups or clear unknown receipts to manufacture test success.

Service2 ten-second frame sample:121 frames,12.09 mean FPS,429ms maximum frame and30 frames above100ms. This overloaded-device sample does not establish the cause or prove an FPS fix; no before/after performance claim is made.
