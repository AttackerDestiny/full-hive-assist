-- Native callbacks only. Cached bindings avoid repeated UI/GC discovery per tick.
return function(H)
    local cached,nextAt={},0
    local anchor
    local function numberRow(d)
        if H.number then
            local row,why,detected=H.number(d.label,d.key)
            if detected then assert(row,why);return row end
        end
        local found
        for _,root in ipairs(H.roots())do for _,label in ipairs(root:QueryDescendants("TextLabel"))do
            if label.Text:match("^%s*(.-)%s*$")==d.label then
                local frame=label.Parent;local button=frame:FindFirstChild("Button");local value=frame:FindFirstChild("Value")
                if button and button:IsA("TextButton")and value then
                    for _,c in ipairs(H.connections(button.MouseButton1Down))do if type(c.Function)=="function"then
                        for _,fn in pairs(H.values(c.Function))do if type(fn)=="function"then
                            local cell,key,minValue,maxValue
                            for _,v in pairs(H.values(fn))do
                                -- Official Atlas keeps this drag callback's exact
                                -- native captures together in its VM constant array.
                                -- Match all three owned widgets before interpreting it.
                                if type(v)=="table"and rawget(v,1)==frame
                                    and rawget(v,5)==frame:FindFirstChild("Indicator")and rawget(v,8)==value
                                    and rawget(v,10)==d.key and type(rawget(v,9))=="table"
                                    and type(rawget(rawget(v,9),d.key))=="number"
                                    and type(rawget(v,2))=="number"and type(rawget(v,3))=="number"then
                                    assert(not cell or cell==rawget(v,9),"Ambiguous native slider captures")
                                    cell=rawget(v,9);key=true;minValue=rawget(v,2);maxValue=rawget(v,3)
                                end
                                if v==d.key then key=true end
                                if type(v)=="table"and type(rawget(v,d.key))=="number"then
                                    assert(not cell or cell==v,"Ambiguous slider state");cell=v
                                end
                            end
                            if cell and key then
                                assert(not found or found.Callback==fn,"Ambiguous native slider: "..d.key)
                                found={Cell=cell,Key=d.key,Callback=fn,Button=button,Frame=frame,Value=value,Slider=true,Min=minValue,Max=maxValue}
                            end
                        end end
                    end end
                end
            end
        end end
        assert(found,"Native slider unavailable: "..d.key)
        return found
    end
    local function binding(d)
        local id=d.tab..":"..d.key
        local row=cached[id]
        if row and row.Error then error(row.Error,0)end
        if row and row.Button.Parent then return row end
        local ok,result=pcall(function()return d.kind=="slider"and numberRow(d)or H.named(d.label,d.key)end)
        if not ok then
            -- Atlas creates its controls before exposing the native window.
            -- Selecting a tab cannot repair an unreadable callback capture.
            -- Keep the diagnostic for this UI lifecycle without taking over
            -- the user's selected tab or repeating the failed discovery.
            cached[id]={Error=tostring(result)}
            error(result,0)
        end
        cached[id]=result;return result
    end
    local busy,appliedRevision
    local function apply(s)
        nextAt=H.clock()+10
        if H.anchor then
            local current=assert(H.anchor(),"Atlas condition control anchor unavailable")
            if current~=anchor then cached={};anchor=current end
        end
        local f=H.policy.facts(s,H.types,H.jumpPower())
        local report={At=H.time(),Bees=f.bees,Discovered=f.discovered,Legendary=f.legendary,Mythic=f.mythic,Controls={}}
        H.report(report)
        local plan=H.policy.plan(f)
        if H.enabled then
            -- Some quest and loot rows only appear after completion. OFF also
            -- applies before those milestones and before Vicious reaches 12.
            local present={}
            for _,d in ipairs(plan)do present[d.key]=true end
            for _,feature in ipairs(H.policy.featureList or {})do
                if not present[feature.key] and not H.enabled(feature.key) then
                    table.insert(plan,{tab=feature.group,key=feature.key,label=feature.nativeLabel or feature.label,kind="toggle",value=false,offOnly=true})
                end
            end
        end
        for _,d in ipairs(plan)do
            if H.blocked()then report.Deferred=true;break end
            local disabled=H.enabled and not H.enabled(d.key)
            if disabled and d.kind=="slider" then
                report.Controls[d.key]={Managed=false,Observed="unmanaged"}
                continue
            end
            if d.offOnly and not disabled then continue end
            local ok,why=pcall(H.access,function()
                local row=binding(d)
                if H.enabled and not H.enabled(d.key) then
                    if d.kind=="slider" then return end
                    d.value=false
                elseif d.offOnly then return end
                local before
                if row.NativeDirect then before=row.Read()else before=rawget(row.Cell,row.Key)end
                assert(type(before)==type(d.value),"Native setting type changed")
                if before~=d.value then
                    if row.Headless or row.NativeDirect then row.Set(d.value)
                    elseif row.Slider then
                        local min=row.Min or 1
                        local max=row.Max or(d.key=="windymax"and 25 or d.key=="mondochicktime"and 15 or 12)
                        assert(d.value>=min and d.value<=max and max>min,"Native slider bounds do not cover desired value")
                        local frame=row.Frame
                        assert(frame.AbsoluteSize.X>0,"Slider is not laid out")
                        local x=frame.AbsolutePosition.X+math.clamp((d.value-min+0.001)/(max-min),0,1)*frame.AbsoluteSize.X
                        row.Callback({Position=Vector2.new(x,frame.AbsolutePosition.Y)})
                    else row.Callback()end
                end
                local after
                if row.NativeDirect then after=row.Read()else after=rawget(row.Cell,row.Key)end
                assert(after==d.value,"Native control did not confirm: "..d.label)
                if row.Headless or row.NativeDirect then assert(row.Read()==after,"Headless native setting disagrees")
                elseif row.Slider then assert(tonumber(row.Value.Text)==after,"Native slider UI disagrees")
                else assert(row.Button.Text==(after and utf8.char(10003)or""),"Native checkbox UI disagrees")end
                report.Controls[d.key]={Desired=d.value,Observed=after,Changed=before~=after}
            end)
            if not ok then report.Controls[d.key]={Desired=d.value,Error=tostring(why)}end
            if not ok or not report.Controls[d.key] or report.Controls[d.key].Changed then H.wait()end
        end
        return not report.Deferred
    end
    return function(s,revision)
        if busy or H.blocked()then return end
        if H.clock()<nextAt and (revision==nil or revision==appliedRevision)then return true end
        busy=true
        local ok,complete=pcall(apply,s)
        busy=false
        if not ok then error(complete,0)end
        if complete then appliedRevision=revision end
        return complete
    end
end
