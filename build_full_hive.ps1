param([string]$PolicyPath,[string]$RuntimePath,[string]$OutputPath)
$ErrorActionPreference = 'Stop'
if (($PolicyPath -or $RuntimePath) -and -not $OutputPath) {
    throw 'An explicit OutputPath is required with candidate source overrides'
}
Push-Location $PSScriptRoot
try {
    # Windows PowerShell otherwise reads BOM-less UTF-8 as the local ANSI code page.
    # Keep this preference local to the build, including all embedded Luau sources.
    $PSDefaultParameterValues = $PSDefaultParameterValues.Clone()
    $PSDefaultParameterValues['Get-Content:Encoding'] = 'UTF8'
    if (-not $PolicyPath) { $PolicyPath=Join-Path $PSScriptRoot 'full_hive_policy.luau' }
    if (-not $RuntimePath) { $RuntimePath=Join-Path $PSScriptRoot 'full_hive_runtime.luau' }
    $policy = Get-Content -LiteralPath $PolicyPath -Raw
    $runtime = Get-Content -LiteralPath $RuntimePath -Raw
    $packageReadSource=Get-Content -LiteralPath package_read_compat.luau -Raw
    $gummyEntrySource=Get-Content -LiteralPath gummy_entry.luau -Raw
    $hiveLevelSource=Get-Content -LiteralPath hive_level_policy.luau -Raw
    $restartSource = Get-Content -LiteralPath feather_restart.luau -Raw
    $routeDashboard = Get-Content -LiteralPath route_dashboard.luau -Raw
    $hiveView = Get-Content -LiteralPath hive_view_ui.luau -Raw
    $theme = Get-Content -LiteralPath feather_theme.luau -Raw
    $progressionPolicy = Get-Content -LiteralPath progression_policy.luau -Raw
    $progressionFacts = Get-Content -LiteralPath progression_facts.luau -Raw
    $progressionFunds = Get-Content -LiteralPath progression_funds.luau -Raw
    $progressionHatchReceipt = Get-Content -LiteralPath progression_hatch_receipt.luau -Raw
    $progressionBlenderReceipt = Get-Content -LiteralPath progression_blender_receipt.luau -Raw
    $progressionRuntime = Get-Content -LiteralPath progression_runtime.luau -Raw
    $amuletPolicy = Get-Content -LiteralPath amulet_policy.luau -Raw
    $amuletPopup = Get-Content -LiteralPath amulet_popup.luau -Raw
    $amuletReconcile = Get-Content -LiteralPath amulet_reconcile.luau -Raw
    $questPolicy = Get-Content -LiteralPath quest_assist_policy.luau -Raw
    $questFeeding = Get-Content -LiteralPath quest_feeding.luau -Raw
    $backgroundRuntime = Get-Content -LiteralPath background_runtime.luau -Raw
    $atlasConditionPolicy=Get-Content -LiteralPath atlas_condition_policy.luau -Raw
    $atlasConditionRuntime=Get-Content -LiteralPath atlas_condition_runtime.luau -Raw
    $atlasActionMaintenance=Get-Content -LiteralPath atlas_action_maintenance.luau -Raw
    $nativeAtlas=Get-Content -LiteralPath artifacts/atlas_startup_yield.lua -Raw
    $nativeGummy=[regex]::Match($nativeAtlas,'handlers\["Glue Dispenser"\] = (function\(target\).*?\r?\n\tend)\r?\n\r?\n\thandlers.MultiJump',[Text.RegularExpressions.RegexOptions]::Singleline)
    if(-not $nativeGummy.Success){throw 'Native Gummy handler missing'}
    $materialFarm = Get-Content -LiteralPath material_farm.luau -Raw
    $settingsSource = Get-Content -LiteralPath feather_settings.luau -Raw
    $nativeFpsSource=Get-Content -LiteralPath feather_native_fps.luau -Raw
    $fpsSource=Get-Content -LiteralPath feather_fps.luau -Raw
    $infoSource=Get-Content -LiteralPath feather_info.luau -Raw
    $tokenVisibilitySource = Get-Content -LiteralPath feather_token_visibility.luau -Raw
    $diamondPickupSource = Get-Content -LiteralPath diamond_pickup.luau -Raw
    $gatedPickupSource = Get-Content -LiteralPath gated_treasure_pickup.luau -Raw
    $mythicSource = Get-Content -LiteralPath mythic_discovery.luau -Raw
    $atlasCallbackValues = Get-Content -LiteralPath atlas_callback_values.luau -Raw
    $atlasV12Control = Get-Content -LiteralPath atlas_v12_control.luau -Raw
    $atlasV12Tokens = Get-Content -LiteralPath atlas_v12_tokens.luau -Raw
    $autoJellyController = Get-Content -LiteralPath auto_jelly_controller.luau -Raw
    $autoJellyNative = Get-Content -LiteralPath auto_jelly_native.luau -Raw
    $atlasProgressionControl = Get-Content -LiteralPath atlas_progression_control.luau -Raw
    $atlasSwitchControl = Get-Content -LiteralPath atlas_switch_control.luau -Raw
    $coconutSupply = Get-Content -LiteralPath coconut_supply.luau -Raw
    $coconutRuntime = Get-Content -LiteralPath coconut_supply_runtime.luau -Raw
    $dashboardSource = Get-Content -LiteralPath feather_dashboard.luau -Raw
    $versionMatch = [regex]::Match($runtime, 'local SCRIPT_VERSION = "(\d+\.\d+\.\d+)"')
    if (-not $versionMatch.Success) { throw 'Runtime SCRIPT_VERSION must use major.minor.patch' }
    $version = $versionMatch.Groups[1].Value
    $star = Get-Content -LiteralPath auto_use_star_egg.luau -Raw
    # The standalone helper and its inlined copy must share readiness semantics.
    $progress = (Get-Content -LiteralPath star_progress.luau -Raw).Replace("`r`n", "`n").Trim()
    $inlineProgress = [regex]::Matches($star.Replace("`r`n", "`n"), 'local StarProgress = \(function\(\)\n(.*?)\nend\)\(\)', [Text.RegularExpressions.RegexOptions]::Singleline)
    if ($inlineProgress.Count -ne 1 -or $inlineProgress[0].Groups[1].Value.Trim() -cne $progress) {
        throw 'Embedded StarProgress must match star_progress.luau before building'
    }
    # Apply host integration only when every reviewed hook has exactly one match.
    function Replace-StarHook([string]$Source, [string]$Needle, [string]$Replacement) {
        $hookCount = [regex]::Matches($Source, [regex]::Escape($Needle)).Count
        if ($hookCount -ne 1) { throw "Star integration hook must match once ($hookCount): $Needle" }
        return $Source.Replace($Needle, $Replacement)
    }
    $star = Replace-StarHook $star 'MaxStarEggs = 2,' 'MaxStarEggs = env.FullHiveStarBudget or 2,'
    $star = Replace-StarHook $star 'local function refill()' "local function refill()`n    if env.FullHiveRefill then return env.FullHiveRefill() end"
    $star = Replace-StarHook $star 'local function ensureJelly()' "local function ensureJelly()`n    if env.FullHiveRefill then stopped(); return env.FullHiveRefill() end"
    $star = Replace-StarHook $star 'assert(before > 0, "Item inventory empty")' ('assert(before > 0, "Item inventory empty")' + "`n    if item == ""RoyalJelly"" and env.FullHiveJellyReady then assert(env.FullHiveJellyReady(stats), ""Royal Jelly batch changed before spending"") end")
    $star = Replace-StarHook $star 'Cache:Set({"Eggs", item}, remaining)' ('Cache:Set({"Eggs", item}, remaining)' + "`n    if item == ""RoyalJelly"" and env.FullHiveJellySpent then env.FullHiveJellySpent(remaining) end")
    $star = Replace-StarHook $star 'local function useItem(target, item, phase)' "local function useItem(target, item, phase)`n    if env.FullHiveMove then env.FullHiveMove() end`n    if env.FullHiveNear then env.FullHiveNear() end"
    $star = Replace-StarHook $star 'local function walkToPart(part, directJump, allowBridge)' "local function walkToPart(part, directJump, allowBridge)`n    if env.FullHiveMove then return env.FullHiveMove(part) end"
    $star = Replace-StarHook $star 'local claimRemote = game.ReplicatedStorage:WaitForChild("Events", 15):WaitForChild("ClaimHive", 15)' ('assert(not env.FullHiveMove, "Feather requires an already claimed hive")' + "`n" + 'local claimRemote = game.ReplicatedStorage:WaitForChild("Events", 15):WaitForChild("ClaimHive", 15)')
    $star = Replace-StarHook $star 'local function stopped()' "local function stopped()`n    if env.FullHiveStop then env.AutoGiftedStarStop = true end"
    if ($star.Contains(']====]')) { throw 'Star source conflicts with long string delimiter' }
    $progressionSources = if ([version]$version -ge [version]'1.6.0') { "local createAtlasProgressionControl = (function()`n$atlasProgressionControl`nend)()`nlocal ProgressionPolicy = (function()`n$progressionPolicy`nend)()`nlocal createProgressionFacts = (function()`n$progressionFacts`nend)()`nlocal createProgression = (function()`n$progressionRuntime`nend)()`n" } else { '' }
    if ([version]$version -ge [version]'1.6.1') { $progressionSources="local ProgressionFunds = (function()`n$progressionFunds`nend)()`n"+$progressionSources }
    if ([version]$version -ge [version]'1.6.5') { $progressionSources="local ProgressionHatchReceipt = (function()`n$progressionHatchReceipt`nend)()`n"+$progressionSources }
    if ([version]$version -ge [version]'1.6.6') { $progressionSources="local ProgressionBlenderReceipt = (function()`n$progressionBlenderReceipt`nend)()`n"+$progressionSources }
    if ([version]$version -ge [version]'1.7.0') { $progressionSources="local AmuletPolicy = (function()`n$amuletPolicy`nend)()`nlocal QuestAssistPolicy = (function()`n$questPolicy`nend)()`nlocal createQuestFeed = (function()`n$questFeeding`nend)()`nlocal createBackground = (function()`n$backgroundRuntime`nend)()`n"+$progressionSources }
    $windSources = ''
    $corridorSource=Get-Content -LiteralPath walk_corridor.luau -Raw
    $progressionSources="local createWalkCorridor=(function()`n$corridorSource`nend)()`n"+$progressionSources
    $glideSource=Get-Content -LiteralPath walk_glide.luau -Raw
    $progressionSources="local createWalkGlide=(function()`n$glideSource`nend)()`n"+$progressionSources
    $shopGlideSource=Get-Content -LiteralPath feather_shop_glide.luau -Raw
    $progressionSources="local createFeatherShopGlide=(function()`n$shopGlideSource`nend)()`n"+$progressionSources
    $followSource=Get-Content -LiteralPath artifacts/atlas_walk_follow.luau -Raw
    $modelCheck="type(character.FindFirstChild)=='function'and character:FindFirstChild('Glider')~=nil"
    if(-not $followSource.Contains($modelCheck)){throw 'Native follower glider check changed'}
    $followSource=$followSource.Replace($modelCheck,'hasNativeGlider(character)')
    $progressionSources="local createAtlasWalkFollow=(function()`n$followSource`nend)()`n"+$progressionSources
    $gliderDetector=Get-Content -LiteralPath feather_native_glider.luau -Raw
    $progressionSources="local hasNativeGlider=(function()`n$gliderDetector`nend)()`n"+$progressionSources
    $walkData=Get-Content -LiteralPath feather_walk_data.luau -Raw
    $progressionSources="local createFeatherWalkData=(function()`n$walkData`nend)()`n"+$progressionSources
    $walkSource=Get-Content -LiteralPath feather_walk.luau -Raw
    $atlasPathSource=Get-Content -LiteralPath feather_atlas_path.luau -Raw
    $progressionSources="local createFeatherAtlasPath = (function()`n$atlasPathSource`nend)()`n"+$progressionSources
    $progressionSources="local createFeatherWalk = (function()`n$walkSource`nend)()`n"+$progressionSources
    $progressionSources="local AtlasConditionPolicy=(function()`n$atlasConditionPolicy`nend)()`nlocal createAtlasConditions=(function()`n$atlasConditionRuntime`nend)()`n"+$progressionSources
    $progressionSources="local createAtlasActions=(function()`n$atlasActionMaintenance`nend)()`nlocal nativeGummyFactory=function(distanceTo,goTo,waitForLanding,inventory,walkTo,gameApi,ReplicatedStorage,localPlayer,RunService,gameGui,getRootPart,getHumanoid,logger,disableJumpRequests)`nreturn $($nativeGummy.Groups[1].Value)`nend`n"+$progressionSources
    $progressionSources="local packageReadCompat = (function()`n$packageReadSource`nend)()`n"+$progressionSources
    $progressionSources="local createGummyEntry = (function()`n$gummyEntrySource`nend)()`n"+$progressionSources
    $progressionSources="local HiveLevelPolicy = (function()`n$hiveLevelSource`nend)()`n"+$progressionSources
    $progressionSources="local MaterialFarm = (function()`n$materialFarm`nend)()`n"+$progressionSources
    $progressionSources="local FeatherSettings = (function()`n$settingsSource`nend)()`n"+$progressionSources
    $progressionSources="local NativeFeatherFPS=(function()`n$nativeFpsSource`nend)()`n"+$progressionSources
    $progressionSources="local createFeatherFPS=(function()`n$fpsSource`nend)()`n"+$progressionSources
    $progressionSources="local createFeatherInfo=(function()`n$infoSource`nend)()`n"+$progressionSources
    $progressionSources="local FeatherTokenVisibility = (function()`n$tokenVisibilitySource`nend)()`n"+$progressionSources
    $progressionSources="local DiamondPickup = (function()`n$diamondPickupSource`nend)()`n"+$progressionSources
    $progressionSources="local GatedTreasurePickup = (function()`n$gatedPickupSource`nend)()`n"+$progressionSources
    $progressionSources="local MythicDiscovery = (function()`n$mythicSource`nend)()`n"+$progressionSources
    $progressionSources="local atlasCallbackValues = (function()`n$atlasCallbackValues`nend)()`n"+$progressionSources
    $progressionSources="local createAtlasV12Control = (function()`n$atlasV12Control`nend)()`n"+$progressionSources
    $progressionSources="local createAtlasV12Tokens = (function()`n$atlasV12Tokens`nend)()`n"+$progressionSources
    $progressionSources="local createAutoJellyController = (function()`n$autoJellyController`nend)()`n"+$progressionSources
    $progressionSources="local createAutoJellyNative = (function()`n$autoJellyNative`nend)()`n"+$progressionSources
    $progressionSources="local FeatherRestart = (function()`n$restartSource`nend)()`n"+$progressionSources
    $progressionSources="local createAtlasSwitchControl = (function()`n$atlasSwitchControl`nend)()`n"+$progressionSources
    $progressionSources="local AmuletPopup = (function()`n$amuletPopup`nend)()`n"+$progressionSources
    $progressionSources="local AmuletReconcile = (function()`n$amuletReconcile`nend)()`n"+$progressionSources
    $progressionSources="local CoconutSupply = (function()`n$coconutSupply`nend)()`nlocal createCoconutSupply = (function()`n$coconutRuntime`nend)()`n"+$progressionSources
    $progressionSources="local FeatherDashboard = (function()`n$dashboardSource`nend)()`n"+$progressionSources
    $visualSources="local FeatherTheme = (function()`n$theme`nend)()`nlocal createHiveView = (function()`n$hiveView`nend)()`n"
    $windSources = & "$PSScriptRoot/build_feather_windui.ps1"
    $windSources+="`nlocal createRouteDashboard = (function()`n$routeDashboard`nend)()`n"
    # Keep module bindings outside runtime's 200-local Luau register budget.
    $bundle = "-- Full Hive Assist for Atlas / Arceus X Android / Potassium. Generated by build_full_hive.ps1.`n-- Version: $version`nlocal Policy = (function()`n$policy`nend)()`nlocal StarState = (function()`n$progress`nend)()`nlocal StarEggSource = [====[`n$star`n]====]`n$visualSources$windSources$progressionSources`nreturn (function()`n$runtime`nend)()`n"
    if ($bundle.Length -lt 50000 -or -not $bundle.StartsWith('-- Full Hive Assist')) { throw "Generated bundle is incomplete ($($bundle.Length) chars)" }
    if (-not $hiveView.Contains([string][char]0x2605) -or -not $hiveView.Contains([string][char]0x2022)) {
        throw 'Hive view lost the UTF-8 gifted star or separator'
    }
    if (-not $OutputPath) { $OutputPath=Join-Path $PSScriptRoot 'core.luau' }
    $outputPath=[IO.Path]::GetFullPath($OutputPath)
    $tempPath = "$outputPath.tmp"
    [IO.File]::WriteAllText($tempPath, $bundle, [Text.UTF8Encoding]::new($false))
    if ((Get-Item -LiteralPath $tempPath).Length -lt 50000) { Remove-Item -LiteralPath $tempPath -Force; throw 'Temporary bundle write was truncated' }
    Move-Item -LiteralPath $tempPath -Destination $outputPath -Force
    if ((Get-Item -LiteralPath $outputPath).Length -lt 50000) { throw 'Final bundle write was truncated' }
} finally { Pop-Location }
