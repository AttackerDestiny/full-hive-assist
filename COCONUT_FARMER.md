# Standalone Coconut Farmer

Execute the separate source:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/coconut_farmer.luau"))()
```

The UI starts stopped. **Run farmer** starts travel, sprout breaking, selective collection and automatic Blender trips. **Plant Sprouts** independently controls Magic Bean use. Turning planting off leaves the rest of the farmer active. Drag the title to move the window; × stops an active job, then a second click unloads after cleanup.

Tokens are targeted in this order: Tropical Drink, Ticket, Coconut. Other tokens may still be picked up incidentally when walking over them. The worker uses Atlas token data when visuals are hidden and visible Collectibles when present. Collection uses walking at 90; travel uses AlignPosition with a linear tween capped at 40 and noclip during transit. Collision and humanoid state are restored before arrival constraints are removed.

Version 1.0.2 reads native `CollectibleEvent` spawn/collect/destroy messages. Remaining lifetime comes from the actual `SpawnTime + Dur - ServerTick`, matching the native animator. Existing visible-token timings are seeded only from the known animator Update token table. Within a token type, reachable tokens with earlier verified expiry are preferred; unknown lifetime stays unknown and falls back to distance. A stable target prevents nearest-token changes from reversing direction. A higher-priority token or meaningfully earlier expiry may interrupt; a same-type pickup already in reach finishes first. The worker rejects expired, collected, vertically unreachable or too-soon-to-reach targets, merges visible/hidden duplicates and avoids revisiting reached hidden entries. It samples candidates every 250ms, throttles MoveTo commands and temporarily skips targets that make no progress. `Reached` telemetry describes a pickup attempt, not proof of an inventory reward.

Version 1.0.3 runs collection on an independent Heartbeat pulse, using the native local inventory cache. It does not wait for the coordinator's inventory checks or bean confirmation. Reaching a token immediately hands off to another target without a fixed stop/dwell; up to four close targets can be processed in one pulse to keep frame work bounded. New spawn events accelerate candidate refresh. Travel and Blender commands suspend field collection, and cleanup disconnects it before restoring Atlas. Actual pickup speed still depends on game updates and frame rate.

At 500 Coconuts, with at least 100 Oil and 100 Enzymes and a free Blender, the worker travels to the actual Blender platform and rechecks ingredients before placing exactly 50 Tropical Drinks. It returns to Coconut Field while the order runs. It collects completed orders at the Blender, including another recipe that has finished, so the machine can accept the 50-drink batch. It never cancels an unfinished order. At full Coconut storage with insufficient ingredients or a busy Blender, Coconut targeting pauses and Drink/Ticket collection continues. Status names the busy recipe/count or the missing Oil/Enzymes. No supplies or tickets are bought. Run must be enabled; 500 Coconuts alone cannot place a second order into an occupied Blender.

The actual 35 Bee Gate and Coconut Crab cooldown must be clear. Planting happens only during daylight and through the native Magic Bean cooldown. Breaking existing sprouts and collection can continue at night with planting off or unavailable. There is no Canister gear, 100-drink admission, or progression-queue requirement in this standalone farmer.

If Feather is running, the worker requests its normal pause and waits for cleanup before taking Atlas's Stop Everything control. Stopping restores Atlas's previous state and the Feather pause state it owned. Manual preexisting pauses remain paused. An uncertain bean or Blender request is retained and never replayed; the worker keeps automation paused until that request is reviewed. Reexecution cannot erase a pending request or receipt.

The script requires executor support for native module access, UI callbacks (`getconnections` and readable upvalues) and runtime GUI parenting. Hidden token data is discovered through `filtergc` when supported; unknown or ambiguous controls stop safely. No rejoin or map-entry bypass is used.

Validation: official Luau compilation; 43 source-function tests for priorities, crowded target stability, expiry selection, duplicate/stale data, continuous bounded handoff, UI permissions, exact batches, ingredient revalidation, finished-other-order collection and uncertain receipts. Native recipe and UI were checked through Roblox MCP on Alan and Uggy. Live movement/cleanup evidence is recorded in `FULL_HIVE_TEST_LOG.md`. A natural 50-drink craft requires real 500/100/100 stock and has not been inferred from offline tests.

