-- Native planter records and Feather travel; no Atlas nectar planner is used.
return function(H)
    local rs=game.ReplicatedStorage
    local native=H.load(rs.LocalPlanters)
    local types=H.load(rs.PlanterTypes).GetTypes()
    local actives=H.load(rs.PlayerActives)
    local getupvalues=debug.getupvalues or getupvalues
    assert(type(getupvalues)=="function","Native planter records unavailable")
    local records=getupvalues(native.CheckForNearbyHarvestablePlanters)[1]
    assert(type(records)=="table","Native planter record table unavailable")
    local items,display={},{ }
    items.Ticket="TicketPlanter"
    local importedRewards=false
    local observeAges=H.ages({state=H.env.FullHivePlanterState,job=game.JobId,clock=H.clock,
        load=H.loadAges,save=function(entries)
            if H.saveAges then
                local ok=H.saveAges(entries)
                H.report.PlanterAgePersistence=ok and"saved"or"unavailable; active-session ages only"
            end
        end})
    for _,id in ipairs(H.policy.order)do items[H.policy.names[id]]=H.policy.items[id]end
    for name,info in pairs(types)do display[name]=info.DisplayName end
    local atlasRow
    local function atlasEnabled()
        return H.access(function()
            if not atlasRow or not atlasRow.Button or not atlasRow.Button.Parent then atlasRow=H.atlasRow("Auto Planters","enabled")end
            return rawget(atlasRow.Cell,atlasRow.Key)
        end)
    end
    local function setAtlas(value)
        H.setAtlas("Auto Planters","enabled",value)
    end
    local function fieldAt(pos)
        local result
        for _,zone in ipairs(workspace.FlowerZones:GetChildren())do
            if zone:IsA("BasePart")then
                local p=zone.CFrame:PointToObjectSpace(pos)
                if H.policy.insidePoint(p.X,p.Y,p.Z,zone.Size.X/2,zone.Size.Z/2)then
                    if result then return nil end
                    result=zone.Name
                end
            end
        end
        return result
    end
    local function allowed(field,s)
        if not H.policy.nectar(field)then return false end
        local part=workspace.FlowerZones:FindFirstChild(field)
        if not part or not part:IsA("BasePart")then return false end
        if field=="Coconut Field"then return H.coconutAllowed(s)==true end
        local name=H.policy.fieldGates[field]
        if not name then return true end
        local gates=workspace:FindFirstChild("Gates")
        local gate=gates and gates:FindFirstChild(name)
        local req=gate and gate:FindFirstChild("Requirements")
        if not req then return false end
        local ok,yes=pcall(function()return H.reqs.Check(s,H.load(req))end)
        return ok and yes==true
    end
    local function snapshot(s,state)
        if not importedRewards then
            for id,at in pairs(H.rewardHistory and H.rewardHistory()or{})do
                local name=H.policy.names[id];local key=name and("CausticHarvest:"..name)
                if key and(not tonumber(state.LastFields[key])or tonumber(state.LastFields[key])<at)then
                    state.LastFields[key]=tostring(at)
                end
            end
            importedRewards=true
        end
        if type(s.Eggs.CausticWax)=="number"and s.Eggs.CausticWax>=1
            and state.LastFields.FirstCaustic~="verified"then
            state.LastFields.FirstCaustic="verified"
            H.saveHistory(state.LastFields)
        end
        -- LoadPlanter replaces this owner list; keep the known closure, not a stale table.
        records=getupvalues(native.CheckForNearbyHarvestablePlanters)[1]
        if type(records)~="table"then return nil end
        local f,c=H.buildFacts(s)
        if H.catalogForPlanters then c=H.catalogForPlanters(f,c)end
        local rows,available,access,nectar,colors,degradation={},{},{},{},{},{}
        for _,v in pairs(records)do
            if v.IsMine==true and v.Active==true then
                if v.Owner~=H.player or not v.ActorID or not types[v.Type]or not v.BulbPart or not v.BulbPart.Parent then return nil end
                local field=fieldAt(v.Pos)
                field=field or "Unknown field"
                rows[#rows+1]={actor=v.ActorID,type=v.Type,field=field,growth=v.GrowthPercent,
                    degradation=v.FieldDeg,part=v.BulbPart,position=v.Pos}
                local seconds=H.policy.nectarGrowthSeconds(rows[#rows],types)
                rows[#rows].growthHours=seconds and seconds/3600 or nil
                degradation[field]=v.FieldDeg
            end
        end
        table.sort(rows,function(a,b)return tostring(a.actor)<tostring(b.actor)end)
        observeAges(rows,state.PlantedAt,s.LoadTime)
        for name,info in pairs(types)do
            local item=items[name]
            if not item and info.Reusable==true then
                -- Bind additional reusable planters only through native active costs.
                local active=actives.Get(info.DisplayName)
                local cost=active and active.Cost
                if cost and cost.Category=="Eggs"and cost.Amount==1 then item=cost.Type;items[name]=item end
            end
            if item and(info.Reusable==true or name=="Ticket")then available[name]=type(s.Eggs[item])=="number"and s.Eggs[item]>=1 end
        end
        for name,fields in pairs(H.policy.fields)do
            local seconds=H.nectarSeconds(name)
            if type(seconds)~="number"then return nil end
            nectar[name]=seconds/3600
            for _,field in ipairs(fields)do access[field]=allowed(field,s)end
        end
        for field,v in pairs(state.Degradation or{})do
            if not degradation[field]then degradation[field]=math.max(0,v.Value-(H.clock()-v.At)/86400)end
        end
        local fieldColors={Blue={"Blue Flower Field","Bamboo Field","Pine Tree Forest","Stump Field"},
            Red={"Mushroom Field","Strawberry Field","Rose Field","Pepper Patch"},
            White={"Sunflower Field","Dandelion Field","Spider Field","Pineapple Patch","Coconut Field"}}
        for color,fields in pairs(fieldColors)do for _,field in ipairs(fields)do colors[field]={[color]=1}end end
        return {capacity=f.capacity,owned=f.ownedGear,inventory=s.Eggs,catalog=c,active=rows,available=available,allowed=access,
            nectar=nectar,types=types,colors=colors,lastFields=state.LastFields,degradation=degradation,items=items,session=s.LoadTime,now=os.time()}
    end
    local function row(p,f)
        for _,v in ipairs(f.active)do if v.actor==p.actor then return v end end
    end
    local function move(p,f)
        assert(allowed(p.field,H.cached()),"Planter field entry is locked")
        if p.kind=="harvest"then
            -- Approach the native actor's ground position, not the tall growing bulb.
            local v=assert(row(p,f))
            local marker=Instance.new("Part")
            marker.Name="FeatherPlanterApproach";marker.Size=Vector3.new(1,1,1)
            marker.Anchored=true;marker.CanCollide=false;marker.CanTouch=false;marker.CanQuery=false;marker.Transparency=1
            marker.Position=v.position+Vector3.new(0,3.5,0);marker.Parent=workspace
            local ok,why=pcall(H.move,marker,true)
            marker:Destroy();H.land()
            if not ok then error(why,0)end
        else H.move(workspace.FlowerZones:FindFirstChild(p.field));H.land()end
    end
    local function canDispatch(p,f)
        if not allowed(p.field,H.cached())then return false end
        if fieldAt(H.root().Position)~=p.field then return false end
        if p.kind=="harvest"then
            local v=row(p,f)
            return v and(v.growth>=1 or p.nectarHarvest==true and v.type~="Ticket"and v.growth>0 and H.policy.nectarHarvestReady(v,types)
                and H.policy.baseFour(f.owned)and not H.policy.materialGoal(f.owned,f.inventory,f.catalog,f.lastFields,f.now))
                and(H.root().Position-v.position).Magnitude<=12 or false
        end
        if p.type=="Ticket"and not H.policy.ticketAllowed(f.capacity)then return false end
        local active=actives.Get(display[p.type])
        local cost=active and active.Cost
        return active and cost and cost.Type==items[p.type]and cost.Category=="Eggs"and cost.Amount==1
            and active:CanActivate()==true or false
    end
    local function loot(p,old)
        H.report.Activity="Collecting planter rewards in "..p.field
        if H.report.Planters then H.report.Planters.Status=H.report.Activity end
        local started,last=H.clock(),H.clock()
        local seen={}
        while H.clock()-started<30 do
            H.check()
            if not H.enabled()or not allowed(p.field,H.cached())then break end
            local root=H.root()
            local list={}
            local hook=H.env.FullHiveTokenVisualHook
            local owner=hook and hook.Owner
            local tracked=owner and owner.Enabled and owner.Tracked
            if tracked and tracked.Refresh then tracked.Refresh()end
            if tracked then for token in pairs(tracked.tokens or{})do list[#list+1]=token end end
            local folder=workspace:FindFirstChild("Collectibles")
            for _,token in ipairs(folder and folder:GetChildren()or{})do if token:IsA("BasePart")then list[#list+1]=token end end
            local best,distance
            for _,token in ipairs(list)do
                local virtual=type(token)=="table"and token.Name==true
                if not seen[token]and(virtual or typeof(token)=="Instance"and token.Parent)then
                    local pos=token.Position
                    if pos and(pos-old.position).Magnitude<55 and fieldAt(pos)==p.field then
                        local d=(root.Position-pos).Magnitude
                        if not best or d<distance then best,distance=token,d end
                    end
                end
            end
            if best then
                last=H.clock();seen[best]=true
                local hum=root.Parent:FindFirstChildOfClass("Humanoid")
                if not hum then break end
                hum:MoveTo(best.Position)
                local untilAt=H.clock()+math.min(3,1+distance/math.max(1,hum.WalkSpeed))
                repeat H.wait(0.05);H.check()until(H.root().Position-best.Position).Magnitude<3 or H.clock()>=untilAt
            elseif H.clock()-started>=3 and H.clock()-last>=1.5 then break
            else H.wait(0.15)end
        end
    end
    return H.runtime({env=H.env,report=H.report,owner=H.player.UserId,job=game.JobId,policy=H.policy,
        enabled=H.enabled,dryRun=H.dryRun,blocked=H.blocked,clock=H.clock,wait=H.wait,
        acquire=H.acquire,release=H.release,refresh=H.refresh,facts=snapshot,move=move,canDispatch=canDispatch,
        atlasEnabled=atlasEnabled,setAtlas=setAtlas,saveHistory=H.saveHistory,loot=loot,
        dispatch=function(p,f)
            H.check();H.assertPaused()
            assert(canDispatch(p,f),"Planter final location/entry/growth changed; no replay")
            if p.kind=="harvest"then H.events.PlanterModelCollect:FireServer(p.actor)
            else H.events.PlayerActivesCommand:FireServer({Name=display[p.type]})end
        end})
end
