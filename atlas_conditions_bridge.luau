-- Passive compatibility bridge while an older Feather waits for its original
-- readonly stats request. Does not restart it or clear/cancel that request.
local e=getgenv();local player=game.Players.LocalPlayer
local report=assert(e.FullHiveReport,"Feather report unavailable")
assert(e.FullHiveVersion=="1.8.277","Bridge only applies to the pre-background controller")
assert(not e.FeatherAtlasConditionsBridge,"A passive bridge already exists")
local helpers,matched={},false
for _,fn in ipairs(filtergc("function",{Name="initializeAtlasConditions",IgnoreExecutor=false},false))do
    local values=debug.getupvalues(fn);local current=false
    for _,v in pairs(values)do if v==report then current=true end end
    if current then
        assert(not matched,"Multiple current controller initializers");matched=true
        for _,v in pairs(values)do if type(v)=="function"then
            local name=debug.info(v,"n");if name~=""then helpers[name]=v end
        end end
    end
end
for _,name in ipairs({"atlasAccess","atlasNamedToggleRaw","atlasValues","atlasTabs","atlasWindow","uiParent"})do
    assert(type(helpers[name])=="function","Native controller helper unavailable: "..name)
end
local r={Owner=player.UserId,Job=game.JobId,State="downloading",Version="279-passive"}
e.FeatherAtlasConditionsBridge=r
local P=assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/9873188/atlas_condition_policy.luau",true)))()
local create=assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/9873188/atlas_condition_runtime.luau",true)))()
local cache=require(game.ReplicatedStorage.ClientStatCache)
local controller=create({policy=P,types=require(game.ReplicatedStorage.BeeTypes):GetTypes(),clock=os.clock,time=os.time,
    access=helpers.atlasAccess,named=helpers.atlasNamedToggleRaw,values=helpers.atlasValues,connections=getconnections,
    wait=function()task.wait()end,report=function(value)report.AtlasConditions=value end,
    jumpPower=function()local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid");return h and h.JumpPower end,
    roots=function()local roots={helpers.uiParent()};for _,tab in ipairs(helpers.atlasTabs(roots[1]))do roots[#roots+1]=tab end;return roots end,
    blocked=function()return e.FullHiveStop or report.PauseRequested or e.FullHiveAtlasOwned or e.FullHiveUncertain or e.AutoHiveUncertain
        or e.FullHiveStarRunning or e.AutoGiftedStarRunning or e.AutoHivePendingRequest
        or e.FullHivePending and e.FullHivePending.Name~="RetrievePlayerStats"end,
    open=function(name)
        local window=assert(helpers.atlasWindow(helpers.uiParent()),"Atlas window missing")
        local tabs=window.TabButtons.ScrollingFrame;local button
        for _,b in ipairs(tabs:GetChildren())do if b:IsA("TextButton")and b.Text:match("^%s*(.-)%s*$")==name then
            assert(not button,"Multiple native tabs");button=b
        end end
        assert(button,"Native tab missing")
        for _,c in ipairs(getconnections(button.MouseButton1Click))do if type(c.Function)=="function"then c.Function()end end
        task.wait()
    end})
r.State="installed"
task.spawn(function()
    while e.FullHiveVersion=="1.8.277"and e.FullHiveReport==report and e.FullHiveRunning and not e.FullHiveStop do
        local ok,why=pcall(controller,cache:Get());r.Error=not ok and tostring(why)or nil;task.wait(3)
    end
    r.State="retired"
end)
