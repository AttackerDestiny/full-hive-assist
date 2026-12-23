local createNPCAccess=(function()
-- Job admission, not a retry mechanism: an NPC must have a usable walking route.
-- Memoize by actual standing surface and access/settings facts, not a timer.
return function(H)
    local cache=setmetatable({},{__mode="k"})
    return function(label,part)
        if H.mode()~="Walk"then return true end
        local from=H.position()
        if(from-part.Position).Magnitude<=12 then return true end
        local support=H.support()
        if not support then return false end
        local signature=H.signature()
        local row=cache[support]
        if not row or row.Signature~=signature then row={Signature=signature,Destinations={}};cache[support]=row end
        local entry=row.Destinations[label]
        if entry and entry.Target==part.Position then return entry.Allowed end
        local path=H.path(from,part.Position)
        local allowed=type(path)=="table"and #path>0
        row.Destinations[label]={Target=part.Position,Allowed=allowed}
        H.report(label,allowed,signature)
        return allowed
    end
end

end)()
local createNPCClaim=(function()
-- One reachable NPC interaction. No retry loop, timed backoff or alternative route.
return function(H)
    return function(label)
        local npc=H.npc(label)
        local part=npc and npc:FindFirstChild("Platform")
        if not part then return false end
        local alert=part.AlertPos.AlertGui.ImageLabel
        if alert.ImageTransparency~=0 and not(label=="Polar Bear"and not H.visited(label))then return false end
        if not H.access(label,part)then return false end
        H.travel(part.Position,label)
        if(H.position()-part.Position).Magnitude>12 then return false end
        if alert.ImageTransparency~=0 and not(label=="Polar Bear"and not H.visited(label))then return false end
        H.log(label)
        H.activate(npc)
        if not H.dialog.Visible and not H.dialogOpened()then
            H.report(label,"dialog-not-opened");return false
        end
        H.skip(H.dialog,true)
        H.changed()
        H.report(label,H.dialog.Visible and "dialog-still-open"or"dialog-finished")
        return not H.dialog.Visible
    end
end

end)()
local e=getgenv();local player=game.Players.LocalPlayer
local installed=e.AtlasNPCClaimFix
if installed then assert(installed.Owner==player.UserId and installed.Job==game.JobId,"NPC fix owner changed");return end
local patch=assert(e.AtlasNativeWalkPatch,"Verified native walking binding unavailable")
local actions=assert(e.FeatherAtlasActionMaintenance,"Verified native action binding unavailable")
assert(patch.Owner==player.UserId and patch.Job==game.JobId and actions.Owner==player.UserId and actions.Job==game.JobId,"Native ownership changed")
assert(not e.FullHiveAtlasOwned and not e.FullHiveUncertain and not e.AutoHiveUncertain and not e.AutoHivePendingRequest
    and not e.FullHiveStarRunning and not e.AutoGiftedStarRunning,"Unresolved spending blocks native claim maintenance")
assert(not e.FullHivePending or e.FullHivePending.Name=="RetrievePlayerStats","Pending mutation blocks maintenance")
local getid=getthreadidentity or getidentity;local setid=setthreadidentity or setidentity
local function access(f,...)
    local before=getid();setid(8);local r=table.pack(pcall(f,...));setid(before)
    assert(r[1],r[2]);return table.unpack(r,2,r.n)
