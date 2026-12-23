$ErrorActionPreference='Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try{
    $access=Get-Content atlas_npc_access.luau -Raw
    $claim=Get-Content atlas_npc_claim.luau -Raw
    $hostSource=Get-Content artifacts/atlas_npc_host.luau -Raw
    [IO.File]::WriteAllText((Join-Path $PWD 'artifacts/atlas_npc_live.luau'),"local createNPCAccess=(function()`n$access`nend)()`nlocal createNPCClaim=(function()`n$claim`nend)()`n$hostSource",[Text.UTF8Encoding]::new($false))
}finally{Pop-Location}
