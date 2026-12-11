-- Proof for an already attempted Keep Old; never sends or retries a decision.
local M={}
local function key(v)
    if type(v)~="table"then return type(v)..":"..tostring(v)end
    local keys={};for k in pairs(v)do keys[#keys+1]=k end
    table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
    local out={};for _,k in ipairs(keys)do out[#out+1]=key(k).."="..key(v[k])end
    return "{"..table.concat(out,";").."}"
end
local function fingerprint(v)
    if type(v)~="table"or type(v.Type)~="string"or type(v.Mods)~="table"then return nil end
    return key({Type=v.Type,Mods=v.Mods})
end
function M.prove(receipt,first,second,getGroup,owner,job)
    if type(receipt)~="table"or receipt.Kind~="keep-amulet"or receipt.Name~="ClientRejectAmulet"
        or receipt.Owner~=owner or receipt.Job~=job or type(receipt.Started)~="number"or receipt.Started~=receipt.Started
        or receipt.Item~=(receipt.Offer and receipt.Offer.Type)then
        return false,"Receipt identity/kind is not eligible"
    end
    local before,offer=fingerprint(receipt.Before),fingerprint(receipt.Offer)
    if not before or not offer then return false,"Original receipt baseline unavailable"end
    local ok,group=pcall(getGroup,receipt.Offer.Type)
    local oldOK,oldGroup=pcall(getGroup,receipt.Before.Type)
    if not ok or not oldOK or oldGroup~=group or not(group=="Ant"or group=="King Beetle"or group=="Star"or group=="Moon")then
        return false,"Amulet group unavailable"
    end
    local snapshots={first,second}
    for i=1,2 do
        local s=snapshots[i]
        if type(s)~="table"or type(s.Amulets)~="table"or fingerprint(s.Amulets[group])~=before then
            return false,"Original equipped amulet is not confirmed"
        end
        if s.IncomingAmulets~=nil and type(s.IncomingAmulets)~="table"then return false,"Incoming offer state unknown"end
        local valid=true
        local function walk(v,depth)
            if type(v)~="table"then return end
            if depth>4 then valid=false;return end
            local f=fingerprint(v)
            if f then if f==offer then valid=false end;return end
            for _,x in pairs(v)do walk(x,depth+1)end
        end
        walk(s.IncomingAmulets,0)
        if not valid then return false,"Original offer is still pending or unknown"end
    end
    return true,group
end
local function copy(t)
    if type(t)~="table"then return t end
    local out={};for k,v in pairs(t)do out[k]=copy(v)end;return out
end
function M.try(H)
    local e=H.env
    local r=e.FullHiveUncertain
    if e.FullHiveRunning or e.FullHivePending or e.AutoHivePendingRequest or e.AutoHiveUncertain
        or e.FullHiveStarRunning or e.AutoGiftedStarRunning or type(r)~="table"or r.Kind~="keep-amulet"then return false end
    if r.Owner~=H.owner or r.Job~=H.job then return false end
    local ok,first,second=pcall(function()
        local a=H.refresh();H.wait(0.3);return a,H.refresh()
    end)
    if not ok then e.FullHiveAmuletRepair={State="blocked",Reason=tostring(first)};return false end
    local proven,group=M.prove(r,first,second,H.getGroup,H.owner,H.job)
    if not proven or e.FullHiveUncertain~=r or e.FullHivePending or e.AutoHivePendingRequest
        or e.AutoHiveUncertain or e.FullHiveStarRunning or e.AutoGiftedStarRunning or e.FullHiveRunning then
        e.FullHiveAmuletRepair={State="blocked",Reason=group};return false
    end
    local archive={At=os.time(),NoReplay=true,Outcome="original-retained-no-server-offer",Original=copy(r),
        FirstCurrent=copy(first.Amulets[group]),SecondCurrent=copy(second.Amulets[group])}
    e.FullHiveAmuletReconciliations=e.FullHiveAmuletReconciliations or{}
    local id=tostring(H.owner)..":"..H.job..":"..tostring(r.Started)..":"..r.Name
    if e.FullHiveAmuletReconciliations[id]then return false end
    e.FullHiveAmuletReconciliations[id]=archive
    e.FullHiveUncertain=nil
    local closed,why=pcall(H.dismiss,r.Offer)
    e.FullHiveAmuletRepair={State="verified",Archive=id,NoReplay=true,PopupCleanupError=not closed and tostring(why)or nil}
    return true
end
return M