end
access(function()
    local target=actions.ClaimTarget
    if not target then for _,f in ipairs(filtergc("function",{Upvalues={actions,actions.ClaimOriginal},IgnoreExecutor=false},false))do
        if isfunctionhooked(f)then assert(not target,"Ambiguous owned NPC hook");target=f end
    end end
    assert(target,"Exact native NPC target unavailable")
    local api,gui,logger,skip,travel,questData
    for _,v in pairs(debug.getupvalues(actions.ClaimOriginal))do
        if type(v)=="table"then
            if type(rawget(v,"NPCs"))=="function"and rawget(v,"ClientStatCache")then api=v end
            if typeof(rawget(v,"Dialog"))=="Instance"then gui=v end
            if type(rawget(v,"log"))=="function"and type(rawget(v,"warn"))=="function"then logger=v end
            if rawget(v,"data")~=nil or rawget(v,"data2")~=nil then questData=v end
        elseif type(v)=="function"and islclosure(v)then
            local constants={};for _,c in pairs(debug.getconstants(v))do if type(c)=="string"then constants[c]=true end end
            if constants.OptionFrame and constants.IncrementDialogue then skip=v end
            if constants.fasttween and constants.stopface then travel=v end
        end
    end
    assert(api and gui and logger and skip and travel,"Native NPC protocol binding incomplete")
    assert(not gui.Dialog.Visible,"Finish the native NPC dialog before maintenance")
    local before=patch.Anchor.Text==utf8.char(10003)
    local clicks=getconnections(patch.Anchor.MouseButton1Click)
    assert(#clicks==1 and type(clicks[1].Function)=="function","Native pause callback unavailable")
    local pause=clicks[1].Function
    if not before then pause();assert(patch.Anchor.Text==utf8.char(10003),"Atlas did not pause")end
    local r={Owner=player.UserId,Job=game.JobId,State="preparing",At=os.time(),Admission={},Dialogs={}}
    e.AtlasNPCClaimFix=r
    local ok,why=pcall(function()
        local function position()return player.Character.HumanoidRootPart.Position end
        local function support()
            local opt=RaycastParams.new();opt.FilterType=Enum.RaycastFilterType.Exclude;opt.FilterDescendantsInstances={player.Character}
            opt.RespectCanCollide=true;local hit=workspace:Raycast(position(),Vector3.new(0,-10,0),opt)
            return hit and hit.Instance
        end
        local function signature()
            local stats=api.ClientStatCache:Get();local names={}
            for name,value in pairs(stats.Badges or{})do names[#names+1]=name..":"..tostring(value)end
            table.sort(names)
            local vars=patch.Config.vars;local h=player.Character:FindFirstChildOfClass("Humanoid")
            return tostring(vars.cannon)..":"..tostring(vars.jumpshortcuts)..":"..tostring(h.JumpPower)..":"..tostring(stats.UnlockedCells)..":"..table.concat(names,",")
        end
        local route=createNPCAccess({position=position,support=support,signature=signature,mode=function()return patch.Config.vars.movement end,
            path=function(from,to)return patch.FeatherBinding.find(from,to,patch.Config.vars.cannon==true)end,
            report=function(label,allowed,sig)r.Admission[label]={Allowed=allowed,Signature=sig}end})
        local claim=createNPCClaim({npc=function(name)return name=="Onett"and(workspace.NPCs:FindFirstChild("Onett With Stickers")or workspace.NPCs.Onett)or workspace.NPCs:FindFirstChild(name)end,
            position=position,access=route,travel=travel,visited=function(name)return(api.ClientStatCache:Get().NPCs or{})[name]end,
            log=function(label)logger.log("Auto Quest: Claiming",label)end,dialog=gui.Dialog,skip=skip,
            activate=function(npc)
                assert((position()-npc.Platform.Position).Magnitude<=12,"NPC is no longer nearby")
                local old=getid();setid(5);local ok,err=pcall(api.NPCs,player,npc);setid(old);assert(ok,err)
            end,
            dialogOpened=function()
                local event=Instance.new("BindableEvent");local done=false
                local c=gui.Dialog:GetPropertyChangedSignal("Visible"):Connect(function()if gui.Dialog.Visible then event:Fire()end end)
                task.delay(2,function()if not done then event:Fire()end end)
                if not gui.Dialog.Visible then event.Event:Wait()end
                done=true;c:Disconnect();event:Destroy();return gui.Dialog.Visible
            end,
            changed=function()if questData then questData.data=nil;questData.data2=nil;questData.time=nil end end,
            report=function(label,state)r.Dialogs[label]={State=state,At=os.time()}end})
        r.Target=target;r.Original=hookfunction(target,claim);r.State="installed"
    end)
    if not before and patch.Anchor.Text==utf8.char(10003)then pause()end
    r.Restored=(patch.Anchor.Text==utf8.char(10003))==before
    r.Error=not ok and tostring(why)or nil
    assert(ok and r.Restored,r.Error or"Atlas pause was not restored")
end)
