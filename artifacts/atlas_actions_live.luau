local createAtlasActions=(function()
-- Update exact live native functions. Never dispatch a toy or Gumdrop during installation.
return function(H,gummyFactory)
    local e=H.env;local r=e.FeatherAtlasActionMaintenance
    if r then
        assert(r.Owner==H.player.UserId and r.Job==H.job,"Native action maintenance owner changed")
        assert(r.State=="installed","Earlier native action installation needs review")
        if r.ClaimOriginal then return r end
    end
    local patch=assert(H.patch,"Verified native walking metadata unavailable")
    assert(patch.Owner==H.player.UserId and patch.Job==H.job and patch.State=="installed","Native walking ownership changed")
    local apis=H.tables();local api
    for _,v in ipairs(apis)do if v.ClientStatCache==H.cache then assert(not api,"Multiple native game APIs");api=v end end
    assert(api and type(api.Toys)=="function","Native activatable API unavailable")
    if not r then
    local original=assert(patch.FeatherBinding.handlers["Glue Dispenser"],"Native Gummy handler unavailable")
    local bindings={}
    for _,v in pairs(H.values(original))do
        if type(v)=="function"then
            local name=H.name(v)
            if name==""then assert(not bindings.goTo,"Ambiguous native travel wrapper");bindings.goTo=v
            else bindings[name]=v end
        elseif type(v)=="table"and type(rawget(v,"Use"))=="function"then bindings.inventory=v end
    end
    for _,v in pairs(H.values(patch.Metadata or patch.Original))do
        if type(v)=="function"then local name=H.name(v);if name=="getRootPart"or name=="getHumanoid"then bindings[name]=v end end
    end
    for _,name in ipairs({"goTo","distanceTo","waitForLanding","walkTo","inventory","getRootPart","getHumanoid"})do
        assert(bindings[name],"Missing native Gummy binding: "..name)
    end
    local gummy=gummyFactory(bindings.distanceTo,bindings.goTo,bindings.waitForLanding,bindings.inventory,
        bindings.walkTo,api,H.rs,H.player,H.runService,H.gui,bindings.getRootPart,bindings.getHumanoid,{warn=H.warn})
    r={Owner=H.player.UserId,Job=H.job,State="installing",At=H.time(),SkippedToys=0}
    e.FeatherAtlasActionMaintenance=r
    local toyOriginal
    toyOriginal=H.hook(api.Toys,function(player,toy,...)
        local part=typeof(toy)=="Instance"and toy:FindFirstChild("Platform")
        if part and part:IsA("ObjectValue")then part=part.Value end
        local root=H.player.Character and H.player.Character:FindFirstChild("HumanoidRootPart")
        if player~=H.player or not part or not part:IsA("BasePart")or not root or(root.Position-part.Position).Magnitude>20 then
            r.SkippedToys+=1;r.LastSkipped=typeof(toy)=="Instance"and toy.Name or"unknown"
            H.warn("[Atlas] Skipped a delayed toy activation away from its platform: "..r.LastSkipped)
            return
        end
        return toyOriginal(player,toy,...)
    end)
    r.ToyOriginal=toyOriginal
    r.GummyOriginal=H.hook(original,gummy)
    end
    local claims=H.claims();local claim
    for _,fn in ipairs(claims)do
        local matched=false
        for _,v in pairs(H.values(fn))do if v==api then matched=true end end
        if matched then assert(not claim,"Multiple native quest claim workers");claim=fn end
    end
    if claim then
        r.ClaimCooldowns={}
        local old
        old=H.hook(claim,function(label,...)
            local root=H.player.Character and H.player.Character:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local last=r.ClaimCooldowns[label]
            if last and H.clock()-last.At<30 and(root.Position-last.Position).Magnitude<12 then return end
            r.ClaimCooldowns[label]={At=H.clock(),Position=root.Position}
            return old(label,...)
        end)
        r.ClaimOriginal=old
    else r.ClaimBinding="Native claim worker unavailable"end
    r.State="installed"
    return r
end

end)()
local nativeGummyFactory=function(distanceTo,goTo,waitForLanding,inventory,walkTo,gameApi,ReplicatedStorage,localPlayer,RunService,gameGui,getRootPart,getHumanoid,logger)
return function(target)
		if distanceTo(target) > 500 then
            local env=(getgenv and getgenv())or _G
            assert(not env.AtlasGummyEntryReceipt or env.AtlasGummyEntryReceipt.State=="verified","Earlier Gumdrop entry is unresolved")
            local model=workspace.Toys["Gummy Bee Claimer"].GummyModel
            goTo(model.Position+Vector3.new(0,model.Size.Y/2+3,0),"Gummy Bee portal")
            waitForLanding()
            local translated=require(ReplicatedStorage.Translate)("The Gummy Bee wants Gumdrops")
            local ready=false;local now=os.clock()
            while os.clock()-now<10 do
                local root=getRootPart();local h=getHumanoid()
                local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={model}
                if h.FloorMaterial~=Enum.Material.Air and workspace:Raycast(root.Position,Vector3.new(0,-8,0),params)then
                    local alerts=gameGui:FindFirstChild("Alerts")
                    for _,v in ipairs(alerts and alerts:GetChildren()or{})do
                        if v:IsA("TextLabel")and v.Visible and v.Text==translated and v.TextTransparency<1 then ready=true end
                    end
                end
                if ready then break end;RunService.Heartbeat:Wait()
            end
            if not ready then logger.warn("Gummy portal prompt not ready; no Gumdrop used");error("return",0)end
            local before=gameApi:Cache({"Eggs","Gumdrops"})
            if type(before)~="number"or before<1 then error("return",0)end
            local receipt={Owner=localPlayer.UserId,Job=game.JobId,Before=before,State="sent",At=os.time()}
            env.AtlasGummyEntryReceipt=receipt
            inventory:Use("Gumdrops")
            now=os.clock()
            while os.clock()-now<15 do
                if distanceTo(target)<500 and gameApi:Cache({"Eggs","Gumdrops"})==before-1 then
                    receipt.State="verified";break
                end
                RunService.Heartbeat:Wait()
            end
            if receipt.State~="verified"then logger.warn("Gummy entry unconfirmed; Gumdrop will not be replayed");error("return",0)end
		end

		walkTo(target, true, 10)
	end
