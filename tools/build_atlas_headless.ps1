$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
$source=[IO.File]::ReadAllText((Join-Path $project 'artifacts/atlas_startup_yield.lua')).Replace("`r`n","`n")
$factory=[IO.File]::ReadAllText((Join-Path $project 'atlas_headless_controls.luau')).Replace("`r`n","`n")
$baseJson=[IO.File]::ReadAllText((Join-Path $project 'atlas_base_config.json'))
$base=$baseJson|ConvertFrom-Json -AsHashtable
if($base.vars.movement-ne'Walk'-or$base.misc.autorejoin2-ne$false){throw 'Base configuration must preserve Walk/no-auto-rejoin'}
foreach($key in @('walkspeedenabled','walkspeed','walkspeed2','walkdynamic','tweenspeed')){
    if($base.vars.ContainsKey($key)){throw "Removed movement preference in base: $key"}
}
if($baseJson.Contains(']=====]')){throw 'Base config delimiter collision'}
$baseCode=@'
local atlasBaseConfig=HttpService:JSONDecode([=====[
__BASE_JSON__
]=====])
local function atlasApplyBase(destination,values)
    for key,value in pairs(values)do
        if type(value)=="table"then
            if type(destination[key])~="table"then destination[key]={}end
            atlasApplyBase(destination[key],value)
        else destination[key]=value end
    end
end
atlasApplyBase(cfg,atlasBaseConfig)
local cache = {}
'@
if(([regex]::Matches($source,[regex]::Escape('local cache = {}'))).Count-ne1){throw 'Native configuration boundary missing'}
$source=$source.Replace('local cache = {}',$baseCode.Replace('__BASE_JSON__',$baseJson))
$start=$source.IndexOf('local ScreenGui = Instance.new("ScreenGui")')
$body=$source.IndexOf("`n`tcontrols = {",$start)
if($start-lt0-or$body-lt0){throw 'Atlas UI boundary missing'}
$locals=$source.Substring($start,$body-$start)
$decl=[regex]::Match($locals,'local mobileToggleButton, controls,[\s\S]*?local watchBlooms,[^\n]*').Value
if(-not $decl){throw 'Atlas native local declarations missing'}
$replacement=@'
local createHeadlessControls=(function()
__FACTORY__
end)()
local headlessAtlas=createHeadlessControls({owner=localPlayer.UserId,job=game.JobId,config=cfg,save=saveConfig,time=os.time})
getgenv().FullHiveAtlasHeadless=headlessAtlas
local ScreenGui=headlessAtlas.screen
_G.atlas=ScreenGui
__DECL__
do
    ui=headlessAtlas.ui
    logger=headlessAtlas.logger
'@
$replacement=$replacement.Replace('__FACTORY__',$factory).Replace('__DECL__',$decl)
$source=$source.Substring(0,$start)+$replacement+$source.Substring($body)
$needle='atlasStartupCheckpoint("ui-ready", true)'
$export='headlessAtlas.Native={Config=cfg,BaseConfig=atlasBaseConfig,State=state,Controls=controls,Tracked=tracked,TokenFilter=tokenFilter};headlessAtlas.Travel=goTo;headlessAtlas.Ready=true;'+$needle
if(-not $source.Contains($needle)){throw 'Atlas ready boundary missing'}
$source=$source.Replace($needle,$export)
# Rendering remains a native engine setting; no overlay Frame is needed.
$pattern='(?s)(antiLagFolder.AddSwitch\("Disable 3D Rendering", function\(n\)\s*RunService:Set3dRenderingEnabled\(not n\)).*?(\n\s*end, "antilag", "norender"\))'
$source=[regex]::Replace($source,$pattern,'$1$2')
if($source-match'Instance.new\("(?:ScreenGui|Frame|ImageLabel|TextLabel|TextButton|ImageButton|BillboardGui|SurfaceGui|ScrollingFrame|TextBox|UI\w*)"\)'){
    throw 'Headless Atlas still allocates a custom UI Instance'
}
[IO.File]::WriteAllText((Join-Path $project 'artifacts/atlas_headless.lua'),$source,[Text.UTF8Encoding]::new($false))
python (Join-Path $PSScriptRoot 'strip_atlas_movement.py')
if($LASTEXITCODE-ne0){throw 'Walk-only Atlas generation failed'}
