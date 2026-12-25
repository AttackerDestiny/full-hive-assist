-- Pure planter scheduling. All ownership, growth and field access come from live facts.
local P={}
P.order={"Plastic Planter","Red Clay Planter","Blue Clay Planter","TackyPlanter","Pesticide Planter"}
P.items={["Plastic Planter"]="PlasticPlanter",["Red Clay Planter"]="Red ClayPlanter",["Blue Clay Planter"]="Blue ClayPlanter",TackyPlanter="TackyPlanter",["Pesticide Planter"]="PesticidePlanter"}
P.names={["Plastic Planter"]="Plastic",["Red Clay Planter"]="Red Clay",["Blue Clay Planter"]="Blue Clay",TackyPlanter="Tacky",["Pesticide Planter"]="Pesticide"}
P.fields={Comforting={"Dandelion Field","Bamboo Field","Pine Tree Forest"},Motivating={"Mushroom Field","Spider Field","Rose Field","Stump Field"},Satisfying={"Sunflower Field","Pineapple Patch","Pumpkin Patch"},Refreshing={"Blue Flower Field","Strawberry Field","Coconut Field"},Invigorating={"Clover Field","Cactus Field","Mountain Top Field","Pepper Patch"}}
P.fieldGates={["Bamboo Field"]="5 Bee Gate",["Strawberry Field"]="5 Bee Gate",["Spider Field"]="5 Bee Gate",["Pineapple Patch"]="10 Bee Gate",["Stump Field"]="15 Bee Gate",["Rose Field"]="15 Bee Gate",["Cactus Field"]="15 Bee Gate",["Pumpkin Patch"]="15 Bee Gate",["Pine Tree Forest"]="15 Bee Gate",["Mountain Top Field"]="25 Bee Gate",["Pepper Patch"]="35 Bee Gate",["Coconut Field"]="35 Bee Gate"}
function P.insidePoint(x,y,z,halfX,halfZ)
    -- Native planter positions can lie a fraction of a stud over a zone edge.
    return math.abs(x)<=halfX+1 and math.abs(z)<=halfZ+1 and math.abs(y)<25
end
function P.nectarGrowthSeconds(planter,types)
    local def=types and types[planter.type]
    local duration=def and def.MaxGrowth;local growth=planter.growth
    if type(duration)~="number"or duration~=duration or duration<=0 or duration>=math.huge
        or type(growth)~="number"or growth~=growth or growth<0 or growth>1 then return nil end
    -- Atlas Nectar mode: percent * base full-growth hours. This is not wall-clock age.
    return growth*duration
end
function P.nectarHarvestReady(planter,types)
    local progress=P.nectarGrowthSeconds(planter,types)
    return progress~=nil and progress>=7200
        or type(planter.age)=="number"and planter.age>=7200 and planter.age<math.huge
end
function P.receiptProof(receipt,inventory,active,owner,job)
    if type(receipt)~="table"or receipt.Owner~=owner or receipt.Job~=job or type(receipt.Actors)~="table"
        or type(receipt.Inventory)~="number"or receipt.Inventory<0 or receipt.Inventory%1~=0
        or type(receipt.Item)~="string"then return false end
    local stock=inventory[receipt.Item]or 0
    if type(stock)~="number"or stock<0 or stock%1~=0 then return false end
    if receipt.Kind=="planter-harvest"then
        local consumable=receipt.Consumable==true and receipt.Type=="Ticket"and receipt.Item=="TicketPlanter"and receipt.Growth==1
        if not receipt.Actor or receipt.Actors[receipt.Actor]~=true or stock~=receipt.Inventory+(consumable and 0 or 1)
            or not(receipt.Growth==1 or receipt.NectarHarvest==true)then return false end
        for _,v in ipairs(active)do if v.actor==receipt.Actor then return false end end
        return true,{Stock=stock,RemovedActor=receipt.Actor}
    end
    if receipt.Kind~="planter-plant"or receipt.Inventory<1 or stock~=receipt.Inventory-1 then return false end
    local found
    for _,v in ipairs(active)do
        if v.type==receipt.Type and v.field==receipt.Field and not receipt.Actors[v.actor]then
            if found then return false end
            found=v.actor
        end
    end
    return found~=nil,found and {Stock=stock,NewActor=found}or nil
end
function P.nectar(field)
    for name,fields in pairs(P.fields)do if table.find(fields,field)then return name end end
