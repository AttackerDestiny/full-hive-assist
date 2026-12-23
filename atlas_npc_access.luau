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
