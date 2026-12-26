> Current startup: run Atlas separately, then run Feather. Feather loader v1.4.29 downloads only the assist bundle and never loads Atlas. Application version remains v1.8.322. Older release notes below describe historical behavior.

Movement: [Tween and Atlas waypoint Walk modes](WALK_MOVEMENT.md) are available in Controls. Saved per account; the shared movement boundary covers Feather destinations and preserves action access/proximity checks.

December19 / v1.8.254: Feather supports the grouped UI controls and field-token map in [Atlas 1.2](https://github.com/AttackerDestiny/ball2/blob/main/ball2.lua), alongside the existing Atlas1.0 bindings. Native pause/resume, managed spender controls, Field1, Fireflies, Coconut Crab and token-data integration were adapted. Tested on Uggy; existing pause/preferences and item receipts are preserved.

December16: [Standalone Coconut Farmer](COCONUT_FARMER.md) is available separately as [coconut_farmer.luau](coconut_farmer.luau). Independent Run/Plant switches; Tropical Drink, Ticket, then Coconut collection; physical Blender trips for exact 50-drink batches at 500 Coconuts. This does not replace Feather's progression bundle.

December11 / v1.8.233: funded SSA missing-Mythic hunts use the game's Until Gifted mode at every refill stage, including10k. Existing task/slot and restoration safeguards are preserved. Bulk hunting waits while Royal Jelly is reserved for crafting.

December11 / v1.8.232: Vicious level12 follow-up may buy the exact Treat shortfall when held Treats plus spendable honey fully fund one feed to12. Preserves gear/SSA honey reservations, checks fresh target and quote after travel, and retains any unconfirmed purchase receipt. Mother Bear completion and all existing full-feed guards still apply.

December11 / v1.8.231: 47-slot Royal Jelly refill is40,000. Fully funded post-Star SSA discovery can use held Star Treats plus unreserved tickets (1,000 per treat) to reach40 types without waiting for combined gear materials or spending crafting fruit. All kept Events must be gifted; fresh funding and actual stock are required. This discovery lease may use positive unreserved owned jelly below the ordinary batch threshold, preserving its exact borrowed coordinate and mandatory restoration. No normal Mythic outcome is guaranteed from a small jelly stock.

December10 / v1.8.229: shared amulet decisions also discover the exact native Rewards popup offer when IncomingAmulets has no entry. King Beetle, Ant, Moon and Star use their existing stat rules. Visible title/description and captured package must match; fresh server stats verify the one-shot Keep/Replace decision. Closing is scoped to that exact offer. Includes Coconut supply farming and the Atlas switch GC cache below.

December10 / v1.8.228: Coconut Canister has a separate serialized sprout supply job. It requires at least100 held+fully craftable Tropical Drinks, fresh field entry and a defeated/on-cooldown Coconut Crab. It leaves Atlas's main field unchanged, plants only in daytime, uses Atlas-source fixed90 walk/collector/token routines, prioritizes Tropical Drink then Coconut, and stops on actual supplies. Native bean requests retain uncertain receipts. Ordinary roll tasks retain their coordinates while supply farming runs between requests. At500 Coconuts it yields to the existing bounded50 Tropical Drink Blender policy. The verified Atlas crab-switch binding is cached instead of scanning the entire GC every loop; one-off discovery remains.
December10 / v1.8.225: fixes discovery borrow/restore cycling that preempted Baby Love rolls; goal labels remain attached to the original task through intermediate bees. Unlisted gifted Epic cells such as Shocked remain collector-cleanup targets. Residual frame spikes remain under investigation.

December10 / v1.8.222: blocked owned item actions stop before Atlas pause/hive travel. Completed preblue rebuilding has no residual no-op roll target. Includes Baby Love quota and explicit surplus Baby -> gifted Diamond status.

December10 / v1.8.220: Layout50 Baby Love is four support bees: Baby + gifted Tadpole. Each gifted Tadpole releases one Baby cell for one extra gifted Diamond, down to zero Babies. Normal Tadpole does not substitute.

December9 / v1.8.219: top-right X safely unloads Feather and removes its UI after native cleanup. Unresolved work retains the UI for review. Unloading is an intentional stop.

December9 / v1.8.218: The Supreme Saturator requires at least10 combined Tadpole/Buoyant bees in the hive, normal or gifted, before queue admission. Actual shop requirements still apply.

December9 / v1.8.217: completed rebuild hands off to ordinary blue quota planning. Active blue quotas no longer pause gear/crafting as exclusive rebuild work; existing spending priorities remain.

December9 / v1.8.216: Late45+ accounts with2 recorded StarEgg uses and zeroheldeggs can clean old unlisted Events/Mythics into gifted Bubble/Frosty, retaining incidental Tad/Bou. Held StarEgg preparation remains protected. Existing cleanup cells finish before optional slot growth; a missing future Event does not block the cleanup refill. Status no longer flickers from validation plans; rebuild-priority crafting is labeled paused. Planning yields and hiddenUI work reductions improve scheduling; uggydk FPS investigation is documented in FULL_HIVE_TEST_LOG.md and is not a guarantee of zero freezes.

# Feather — project and GPT handoff

December 8 / v1.8.211:50 unlocked/occupiedcells now save for whole-hive level15 before optional honeyspends/RJrefills. Reuses Auto Hive Level's absolutebond thresholds,Treatpreferences,Puppy/Moon bonuses andprice ramp with existingFeather movement. ExistingTreats count;wait until the fullremainingpool isaffordable,then buynativecustomquantity/feedexactperbee withfreshreceipt/levelproof. Atlasfarms while funding;pendingreceipts andRRtasks/admission persist. Spiderlive50cells,goalabout1.159T versusabout982Bheld,bonus+20%,actions0;actualfeedingawaitsfunding. Tested/reexecuted211 onSpiderArceusX andaIan_uDelta;46-slot aIan objectiveinactive.

December 7 / v1.8.210: verified rebuild completion now unlocks10 Tadpole /15 Buoyant hunts without SSA. The screenshot-style gifted hive qualifies even with other gifted types/duplicates; requiredforces must exist and normalordinaryfillers/emptycells prevent completion. A clean serialized check saves a separate account milestone and revalidates actual zero-held-Star/completedquests/recordeduses on restart. Existing pending receipts and borrowed-cell restoration remain authoritative. Live aIan_u/Delta saved the milestone with Diamond Star equipped and began restoring its borrowed Tadpole cell before quota hunts; Spider/ArceusX210 also verified.

December 7 / v1.8.209: faster serialized rolling by reusing valid hive arrival holds and avoiding an extra full delay after Star-worker responses; existing0.3s minimum pacing and all request checks remain. Owned Mythic Eggs hatch in a verified empty cell or safe cell with native rarity/receipt checks. Native live aIan_u completed its one-Star route and consumed its held Mythic Egg. Runtime209 verified on aIan_u/Delta and Spider/ArceusX; other sessions remain unverified where MCP IDs expire.

December 7 / v1.8.204: existing borrowed Mythic tasks continue through rebuild priority and restore their original Tadpole/Buoyant once SSA ends discovery. Foreign tasks, unknown gifted history and uncertain receipts still block. Rebuild now refreshes read-only gear/next-slot status, fixing Price unavailable. Live Spider restored the borrowed Precise cell and resumed exact40k Mythic rolls; actual slot50 costs2,169,203,229,760 honey. Tested/reexecuted on Spider/ArceusX and aIan_u/Delta.

December 7 / v1.8.203: blue-layout deficit hunting starts only with40 unique gifted discoveries and Supreme Star Amulet actually equipped. Before SSA, post-Star rebuilding keeps incidental Tadpole/Buoyant, upgrades normal Bubble/Frosty to gifted, keeps each gifted flexible filler and moves to another cell. Extra blue-layout Diamonds are retention-only until SSA. Existing full Royal Jelly batch admission remains; Atlas farms while funding the batch. This supersedes v201's immediate blue-quota hunting.

December 7 / v1.8.201: verified completion of both Star Eggs now gives existing-cell hive rebuilding priority over optional gear, Blender, quests, amulets, discovery, treasure trips and another hive slot. Preserve manual reserves and all pending receipts. Expand only after current safe targets are exhausted; release the override at50 cells for Event gifting. Gummy Lair travel uses its native Gummy Bee model plus one Gumdrop with gate/Goo checks and verified debit/arrival, instead of a long flight. The portal is isolated-test coverage; the current account already collected its Gummy treasure.

December 7 / v1.8.200: read-only ItemPackages and StatReqs queries retry identity2 only for the observed Potassium require-permission error, restoring the original identity after success/failure. Delta's successful path remains untouched; no mutation request is retried. Movement uses Atlas-source direct AlignPosition drive (velocity cap, infinite MaxForce, responsiveness20), rigid upright yaw, Physics and PreSimulation noclip with Feather's existing safe landings/cleanup. Old MoveTo targets are cancelled at the current position, and only walk/run animation tracks are suppressed while Feather owns movement. Funded Star preparation now releases surplus gifted Bubble/Frosty while retaining one gifted copy of each, consistent with the main planner.

December 7 / v1.8.195: The embedded Star Egg worker is headless: its separate Bee Hive status window, controls and updater were removed. Its activity/errors appear in Feather, and Feather startup removes a leftover AutoHiveStatus window. During a host-authorized Star Egg preparation entered with100B honey, normal Spicy/Vector/Precise/Fuzzy results remain rerollable; normal Tadpole/Buoyant and all gifted Mythics stay protected. This permission remains active through that preparation after honey is spent, then resets before rebuilding. Uncertain requests and per-coordinate baseline checks remain mandatory.

Repository cleanup removed old generated release copies, an obsolete v1.5.1 validation fixture and the one-off Star patch script. Historical versions remain in Git history; archive paths recorded in older deployment logs are historical, not current working-tree files. Current builds use core.luau and the live source modules/tests. A local backup of removed artifacts is outside the repository.

December 5 / v1.8.186: **Hide Tokens is Feather-owned**, replacing the earlier Atlas-toggle mirror. Adapted from the supplied Atlas source, it hooks CollectiblesAnimator Spawn/AnimateCollect/Destroy/Update, suppresses rendering/animation, removes existing token visuals and keeps spawn data in the farming tracker. The saved toggle never operates Atlas's Hide Tokens switch. Turning it off releases Feather's suppression; removed visuals may require a rejoin, and another script's separate suppression remains independent. No automatic rejoin is performed.

December 5 / v1.8.185: the Jelly rolling status uses the current Shy quota: three below45 unlocked cells and one gifted Shy from45 onward in the production layout, including the Late Star Egg preparation path. The previous generic “Fill…3 Shy” line was stale UI wording.

December 5 / v1.8.184: **Controls → Hide Tokens** mirrors Atlas's native token-hiding setting and saves it per account. First run adopts the current Atlas state. Turning it off cannot recreate visuals that Atlas already removed; rejoining may be needed, and Feather does not rejoin automatically. Literal UI icons are validated against the bundled icons at build time.

With both reward quests complete and **one Star Egg still held**, the script stays in gifted Legendary preparation from44 slots even when older Star Egg use counters would otherwise select the blue layout. It obtains missing gifted Legendary copies, then saves the100B entry fund and uses only that one egg. Actual recorded history is preserved; no earlier hatch is invented. The held-one-egg exception explicitly supersedes182's old total-use ceiling for that remaining egg.

December 5 / v1.8.182: after both Star Egg reward quests are complete, **one remaining Star Egg** can enter the existing Star Egg route, with a one-egg budget. The100B entry saving and other prerequisites still apply. The script uses actual inventory and recorded hatch history; it does not assume or invent an earlier hatch from inventory alone.

December 5 / v1.8.181: a Star Egg workflow ready except for its 100B honey fund now saves before optional hive growth/background spending. The status shows held honey versus100B. A funded workflow gets its entry attempt before another slot purchase, using the existing fresh entry checks; gear reservations, active tasks and unresolved receipts retain priority. Altear1 has been observed saving at45slots with Atlas farming; the actual100B handoff is covered by isolated runtime tests and awaits natural funding.

December 4 / v1.8.179: at the 40,000 Royal Jelly refill, Mythic goals (including borrowed-cell acquisition and original Tadpole/Buoyant restoration) use the game's **Until Mythic** setting. Until Gifted, Until Legendary and Until Mutation are off for these requests. Non-Mythic goals keep their normal setting, and other refill stages keep their prior rules. A finite remaining spend budget still disables bulk server rolling. This overrides v1.8.178's off-only setting for the 40k Mythic path.

December 4 / v1.8.178: after the existing gifted Mythic discovery prerequisites and combined material preparation are complete, a missing normal Mythic may borrow one randomly selected **ungifted Tadpole or Buoyant**. `FullHiveDiscoveryLease` remembers its account, server, hive, coordinate, original species and discovery target. Acquisition uses the existing Royal Jelly admission/refill and single-roll settings. The same cell is fed using existing fruit/Star Treat rules. Fresh gifted discovery confirmation permits restoration to its original species before another borrowed-cell discovery. Gifted blue Mythics are never selected for borrowing; incidental force keeps block spending safely. Foreign-session leases require reconciliation and never silently move to another coordinate. Ordinary request receipts, human pause and native script-restart handoff remain authoritative.

Feather is a Luau Roblox executor application that coordinates Bee Swarm Simulator hive progression, gear, crafting, quests and amulets with Atlas farming. This is an existing working project; continue its implementation rather than replacing it with a new script.

Repository: https://github.com/AttackerDestiny/full-hive-assist (branch `main`). Bee Swarm Simulator place: `1537690962`.

## Start here in a new chat or on a new device

1. Read this README, then **[AGENTS.md](AGENTS.md)** for detailed rules and latest human overrides.
2. Read the newest entries at the END of **[FULL_HIVE_TEST_LOG.md](FULL_HIVE_TEST_LOG.md)**. Historical entries are not current authorization or proof of current state.
3. Read `latestDeployment` in **[full_hive_deployment.json](full_hive_deployment.json)** for the last observed versions, hashes and StartedAt values. Rediscover live clients; saved IDs and account/device mappings expire.
4. Inspect the current branch, local changes and relevant modules before editing. Preserve unrelated work and immutable release bundles.
5. Use the connected Roblox MCP to verify identity and actual behavior. If unavailable, state that live verification is unavailable; do not invent it.

A new device does not automatically inherit this computer's MCP servers, executor connections, filesystem or credentials. Clone the repository and configure the required integrations locally. Reading this repository does not create a Roblox connection.

Suggested prompt for the next GPT:

> Read README.md, AGENTS.md, the latest FULL_HIVE_TEST_LOG.md entries and full_hive_deployment.json in AttackerDestiny/full-hive-assist. Continue the existing Feather project. Work in the primary agent only. Rediscover Roblox clients and verify account/place/job/executor before calls. Respect user stop/pause, preserve pending and uncertain receipts, and never replay uncertain spends. Explain what is actually connected before claiming a live fix. Test, version, rebuild, safely re-execute authorized application changes, verify them live and commit/push to main. Ignore QuackTest02 unless I explicitly change that instruction.

## Public loader and source of truth

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/start.luau?reload="..os.time(),true))()
```

`start.luau` downloads and compiles `core.luau`, then hands off safely. Its own loader version is separate from the application version. The application version is `SCRIPT_VERSION` in `full_hive_runtime.luau`, exposed as `getgenv().FullHiveVersion`, `FullHiveReport.Version` and the UI version.

**Edit source modules, then build `core.luau`.** Do not fix only the generated bundle. Older notes naming `auto_full_hive_assist.luau` refer to historical layouts; the current public payload is `core.luau`. Do not restore old releases over current code.

## Code map

| File | Responsibility |
|---|---|
| `full_hive_policy.luau` | Pure hive targets, keeps, safe slots, stage/roll policy and task reconciliation |
| `full_hive_runtime.luau` | Main loop, serialized requests, Atlas coordination, movement, batch admission and runtime reports |
| `progression_policy.luau` | Gear route, five-item honey/material queues, recipes, funding, eligibility and hive growth decisions |
| `progression_facts.luau` | Read-only normalization of fresh stats and actual game shop/recipe metadata |
| `progression_runtime.luau` | Travel, last-moment revalidation, guarded purchases/crafts and receipts |
| `progression_funds.luau` | Funds/reservation checks |
| `progression_hatch_receipt.luau`, `progression_blender_receipt.luau` | Reconciliation of hatching and Blender mutations |
| `background_runtime.luau`, `quest_assist_policy.luau` | Active quests, verified force retirements and background assistance |
| `amulet_policy.luau` | Offer decisions and amulet requirements |
| `star_progress.luau`, bundled Star sources | Quest/egg history, coverage and Star workflow |
| `material_farm.luau` | Supported crafting-fruit field switching and confirmed status |
| `atlas_progression_control.luau`, `atlas_callback_values.luau` | Atlas controls and wrapped callback discovery |
| `atlas_switch_control.luau` | Verified Atlas Coconut Crab setter, config/UI confirmation and detached-tab binding |
| `feather_wind_ui.luau`, `hive_view_ui.luau`, `route_dashboard.luau`, `feather_theme.luau` | WindUI interface, hive viewer and animated route display |
| `feather_restart.luau`, `feather_settings.luau` | Safe re-execution and persistent user settings |
| `build_full_hive.ps1`, `validate_arceus_bundle.ps1` | Bundle generation and compatibility validation |

See [FULL_HIVE_README.md](FULL_HIVE_README.md) for additional operational details. When older prose conflicts with current source and latest human instructions, investigate the conflict; do not silently restore obsolete behavior.

## Roblox MCP

Prefer the installed `roblox-mcp` skill and native executor tools. On the original computer the skill is at `C:/Users/admin/.agents/skills/roblox-mcp/SKILL.md`; that is a local installation path, not a portable repository dependency.

### Connection workflow

- Call `list-clients` at the start of live work. Client IDs can change within seconds.
- Use an explicit current `clientId` for every account operation. Verify `LocalPlayer.Name`, `game.PlaceId`, `game.JobId` and `identifyexecutor()` in the returned data. Never assume two executor sessions behave identically.
- Prefer scoped `search-instances`, `get-descendants-tree`, `script-grep` and focused script reads. Use small `get-data-by-code` probes for values; return raw Luau tables, not JSON strings or entire game trees.
- `execute-file` schedules execution. It does not prove completion. Follow with a focused runtime/result read.
- Do not use broad GC scans when a scoped search or `filtergc` will work. Do not dump tokens, full private configuration or enormous source into chat.

Minimal read-only identity/health probe:

```lua
local e=getgenv()
local r=e.FullHiveReport or {}
return {
    account=game.Players.LocalPlayer.Name, place=game.PlaceId,
    job=game.JobId, executor=identifyexecutor(),
    version=e.FullHiveVersion, reportVersion=r.Version, started=r.StartedAt,
    running=e.FullHiveRunning, stop=e.FullHiveStop, pause=r.PauseRequested,
    pending=e.FullHivePending, autoPending=e.AutoHivePendingRequest,
    uncertain=e.FullHiveUncertain, autoUncertain=e.AutoHiveUncertain,
    error=r.Error
}
```

Also inspect fresh server-backed inventory/hive, relevant settings, current task, admission and actual Atlas switch state. Cache data is useful for focused observation, but a final spend must use the implementation's fresh revalidation and receipt workflow. A runtime report alone is not proof of the game's actual switch state.

### Existing local MCP bridge fallback

`tools/call_roblox_mcp.mjs` uses an installed MCP SDK and the existing core at `http://127.0.0.1:16384/mcp`. It does not start a server. Point `ROBLOX_MCP_SERVER_ROOT` at the real installed executor-server directory containing its SDK dependency; historical paths under admin/Administrator/Downloads may have moved.

```powershell
$env:ROBLOX_MCP_SERVER_ROOT = 'C:\path\to\installed\roblox-executor-mcp'
node tools/call_roblox_mcp.mjs tools/list
node tools/call_roblox_mcp.mjs list-clients
# Save arguments as a real UTF-8 JSON file, then:
node tools/call_roblox_mcp.mjs get-data-by-code C:\path\to\probe-arguments.json
```

Discover current schemas rather than guessing tool names/arguments. The helper can resolve an exact account name to a unique client, but explicit rediscovery and returned identity checks are still necessary. Do not start duplicate servers to work around a missing connection.

## Cloudphone MCP

Cloudphone tools control Android foreground apps, screenshots and input. Roblox MCP inspects the in-game executor; these are separate connections. Missing Roblox MCP alone does NOT prove an app crash.

Native connections encountered include `mcp__cloudphone_phone2`, `phone4` and `phone5`. Each controls only its named profile. Read its current tool descriptions, check `cloudphone_status`, then obtain a fresh screenshot BEFORE input/launch actions. Do not guess coordinates from old screenshots. A remote desktop containing multiple app windows is not proof of a particular account/profile mapping.

Historical verified profiles (rediscover before acting):

| Profile | Historical account/app | Package |
|---|---|---|
| original `cloudphone` | RileyCosmicguppydude / Noka FREE 6 | `free.nokaF` |
| `phone2` | Luneri427 / Roblox | `com.roblox.client` |

Later Quack/Spiderman/Glen sessions must be identified live, not mapped to these devices by guesswork. Never swap profiles or use another profile as fallback.

Local bridge installations used `cloudphone_control_mcp.py`; profile-specific private connection files live outside this repo (for example `.cloudphone-control/profiles/phone2/connection.json`). Import/configure the installed controller only according to its own tool definitions. Paths and Python locations vary; use `Python -X utf8` when needed. **Never commit or print connection tokens, private connection JSON, GitHub authorization codes or credentials.**

For authorized disconnect recovery, corroborate discovery with foreground/screen state. Distinguish respawn/loading/connector failure from a real app disconnect. Rejoin only the authorized private server **Alt1**, confirmed in UI or through a previously verified link. Do not substitute a public server. Login or unavailable Alt1 needs user attention. Reconcile actual inventory/hive and known pre-disconnect receipts before any resume; a crash clearing executor flags does not prove the server rejected the last request.

## Core invariants for safe coding

- Never clear unresolved request/uncertain flags, seed arbitrary batches or replay an uncertain spend. Mutation receipts preserve their copied pre-request baseline.
- No target means no roll. Unsafe active coordinates wait without spending; preserve the task and admission, release Atlas and revalidate later.
- Keep Event/Mythic protection, exact duplicate/failsafe/force rules and the explicitly authorized exceptions. RNG, slow honey growth and waiting for funds are not bugs.
- Requests are serialized even when features run in the background. Movement uses the existing AlignPosition tween/noclip implementation with nearby checks; do not introduce unverified remotes or alternate teleport routes.
- Release Atlas before waits/exits after owned work. Batch rolling can retain its Atlas lease until that work is done. Respect actual user pause/stop; maintenance is a distinct controlled handoff.
- Pure policy tests cannot prove a real purchase, field switch or RNG result. Label isolated coverage, live configuration verification and naturally observed actions separately.
- No subagents. Do not alter the existing recurring schedule unless asked. No duplicate automation.

## Current rules to preserve (v1.8.145 snapshot)

This section is a handoff snapshot; consult later log entries and AGENTS.md for subsequent changes.

- Both gear queues contain up to five eligible entries. Honey queue sorts by honey price; material queue sorts by remaining leaf ingredients after owned stock and queued output, then honey and route order. Ready purchases/crafts can bypass blocked targets. Passive drops must not monopolize active material farming.
- Cobalt Bee is excluded from automatic purchases/gifting/fallback gift funding. Other Event priorities remain; existing owned Cobalt egg hatching and bee protection are separate. Cobalt Guard gear is unaffected.
- Crimson Guard additionally requires Cobalt Guard actually owned AND equipped before queue/saving/material preparation; existing bee quota rules still apply.
- Crimson Guard follows Coconut Canister in the route, before Supreme Saturator. Route order is not an additional ownership prerequisite.
- Keep three Shy below45 unlocked slots;from45 require one gifted Shy. This is an explicit stage rule,not fabricated quest completion. Guard prerequisites use the same rule. Ninja retirement remains based on verified quest evidence.
- After completed The Family Final and no active Mother Bear quest, wait until owned Treats can raise Vicious from its current level to12 in ONE feed. Use only the exact remaining deficit including bonuses,never partially feed or buy Treats for this follow-up,recheck after travel and require level12 in the receipt. Once fresh level12 is verified, enable Atlas Auto Kill Coconut Crab through its own Set API and confirm config plus UI; preserve other combat settings and intentional stops.
- Atlas protected UI lookups and activation use scoped executor identity8, restoring the caller after callbacks and errors. A low-identity thread must not cause a Plugin capability failure while discovering Stop Everything.
- Atlas spender controls are discovered in the actual visible window and callback-derived detached tabs, deduplicated and verified. Temporary missing/unreadable controls before spending release Atlas and wait for fresh discovery; uncertainty/Star work or failed cleanup still block recovery. Unknown or ambiguous controls never authorize spending.
- Normal early/mid force filling uses owned jelly only(one perroll) until35 unlocked slots AND Porcelain Port-O-Hive owned/equipped,then50refill. Crafting jelly purchases remain separate. Existing starter,refill qualification,repair and spending reservations remain. Blue/final composition is specified below;pre-Star egg coverage retains its established workflow.
- Ordinary gifted failsafe hunting requires the existing force quotas and Bubble Mask. Keep incidental gifted results under existing keep rules.
- Coconut Canister needs Diamond Mask owned AND equipped for queue admission. Pesticide Planter needs Diamond Mask owned and45 unlocked hive slots. Petal Belt needs one actual Spirit Petal in inventory.
- Hive resolver must return one value: Lua assert(part,message) returns both arguments on success. The Model branch is parenthesized,and movement pickup requires literaltrue,so leaked messages cannot turn hive arrival into token pickup.
- Hive landing uses verified solid support and0.75-stud arrival,retains its AlignPosition hold during work,and restores collisions/state before releasing constraints. Missing support yields an unsent wait.
- Golden Gushers requires at least36 unlocked hive slots before queue/saving; real shop/badge requirements still apply.
- Diamond Mask requires at least40 unlocked hive slots AND Diamond Drenchers actually owned and equipped,except when verified missing10MasterBadges blocks Drenchers. Unknown badge evidence or lack of honey alone does not waive the dependency. Verify the Sprinkler package against fresh stats; owned masks remain unaffected.
- Porcelain Port-O-Hive requires at least35 unlocked hive slots before queue/saving/material preparation. Occupied count is not this gate.
- Bubble Mask requires Porcelain Dipper, Porcelain Port-O-Hive, Beekeeper's Mask, Beekeeper's Boots and Mondo Belt Bag ALL actually owned AND equipped before admission/saving/material preparation. Do not auto-equip. Already-owned Bubble Mask is not repurchased after swapping masks.
- Red Clay and Blue Clay Planters require actual Porcelain Dipper ownership AND equipment before queues,saving or material preparation. Read the Collector package against fresh stats;unknown equipment blocks eligibility. Do not auto-equip or repurchase already-owned planters.
- Ignore Blender Earn Badges recipe metadata as a craft gate; retain actual validated ingredients and other conditions. Do not auto-craft banned wax recipes.
- Craft whole remaining recipe deficits when inputs permit,except TropicalDrink uses batches up to50 to fit500Coconut;allocate its ingredients before direct gearCoconut and cap Coconut farming at500; protect crafting jelly, fund its complete deficit before buying and preserve queued output separately from actual inventory. Unrelated active Blender cancellation requires exact order revalidation and reconciled refunds/output.
- Normal Royal Jelly admission uses inventory >= refill. An admitted unfinished objective can continue below it; completion closes admission and saves leftovers. Never reseed saved leftovers to bypass qualification.
- The46-slot normal threshold/refill is10000 Royal Jelly (human correction126);47+ thresholds retain their existing values.127 records copied roll baselines and preserves the existing exact-task surplus-Fuzzy exception during response protection.
- Planner reservations honor existing configured gifted roll shields at every stage; incidental gifted Bomber cannot become a later-stage repair target. This adds no gifted hunting goals. Reserved stale leases retire through guarded reconciliation; unfinished unsafe leases and unresolved receipts retain admission. Repair completion restores normal stage qualification.
- A gifted Baby/Music upgrade releases surplus normal copies for cleanup before unrelated collector/fixed goals; total reservations remain the existing goals,Music4. Post-Star selection reserves the four existing gifted Bubble/Frosty copies required by its final roll guard, so a protected four-copy Frosty cannot become a new blocked task. Temporary duplicate RNG outcomes can appear while a task is active; they must not become persistent idle keeps.
- Supported material fruit routes: Strawberry → Strawberry Field; Blueberry → Pine Tree Forest; SunflowerSeed → Sunflower Field; Pineapple → Pineapple Patch; Coconut → Coconut Field (verified35 Bee Gate), subject to real entry access. Return field is Blue Flower below5 bees, Bamboo from5, Pine Tree from15. Only bind Atlas's main Farming selector, not quest field selectors.
- Star Egg paths use actual Seven To Seven / Royal Rumble completion, current Star inventory and use counters. Six path targets gifted Music/Baby/Shy/Diamond/Lion/Demon. Never infer history solely from current hive composition.

Full route and all nuanced amulet, quest, Star, keep and spending rules remain in source and AGENTS.md; this README is not permission to simplify them.

## Current blue/final layout (v1.8.141)

The production runtime enables the explicit new layout; do not combine it with historical blue keeps. Pre-Star/active Star Egg preparation keeps its separate prerequisite coverage.

| Force/goal | Without Bear | With existing Bear |
|---|---:|---:|
| Baby, normal/gifted combined | 4 | 4 |
| Music, normal/gifted combined | 4 | 4 |
| Gifted Shy | 1 | 1 |
| Gifted Basic/Bumble/Cool/Looker/Commander/Bucko/Bubble, one each | 7 | 7 |
| Gifted Diamond, including its baseline single | 4 | 3 |
| Tabby/Gummy/Vicious/Festive/Puppy, one each | 5 | 5 |
| Bear | 0 | 1 |
| Tadpole, normal/gifted combined | 10 | 10 |
| Buoyant, normal/gifted combined | 15 | 15 |
| **Total at50 slots** | **50** | **50** |

Prefer gifted copies within each total quota. An extra gifted Baby/Music can replace a normal force; it does not create a fifth permanent slot. Only one gifted Bubble is forced. One gifted Frosty is a temporary safe replacement slot, not another forced cell. Other Events (such as Photon/Cobalt) and other Mythics are explicitly safe in blue/final; Bear is the protected exception when present. Existing Bear is never bought by this rule.

The core requires47 cells without Bear or48 with Bear. Additional gifted Diamond goals use the remaining unlocked capacity, reaching the table above at50. A46-slot hive with Bear still needs two more slots to fit the whole core, but must not calculate66. Safe replacements may progress while growth/funding follows existing priorities.

Legacy pure planner fixtures without `ctx.layout50` exercise retained compatibility/Star-preparation rules. The new-profile suite explicitly opts in, runs the actual runtime context, checks50-cell math and validates task/receipt/protection boundaries. Production `Config.Layout50` defaults true.

## Build, test, deploy and publish

Run from the repository root in PowerShell:

```powershell
./build_full_hive.ps1
./tools/test_offline.ps1 -LuauPath 'C:\path\to\luau.exe'
./validate_arceus_bundle.ps1
./tools/test_connected_client.ps1 -ClientId ACCOUNT -TestFilePath "$env:TEMP/feather-regression.luau"
```

The offline runner uses the official Luau CLI. The connected runner command above **generates a fixture only**. Execute that exact fixture using the intended live client's `execute-file`, then verify `FullHiveRegressionResult.allPassed` and the affected check counts. Give final candidate fixtures unique markers when earlier drafts have the same application version, so stale passing results cannot masquerade as final verification.

Application changes:

1. Diagnose from current evidence and relevant game/source scripts. Bump `SCRIPT_VERSION`, rebuild and run relevant regressions. Do not change immutable releases.
2. Rediscover ALL connected accounts/sessions except QuackTest02 for every application change,including distinct verified sessions of one account. Verify account/place/job/executor and stop/pause state,inspect both pending flags and uncertainty. Historical account-specific scopes are superseded by this all-account deployment rule. Compile/download the exact new payload before stopping anything.
3. Use the existing loader/restart helper to stop cleanly, wait for `FullHiveRunning=false`, preserve task/admission/settings and execute the new bundle once. Do not manually pre-set Stop: the helper preserves human pauses and could interpret that as one. Do not replay a scheduled bundle merely because its completion is delayed.
4. Verify NEW StartedAt,matching runtime/report/UI version,post-start running/error state,request flags,actual Atlas control and affected live path where feasible for EACH eligible connected target. Preserve intentional stop/pause;leave unresolved receipts blocking and report any disconnected/unreachable/blocked targets explicitly. A scheduled execution is not proof of a completed update. Preserve honest limitations when natural triggers have not happened.
5. Record hashes (raw generated bytes and normalized LF payload when different), actual accounts, executor/job, StartedAt, test results and observed behavior in FULL_HIVE_TEST_LOG.md and full_hive_deployment.json.
6. Fetch first, preserve unrelated work, then `git add` explicit completed files, `git commit`, `git push origin main`. Verify the remote branch contains the commit. Never force-push. Keep the local commit and report an actual push failure.

Documentation-only updates do not require version bumps, game spending or live re-execution. A healthy unchanged application should stay running.

Historical application deployment summary: **v1.8.145** (see the top of this README and deployment JSON for the current release). Runtime/report/UI and NEW StartedAt verified on **SpidermanXD56,xd_Glen09 and QuackTest03** in their current sessions. Altear1/5/06 were not connected during142 rollout;their last verified141 observations remain historical. QuackTest02 excluded. See latest log/deployment JSON for exact jobs,tests,hashes,limitations and observations.

## One-time hive landing verification

For an explicitly authorized no-spend movement check,queue `getgenv().FullHiveLandingCheck={State="requested",Owner=game.Players.LocalPlayer.UserId,Job=game.JobId}` on the verified client. The main loop handles it serially;do not call movement closures concurrently or clear pending/uncertain flags. It waits behind unresolved work,does not run while paused/stopped/dry-run or on anotherjob,and reports passed/failed plus held/after-releaseY,Actions andRoyalJellyUsed. Inspect the existing request before queueing;never replay a requested/running check merely because MCP readback is delayed. This diagnostic does not spend eggs/jelly or change hive targets.142Spiderman livecheckpassed with zeroitemactions and Atlas resumed.

### Fixed Gold Egg and Star Jelly pickups (v1.8.192)
`gated_treasure_pickup.luau` runs in the serialized progression worker. It selects real visible parts inside verified fixed-spawn neighborhoods and uses the existing AlignPosition/noclip pickup movement. Gold Cave requires the actual 15 Bee Gate; the Blender and inner-room Star Jellies require their actual badge gates; Dapper and Petal passage use their own actual gate requirements. Gummy Lair also requires the supplied Atlas source's Goo rank2 prerequisite. Unknown, missing, or unmet entry checks wait without travel. No rejoin or token-setting changes occur.
Per-location account/job receipts retain baselines and failed-attempt history. Verification requires the specific location's collected visual plus an inventory gain and new server treasure record, preventing a different Star Jelly pickup from confirming an earlier failed trip. A still-visible, uncollected passive pickup may retry after30 seconds and fresh access checks; pending/uncertain item requests remain blocking and are never replayed. Tests are in `tests/test_gated_treasure_pickup.luau` and the connected suite.


## v1.8.266 — funded Lion exception and Blender access
Missing gifted Lion no longer blocks post-Star SSA discovery when unreserved held Star Treats and whole 1,000-ticket purchases cover the entire gap to 40, with enough missing Mythic types available. Other prerequisites and durable restoration remain mandatory. Q5 verified discovery priority 1 and a funded Buoyant Star Treat plan; completion is not inferred from that plan.

QuackService4 was traveling to Blender for Glitter with the native 15 Bee Gate returning false (25 unlocked slots do not prove 15 occupied bees). Locked Blender recipes are excluded from preparation and the movement boundary checks the native gate again. Live v266 deferred these recipes and selected Hiking Boots instead. Offline suite: 10,983 checks.

## v1.8.271 — Feather planter and nectar management

Feather now owns guide-order planter purchases, fully-grown wax farming and adaptive nectar maintenance. Use **Controls → Planter & Nectar Manager**; current targets and active planters appear in Progression. Atlas Auto Planters yields while Feather owns the job. Existing purchase gates, reserves, movement checks and receipts remain authoritative. See [the planter manager documentation](PLANTER_NECTAR.md) for exact targets, harvest timing and live-test limits.


### v1.8.283 planter age continuity

Nectar-maintenance ages are now checkpointed per account and restored against native planter identity/growth after rejoining, including same-server rejoins where actor IDs change. Offline time is excluded. Newly inherited planters with no previous checkpoint accumulate a conservative observed age; unknown past hours are not fabricated. Material farming still requires 100% growth, and confirmed harvests retain reward-token collection. See [PLANTER_NECTAR.md](PLANTER_NECTAR.md).


### v1.8.284 Mother Bear feeding and Atlas nectar timing

Active Mother Bear ordinary-food objectives (Treat, Strawberry, Blueberry, SunflowerSeed, Pineapple) are assisted using available owned stock after gear reservations. Feather travels to the hive and rechecks proximity, quest instance/remaining progress, food and exact bee identity before one bounded feed; actual inventory/bee/quest progress must prove the receipt. No special-food/egg feeding or extra food purchases are added. Unknown outcomes never replay. Yzzz Treat Tutorial was live-verified0/1->1/1 with one Treat at the hive.

Nectar maintenance now also uses Atlas's native growth-fraction × base-duration clock. Saved observation ages remain conservative history and no longer block inherited high-growth planters. Material farming still waits100%; see [PLANTER_NECTAR.md](PLANTER_NECTAR.md).


### v1.8.285 Event acquisition preference

Assist automatically obtains Tabby, Festive and Vicious. Puppy and Gummy acquisition is disabled, including claiming/buying, Gummy funding and owned-egg hatching. Existing copies remain protected and may still be gifted by the existing workflow. Missing excluded Events create no mandatory hive goal or reserved cell; spare final-layout cells use the existing gifted-Diamond filler policy. Cobalt's no-buy/no-gift rule and independent owned-egg exception remain unchanged.

Current v1.8.286: Plastic first prepares one Caustic Wax in Rose Field at full growth, independently of Red Clay purchase eligibility. Verified owned wax is checkpointed, then Plastic resumes nectar work. Event protection is limited to Vicious, Bear, Festive, Tabby, Gummy and Cobalt (normal/gifted); Cobalt acquisition is enabled, automatic Cobalt gifting stays disabled. Gummy/Puppy are not automatically acquired.

Guide-only reward priority (v1.8.287): Plastic/Rose first Caustic, Red Clay/Pumpkin needed Soft/Hard Wax, Blue Clay+Clover and Red Clay+Clover needed Caustic. Reads the next guide planter recipe before purchase eligibility, preserving actual buy gates. Caustic routes respect Atlas-source independent monthly harvest timers; collected stock is never inferred from a cooldown. Stops extending rewards after the four guide planters are owned; then nectar maintenance resumes.

Current Event rules (v1.8.288): auto-obtain Tabby, Festive, Cobalt, Vicious; add Puppy at43+ occupied bees. Protection normal/gifted is Vicious/Bear/Festive/Tabby/Cobalt only. Gifting without Bear: Tabby > Vicious > Festive > Cobalt > Puppy; with Bear: Bear > Tabby > Vicious > Festive > Cobalt > Puppy. Already gifted copies are skipped. Gummy is excluded. Puppy remains giftable but unprotected per the separate keep list. Earlier no-Cobalt-gift/no-Puppy-acquisition instructions are superseded.

Current v1.8.289: Puppy joins protected normal/gifted Events. Exact list: Vicious, Bear, Festive, Tabby, Cobalt, Puppy. Gifting orders and Puppy43+ occupied acquisition threshold stay as v288. Current connected QuackService accounts are configured with Feather Movement mode Walk, saved independently of Atlas movement.

Current v1.8.290 / loader1.4.0 runs Atlas and Feather without custom windows, buttons, notifications or dashboards. Atlas native control setters are registered in memory; Feather automatic conditions, spender checks, native farming and its token-data bridge use these bindings. Movement uses game-speed walking/cannon/admitted jump routes; movement tweens, force-position motion, WalkSpeed overrides and dependent fast-tween features are removed from production. Legacy movement/speed preferences cannot enable them. The original deobfuscated Atlas artifact is reference/build input only; current loader downloads artifacts/atlas_headless.lua, never that original. Production does not auto-rejoin.
Headless Feather control: getgenv().FullHiveHeadlessControls.Pause(true/false), or .Stop() for normal serialized shutdown. Status remains in FullHiveReport; no GUI is created. A pre-headless Atlas must complete its own cleanup before switching; the loader refuses to stack another Atlas over it.

Atlas base config (v1.8.291 / loader1.4.1): supplied Test.txt is stored in atlas_base_config.json and baked into production Atlas. It overlays native schema defaults before saved-account presets. Existing presets and Feather automatic condition rules still take priority. Exactly8 obsolete movement/fast-tween fields were omitted; all other supplied values match the file. There are no character movement tween/WalkSpeed override implementations or selectable Tween combat methods in production.


Feather web dashboard (v1.8.292): see [dashboard/README.md](dashboard/README.md). It is linked to the full headless runtime through feather_dashboard.luau, not a replacement mini-assist. Latest human key-only login supersedes the supplied UI kit's OAuth requirement. Dashboard master and ingestion keys remain private in ignored local files and account-specific executor config; no keys ship in the bundle. Production Atlas no longer contains the destructive decorations callback that removed fences/barriers/hive supports, and the embedded Star walker no longer disables nearby fence collisions. Normal collision-aware walking and gates remain.

Dashboard live release verification: [dashboard/VERIFICATION.md](dashboard/VERIFICATION.md). Final current sessions all verified v1.8.293 with connected telemetry; loader1.4.3. Private workspace key is stored locally only; use the key login at the local dashboard.
