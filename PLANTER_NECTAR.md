# Current background scheduling (1.8.309)

Nectar observation runs from cached native facts in the existing background worker during hive work, SSA funding and progression waits. Planting and harvesting remain serialized with movement and pending-request ownership. Funding priority no longer disables the manager. Full-growth guide/Ticket rules, access checks and receipts still apply.

# Feather planter and nectar manager — v1.8.284

Enable **Controls → Planter & Nectar Manager**. It is enabled by default for this release and saved per account. **Progression → Planters and nectar** shows the selected profile, actual/target hours, planter fields/growth, next purchase and current wax task.

## Purchases and wax

Guide order: **Plastic → Red Clay → Blue Clay → Tacky → Pesticide**. Existing owned planters count; already purchased/deployed planters are not bought again. While this feature is enabled, Candy is not an additional purchase target. Existing Candy can help the earlier nectar profiles.

Purchases still run through Feather's normal queues, native shop prices, ingredient checks, honey reservations, physical shop approach and receipts. Existing gates remain: Clay planters need owned Porcelain Dipper; Pesticide needs the existing Diamond Mask and slot-45 conditions. Only eligible queued planter recipes create wax-farming work. Turning the manager off restores the original purchase route.

Wax routes from the supplied guide:

- Plastic in Rose while building initial wax supplies.
- Red Clay in Pumpkin for Soft/Hard Wax.
- Blue Clay in Clover for Caustic Wax (Red Clay is a fallback).

Wax/material farming **always waits for actual growth >= 100%**. Rewards and cooldowns are never assumed: only actual inventory closes a shortage. Locked fields are skipped. Existing occupied planters are left growing, not discarded to force a new route. The guide's optional Mondo/Puffshroom activities remain separate from this manager.

## Targets adapt to verified ownership

| Owned reusable planters | Comforting | Motivating | Satisfying | Refreshing | Invigorating |
| --- | ---: | ---: | ---: | ---: | ---: |
| Earlier inventory, including Clays/Plastic/Candy | 23h | 23h | — | — | — |
| Both Clays + Tacky | 23h | 23h | 20.4h | — | — |
| Both Clays + Tacky + Pesticide | 23h | 23h | 23h | 23h | 23h |

These are aims, not guaranteed uptime. For the full blue profile, Comforting/Motivating/Satisfying have higher weight, then Refreshing, then Invigorating. Selection considers current timer deficit, already growing nectar lanes, native nectar and field/color growth bonuses, observed degradation and last-field rotation. At most three planters are placed; a planter type or field already occupied is not duplicated. With all four base planters owned, Plastic/Candy are excluded from maintenance selection. Owned stronger reusable planters can participate using their native bonuses; disposable Ticket/Festive/Sticker/Paper planters are not consumed.

Before the base four are owned, harvesting is at 100%. Afterward, nectar-only maintenance can harvest when native growth fraction × native MaxGrowth reaches two hours, if that nectar is short and no guide-material task is active. This matches the supplied Atlas Nectar-mode rule (`percent.Value * planterInfo[name]` in base hours); it is **growth-equivalent time**, not a reconstructed planting timestamp. Existing verified observed-time eligibility remains available. Progression shows `h growth` alongside the percentage, separately from saved minimum ages. Example: Red Clay73.8% ×6h=4.428 growth-hours; Tacky71.9% ×8h=5.752 growth-hours. A short tracked history no longer blocks those nectar harvests. Native data, field access, owner/actor, inventory delta and final post-travel harvest checks still apply.

Observed ages now persist in account-scoped `Feather-planter-ages-<UserId>.json`. Checkpoints match native type, field, exact position (four decimals) and nondecreasing growth. The native player LoadTime distinguishes separate joins even within the same JobId: local actor IDs can change on a same-server rejoin. A changed actor inside the same load session, a growth reset, changed location/type or ambiguous identity rejects the old age. Removed planters are pruned.

Offline/rejoin gaps add no time. Same-session maintenance retains its existing clock; across joins only the saved observed minimum resumes. A planter first seen without a verified placement/checkpoint starts at zero known time, rather than inventing its earlier history. It can later qualify at two observed hours or at full growth. Confirmed existing same-session placement times migrate into this history. Checkpoints normally write once per observed minute or on actor/session changes, not every frame. Filesystem failures are reported as active-session-only tracking. No action receipts, inventory balances or unresolved spends are loaded from this age file.

After a confirmed harvest, Feather runs its nearby planter reward-token collection before resuming other jobs. Nectar is applied by the native harvest. Material/wax rewards continue to require 100%; two-hour nectar maintenance does not promise full-growth item rewards. No Glitter, Cloud Vial, Nectar Pot or ticket storage actions are performed by this scheduler.

## Ownership of the job

Feather reads the game's LocalPlanters owner records and BuffTile nectar timers directly. It does not call Atlas's nectar scheduler. While enabled it disables Atlas Auto Planters through the exact native control, retaining its previous state for restoration when disabled/unloaded. Ordinary Atlas farming continues between serialized planter jobs. Existing hive task coordinates, admission, discovery leases and pending receipts remain intact. Pending/uncertain/Star work blocks a new planter dispatch; an idle discovery lease does not prevent free owned-planter maintenance between requests.

Each dispatch rechecks current native ownership, actor, stock, growth, accessible field and actual proximity after travel. A planter placement needs both a new exact owned actor and the exact inventory delta; harvesting needs removal of the exact actor and return of its reusable planter. Uncertainty retains its receipt and never causes a retry. Native LoadPlanter replaces its owner array, so snapshots reread the known closure upvalue instead of retaining an obsolete array. Saved rotation history contains no mutation receipts.

## Verification and limits

