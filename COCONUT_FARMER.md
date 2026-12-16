# Standalone Coconut Farmer

Execute the separate source:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/coconut_farmer.luau"))()
```

The UI starts stopped. **Run farmer** starts travel, sprout breaking, selective collection and automatic Blender trips. **Plant Sprouts** independently controls Magic Bean use. Turning planting off leaves the rest of the farmer active. Drag the title to move the window; × stops an active job, then a second click unloads after cleanup.

Only Tropical Drink and Coconut tokens are targeted, in that order. Other tokens may still be picked up incidentally when walking over them. The worker uses Atlas token data when visuals are hidden and visible Collectibles when present. Collection uses walking at 90; travel uses AlignPosition with a linear tween capped at 40 and noclip during transit. Collision and humanoid state are restored before arrival constraints are removed.

At 500 Coconuts, with at least 100 Oil and 100 Enzymes and a free Blender, the worker travels to the actual Blender platform and rechecks ingredients before placing exactly 50 Tropical Drinks. It returns to Coconut Field while the order runs. It collects completed Tropical Drink orders at the Blender; it never cancels an unfinished or unrelated order. At full Coconut storage with insufficient ingredients or a busy Blender, Coconut targeting pauses and Tropical Drink collection continues. No supplies or tickets are bought.

The actual 35 Bee Gate and Coconut Crab cooldown must be clear. Planting happens only during daylight and through the native Magic Bean cooldown. Breaking existing sprouts and collection can continue at night with planting off or unavailable. There is no Canister gear, 100-drink admission, or progression-queue requirement in this standalone farmer.

If Feather is running, the worker requests its normal pause and waits for cleanup before taking Atlas's Stop Everything control. Stopping restores Atlas's previous state and the Feather pause state it owned. Manual preexisting pauses remain paused. An uncertain bean or Blender request is retained and never replayed; the worker keeps automation paused until that request is reviewed. Reexecution cannot erase a pending request or receipt.

The script requires executor support for native module access, UI callbacks (`getconnections` and readable upvalues) and runtime GUI parenting. Hidden token data is discovered through `filtergc` when supported; unknown or ambiguous controls stop safely. No rejoin or map-entry bypass is used.

Validation: official Luau compilation; 17 source-function tests for selective token priorities, exact batches, ingredient revalidation, busy/unfinished orders, completed collection and uncertain receipts. Native recipe and UI were checked through Roblox MCP on Alan and Uggy. Live movement/cleanup evidence is recorded in `FULL_HIVE_TEST_LOG.md`. A natural 50-drink craft requires real 500/100/100 stock and has not been inferred from offline tests.

