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

* NPC claim retries have a30-second cooldown at the same origin; movement of12 studs permits a new attempt. This allows ordinary farming between failed Honey Bee route attempts instead of logging every frame. It does not prove every NPC route is reachable.
* Delayed native toy activation is checked again against the exact toy platform at dispatch. A callback queued at a booster cannot activate it after moving elsewhere.
* Native Gummy entry approaches the GummyModel standing surface, waits for actual ground support and the translated Gumdrop prompt, uses one Gumdrop, and requires both its actual inventory delta and lair arrival. An unconfirmed receipt is retained without another Gumdrop attempt.
* Cold Atlas hive claiming uses the exact native Hives activatable/platform, physical proximity and fresh ownership; it does not compare a localized button with the English Claim Hive string. Honeycomb.Value must actually exist.
* Slow Feather RetrievePlayerStats stays pending until the same callback completes, or human stop. No overlapping request/cached mutation proof is fabricated. Existing item uncertainty still blocks.

`artifacts/atlas_actions_live.luau` installs the exact owned native guards without another Atlas or rejoin. `atlas_conditions_bridge.luau` supports only the already-running277 controller while its original readonly stats request remains pending; it copies verified helpers, does not alter their upvalues, and retires when that runtime changes.

# Verification and limits

Offline11306 checks pass, including threshold boundaries, unique discovery counts, actual level counts, Moon ownership, same-origin NPC cooldown, no stacked hooks and owner/job rejection. Native callbacks actually confirmed20–25 applicable settings per connected account with no confirmation errors; max-level and Mondo sliders included. All10 connected QuackService accounts have native claim guards installed. Service7 physically resumed Pine Tree farming. Cloudphone14 independently showed the10 Service windows running; phone13 was unreachable.

QuackAltear1/5 and Test03 have claimed hives. Their outstanding original server stats reads remain intact. Q1 runs277 plus verified passive279 settings/native action guards; Q5 and Test03 run278 plus native guards. They could not safely receive a full279 restart while those reads remained pending. Service code279 was verified across the Service set, but a later Service9 connection reported278 with the same current guards/settings; do not assert all runtime versions are identical. Yzzz and older duplicate sessions disconnected during deployment; never assume an unreachable session updated. QuackTest02 was excluded.

A natural new Gummy entry, delayed-toy rejection and clean first hive claim have not been observed for this revision. No rejoin, item seeding, unknown receipt clearing or artificial reward outcome was used to claim success.
