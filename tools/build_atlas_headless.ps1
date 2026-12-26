$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
$source=[IO.File]::ReadAllText((Join-Path $project 'artifacts/atlas_startup_yield.lua')).Replace("`r`n","`n")
$glideFactory=[IO.File]::ReadAllText((Join-Path $project 'walk_glide.luau'))
$walkFactory=[IO.File]::ReadAllText((Join-Path $project 'artifacts/atlas_walk_follow.luau'))
$pathFactory=[IO.File]::ReadAllText((Join-Path $project 'artifacts/atlas_walk_path.luau'))
$navFactory=[IO.File]::ReadAllText((Join-Path $project 'artifacts/atlas_walk_navmesh.luau'))
$corridorFactory=[IO.File]::ReadAllText((Join-Path $project 'walk_corridor.luau'))
$followStart=$source.IndexOf('    local createNativeAtlasWalker=(function()')
$followEnd=$source.IndexOf('    local createAtlasNavmesh=(function()',$followStart)
if($followStart-lt0-or$followEnd-lt0){throw 'Native walker boundaries missing'}
$source=$source.Substring(0,$followStart)+"    local createWalkCorridor=(function()`n$corridorFactory`nend)()`n    local nativeClearCorridor=createWalkCorridor(workspace,atlasClosedWalkingGates)`n    local createWalkGlide=(function()`n$glideFactory`nend)()`n    local nativeWalkGlide=createWalkGlide({world=workspace,player=localPlayer,character=function()return localPlayer.Character end,root=getRootPart,humanoid=getHumanoid,clock=os.clock,clear=nativeClearCorridor,canGlide=function()return gameApi:Cache().EquippedParachute==""Glider""end})`n    local createNativeAtlasWalker=(function()`n$walkFactory`nend)()`n"+$source.Substring($followEnd)
$navStart=$source.IndexOf('    local createAtlasNavmesh=(function()')
$navEnd=$source.IndexOf('    local nativeAtlasWalker',$navStart)
if($navStart-lt0-or$navEnd-lt0){throw 'Native navigation factory boundaries missing'}
$source=$source.Substring(0,$navStart)+"    local createAtlasNavmesh=(function()`n$navFactory`nend)()`n"+$source.Substring($navEnd)
$pathStart=$source.IndexOf('local cannonLabels=')
$pathEnd=$source.IndexOf("`nlocal function walkTo(target, timeout, range)",$pathStart)
if($pathStart-lt0-or$pathEnd-lt0){throw 'Native graph boundaries missing'}
$source=$source.Substring(0,$pathStart)+"local createAtlasGraph=(function()`n$pathFactory`nend)()`nlocal atlasGraph`nlocal function findPath(...)`nif not atlasGraph then`nassert(type(pathNodes)==""table""and type(pathLinks)==""table"",""Native walking graph is not ready"")`natlasGraph=createAtlasGraph(pathNodes,pathLinks,cfg,atlasClosedWalkingGates,function()`nlocal s=gameApi:Cache();local h=getHumanoid();return{glider=secureCall(gameApi.ItemPackages.PlayerHasEquipped,{Category=""Parachute"",Type=""Glider"",Amount=1},s)==true,jumpHeight=h.UseJumpPower==false and h.JumpHeight or h.JumpPower*h.JumpPower/(2*workspace.Gravity),walkSpeed=h.WalkSpeed,maxSlope=h.MaxSlopeAngle,gravity=workspace.Gravity}`nend)`nend`nreturn atlasGraph(...)`nend`n"+$source.Substring($pathEnd)
$source=$source.Replace("local ok,why=pcall(nativeAtlasWalker,to,stepLabel)`n        if not ok then", "local ok,why=pcall(nativeAtlasWalker,to,stepLabel)`n        if not ok then`n            if why==""Walk superseded""then error(""return"",0)end")
$source=$source.Replace('cfg=cfg,find=findPath,handlers=handlers,jump=disableJumpRequests,fallback=', 'glide=nativeWalkGlide,clear=nativeClearCorridor,cfg=cfg,find=findPath,handlers=handlers,jump=disableJumpRequests,fallback=')
# Night hops are handled by the normal walker, with real landing proof.
$nightHandler='(?s)\thandlers\.Night = function\(waypoint\).*?\n\tend(?=\n\n\thandlers\.BluePortal)'
if(([regex]::Matches($source,$nightHandler)).Count-ne1){throw 'Night jump handler boundary changed'}
$source=[regex]::Replace($source,$nightHandler,'-- Night platform jumps use the verified walking controller.')
$source=$source.Replace('if name == "Night Memory Match" or name == "Free Royal Jelly Dispenser" then',"if name == ""Night Memory Match"" then`n                        goTo(position2,name)`n                    elseif name == ""Free Royal Jelly Dispenser"" then")
$source=[regex]::Replace($source,'(?s)for i = 1, 4 do\s*ok3 = ok3 or pcall\(handlers\["Glue Dispenser"\], position2\)\s*end','ok3=pcall(handlers["Glue Dispenser"],position2)')
# Conversion must propagate failed travel instead of treating it as another conversion tick.
$conversionFailure='if not ok2 and not (result == "return" or string.find(result, "invalid key to ''next''", 1, true)) then'
if(-not $source.Contains($conversionFailure)){throw 'Conversion failure boundary changed'}
$source=$source.Replace($conversionFailure,'if not ok2 then error(result,0)end'+"`n`t`t`t`t"+$conversionFailure)
$source=$source.Replace('logger.warn("Failed to press convert button")','error("Hive conversion start not confirmed",0)')
# Gummy's native server effect accepts a recent physical touch, not penetration
# into its collidable volume. Attach before the one jump and release on all exits.
$gummyContactFactory=[IO.File]::ReadAllText((Join-Path $project 'gummy_contact.luau'))
$source=$source.Replace('handlers["Glue Dispenser"] = function(target)',"local confirmGummyContact=(function()`n$gummyContactFactory`nend)()`n`thandlers[""Glue Dispenser""] = function(target)")
$gummyContactStart=$source.IndexOf('            getHumanoid():MoveTo(getRootPart().Position)', $source.IndexOf('local confirmGummyContact='))
$gummyContactEnd=$source.IndexOf('            if not ready then logger.warn("Gummy statue contact not confirmed;', $gummyContactStart)
if($gummyContactStart-lt0-or$gummyContactEnd-lt0){throw 'Gummy contact boundaries missing'}
$gummyContact=@'
            local ready=confirmGummyContact({model=model,character=function()return localPlayer.Character end,
                healthy=function()return getHumanoid().Health>0 end,clock=os.clock,
                move=function()getHumanoid():MoveTo(model.Position)end,jump=disableJumpRequests,
                wait=function()RunService.Heartbeat:Wait()end})
            local now