end
function P.nextPurchase(owned)
    -- The four guide planters finish this route even if Plastic is no longer owned.
    if P.baseFour(owned)then return nil end
    for _,id in ipairs(P.order)do if owned[id]~=true then return id end end
end
function P.baseFour(owned)
    return owned["Red Clay Planter"]==true and owned["Blue Clay Planter"]==true
        and owned.TackyPlanter==true and owned["Pesticide Planter"]==true
end
P.nectarOrder={"Comforting","Motivating","Satisfying","Refreshing","Invigorating"}
P.minimums={Comforting=16.8,Motivating=21.6,Satisfying=19.2,Refreshing=16.8,Invigorating=16.8}
function P.ticketAllowed(capacity)
    return type(capacity)=="number"and capacity==capacity and capacity%1==0 and capacity>=1 and capacity<45
end
function P.targets(owned)
    if P.baseFour(owned)then
        return {Comforting=23,Motivating=23,Satisfying=23,Refreshing=23,Invigorating=23},"Five nectars: priority + minimum protection"
    end
    if owned.TackyPlanter and owned["Red Clay Planter"]and owned["Blue Clay Planter"]then
        return {Comforting=23,Motivating=23,Satisfying=20.4},"Three nectars"
    end
    return {Comforting=23,Motivating=23},"Comforting + Motivating"
end
P.causticRoutes={Plastic="Rose Field",["Blue Clay"]="Clover Field",["Red Clay"]="Clover Field"}
P.causticCooldown=2628000 -- Atlas-source monthly reward timer, seconds.
function P.causticReady(name,history,now)
    local raw=history and history["CausticHarvest:"..name]
    if raw==nil then return true end
    local at=tonumber(raw)
    return type(now)=="number"and at~=nil and at>=0 and now>=at and now-at>P.causticCooldown
end
function P.materialGoal(owned,inventory,catalog,history,now)
    local nextId=P.nextPurchase(owned)
    if P.baseFour(owned)then return nil,nextId end
    -- The guide's first Plastic/Rose reward is preparation, not purchase eligibility.
    -- Once actual wax has been observed, do not chase the cooldown reward again.
    if owned["Plastic Planter"] and not owned["Red Clay Planter"] then
        if (inventory.CausticWax or 0)<1 and not(history and history.FirstCaustic=="verified")
            and P.causticReady("Plastic",history,now)then
            return {planter="Plastic",field="Rose Field",item="CausticWax",missing=1},nextId
        end
        return nil,nextId
    end
    local gear=nextId and catalog.gear[nextId]
    if not gear then return nil,nextId end
    local items=gear.items or{}
    local function short(item)return math.max(0,(items[item]or 0)-(inventory[item]or 0))end
    -- Only named fully-grown reward routes from the guide; never assume a drop.
    if short("HardWax")>0 and owned["Red Clay Planter"]then return {planter="Red Clay",field="Pumpkin Patch",item="HardWax",missing=short("HardWax")},nextId end
    if short("SoftWax")>0 then
        if owned["Red Clay Planter"]then return {planter="Red Clay",field="Pumpkin Patch",item="SoftWax",missing=short("SoftWax")},nextId end
    end
    if short("CausticWax")>0 then
        for _,id in ipairs({"Blue Clay Planter","Red Clay Planter"})do
            local name=P.names[id]
            if owned[id]and P.causticReady(name,history,now)then
                return {planter=name,field="Clover Field",item="CausticWax",missing=short("CausticWax")},nextId
            end
        end
    end
    return nil,nextId
