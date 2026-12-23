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