'@
$source=$source.Substring(0,$gummyContactStart)+$gummyContact+"`n"+$source.Substring($gummyContactEnd)
# Coconut combat uses one collection decision per frame and leaves on low health.
$crabStart=$source.IndexOf('logger.log("Killing Coconut Crab")')
$crabEnd=$source.IndexOf('if not (not combat.killcommando',$crabStart)
if($crabStart-lt0-or$crabEnd-lt0){throw 'Coconut combat boundaries changed'}
$crab=$source.Substring($crabStart,$crabEnd-$crabStart)
$crab=$crab.Replace('local constraints = { nowait = true, avoid = v135, skipoverlap = true }','local constraints = { nowait = true, avoid = v135, skipoverlap = true }'+"`n"+'local collected=collectTarget(constraints)')
$crab=$crab.Replace('not collectTarget(constraints)','not collected')
$healthNeedle='local ok2, result = pcall(function()'
$healthGuard=@'
local health=getHumanoid()
                            if health.Health>0 and health.Health<=health.MaxHealth*.4 then
                                state.stopfasttween=nil
                                goTo(workspace.FlowerZones["Pineapple Patch"].Position,"Leaving Coconut Crab at low health")
                                toyUse.time.crab=os.clock();v127();return
                            end
                            local ok2, result = pcall(function()
'@
if(-not $crab.Contains($healthNeedle)){throw 'Coconut health guard boundary changed'}
$crab=$crab.Replace($healthNeedle,$healthGuard.Trim())
$source=$source.Substring(0,$crabStart)+$crab+$source.Substring($crabEnd)
# Announce one actual event/work identity, then leave all polling silent.
$source=$source.Replace('logger.log((v131 == "giftedvicious" and "Gifted " or "") .. "Vicious Bee (lvl",','logger.work("vicious",k,(v131 == "giftedvicious" and "Gifted " or "") .. "Vicious Bee (lvl",')
$source=$source.Replace('logger.log("Windy Bee: Found in",','logger.work("windy",k,"Windy Bee: Found in",')
$source=$source.Replace('logger.log("Sprout: Found in",','logger.work("sprout",sprout,"Sprout: Found in",')
$source=$source.Replace('logger.log(puffRarity, "Puffshroom (lvl:",','logger.work("puffshroom",puffshroom,puffRarity, "Puffshroom (lvl:",')
$source=$source.Replace('logger.log("Killing Mondo Chick")','logger.work("mondo",mondo,"Killing Mondo Chick")')
$source=$source.Replace('logger.log("Travelling to", name)','logger.work("toy:"..name,tostring((gameApi:Cache().ToyTimes or{})[name]or "unused"),"Travelling to",name)')
$source=$source.Replace('logger.log("Activating", name)','-- Poll/activate silently after the initial work announcement.')
$source=$source.Replace('logger.log("Converting honey")','logger.work("conversion",state.conversions or 0,"Converting honey")')
$source=$source.Replace('logger.log("Converting hive balloon")','logger.work("conversion",state.conversions or 0,"Converting hive balloon")')
$questRepeat='(?s)\s*else\s*local texttime = v132.texttime\s*if os.clock\(\) - texttime > 30 then.*?\n\s*end(?=\n\s*end\n\s*end,)'
if(([regex]::Matches($source,$questRepeat)).Count-ne1){throw 'Quest periodic log boundary changed'}
$source=[regex]::Replace($source,$questRepeat,'')
# One native availability gate for every toy, before travel and at activation.
$toyFactory=[IO.File]::ReadAllText((Join-Path $project 'atlas_toy_admission.luau'))
$toyCode=@'
        local createToyAdmission=(function()
__TOY_FACTORY__
end)()
        local toyAdmission=createToyAdmission({
            toy=function(name)return workspace.Toys:FindFirstChild(name)end,
            text=function(toy)return secureCall(gameApi.ToysText,localPlayer,toy)end,
            route=function(name,toy)
                -- The lair is a portal journey, admitted by its own native handler.
                if name=="Glue Dispenser"then return true end
                local platform=toy:FindFirstChild("Platform")
                if not platform then return false end
                if distanceTo(platform.Position)<=12 then return true end
                if name=="Mythic Meteor Shower"and secureCall(gameApi.ItemPackages.PlayerHasEquipped,{Category="Parachute",Type="Glider",Amount=1},gameApi:Cache())~=true then
                    return false,"Requires an equipped Glider for the Meteor cannon approach"
                end
                local route=findPath(getRootPart().Position,platform.Position,cfg.vars.cannon==true)
                return type(route)=="table"and #route>0
            end})
        getgenv().FullHiveAtlasToyAdmission=toyAdmission
        toyUse.Do = function(toySelf, name, v141)
            if not toyAdmission.inspect(name,not v141)then return end
'@
$toyCode=$toyCode.Replace('__TOY_FACTORY__',$toyFactory)
$source=$source.Replace('toyUse.Do = function(toySelf, name, v141)',$toyCode.TrimStart())
$oldActivation='(?s)if isFieldBooster then\s*local ok,label,color=pcall\(secureCall,gameApi.ToysText,localPlayer,toyObject\)\s*if not ok or not label or color=="Red"then return end\s*end'
if(([regex]::Matches($source,$oldActivation)).Count-ne2){throw 'Toy activation boundaries changed'}
$source=[regex]::Replace($source,$oldActivation,'if not toyAdmission.inspect(name,false)then return end')
$flightFactory=[IO.File]::ReadAllText((Join-Path $project 'atlas_cannon_flight.luau'))
$flightCode=@'
    local createCannonFlight=(function()
__FLIGHT_FACTORY__
end)()
    handlers["Mythic Meteor Shower"] = createCannonFlight({
        character=function()return localPlayer.Character end,root=getRootPart,humanoid=getHumanoid,
        fire=function()useToyAt("Red Cannon","Fire the Red Cannon")end,
        canGlide=function()return secureCall(gameApi.ItemPackages.PlayerHasEquipped,{Category="Parachute",Type="Glider",Amount=1},gameApi:Cache())==true end,
        check=function()assert(not state.break1 and getHumanoid().Health>0,"return")end,
        clock=os.clock,wait=function()RunService.PreSimulation:Wait()end,
        airborne=function()return getHumanoid().FloorMaterial==Enum.Material.Air end,
        gliding=function()return localPlayer.Character:FindFirstChild("Glider")~=nil end,
        jump=function()input.pressKey(Enum.KeyCode.Space)end})
'@
$flightPattern='(?s)handlers\["Mythic Meteor Shower"\] = function\(waypoint\).*?\n\tend(?=\n\n\thandlers\["Pine Tree Forest"\])'
if(([regex]::Matches($source,$flightPattern)).Count-ne1){throw 'Meteor cannon handler boundary changed'}
$source=[regex]::Replace($source,$flightPattern,$flightCode.Replace('__FLIGHT_FACTORY__',$flightFactory).TrimStart())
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
$export='headlessAtlas.Native={Config=cfg,BaseConfig=atlasBaseConfig,State=state,Controls=controls,Tracked=tracked,TokenFilter=tokenFilter,Toys=toyUse};headlessAtlas.WalkBinding={cfg=cfg,find=findPath,handlers=handlers,jump=disableJumpRequests};headlessAtlas.Travel=goTo;headlessAtlas.Ready=true;'+$needle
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
