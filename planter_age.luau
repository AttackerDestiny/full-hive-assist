-- Conservative observed growing time. Offline/rejoin gaps never become age.
return function(H)
    local function finite(n)return type(n)=="number"and n==n and n>=0 and n<math.huge end
    local entries=H.state.Ages
    if type(entries)~="table"then entries=H.load and H.load()or{} end
    if type(entries)~="table"then entries={}end
    H.state.Ages=entries
    local lastCheckpoint
    local function key(r)
        local p=r.position
        if type(r.type)~="string"or type(r.field)~="string"or r.field=="Unknown field"or not p then return end
        for _,axis in ipairs({"X","Y","Z"})do local n=p[axis];if type(n)~="number"or n~=n or math.abs(n)==math.huge then return end end
        return r.type..":"..r.field..":"..string.format("%.4f:%.4f:%.4f",p.X,p.Y,p.Z)
    end
    return function(rows,placed,session)
        session=session or H.session
        if not(finite(session)or type(session)=="string"and session~="")then
            for _,r in ipairs(rows)do r.age=nil;r.ageSource="unverified-session"end
            return
        end
        local now=H.clock();assert(finite(now),"Planter observation clock unavailable")
        local nextEntries,counts={},{}
        for _,r in ipairs(rows)do local k=key(r);if k then counts[k]=(counts[k]or 0)+1 end end
        for _,r in ipairs(rows)do
            local k=key(r);local growth=r.growth
            if k and counts[k]==1 and finite(growth)and growth<=1 then
                local old=entries[k];local age,source=0,"observed-minimum"
                if type(old)=="table"and finite(old.Age)and old.Age<=31536000
                    and finite(old.Growth)and old.Growth<=growth and old.Growth<=1
                    and(old.Job~=H.job or old.Session~=session or old.Actor==r.actor)then
                    age=old.Age;source="restored-checkpoint"
                    if old.Job==H.job and old.Session==session and finite(old.Clock)and old.Clock<=now then age+=now-old.Clock;source=old.Source or"observed-minimum"end
                end
                local birth=placed and placed[r.actor]
                if type(birth)=="table"and birth.Job==H.job and(birth.Session==nil or birth.Session==session)and finite(birth.At)and birth.At<=now then
                    age=math.max(age,now-birth.At);source="verified-placement"
                    birth.Session=session
                end
                r.age=age;r.ageSource=source
                nextEntries[k]={Age=age,Growth=growth,Actor=r.actor,Job=H.job,Session=session,Clock=now,Source=source}
            else r.age=nil;r.ageSource="unverified-identity"end
        end
        entries=nextEntries;H.state.Ages=entries
        -- Checkpoint once per observed minute, or when actors/identity change.
        local marks={};local disk={}
        for k,v in pairs(entries)do
            marks[#marks+1]=k..":"..tostring(v.Actor)..":"..v.Job..":"..tostring(v.Session)..":"..math.floor(v.Age/60)
            disk[k]={Age=v.Age,Growth=v.Growth,Actor=v.Actor,Job=v.Job,Session=v.Session,Source=v.Source}
        end
        table.sort(marks);local checkpoint=table.concat(marks,"|")
        if checkpoint~=lastCheckpoint then
            lastCheckpoint=checkpoint
            if H.save then H.save(disk)end
        end
    end
end
