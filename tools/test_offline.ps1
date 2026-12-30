param(
    [string]$LuauPath = $env:LUAU_PATH,
    [ValidateSet('test_full_hive_policy.luau','test_character_recovery.luau','test_collector_recovery.luau','test_jelly_batch.luau','test_star_jelly.luau','tests/test_star_preflight_offline.luau','tests/test_final_occupancy_offline.luau','tests/test_star_progress_offline.luau','tests/test_connected_review_offline.luau','tests/test_failsafe_only_recovery.luau','tests/test_final_baby_quota.luau','tests/test_auto_progression.luau','tests/test_progression_facts.luau','tests/test_progression_funds.luau','tests/test_progression_hatch_receipt.luau','tests/test_progression_blender_receipt.luau','tests/test_amulet_policy.luau','tests/test_quest_assist_policy.luau','tests/test_auto_jelly_controller.luau')]
    [string[]]$Suites = @('test_full_hive_policy.luau','test_character_recovery.luau','test_collector_recovery.luau','test_jelly_batch.luau','test_star_jelly.luau','tests/test_star_preflight_offline.luau','tests/test_final_occupancy_offline.luau','tests/test_star_progress_offline.luau','tests/test_connected_review_offline.luau','tests/test_failsafe_only_recovery.luau','tests/test_final_baby_quota.luau','tests/test_auto_progression.luau','tests/test_progression_facts.luau','tests/test_progression_funds.luau','tests/test_progression_hatch_receipt.luau','tests/test_progression_blender_receipt.luau','tests/test_amulet_policy.luau','tests/test_quest_assist_policy.luau','tests/test_auto_jelly_controller.luau')
)
$ErrorActionPreference='Stop'
if (-not $LuauPath) {
    $candidate=Get-Command luau -ErrorAction SilentlyContinue
    if ($candidate) { $LuauPath=$candidate.Source }
}
if (-not $LuauPath) { throw 'Pass -LuauPath pointing to the official local Luau CLI. This runner never connects to Roblox.' }
$project=Split-Path $PSScriptRoot -Parent
$taskScript=Join-Path ([IO.Path]::GetTempPath()) ('hive-offline-'+[guid]::NewGuid()+'.luau')
function Literal([string]$Path) {
    $source=[IO.File]::ReadAllText((Join-Path $project $Path)).Replace("`r`n","`n")
    if ($source.Contains(']========]')) { throw 'Source conflicts with fixture delimiter' }
    return '[========['+$source+']========]'
}
try {
    $code='local env=assert(loadstring('+(Literal 'tests/offline_runtime_shims.luau')+'))()'+"`n"
    $code+='local function compile(s) return assert(env.loadstring(s)) end'+"`n"
    $code+='env.hasNativeGlider=compile('+(Literal 'feather_native_glider.luau')+')()'+"`n"
    $code+='local P=compile('+(Literal 'full_hive_policy.luau')+')()'+"`n"
    $code+='local T=compile('+(Literal 'tests/offline_bee_types.luau')+')()'+"`n"
    $code+='local runtime='+(Literal 'full_hive_runtime.luau')+"`n"
    $bundle=Literal 'core.luau'
    $code+='local bundle='+$bundle+"`n"
    $code+='local starSource=assert(bundle:match("local StarEggSource = %[%=%=%=%=%[(.-)%]%=%=%=%=%]")); compile(bundle); compile(starSource)'+"`n"
    $code+='local total=0'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_auto_jelly_native.luau')+')()(compile('+(Literal 'auto_jelly_native.luau')+')(),compile('+(Literal 'auto_jelly_controller.luau')+')());total+=r.passed;print("autoJellyNative",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_toy_admission.luau')+')()(compile('+(Literal 'atlas_toy_admission.luau')+')());total+=r.passed;print("toyAdmission",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_walk_glide.luau')+')()(compile('+(Literal 'walk_glide.luau')+')());total+=r.passed;print("walkGlide",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_shop_glide.luau')+')()(compile('+(Literal 'feather_shop_glide.luau')+')(),compile('+(Literal 'feather_atlas_path.luau')+')(),compile('+(Literal 'feather_walk_data.luau')+')());total+=r.passed;print("diamondGlide",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_cannon_flight.luau')+')()(compile('+(Literal 'atlas_cannon_flight.luau')+')());total+=r.passed;print("cannonFlight",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_star_cannon.luau')+')()(compile('+(Literal 'feather_star_cannon.luau')+')());total+=r.passed;print("featherStarCannon",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_ssa_refill.luau')+')()(P);total+=r.passed;print("ssaRefill",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_owned_jelly_thresholds.luau')+')()(P);total+=r.passed;print("ownedJellyThresholds",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_star_jelly_mode.luau')+')()(runtime);total+=r.passed;print("starJellyMode",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_static_model_corridor.luau')+')()(compile('+(Literal 'walk_corridor.luau')+')());total+=r.passed;print("staticModelCorridor",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feature_management_disabled.luau')+')()(runtime);total+=r.passed;print("featureManagementDisabled",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_collector_before_failsafes.luau')+')()(P,T);total+=r.passed;print("collectorBeforeFailsafes",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_stats_monitor.luau')+')()(runtime);total+=r.passed;print("statsMonitor",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_native_fps.luau')+')()(compile('+(Literal 'feather_native_fps.luau')+')());total+=r.passed;print("nativeFPS",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_fps.luau')+')()(compile('+(Literal 'feather_fps.luau')+')());total+=r.passed;print("fpsVisuals",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_base_config.luau')+')()('+(Literal 'artifacts/atlas_headless.lua')+');total+=r.passed;print("atlasBaseConfig",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_work_logging.luau')+')()(compile('+(Literal 'atlas_headless_controls.luau')+')());total+=r.passed;print("workLogging",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_headless.luau')+')()(compile('+(Literal 'atlas_headless_controls.luau')+')(),compile('+(Literal 'atlas_v12_control.luau')+')(),'+(Literal 'artifacts/atlas_headless.lua')+',runtime);total+=r.passed;print("headless",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_hive_level_runtime.luau')+')();local r=t('+(Literal 'background_runtime.luau')+',compile('+(Literal 'hive_level_policy.luau')+')());total+=r.passed;print("hiveLevelRuntime",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_hive_level_policy.luau')+')();local r=t(compile('+(Literal 'hive_level_policy.luau')+')());total+=r.passed;print("hiveLevel15",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_rebuild_priority.luau')+')();local r=t(P,T,runtime,compile('+(Literal 'star_progress.luau')+')());total+=r.passed;print("rebuildPriority",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_gummy_entry.luau')+')();local r=t(compile('+(Literal 'gummy_entry.luau')+')());total+=r.passed;print("gummyEntry",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_gummy_contact.luau')+')()(compile('+(Literal 'gummy_contact.luau')+')());total+=r.passed;print("gummyContact",r.passed)end'+"`n"
    $code+='do local m=compile('+(Literal 'package_read_compat.luau')+')();local t=compile('+(Literal 'tests/test_package_read_compat.luau')+')();local r=t(m);total+=r.passed;print("packageReadCompat",r.passed)end'+"`n"
    $code+='local Progression=compile('+(Literal 'progression_policy.luau')+')();local Facts=compile('+(Literal 'progression_facts.luau')+')()'+"`n"
    $code+='local Funds=compile('+(Literal 'progression_funds.luau')+')()'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_shop_without_jelly.luau')+')()(runtime,compile('+(Literal 'progression_runtime.luau')+')(),Funds,Progression,bundle);total+=r.passed;print("shopWithoutJelly",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_star_funding_runtime.luau')+')()(runtime,P,T,compile('+(Literal 'star_progress.luau')+')());total+=r.passed;print("starFunding",r.passed)end'+"`n"
    $code+='local HatchReceipt=compile('+(Literal 'progression_hatch_receipt.luau')+')()'+"`n"
    $code+='local BlenderReceipt=compile('+(Literal 'progression_blender_receipt.luau')+')()'+"`n"
    $code+='local Amulets=compile('+(Literal 'amulet_policy.luau')+')();local QuestAssist=compile('+(Literal 'quest_assist_policy.luau')+')()'+"`n"
    foreach ($suite in $Suites) {
        $args=if ($suite -eq 'test_character_recovery.luau') {'runtime'} elseif ($suite -eq 'test_jelly_batch.luau') {'runtime,P,T'} elseif ($suite -eq 'tests/test_star_preflight_offline.luau') {'starSource,T'} elseif ($suite -eq 'tests/test_star_progress_offline.luau') {'starSource'} elseif ($suite -eq 'tests/test_connected_review_offline.luau') {'P,T,starSource'} elseif ($suite -eq 'tests/test_auto_progression.luau') {'Progression,'+(Literal 'progression_runtime.luau')+',BlenderReceipt'} elseif ($suite -eq 'tests/test_progression_facts.luau') {'Facts,Progression'} elseif ($suite -eq 'tests/test_progression_funds.luau') {'Funds'} elseif ($suite -eq 'tests/test_progression_hatch_receipt.luau') {'HatchReceipt'} elseif ($suite -eq 'tests/test_progression_blender_receipt.luau') {'BlenderReceipt'} elseif ($suite -eq 'tests/test_amulet_policy.luau') {'Amulets'} elseif ($suite -eq 'tests/test_quest_assist_policy.luau') {'QuestAssist'} elseif ($suite -eq 'tests/test_auto_jelly_controller.luau') {'compile('+(Literal 'auto_jelly_controller.luau')+')()'} else {'P,T,runtime'}
        $code+='do local test=compile('+(Literal $suite)+')();local result=test('+$args+'); total+=result.passed;print("'+$suite+'",result.passed) end'+"`n"
    }
    if ($bundle -match 'local function loadFeatherWindUI\(staging\)') {
        $code+='do local test=compile('+(Literal 'tests/test_feather_wind_ui.luau')+')();local result=test('+(Literal 'feather_wind_ui.luau')+'); total+=result.passed;print("tests/test_feather_wind_ui.luau",result.passed) end'+"`n"
    }
    $code+='do local r=compile('+(Literal 'tests/test_growth_event_reserve.luau')+')()('+(Literal 'progression_runtime.luau')+',compile('+(Literal 'progression_funds.luau')+')());total+=r.passed;print("growthEventReserve",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_physical_dispatch.luau')+')()(runtime);total+=r.passed;print("physicalDispatch",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_job_handoff.luau')+')()('+(Literal 'progression_runtime.luau')+',runtime);total+=r.passed;print("jobHandoff",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_settings_cleanup.luau')+')()(runtime);total+=r.passed;print("settingsCleanup",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_stats_refresh.luau')+')()(runtime);total+=r.passed;print("statsRefresh",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_v12_control.luau')+')()(compile('+(Literal 'atlas_v12_control.luau')+')());total+=r.passed;print("atlasV12",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_v12_tokens.luau')+')()(compile('+(Literal 'atlas_v12_tokens.luau')+')());total+=r.passed;print("atlasV12Tokens",r.passed)end'+"`n"
    $code+='do local n=compile('+(Literal 'tests/test_coconut_farmer_standalone.luau')+')()('+(Literal 'coconut_farmer.luau')+');total+=n;print("coconutFarmerStandalone",n)end'+"`n"
    $code+='do local result=compile('+(Literal 'tests/test_material_farm.luau')+')()(compile('+(Literal 'material_farm.luau')+')(),runtime);total+=result.passed;print("materialFarm",result.passed)end'+"`n"
    $code+='do local result=compile('+(Literal 'tests/test_event_star_funding.luau')+')()(runtime,P);total+=result.passed;print("eventStarFunding",result.passed)end'+"`n"
    $code+='do local test=compile('+(Literal 'tests/test_event_purchase.luau')+')();local result=test(P,runtime); total+=result.passed;print("tests/test_event_purchase.luau",result.passed) end'+"`n"
    $code+='do local result=compile('+(Literal 'tests/test_event_allowlist.luau')+')()(P,T,starSource);total+=result.passed;print("eventAllowlist",result.passed)end'+"`n"
    if ($bundle -match 'local MythicDiscovery =') {
        $code+='do local m=compile('+(Literal 'mythic_discovery.luau')+')();local t=compile('+(Literal 'tests/test_mythic_discovery.luau')+')();local r=t(m);total+=r.passed;print("tests/test_mythic_discovery.luau",r.passed)end'+"`n"
        $code+='do local m=compile('+(Literal 'mythic_discovery.luau')+')();local t=compile('+(Literal 'tests/test_mythic_runtime.luau')+')();local r=t(runtime,m,P);total+=r.passed;print("tests/test_mythic_runtime.luau",r.passed)end'+"`n"
    }
    $code+='do local t=compile('+(Literal 'tests/test_roll_atlas_lease.luau')+')();local r=t('+(Literal 'background_runtime.luau')+',runtime);total+=r.passed;print("tests/test_roll_atlas_lease.luau",r.passed)end'+"`n"
    $code+='do local m=compile('+(Literal 'feather_restart.luau')+')();local t=compile('+(Literal 'tests/test_feather_restart.luau')+')();local r=t(m,'+(Literal 'start.luau')+');total+=r.passed;print("tests/test_feather_restart.luau",r.passed)end'+"`n"
    $code+='do local m=compile('+(Literal 'route_dashboard.luau')+')();local t=compile('+(Literal 'tests/test_route_dashboard.luau')+')();local r=t(m,Progression);total+=r.passed;print("tests/test_route_dashboard.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_vicious_crab.luau')+')();local r=t(QuestAssist,compile('+(Literal 'atlas_switch_control.luau')+')(),'+(Literal 'background_runtime.luau')+');total+=r.passed;print("tests/test_vicious_crab.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_atlas_access.luau')+')();local r=t(runtime);total+=r.passed;print("tests/test_atlas_access.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_atlas_progression_control.luau')+')();local r=t('+(Literal 'atlas_progression_control.luau')+',runtime);total+=r.passed;print("tests/test_atlas_progression_control.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_shy_slot_boundary.luau')+')();local r=t(P,QuestAssist,Progression,T,runtime,'+(Literal 'background_runtime.luau')+');total+=r.passed;print("tests/test_shy_slot_boundary.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_blue_layout50.luau')+')();local r=t(P,T,runtime,Progression,compile('+(Literal 'mythic_discovery.luau')+')(),QuestAssist,'+(Literal 'background_runtime.luau')+');total+=r.passed;print("tests/test_blue_layout50.luau",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_coconut_supply.luau')+')();local r=t(compile('+(Literal 'coconut_supply.luau')+')(),runtime);total+=r.passed;print("coconutSupply",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_amulet_popup.luau')+')();local r=t(compile('+(Literal 'amulet_popup.luau')+')(),compile('+(Literal 'amulet_policy.luau')+')(),'+(Literal 'background_runtime.luau')+');total+=r.passed;print("amuletPopup",r.passed)end'+"`n"
    $code+='do local t=compile('+(Literal 'tests/test_amulet_reconcile.luau')+')();local r=t(compile('+(Literal 'amulet_reconcile.luau')+')());total+=r.passed;print("amuletReconcile",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_planters.luau')+')()(compile('+(Literal 'planter_policy.luau')+')(),compile('+(Literal 'planter_runtime.luau')+')(),Progression);total+=r.passed;print("planters",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_planter_adapter.luau')+')()('+(Literal 'planter_adapter.luau')+',compile('+(Literal 'planter_policy.luau')+')(),compile('+(Literal 'planter_age.luau')+')());total+=r.passed;print("planterAdapter",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_planter_age.luau')+')()(compile('+(Literal 'planter_age.luau')+')(),compile('+(Literal 'planter_policy.luau')+')());total+=r.passed;print("planterAge",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_quest_feeding.luau')+')()(compile('+(Literal 'quest_feeding.luau')+')(),QuestAssist);total+=r.passed;print("questFeeding",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_settings.luau')+')()(compile('+(Literal 'feather_settings.luau')+')());total+=r.passed;print("featherSettings",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_walk.luau')+')()(function(H,createPath,createFollow,shop,cannon)return compile('+(Literal 'feather_walk.luau')+')()(H,createPath,createFollow or compile('+(Literal 'artifacts/atlas_walk_follow.luau')+')(),shop,cannon)end,compile('+(Literal 'feather_settings.luau')+')());total+=r.passed;print("featherWalk",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_walk_step.luau')+')()(compile('+(Literal 'feather_atlas_path.luau')+')());total+=r.passed;print("walkStep",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_dapper_stairs.luau')+')()(compile('+(Literal 'feather_atlas_path.luau')+')(),compile('+(Literal 'feather_walk_data.luau')+')());total+=r.passed;print("dapperStairs",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_secure_call.luau')+')()(compile('+(Literal 'atlas_secure_call.luau')+')());total+=r.passed;print("secureCall",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_hive_conversion.luau')+')()(compile('+(Literal 'atlas_hive_conversion.luau')+')());total+=r.passed;print("hiveConversion",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_atlas_path.luau')+')()(compile('+(Literal 'feather_atlas_path.luau')+')());total+=r.passed;print("atlasPath",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_route_access.luau')+')()('+(Literal 'artifacts/atlas_startup_yield.lua')+',compile);total+=r.passed;print("atlasAccess",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_walk_native.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_follow.luau')+')());total+=r.passed;print("atlasNativeWalk",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_atlas_path.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_path.luau')+')());total+=r.passed;print("atlasNativePath",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_night_walk.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_path.luau')+')(),compile('+(Literal 'artifacts/atlas_walk_follow.luau')+')());total+=r.passed;print("nightWalk",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_walk_geometry.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_path.luau')+')());total+=r.passed;print("atlasNativeGeometry",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_walk_navmesh.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_navmesh.luau')+')());total+=r.passed;print("atlasNativeNavmesh",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_walk_maintenance.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_maintenance.luau')+')());total+=r.passed;print("atlasNativeMaintenance",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_conditions.luau')+')()(compile('+(Literal 'atlas_condition_policy.luau')+')());total+=r.passed;print("atlasConditions",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_condition_runtime.luau')+')()(compile('+(Literal 'atlas_condition_runtime.luau')+')());total+=r.passed;print("atlasConditionRuntime",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_tab_roots.luau')+')()(runtime);total+=r.passed;print("atlasTabRoots",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_install_pause.luau')+')()(runtime);total+=r.passed;print("atlasInstallPause",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_action_maintenance.luau')+')()(compile('+(Literal 'atlas_action_maintenance.luau')+')());total+=r.passed;print("atlasActions",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_atlas_npc.luau')+')()(compile('+(Literal 'atlas_npc_access.luau')+')(),compile('+(Literal 'atlas_npc_claim.luau')+')());total+=r.passed;print("atlasNPC",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_feather_dashboard.luau')+')()(compile('+(Literal 'feather_dashboard.luau')+')());total+=r.passed;print("dashboard",r.passed)end'+"`n"
    $code+='do local r=compile('+(Literal 'tests/test_walk_smoothing.luau')+')()(compile('+(Literal 'artifacts/atlas_walk_follow.luau')+')(),compile('+(Literal 'walk_corridor.luau')+')());total+=r.passed;print("smoothWalk",r.passed)end'+"`n"
    $code+='print("OFFLINE PASS",total)'+"`n"
    [IO.File]::WriteAllText($taskScript,$code,[Text.UTF8Encoding]::new($false))
    & $LuauPath $taskScript
    if ($LASTEXITCODE -ne 0) { throw 'Isolated offline regression failed; no client was accessed' }
} finally { Remove-Item -LiteralPath $taskScript -Force -ErrorAction SilentlyContinue }


