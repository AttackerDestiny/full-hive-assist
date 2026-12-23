param()
$ErrorActionPreference='Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $path=Get-Content artifacts/atlas_walk_path.luau -Raw
    $follow=Get-Content artifacts/atlas_walk_follow.luau -Raw
    $nav=Get-Content artifacts/atlas_walk_navmesh.luau -Raw
    $install=Get-Content artifacts/atlas_walk_maintenance.luau -Raw
    $hostSource=Get-Content artifacts/atlas_walk_maintenance_host.luau -Raw
    $source="-- Atlas native walk maintenance revision4; no second Atlas or rejoin.`nlocal createAtlasPath=(function()`n$path`nend)()`nlocal createAtlasFollow=(function()`n$follow`nend)()`nlocal createAtlasNavigation=(function()`n$nav`nend)()`nlocal installAtlasWalk=(function()`n$install`nend)()`n$hostSource"
    [IO.File]::WriteAllText((Join-Path (Get-Location) 'artifacts/atlas_walk_live.luau'),$source,[Text.UTF8Encoding]::new($false))
} finally {Pop-Location}
