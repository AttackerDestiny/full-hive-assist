$ErrorActionPreference='Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $atlas=Get-Content artifacts/atlas_startup_yield.lua -Raw
    $body=[regex]::Match($atlas,'handlers\["Glue Dispenser"\] = (function\(target\).*?\r?\n\tend)\r?\n\r?\n\thandlers.MultiJump',[Text.RegularExpressions.RegexOptions]::Singleline)
    if(-not $body.Success){throw 'Native Gummy body missing'}
    $module=Get-Content atlas_action_maintenance.luau -Raw
    $hostSource=Get-Content artifacts/atlas_actions_host.luau -Raw
    $source="local createAtlasActions=(function()`n$module`nend)()`nlocal nativeGummyFactory=function(distanceTo,goTo,waitForLanding,inventory,walkTo,gameApi,ReplicatedStorage,localPlayer,RunService,gameGui,getRootPart,getHumanoid,logger,disableJumpRequests)`nreturn $($body.Groups[1].Value)`nend`n$hostSource"
    [IO.File]::WriteAllText((Join-Path $PWD 'artifacts/atlas_actions_live.luau'),$source,[Text.UTF8Encoding]::new($false))
}finally{Pop-Location}
