-- Stateful adapter for Bee Swarm Simulator's current Auto Jelly UI.
-- The host supplies native UI operations. Every mutation is confirmed by a fresh read.
local M={}
local function copySet(list)
    local out={}
    for _,name in ipairs(list or {})do
        assert(type(name)=="string"and name~="","Invalid Auto Jelly bee type")
        assert(not out[name],"Duplicate Auto Jelly target: "..name)
        out[name]=true
    end
    return out
end
local function listSet(set)
    local out={};for name in pairs(set)do out[#out+1]=name end;table.sort(out);return out
end
local function sameSet(a,b)
    for k in pairs(a)do if not b[k]then return false end end
    for k in pairs(b)do if not a[k]then return false end end
    return true
end
function M.new(H)
    assert(type(H)=="table"and type(H.read)=="function","Auto Jelly native reader unavailable")
    local R={Selected={},Enabled=false,RequireGiftedOnly=false}
    local function read()
        local v=H.read();assert(type(v)=="table"and type(v.selected)=="table"
            and type(v.enabled)=="boolean"and type(v.requireGiftedOnly)=="boolean",
            "Auto Jelly UI state is unavailable or ambiguous")
        local selected=copySet(v.selected)
        local modifiers=type(v.modifiers)=="table"and v.modifiers or {}
        for name,value in pairs(modifiers)do assert(value==false,"Unexpected Auto Jelly modifier enabled: "..tostring(name))end
        return {selected=selected,enabled=v.enabled,requireGiftedOnly=v.requireGiftedOnly,modifiers=modifiers}
    end
    local function confirm(expected)
        local now=read()
        assert(now.enabled==expected.enabled,"Auto Jelly enabled state did not synchronize")
        assert(now.requireGiftedOnly==expected.requireGiftedOnly,"Auto Jelly gifted option did not synchronize")
        assert(sameSet(now.selected,expected.selected),"Auto Jelly selected list did not synchronize")
        for k,v in pairs(now.modifiers)do assert(v==false,"Unexpected Auto Jelly modifier enabled: "..tostring(k))end
        R.Selected=now.selected;R.Enabled=now.enabled;R.RequireGiftedOnly=now.requireGiftedOnly
        return now
    end
    function R.read()return read()end
    function R.setEnabled(value)
        value=value==true;local now=read()
        if now.enabled~=value then assert(type(H.setEnabled)=="function","Auto Jelly enable control unavailable");H.setEnabled(value)end
        local expected={selected=now.selected,enabled=value,requireGiftedOnly=now.requireGiftedOnly}
        return confirm(expected)
    end
    function R.setRequireGiftedOnly(value)
        value=value==true;local now=read()
        if now.requireGiftedOnly~=value then assert(type(H.setRequireGiftedOnly)=="function","Auto Jelly gifted option unavailable");H.setRequireGiftedOnly(value)end
        local expected={selected=now.selected,enabled=now.enabled,requireGiftedOnly=value}
        return confirm(expected)
    end
    function R.setTargets(targets)
        local desired=copySet(targets);local now=read()
        assert(now.requireGiftedOnly==true,"Auto Jelly Require Gifted Only must be enabled before selecting targets")
        assert(type(H.select)=="function"and type(H.unselect)=="function","Auto Jelly bee list controls unavailable")
        for name in pairs(now.selected)do if not desired[name]then H.unselect(name);local after=read();assert(not after.selected[name],"Auto Jelly target did not unselect: "..name);now=after end end
        for name in pairs(desired)do if not now.selected[name]then H.select(name);local after=read();assert(after.selected[name],"Auto Jelly target did not select: "..name);now=after end end
        return confirm({selected=desired,enabled=now.enabled,requireGiftedOnly=true})
    end
    function R.removeTarget(name)
        local now=read();assert(now.selected[name],"Auto Jelly target is not selected: "..tostring(name));assert(type(H.unselect)=="function","Auto Jelly bee list control unavailable");H.unselect(name);local after=read();assert(not after.selected[name],"Auto Jelly target did not unselect: "..name);R.Selected=after.selected;return after
    end
    function R.begin(targets)
        local now=read();R.setEnabled(false);R.setRequireGiftedOnly(true);R.setTargets(targets);R.setEnabled(true);return read()
    end
    function R.endStage()
        local now=read();R.setEnabled(false);if next(now.selected)then assert(type(H.unselect)=="function","Auto Jelly bee list control unavailable");for name in pairs(now.selected)do H.unselect(name);local after=read();assert(not after.selected[name],"Auto Jelly stage clear failed: "..name);end end;R.setRequireGiftedOnly(false);local final=read();assert(next(final.selected)==nil,"Auto Jelly stage did not clear");return final
    end
    function R.snapshot()local now=read();return{selected=listSet(now.selected),enabled=now.enabled,requireGiftedOnly=now.requireGiftedOnly}end
    function R.restore(snapshot)
        assert(type(snapshot)=="table"and type(snapshot.selected)=="table","Invalid Auto Jelly snapshot")
        local now=read();assert(type(H.select)=="function"and type(H.unselect)=="function","Auto Jelly bee list controls unavailable")
        for name in pairs(now.selected)do local keep=false;for _,wanted in ipairs(snapshot.selected)do if wanted==name then keep=true end end;if not keep then H.unselect(name)end end
        for _,name in ipairs(snapshot.selected)do local fresh=read();if not fresh.selected[name]then H.select(name)end end
        if type(H.setRequireGiftedOnly)=="function"then H.setRequireGiftedOnly(snapshot.requireGiftedOnly==true)end
        if type(H.setEnabled)=="function"then H.setEnabled(snapshot.enabled==true)end
        return confirm({selected=copySet(snapshot.selected),enabled=snapshot.enabled==true,requireGiftedOnly=snapshot.requireGiftedOnly==true})
    end
    function R.withAutoOff(fn)
        assert(type(fn)=="function","Auto Jelly recovery callback unavailable")
        local before=R.snapshot()
        R.setEnabled(false)
        local ok,a,b=pcall(fn)
        -- Recovery is allowed to fail, but its temporary OFF state must never
        -- leak into the next objective.  Restore the exact selected set and
        -- modifier/enabled state with read-back confirmation before returning.
        local restored,why=pcall(function()R.restore(before)end)
        if not restored then error(why,0)end
        if not ok then error(a,0)end
        return a,b
    end
    return R
end
M.copySet=copySet;M.sameSet=sameSet;M.listSet=listSet;return M