end
function P.plan(f)
    local targets,profile=P.targets(f.owned)
    local base={kind="wait",reason="Planters growing to 100%",targets=targets,profile=profile,minimums=P.baseFour(f.owned)and P.minimums or nil,ticketAllowed=P.ticketAllowed(f.capacity)}
    local goal,nextId=P.materialGoal(f.owned,f.inventory,f.catalog,f.lastFields,f.now)
    base.purchase=nextId;base.material=goal
    local used,occupied,nectars={},{},{}
    local complete=P.baseFour(f.owned)
    if complete and not goal then base.reason="Nectar harvest at 2 growth-hours or full growth"end
    for _,v in ipairs(f.active)do
        used[v.type]=true;occupied[v.field]=true
        local n=P.nectar(v.field);if n then nectars[n]=(nectars[n]or 0)+1 end
        if type(v.growth)~="number"or v.growth<0 or v.growth>1 then base.reason="Planter growth unreadable";return base end
        if v.growth>=1 and f.allowed[v.field]then
            base.kind="harvest";base.actor=v.actor;base.type=v.type;base.field=v.field;return base
        end
        if complete and not goal and v.type~="Ticket"and f.allowed[v.field]and v.growth>0 and P.nectarHarvestReady(v,f.types)
            and n and targets[n]and type(f.nectar[n])=="number"then
            base.kind="harvest";base.actor=v.actor;base.type=v.type;base.field=v.field;base.nectarHarvest=true
            base.reason="Nectar growth-time maintenance (material reward not assumed)";return base
        end
    end
    if #f.active>=3 then return base end
    if goal and not used[goal.planter]and not occupied[goal.field]and f.available[goal.planter]and f.allowed[goal.field]then
        base.kind="plant";base.type=goal.planter;base.field=goal.field;return base
    end
    -- Ticket farming ends at45 unlocked cells. Existing actors still finish at100%.
    if P.ticketAllowed(f.capacity)and f.available.Ticket and not used.Ticket and f.types.Ticket and f.types.Ticket.Reusable==false then
        local best,score
        for nectar,target in pairs(targets)do
            local held=f.nectar[nectar]
            if type(held)=="number"and held>=0 then for _,field in ipairs(P.fields[nectar])do
                if f.allowed[field]and not occupied[field]then
                    local n=(1-held/target)/(1+(nectars[nectar]or 0)*2)-(f.degradation[field]or 0)*.2
                    if not best or n>score or n==score and field<best.field then best={field=field,nectar=nectar};score=n end
                end
            end end
        end
        if best then base.kind="plant";base.type="Ticket";base.field=best.field;base.nectar=best.nectar
            base.reason="Ticket Planter: nectar field, harvest only at 100% for tickets";return base end
    end
    local best,bestScore,bestTier,bestUrgency
    for priority,nectar in ipairs(P.nectarOrder)do
        local target=targets[nectar]
        if target then
        local held=f.nectar[nectar]
        if type(held)~="number"or held~=held or held<0 then base.reason="Nectar duration unavailable";return base end
        local deficit=math.max(0,target-held)
        local minimum=complete and P.minimums[nectar]or target
        local below=held<minimum
        local tier=below and 2 or 1
        -- Recover below-minimum nectars before ordinary top-ups. Blue priority
        -- breaks comparable deficits; low Invigorating is never multiplied away.
        local missing=below and(minimum-held)/minimum or deficit/target
        local urgency=math.max(0.02,missing)*(1+(6-priority)*0.08)/(1+(nectars[nectar]or 0)*2)
        local laneLimit=below and 2 or 1
        if (deficit>0 or complete)and(nectars[nectar]or 0)<laneLimit then for _,field in ipairs(P.fields[nectar])do
            if f.allowed[field]and not occupied[field]then
                for name,info in pairs(f.types)do
                    local baseFour=P.baseFour(f.owned)
                    if info.Reusable==true and f.available[name]and not used[name]
                        and(not goal or name~=goal.planter)
                        and(not baseFour or name~="Plastic"and name~="Candy")then
                        local bonus=(info.NectarMultipliers or{})[nectar]or 1
                        local growth=((info.GrowthMultipliers or{}).Zones or{})[field]or 1
                        local colors=f.colors[field]or{}
                        for color,mult in pairs(((info.GrowthMultipliers or{}).Colors or{}))do growth=math.max(growth,1+(mult-1)*(colors[color]or 0))end
                        -- A previous placement alone is not evidence of current degradation.
                        local degradation=math.clamp(f.degradation[field]or 0,0,1)
                        local score=urgency*bonus*growth*(1-degradation*0.8)
                        local key=name..":"..field
                        if not best or tier>bestTier or tier==bestTier and(urgency>bestUrgency or urgency==bestUrgency and(score>bestScore or score==bestScore and key<best.key))then
                            best={type=name,field=field,nectar=nectar,key=key};bestScore=score;bestTier=tier;bestUrgency=urgency
                        end
                    end
                end
            end
        end end
    end
    end
    if best then base.kind="plant";base.reason=bestTier==2 and "Recovering nectar below guide minimum"or"Topping up five nectars in blue priority";base.type=best.type;base.field=best.field;base.nectar=best.nectar
    else base.reason=goal and("Waiting for "..goal.planter.." to farm "..goal.item.." in "..goal.field.." at 100% growth")or"Nectar targets covered; waiting for growth or accessible fields"end
    return base
end
return P