end
local e=getgenv();local p=game.Players.LocalPlayer
if e.FeatherAtlasActionMaintenance and e.FeatherAtlasActionMaintenance.ClaimOriginal then
    local r=e.FeatherAtlasActionMaintenance
    assert(r.Owner==p.UserId and r.Job==game.JobId and r.State=="installed","Native action ownership changed")
    if e.FullHiveReport then e.FullHiveReport.AtlasActionMaintenanceError=nil;e.FullHiveReport.NativeActionsVersion="279"end
    return
end
local getid=getthreadidentity or getidentity;local setid=setthreadidentity or setidentity
local prior=getid and getid();if setid then setid(8)end
local patch=e.AtlasNativeWalkPatch;local button=patch and patch.Anchor
local stopped,callback,before
local ok,why=pcall(function()
    assert(patch and patch.Owner==p.UserId and patch.Job==game.JobId and patch.State=="installed","Native ownership unavailable")
    assert(not e.FullHiveAtlasOwned and not e.AutoHivePendingRequest and not e.FullHiveUncertain and not e.AutoHiveUncertain
        and not e.FullHiveStarRunning and not e.AutoGiftedStarRunning,"Unresolved mutation blocks native maintenance")
    assert(not e.FullHivePending or e.FullHivePending.Name=="RetrievePlayerStats","Pending mutation blocks native maintenance")
    local c=p.Character;local root=c and c:FindFirstChild("HumanoidRootPart")
    local gummy=workspace.Toys["Gummy Bee Claimer"].GummyModel
    assert(root and(root.Position-gummy.Position).Magnitude>30 and root.Position.Y<1000,"Wait for the native Gummy job to finish")
    assert(not e.AtlasGummyEntryReceipt or e.AtlasGummyEntryReceipt.State=="verified","Unresolved Gumdrop entry")
    assert(button and button.Parent,"Atlas Stop control missing")
    local connections=getconnections(button.MouseButton1Click)
    assert(#connections==1 and type(connections[1].Function)=="function","Native Stop callback ambiguous")
    callback=connections[1].Function;before=button.Text==utf8.char(10003)
    if not before then callback();stopped=true;assert(button.Text==utf8.char(10003),"Atlas did not pause")end
    local rs=game.ReplicatedStorage
    return createAtlasActions({env=e,player=p,job=game.JobId,patch=patch,cache=require(rs.ClientStatCache),rs=rs,
        runService=game:GetService("RunService"),gui=require(rs.ScreenInfo):GetScreenGui(),time=os.time,clock=os.clock,
        tables=function()return filtergc("table",{Keys={"SetupSecureCall","ClientStatCache","Toys","Hives"}},false)end,
        claims=function()return filtergc("function",{Constants={"Auto Quest: Claiming"},IgnoreExecutor=false},false)end,
        values=function(f)return debug.getupvalues(f)end,name=function(f)return debug.info(f,"n")end,
        hook=hookfunction,warn=warn},nativeGummyFactory)
end)
local restored,cleanup=true,nil
if stopped then restored,cleanup=pcall(function()if button.Text==utf8.char(10003)then callback()end;assert(button.Text=="","Atlas did not resume")end)end
if setid and prior then setid(prior)end
e.FeatherAtlasActionLiveResult={Owner=p.UserId,Job=game.JobId,Installed=ok,Error=not ok and tostring(why)or nil,
    Restored=restored,CleanupError=not restored and tostring(cleanup)or nil,At=os.time()}
if ok and restored and e.FullHiveReport then
    e.FullHiveReport.AtlasActionMaintenanceError=nil;e.FullHiveReport.NativeActionsVersion="279"
end