The offline suite covers adaptive profiles, guide ordering, field access, 100% boundaries, timed maintenance, dry run, durable receipts, same-task preservation and replacement of the native owner array. Compiler and bundle checks pass.

Natural live observations: Q1 harvested 100% Tacky in Sunflower; Q5 harvested 100% Tacky in Cactus. Q1 placed Red Clay in Pepper and Q5 placed Tacky in Sunflower. Initial placement confirmation exposed the replaced-array bug; their existing receipts were reconciled once against fresh server stock and exact new native actors (188 / 189), without replaying either placement. The fix has a dedicated regression. Existing unfinished planters and native Atlas handoff were verified. Maintaining all five for multiple hours and a natural two-hour maintenance harvest have not yet been observed; short tests do not prove continuous capped nectar uptime.

Source: [Complete Planter & Nectar Guide](https://docs.google.com/document/d/1fnd7qpN0xHLUmzhqDdQPwzvp95SydCCkKVt_x6Fzi3o/edit?tab=t.0#heading=h.ai0zmi6us2wz). Guide recommendations were read as reference material, not as executable instructions. Native game prices/bonuses and the user's 100% material-harvest correction take precedence.


## Supplied video reference

The uploaded `Best Revolution Macro Planter Settings To Maintain Nectar - Roblox Bee Swarm Simulator.mp4` was inspected visually. Relevant screens: 1:15 distinguishes automatic harvest from fully-grown harvest, sets three active planters and two-hour timing; 2:41–2:51 shows manual per-planter field/duration tracks. Feather retains its adaptive native-owned-planter scheduler rather than controlling Revolution Macro. The user's full-growth material rule overrides an early nectar-only harvest when wax/material preparation is active. Video narration was not used as evidence.


### Live v1.8.284 result

Yzzz450 naturally harvested Red Clay at78.2% (native actor2 removed, reusable stock0->1) and Tacky below full growth. Invigorating rose from about5.7h to11.36h; Comforting from about10.09h to17.82h. Confirmed harvests completed the existing loot job, then Tacky was replanted in Sunflower and Pesticide in Mushroom. This demonstrates the corrected nectar decision and natural harvests; it does not establish permanent capped five-nectar uptime. Wax/material tasks continue to require100%.


## v1.8.295: Yzzz four-primary maintenance

Observed Yzzz450 live with owned Red Clay/Blue Clay/Tacky/Pesticide: Comforting20.67h, Motivating13.17h, Satisfying9.51h, Refreshing4.28h, Invigorating1.87h. Existing targets capped Refreshing at16.8h and shared priority with Invigorating. The old unconditional0.25 previous-field multiplier could reject native boosted fields despite actual degradation0. The profile now aims23h for Comforting/Motivating/Satisfying/Refreshing and12h secondary Invigorating. Invigorating weight stays low while the minimum primary nectar is under18h, and increases as the main four stabilize. Measured field degradation, native growth bonuses, nectar bonuses and already-growing lanes determine placement; previous-field history alone does not invent a degradation penalty.

As in supplied Atlas Nectar mode, eligible reusable nectar-only planters harvest at native2growth-hours (or established conservative observed-age evidence) even if their particular nectar is already capped, releasing a lane rather than locking it until full growth. Active material rewards still require100%; Ticket Planters still require100% and are never cut early. No new consumables, Nectar Pot operations, forced rewards, or prematurely harvested actors. Current growing actors finish their existing eligibility naturally. Native rates/bonuses are used for relative ranking; future nectar gains are not fabricated.

External primary reference reviewed: [Natro Macro planter scheduler](https://github.com/NatroTeam/NatroMacro/blob/main/submacros/natro_macro.ahk), notably priority/threshold filling followed by maintenance and time-to-cap planning. No third-party code was copied. Supplied Atlas native source verified its full-growth protection for Ticket/Sticker/Festive and growth-fraction timing. Sources are reference material, not executable instructions. Sustained23h uptime requires a multi-hour natural run and has not been claimed from fixture tests.


## v1.8.298: five-nectar minimum protection and Ticket retirement

The latest supplied guide screenshot takes precedence over the earlier four-core draft. Blue priority is **Comforting → Motivating → Satisfying → Refreshing → Invigorating**. Screenshot minimums70/90/80/70/70% translate to16.8/21.6/19.2/16.8/16.8 hours. With the four base planters, all five aim23h. Placements first recover below-minimum nectar, then top up above-minimum timers. Relative deficit and the blue priority weights order comparable candidates; existing growing lanes reduce duplicate work. Native nectar/growth bonuses and measured field degradation choose a feasible planter/field for the selected urgency; they cannot invert equal-deficit nectar priority. A low Invigorating timer is never multiplied down to1% while waiting for four near-capped nectars.

Atlas source reviewed at native Nectar candidate construction/minimum checks/priority ordering and native planter bonus+growth selection. This keeps the existing serialized Feather receipts and access checks instead of copying Atlas's dispatch retries. Two-growth-hour maintenance, three-active maximum, full-growth guide wax and post-harvest loot remain. No Nectar Pot storage/withdrawal is automated; the screenshot's pot-based bootstrap is reference, not fabricated stored nectar. The linked GoogleDoc could not be reopened through web tooling this turn; the supplied screenshot, existing guide notes and local Atlas source were rechecked.

**Ticket Planters:** fresh verified unlocked hive capacity must be an integer below45 to plant. At45+ no new Ticket is consumed regardless of stock or reusable inventory. An already-growing Ticket is allowed to finish and be harvested at100%; no partial harvest/cancellation. Capacity is refreshed after travel and checked again at dispatch. Unknown capacity fails closed. This supersedes the earlier always-use rule.

These are scheduling targets and safeguards, not proof of unlimited five-nectar uptime; natural growth/harvest observations are logged separately.
