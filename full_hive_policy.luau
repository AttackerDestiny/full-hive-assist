-- Pure planner. No Roblox calls; every spending action must revalidate this plan.
local P = {}
function P.rollWait(started,now,delay)
    return math.max(0,math.max(0.3,delay or 0.3)-math.max(0,now-started))
end
P.slotCaps = {Ninja=4, Lion=2, Fuzzy=1}
P.mid = {"Bumble", "Cool", "Looker", "Bomber", "Bubble", "Commander", "Bucko", "Frosty"}
P.legendary = {"Baby", "Carpenter", "Demon", "Lion", "Diamond", "Music", "Ninja", "Shy"}
P.noStarEggLegendary = {"Music", "Baby", "Shy", "Diamond", "Lion", "Demon"}
P.singles = {"Basic", "Bumble", "Cool", "Looker", "Bomber", "Bubble", "Commander", "Bucko", "Frosty", "Carpenter", "Demon", "Lion", "Diamond", "Ninja", "Shy"}
P.trueSingles = {"Basic", "Bumble", "Cool", "Looker", "Bubble", "Commander", "Bucko", "Diamond"}
P.exactGifted = {Basic=true, Bumble=true, Cool=true, Looker=true, Bomber=true,
    Commander=true, Bucko=true, Carpenter=true, Demon=true, Lion=true,
    Diamond=true, Ninja=true, Shy=true}
local singleJellyLimit=33
function P.ownedJellyMinimum(occupied)
    if type(occupied)~="number"or occupied%1~=0 or occupied<1 or occupied>50 then return nil end
    if occupied<25 then return 1 end
    if occupied<=30 then return 10 end
    if occupied<35 then return 20 end
end
function P.ownedJellyReady(available,minimum,active)
    return type(available)=="number"and available>0 and type(minimum)=="number"
        and(active==true or available>=minimum)
end
function P.canBuyRollJelly(cells) return #cells>=singleJellyLimit end
function P.singleJelly(cells) return #cells>0 and not P.canBuyRollJelly(cells) end
function P.eventGumdropPack(gumdrops,tickets)
    if gumdrops<1500 or gumdrops>=2500 or tickets<math.ceil((2500-gumdrops)/3) then return nil end
    local deficit=math.ceil((2500-gumdrops)/3)*3
    return deficit>=300 and 300 or deficit>=30 and 30 or 3
end
local function normalBasic(cell)
    return cell and cell.bee and cell.bee.Type=="Basic" and not P.gifted(cell)
end
local starterBasicReason="Replacing normal Basic Bee"
function P.gifted(c) return c.bee and table.find(c.bee.Traits or {}, "Gifted") ~= nil end
function P.key(c) return c.x .. "," .. c.y end
local function manualJelly(plan,task)
    local reason=plan.reason
    return plan.basicOnly or plan.basicCleanup or plan.starter or plan.quotaRolling
        or plan.collectorFallback or reason=="collector-fallback"or reason=="gifted-collector-fallback"
        or reason==starterBasicReason or normalBasic(plan.target)
        or task and (task.BasicCleanup or task.Reason==starterBasicReason or P.isRecoveryTask(task))
end
function P.autoJellyObjective(plan,refill,task)
    local lease=plan.discoveryLease
    local discovery=task and task.DiscoveryMythic or plan.discoveryMythic
    if lease and lease.Phase=="acquire"and discovery then return "gifted"end
    if lease and lease.Phase=="restore"and(lease.Original=="Bubble"or lease.Original=="Frosty")then return "off"end
    if lease and lease.StarTreatFunded==true and(lease.Phase=="acquire"or lease.Phase=="restore")and discovery then return "gifted"end
    if not lease and not discovery and manualJelly(plan,task)then return "off"end
    if refill~=40000 then
        if plan.mode=="mythic"then return (task and task.DiscoveryMythic or plan.discoveryMythic)and "off"or "gifted"end
        return plan.mode
    end
    local mythics={Spicy=true,Vector=true,Precise=true,Tadpole=true,Buoyant=true,Fuzzy=true}
    local goal=task and task.DiscoveryMythic or plan.discoveryMythic
    local goals=task and task.Goals or plan.needs
    goal=goal or goals and goals[1]and (goals[1].name)
    if goal and mythics[goal] then return "mythic"end
    return plan.mode
end
function P.count(cells, name, giftedOnly)
    local n = 0
    for _, c in ipairs(cells) do
        if c.bee and c.bee.Type == name and (not giftedOnly or P.gifted(c)) then n = n + 1 end
    end
    return n
end
function P.keptGiftedCount(cells,plan,name)
    local count=0
    for _,c in ipairs(cells) do
        if c.bee and c.bee.Type==name and P.gifted(c) and plan.keep[P.key(c)] then count+=1 end
    end
    return count
end
function P.hiveCapacity(stats)
    local purchases=stats.Totals and stats.Totals.Purchases
    assert(type(purchases)=="table", "Hive purchase counters unavailable")
    local bought=purchases.HiveSlots
    if bought==nil then bought=0 end
    assert(type(bought)=="number" and bought>=0 and bought<=25 and bought%1==0,
        "Invalid hive capacity purchase counter")
    local purchasedCapacity=25+bought
    local capacity=stats.UnlockedCells
    if capacity==nil then capacity=purchasedCapacity else
        assert(type(capacity)=="number" and capacity%1==0 and capacity>=purchasedCapacity and capacity<=50,
            "Invalid unlocked hive capacity; refresh before spending")
    end
    return capacity
end
function P.snapshot(stats,types)
    assert(type(stats.Honeycomb)=="table", "Hive snapshot unavailable")
    local capacity=P.hiveCapacity(stats)
    local cells,seen={},{}
    for x,col in pairs(stats.Honeycomb) do
        local nx=type(x)=="string" and tonumber(x:match("^x(%d+)$"))
        assert(nx and nx>0 and nx<math.huge and type(col)=="table", "Invalid hive column")
        for y,bee in pairs(col) do
            local ny=type(y)=="string" and tonumber(y:match("^y(%d+)$"))
            assert(ny and ny>0 and ny<math.huge and type(bee)=="table" and types[bee.Type]
                and (bee.Traits==nil or type(bee.Traits)=="table"), "Invalid hive cell")
            local key=nx..","..ny
            assert(not seen[key], "Duplicate normalized hive coordinate")
            seen[key]=true;cells[#cells+1]={x=nx,y=ny,bee=bee}
        end
    end
    assert(#cells<=capacity, "Occupied bees exceed unlocked capacity")
    table.sort(cells,function(a,b) if a.y~=b.y then return a.y<b.y end return a.x<b.x end)
    return cells,capacity
end
-- Capacity is not the number of bees. Acquisition is advisory until the host
-- supplies verified empty-cell and shop interfaces; never guess a spend remote.
function P.growth(cells, capacity, eggs)
    local occupied=#cells
    local empty=math.max(0,capacity-occupied)
    local action=empty>0 and ((eggs and (eggs.Basic or 0)>0) and "hatch-owned-basic" or "acquire-basic-egg")
        or (capacity<50 and "expand-capacity" or "optimize-hive")
    return {Occupied=occupied,Capacity=capacity,Empty=empty,Action=action,
        CanReroll=occupied>0,AutomaticAcquisition=false}
end
function P.basicSlotSafe(lock, cell, plan)
    return cell and cell.bee and P.key(cell)==P.key(lock)
        and not (plan.protected or {})[P.key(cell)]
        and not (plan.keep or {})[P.key(cell)]
        and (not (cell.bee.Type=="Basic" and P.gifted(cell)) or (plan.giftedBasicCount or 0)>1)
end
function P.basicReplacement(plan)
    for _,cell in ipairs(plan.candidates) do
        if P.basicSlotSafe(cell,cell,plan) then return cell end
    end
end
function P.capacityStatus(cells, keep, needs, capacity)
    local required={}
    for _,c in ipairs(cells) do
        if c.bee and keep[P.key(c)] then required[c.bee.Type]=(required[c.bee.Type] or 0)+1 end
    end
    for _,need in ipairs(needs) do
        local goal=P.count(cells,need.name,need.gifted)+need.amount
        required[need.name]=math.max(required[need.name] or 0,goal)
    end
    local minimum=0
    for _,amount in pairs(required) do minimum+=amount end
    return {Minimum=minimum,Capacity=capacity,Shortfall=math.max(0,minimum-capacity),
        Conflict=minimum>capacity,Required=required}
end
function P.starJellyMissing(cells,plan)
    local missing={}
    -- These eight Rare/Epic failsafes are obtainable from Star Jelly.
    -- Basic keeps its separate egg routine; legendary gifts are not required.
    for _,name in ipairs(type(plan)=="table"and plan.layout50 and {"Bumble","Cool","Looker","Commander","Bucko","Bubble"}or P.mid) do
        if P.count(cells,name,true)==0 then missing[#missing+1]=name end
    end
    return missing
end
function P.starJellyUpgradeTask(task)
    return task and task.Reason=="convert-flexible"
        and (task.StartedType=="Bubble" or task.StartedType=="Frosty")
end
function P.starJellyUpgrade(plan,task)
    if not plan or plan.reason~="convert-flexible" or not plan.target then return false end
    local target=plan.target
    if (plan.protected or {})[P.key(target)] then return false end
    if P.starJellyUpgradeTask(task) and task.x==target.x and task.y==target.y then
        return true -- Continue this objective through intermediate results.
    end
    return not P.gifted(target) and (target.bee.Type=="Bubble" or target.bee.Type=="Frosty")
end
function P.rollItem(cells,eggs,plan,task)
    if plan and plan.collectorQuotaPriority then return "RoyalJelly"end
    if plan and (plan.legendaryHunt or plan.basicCleanup) then return "RoyalJelly" end
    if (eggs.StarJelly or 0)>0 and plan and normalBasic(plan.target) then
        local key=P.key(plan.target)
        if not (plan.keep or {})[key] and not (plan.protected or {})[key] then return "StarJelly" end
    end
    if plan and plan.starter then return "RoyalJelly" end
    if (eggs.StarJelly or 0)>0 and (not plan or plan.failsafeGoalsActive~=false)
        and #P.starJellyMissing(cells,plan)>0 then return "StarJelly" end
    return "RoyalJelly"
end
function P.isCollectorSection(cell)
    if not cell or not cell.bee then return false end
    local name = cell.bee.Type
    return name == "Bubble" or name == "Frosty" or name == "Lion" or name == "Ninja"
end
function P.isRecoveryTask(task)
    return task and (task.Reason=="collector-fallback" or task.Reason=="gifted-collector-fallback")
end
-- The occupied cell is the source, never an implicit goal. Use the current
-- deficits, not the task's original snapshot of quotas that may now be full.
function P.jellyTargets(plan,task,types)
    local out,seen={},{}
    if not plan or not types or plan.rollBlocked or plan.discoveryBlocked
        or (plan.mode~="gifted"and plan.mode~="legendary"and plan.mode~="mythic")then return out end
    local function add(name,required)
        local rarity=types[name]and types[name].Rarity
        if seen[name]or name=="Basic"or required and rarity~=required then return end
        if rarity=="Rare"or rarity=="Epic"or rarity=="Legendary"or rarity=="Mythic"then
            seen[name]=true;out[#out+1]=name
        end
    end
    local lease=plan.discoveryLease
    local discovery=plan.discoveryMythic or task and task.DiscoveryMythic
    if lease or discovery then
        if lease then
            if lease.Phase=="restore"then discovery=lease.Original
            elseif lease.Phase=="acquire"then discovery=lease.Mythic
            else return out end
        end
        if not discovery or plan.discoveryMythic and plan.discoveryMythic~=discovery
            or task and task.DiscoveryMythic and task.DiscoveryMythic~=discovery then return out end
        add(discovery,"Mythic")
        return out
    end
    if manualJelly(plan,task)then return out end
    local reason=task and task.Reason or plan.reason
    local hunt=plan.legendaryHunt or task and task.LegendaryHunt
    local required=plan.mode=="mythic"and "Mythic"or plan.mode=="legendary"and "Legendary"or nil
    local function flexible()
        add("Bubble",required);add("Frosty",required)
    end
    if not hunt and (reason=="convert-flexible"or reason=="gifted-collector")then
        flexible()
    else
        for _,need in ipairs(plan.needs or {})do
            if need.amount==nil or need.amount>0 then
                if hunt then
                    if need.gifted then add(need.name,"Legendary")end
                elseif reason=="post-star-shy-quota"then
                    if need.name=="Shy"then add("Shy",required)end
                elseif need.flexible and (need.name=="Bubble"or need.name=="Frosty")then
                    flexible()
                else add(need.name,required)end
            end
        end
    end
    table.sort(out)
    return out
end
function P.slotCap(name,plan)
    if(plan and plan.questRetired or{})[name]then return 1 end
    return P.slotCaps[name]
end
function P.isUsableCollector(cell, cells, plan)
    if plan and plan.collectorQuotaPriority then return cell and cell.bee and(cell.bee.Type=="Bubble"or cell.bee.Type=="Frosty")or false end
    if not P.isCollectorSection(cell) then return false end
    if(plan and plan.questRetired or{})[cell.bee.Type]then
        return P.gifted(cell)and P.count(cells,cell.bee.Type,true)==1
    end
    local cap=P.slotCap(cell.bee.Type,plan)
    return not cap or P.count(cells,cell.bee.Type)<=cap
end
function P.recoveryMode(honey)
    if (honey or 0)>=20000000000 then return "gifted","gifted-collector-fallback" end
    return "off","collector-fallback"
end
function P.collectorQuotaRecovery(cells,candidates,ctx)
    if ctx.post or ctx.starPrepare or ctx.starCollectorsHeld or ctx.activeDiscoveryLease
        or P.count(cells,"Baby")<4 or P.count(cells,"Music")<4 or P.count(cells,"Shy")<3 then return {}end
    local out={}
    for _,c in ipairs(candidates)do
        if c.bee.Type~="Bubble"and c.bee.Type~="Frosty"then out[#out+1]=c end
    end
    return out
end
function P.giftedLimit(name, stage, babyGoal, legendaryRoute, starPrepare,shyRetired)
    if name=="Carpenter" and legendaryRoute=="six" and not starPrepare
        and (stage=="late" or stage=="blue" or stage=="final") then return 0 end
    if name=="Baby" and stage=="final" and babyGoal~=nil then return math.min(4,babyGoal) end
    if name == "Baby" or name == "Music" then return 4 end
    if name=="Shy"then return shyRetired==true and 1 or 3 end
    if name == "Diamond" and stage == "final" and legendaryRoute~="six" then return 4 end
    return P.exactGifted[name] and 1 or nil
end
function P.startRollTask(target, cells, plan)
    local task = {Version=2,x=target.x,y=target.y,Stage=plan.stage,Reason=plan.reason,
        Mode=plan.mode,StartedType=target.bee.Type,Rolled=false,BasicCleanup=plan.basicCleanup,
        LegendaryHunt=plan.legendaryHunt,LegendaryRoute=plan.legendaryRoute,
        InitialTotal={},InitialGifted={},Goals={},DiscoveryMythic=plan.discoveryMythic,
        InitialFingerprint=target.bee.Type..":"..tostring(P.gifted(target))}
    for _,c in ipairs(cells) do
        if c.bee then
            local name=c.bee.Type
            task.InitialTotal[name]=(task.InitialTotal[name] or 0)+1
            if P.gifted(c) then task.InitialGifted[name]=(task.InitialGifted[name] or 0)+1 end
        end
    end
    if task.BasicCleanup then return task end -- A single replacement owns no quota goals.
    for _,need in ipairs(plan.needs or {}) do
        local before=(need.gifted and task.InitialGifted or task.InitialTotal)[need.name] or 0
        task.Goals[#task.Goals+1]={name=need.name,gifted=need.gifted,before=before,target=before+need.amount}
    end
    return task
end
local function ordinaryTask(task)
    return not task or not (task.DiscoveryMythic or task.LegendaryHunt or P.isRecoveryTask(task))
end
-- The task belongs to one coordinate. Candidate sorting never ends a task.
function P.rollTaskDone(task, cell, cells, types, plan)
    if ordinaryTask(task)and not plan.discoveryLease then
        if task.BasicCleanup then
            if not normalBasic(cell)then return true,"normal-basic-replaced"end
            if not plan.basicCleanup then return true,"normal-basic-priority"end
        elseif plan.basicCleanup then
            return true,"normal-basic-priority"
        end
    end
    if plan.starCollectorsHeld and task.Reason=="convert-flexible"and cell and cell.bee
        and P.key(task)==P.key(cell) and not P.gifted(cell)
        and (cell.bee.Type=="Bubble"or cell.bee.Type=="Frosty")then
        return true,"star-legendary-coverage"
    end
    if plan.discoveryLease and task.DiscoveryMythic and cell and cell.bee
        and P.key(task)==P.key(plan.discoveryLease)then
        if cell.bee.Type==task.DiscoveryMythic then return true,"discovery-target"end
        if plan.discoveryBlocked then return false end
    end
    if plan.layout50 then
        if not cell or not cell.bee then return true,"slot-unavailable"end
        if plan.honeyRebuildComplete then return true,"post-star-rebuild-complete"end
        if(plan.keep or{})[P.key(cell)]then
            if not task.Rolled then return false end
            return true,"layout-force-held"
        end
        if task.DiscoveryMythic and cell.bee.Type==task.DiscoveryMythic then return true,"discovery-target"end
        if task.Rolled and P.isRecoveryTask(task)and P.isUsableCollector(cell,cells,plan)then return true,"collector-result"end
        return false
    end
    if not cell or not cell.bee then return true, "slot-unavailable" end
    if cell.bee.Type=="Basic" and P.gifted(cell) then
        local count=P.count(cells,"Basic",true)
        if task.Rolled and ((task.InitialGifted or {}).Basic or 0)>0 and count>1 then return false end
        if (plan.keep or {})[P.key(cell)] or count<=1 then return true,"gifted-basic-force" end
        return false
    end
    if plan.starter and not normalBasic(cell)
        and (plan.basicOnly or task.Reason==starterBasicReason) then return true,"starter-bee-kept" end
    if cell.bee.Type=="Fuzzy"and P.count(cells,"Fuzzy")>1
        and not(P.gifted(cell)and P.count(cells,"Fuzzy",true)==1)then return false end
    if (plan.protected or {})[P.key(cell)] then return true, "protected-result" end
    if not task.Rolled then return false end
    local name = cell.bee.Type
    local gifted = P.gifted(cell)
    if name=="Fire"and(plan.questRetired or{}).Shy
        and not(plan.starPrepare and gifted and P.count(cells,name,true)==1 and plan.keep[P.key(cell)])then return false end
    -- Completed token objectives retire every normal copy and all duplicate
    -- gifted copies. Stale task goals cannot turn them back into keeps.
    if(plan.questRetired or{})[name]and(not gifted or P.count(cells,name,true)>1)then return false end
    -- A newly needed gifted failsafe may replace a normal copy; surplus
    -- normals are then cleaned up. Never finish a roll on another excess copy.
    local slotCap=P.slotCap(name,plan)
    if slotCap and P.count(cells,name)>slotCap
        and not (gifted and (task.InitialGifted[name] or 0)==0) then return false end
    local limit = P.giftedLimit(name, plan.stage, plan.babyGoal,plan.legendaryRoute,plan.starPrepare,(plan.questRetired or{}).Shy)
    -- Do not let a new duplicate win a reservation merely because its
    -- coordinate sorts before the existing gifted copy.
    if gifted and limit and P.count(cells, name, true) > limit then return false end
    -- Apply the fresh final quota before goals captured by an older task.
    if name=="Baby" and plan.stage=="final" and not gifted
        and P.count(cells,name)>(plan.babyGoal or 4) then return false end
    if (task.Reason == "collector-fallback" or task.Reason == "collector")
        and P.isCollectorSection(cell) then return true, "collector-result" end
    if task.Reason=="gifted-collector-fallback" and gifted and (name=="Bubble" or name=="Frosty") then
        return true,"gifted-collector-result"
    end
    if task.Reason=="gifted-collector-fallback" and not gifted and P.isCollectorSection(cell) then return false end
    if task.Reason == "convert-flexible" then
        if gifted and (name == "Bubble" or name == "Frosty") then return true, "gifted-collector-result" end
        if not gifted and (name == "Bubble" or name == "Frosty") then return false end
    end
    for _,goal in ipairs(task.Goals or {}) do
        if name==goal.name and (not goal.gifted or gifted) and goal.before<goal.target then
            local count=P.count(cells,name,goal.gifted)
            if count>goal.before and count<=goal.target then return true, "needed-result" end
        end
    end
    if gifted then
        -- Only an explicit Star Egg preparation plan may add all-type keeps.
        if plan.starPrepare and plan.keep[P.key(cell)] and (task.InitialGifted[name] or 0)==0 then
            return true,"star-preparation-result"
        end
        -- Gifted Fire can fill the existing red placeholder group. It is not
        -- an all-type gifted failsafe; a full Shy/Fire group still rejects it.
        if name=="Fire" and plan.keep[P.key(cell)]
            and P.count(cells,name,true)>(task.InitialGifted[name] or 0)
            and P.count(cells,name,true)<=P.keptGiftedCount(cells,plan,name) then
            return true,"placeholder-upgrade"
        end
        if not task.Goals or #task.Goals==0 then
            if name=="Bubble" or name=="Frosty" then return true, "gifted-collector-result" end
        end
        if limit and (task.InitialGifted[name] or 0)<limit then return true, "failsafe-result" end
    end
    -- A needed normal force bee is useful; a fifth Baby or a surplus normal
    -- collector never steals an old force slot just by sorting first.
    local normalCaps={Baby=plan.stage=="final" and (plan.babyGoal or 4) or 4,Music=4,Shy=3,Bubble=4,Frosty=4,Ninja=2}
    local cap=normalCaps[name]
    if(plan.questRetired or{})[name]then cap=0 end
    -- Early single rolls can fill a reserved normal quota while pursuing a
    -- different fixed goal. Treat that kept result as a completed objective.
    local earlyKeep=plan.stage=="early" and not gifted and plan.keep[P.key(cell)]
    if (not task.Goals or #task.Goals==0 or earlyKeep) and cap
        and (task.InitialTotal[name] or 0)<cap and P.count(cells,name)<=cap then
        return true, "force-quota-result"
    end
    if not gifted and (plan.stage=="early" or ((P.isRecoveryTask(task)or plan.collectorFallback) and (plan.stage=="mid" or plan.stage=="late")))
        and (name=="Looker" or name=="Commander" or name=="Fire") then
        local initial=task.InitialTotal
        local better=name=="Looker" and (initial.Music or 0)+(initial.Commander or 0)
            or name=="Commander" and (initial.Music or 0)
            or((plan.questRetired or{}).Shy and math.min(1,task.InitialGifted.Shy or 0)or(initial.Shy or 0))
        local capForGroup=name=="Fire" and 3 or 4
        if better+(initial[name] or 0)<capForGroup and plan.keep[P.key(cell)] then
            return true,"placeholder-upgrade"
        end
    end
    return false
end
function P.rollTaskSafe(task, cell, cells, types, plan)
    if (task.BasicCleanup or plan.basicCleanup)and ordinaryTask(task)and not plan.discoveryLease then
        return task.BasicCleanup==true and plan.basicCleanup==true and normalBasic(cell)
            and P.key(task)==P.key(cell)and not plan.keep[P.key(cell)]and not plan.protected[P.key(cell)]
    end
    if plan.layout50 then
        return cell~=nil and cell.bee~=nil and not(plan.keep or{})[P.key(cell)]and not(plan.protected or{})[P.key(cell)]
    end
    if cell and cell.bee and cell.bee.Type=="Basic" and P.gifted(cell) then
        if (plan.protected or {})[P.key(cell)] or P.count(cells,"Basic",true)<=1 then return false end
        if task.Rolled and ((task.InitialGifted or {}).Basic or 0)>0 then return true end
        return not (plan.keep or {})[P.key(cell)]
    end
    if plan.basicOnly then
        return normalBasic(cell) and not plan.keep[P.key(cell)] and not plan.protected[P.key(cell)]
    end
    if task.Rolled and cell and cell.bee and cell.bee.Type=="Fuzzy"and P.count(cells,"Fuzzy")>1
        and not P.rollTaskDone(task,cell,cells,types,plan)then return true end
    if not cell or not cell.bee or plan.protected[P.key(cell)] then return false end
    local done = P.rollTaskDone(task, cell, cells, types, plan)
    if done then return false end
    local name = cell.bee.Type
    if name=="Fire"and(plan.questRetired or{}).Shy then
        return not(plan.starPrepare and P.gifted(cell)and P.count(cells,name,true)==1 and plan.keep[P.key(cell)])
    end
    if(plan.questRetired or{})[name]then return not P.gifted(cell)or P.count(cells,name,true)>1 end
    local limit = P.giftedLimit(name, plan.stage, plan.babyGoal,plan.legendaryRoute,plan.starPrepare,(plan.questRetired or{}).Shy)
    -- Fixed goals can consume a planner-selected surplus gifted collector.
    if plan.starLegendaryCollectors and task.LegendaryHunt and task.LegendaryRoute=="eggs"
        and P.key(task)==P.key(cell) and P.gifted(cell) and (name=="Bubble"or name=="Frosty")
        and not plan.keep[P.key(cell)] and P.count(cells,name,true)>1
        and (task.Rolled or task.InitialFingerprint==name..":true")then return true end
    -- Revalidate the original unrolled coordinate, the four reserved force
    -- copies and a reserved gifted copy before bypassing the result shield.
    if task.Reason=="fixed-targets" and plan.reason=="fixed-targets"
        and #(plan.needs or {})>0 and P.key(task)==P.key(cell)
        and (task.Rolled or task.InitialFingerprint==name..":"..tostring(P.gifted(cell)))
        and P.gifted(cell) and (name=="Bubble" or name=="Frosty")
        and (task.Rolled or not plan.keep[P.key(cell)]) then
        local reserved,gifted=0,0
        for _,c in ipairs(cells) do
            if P.key(c)~=P.key(cell) and c.bee and c.bee.Type==name
                and (task.Rolled or plan.keep[P.key(c)]) then
                reserved+=1
                if P.gifted(c) then gifted+=1 end
            end
        end
        if reserved>=4 and gifted>=1 then return true end
    end
    if P.gifted(cell) and plan.starPrepare and P.count(cells,name,true)>1 then return true end
    if P.gifted(cell) and name=="Fire" and P.count(cells,name,true)>P.keptGiftedCount(cells,plan,name) then return true end
    local slotCap=P.slotCap(name,plan)
    if slotCap and P.count(cells,name)>slotCap then return true end
    if P.gifted(cell) and limit and P.count(cells, name, true) > limit then return true end
    if P.gifted(cell) and (limit or name=="Bubble" or name=="Frosty") then return false end
    if task.Reason == "convert-flexible" and not P.gifted(cell)
        and (name == "Bubble" or name == "Frosty") then return true end
    if task.Reason=="gifted-collector-fallback" and not P.gifted(cell) and P.isCollectorSection(cell) then return true end
    local normalCaps={Baby=plan.stage=="final" and (plan.babyGoal or 4) or 4,Music=4,Shy=3,Bubble=4,Frosty=4,Ninja=2}
    if normalCaps[name] and not P.gifted(cell) and P.count(cells,name)>normalCaps[name] then return true end
    if not task.Rolled and task.InitialFingerprint==name..":"..tostring(P.gifted(cell)) then
        -- The planner selected this slot, including an explicitly released
        -- placeholder. Recheck no permanent protected bee has appeared above.
        return true
    end
    return not plan.keep[P.key(cell)]
end
function P.fuzzyRollRelease(task,cell,cells,types,plan)
    return task and task.Rolled==true and cell and cell.bee and cell.bee.Type=="Fuzzy"
        and P.key(task)==P.key(cell) and P.count(cells,"Fuzzy")>1
        and (not P.gifted(cell) or P.count(cells,"Fuzzy",true)>1)
        and not P.rollTaskDone(task,cell,cells,types,plan)
        and P.rollTaskSafe(task,cell,cells,types,plan)==true or false
end
function P.reconcileRollTask(task, cell, cells, types, plan)
    if task.LegendaryHunt and task.LegendaryRoute~=plan.legendaryRoute then return true,"legendary-route-changed" end
    local done,reason=P.rollTaskDone(task,cell,cells,types,plan)
    if done then return true,reason end
    if P.rollTaskSafe(task,cell,cells,types,plan) then return false,nil,true end
    if plan.starter and task.Rolled and plan.keep[P.key(cell)] then
        return true,"starter-bee-kept"
    end
    -- A fresh reservation can supersede an older goal. Retire the lease
    -- without rolling this bee; unreserved unsafe/unknown cells still stop.
    if cell and cell.bee and (plan.keep or {})[P.key(cell)] then
        return true,"target-now-reserved"
    end
    return false
end
function P.legendaryRoute(history,owned)
    if history.earned~=2 then return "waiting" end
    if owned==0 then return "six" end
    if owned==1 and history.usageKnown then return "eggs"end
    if history.usageKnown and type(owned)=="number" and owned%1==0 and history.used<2 and owned>=1 then
        return "eggs"
    end
    return "waiting"
end
function P.stage(ctx)
    if ctx.slots>=44 and ctx.legendaryRoute=="eggs"then return "late"end
    if ctx.layout50 and ctx.postStarReady and ctx.slots>=44 then return ctx.slots>=50 and "final"or "blue"end
    if ctx.rebuildPriority and ctx.starUsed>=2 then return ctx.slots>=50 and "final"or "blue"end
    if ctx.slots >= 50 and ctx.starUsed >= 2 then return "final" end
    if ctx.slots >= 46 and ctx.starUsed >= 2 then return "blue" end
    if ctx.slots >= 44 then return "late" end
    if ctx.slots >= 40 then return "mid" end
    return "early"
end
function P.hasCollectorUpgrade(cells)
    for _,c in ipairs(cells) do
        if c.bee and not P.gifted(c) and (c.bee.Type=="Bubble" or c.bee.Type=="Frosty") then return true end
    end
    return false
end
function P.missingStarLegendaries(cells)
    local missing={}
    for _,name in ipairs(P.legendary)do
        if P.count(cells,name,true)<1 then missing[#missing+1]=name end
    end
    table.sort(missing)
    return missing
end
function P.refill(slots)
    if slots >= 50 then return 500000, 100000 end
    if slots >= 48 then return 40000, 10000 end
    if slots >= 47 then return 40000, 10000 end
    if slots >= 46 then return 10000, 10000 end
    if slots >= 45 then return 10000, 10000 end
    if slots >= 44 then return 4000, 1000 end
    if slots >= 43 then return 2000, 1000 end
    if slots >= 42 then return 1000, 1000 end
    if slots >= 40 then return 600, 100 end
    if slots >= 35 then return 200, 100 end
    return 100, 100
end
function P.jellyCost(bought, amount)
    local discounted = math.min(amount, math.max(0, 75 - bought))
    return discounted * (250000 + 10000 * bought)
        + 10000 * discounted * (discounted - 1) / 2 + (amount - discounted) * 1000000
end
function P.collectorRecovery(slots, safeNonCollector, honey, bought, active, inventory, target)
    local base=P.refill(slots)
    local missing=math.max(0,(target or base)-(inventory or 0))
    return base>100 and safeNonCollector>0 and (active==true or honey<P.jellyCost(bought,missing))
end
function P.shyRetired(questRetired,capacity)
    return type(capacity)=="number" and capacity%1==0 and capacity>=48 and capacity<=50
        and (questRetired or {}).Shy==true
end
function P.forceQuotasReady(cells,questRetired,capacity,layout50)
    if layout50 and P.layoutShyReduced(capacity)then return P.count(cells,"Baby")>=4 and P.count(cells,"Music")>=4 and P.count(cells,"Shy",true)>=1 end
    return P.count(cells,"Baby")>=4 and P.count(cells,"Music")>=4
        and (P.shyRetired(questRetired,capacity) or P.count(cells,"Shy")>=3)
end
function P.quotaRefillAllowed(slots,owned,equipped)
    return type(slots)=="number"and slots%1==0 and slots>=35 and slots<=50 and owned==true and equipped==true
end
function P.quotaRolling(cells,ctx)
    local stage=P.stage(ctx)
    return not P.singleJelly(cells) and (stage=="early"or stage=="mid")and not ctx.starPrepare
        and not P.forceQuotasReady(cells,ctx.questRetired,ctx.slots,ctx.layout50)
end
function P.refillFor(slots, collectorFallback, quotaRolling, discoveryAcquire)
    if discoveryAcquire==true or discoveryAcquire=="acquire"or discoveryAcquire=="restore"then return 10000,10000 end
    if quotaRolling then return 50,50 end
    if collectorFallback and P.refill(slots)>100 then return 100,100 end
    return P.refill(slots)
end
-- Explicit post-Star layout; callers preparing Star coverage retain the legacy plan.
P.layoutSingles={"Basic","Bumble","Cool","Looker","Commander","Bucko","Bubble","Diamond"}
P.eventKeeps={Vicious=true,Bear=true,Festive=true,Tabby=true,Cobalt=true,Puppy=true}
P.layoutEvents={"Tabby","Vicious","Festive","Cobalt","Puppy"}
function P.eventAcquisitionAllowed(name,count)
    return name=="Tabby"or name=="Festive"or name=="Cobalt"or name=="Vicious"
        or name=="Puppy"and type(count)=="number"and count%1==0 and count>=43 and count<=50
end
function P.eventGiftAllowed(name)return P.eventKeeps[name]==true or name=="Puppy"end
function P.eventGiftOrder(cells)
    return P.count(cells,"Bear")>0 and {"Bear","Tabby","Vicious","Festive","Cobalt","Puppy"}
        or {"Tabby","Vicious","Festive","Cobalt","Puppy"}
end
function P.eventGiftTarget(cells)
    for _,name in ipairs(P.eventGiftOrder(cells))do for _,c in ipairs(cells)do
        if c.bee.Type==name and not P.gifted(c)then return c end
    end end
end
function P.eventRequired(cells,name)return P.eventKeeps[name]==true and(P.eventAcquisitionAllowed(name,#cells)or P.count(cells,name)>0)end
function P.layoutShyReduced(capacity)
    return type(capacity)=="number"and capacity%1==0 and capacity>=45 and capacity<=50
end
function P.blueQuotaReady(stats)
    local star=type(stats.Amulets)=="table"and stats.Amulets.Star
    if type(star)~="table"or star.Type~="Supreme Star Amulet"or type(star.Mods)~="table"then return false end
    if type(stats.DiscGiftTypes)~="table"then return false end
    local found,n={},0
    for k,v in pairs(stats.DiscGiftTypes)do
        local id=v==true and k or v
        if(type(id)=="number"and id>0 and id%1==0 or type(id)=="string"and #id>0)and not found[id]then
            found[id]=true;n+=1
        end
    end
    return n>=40
end
function P.babyLoveGoal(cells)
    return math.max(0,4-P.count(cells,"Tadpole",true))
end
function P.rebuiltHive(cells,types,slots,allowNormalCollectors,allowNormalLion)
    if type(slots)~="number"or slots<44 or slots>50 or #cells~=slots then return false end
    if allowNormalCollectors and(P.count(cells,"Bubble",true)<1 or P.count(cells,"Frosty",true)<1)then return false end
    if P.count(cells,"Baby")<P.babyLoveGoal(cells) or P.count(cells,"Music")<4 then return false end
    if slots>=45 then if P.count(cells,"Shy",true)<1 then return false end
    elseif P.count(cells,"Shy")<3 then return false end
    for _,name in ipairs(P.layoutSingles)do if P.count(cells,name,true)<1 then return false end end
    for _,c in ipairs(cells)do
        local name=c.bee and c.bee.Type;local info=name and types[name]
        if not info then return false end
        if info.Rarity=="Event"and name~="Bear"and not table.find(P.layoutEvents,name)then return false end
        if info.Rarity=="Mythic"and name~="Tadpole"and name~="Buoyant"then return false end
        if P.gifted(c)and(info.Rarity=="Rare"or info.Rarity=="Epic")
            and name~="Frosty"and not table.find(P.layoutSingles,name)then return false end
        if not P.gifted(c)and info.Rarity~="Event"and info.Rarity~="Mythic"then
            if allowNormalLion and name=="Lion"then
            elseif allowNormalCollectors and(name=="Bubble"or name=="Frosty")then
            elseif (name=="Baby"or name=="Music")and P.count(cells,name)<=(name=="Baby"and P.babyLoveGoal(cells)or 4) then
            elseif name=="Shy"and slots<45 and P.count(cells,name)<=3 then
            else return false end
        end
    end
    return true
end
function P.ssaRebuildReady(cells,types,slots,allowNormalLion)
    return P.rebuiltHive(cells,types,slots,true,allowNormalLion==true)
end
function P.planLayout50(cells,types,ctx)
    local stage=P.stage(ctx)
    local huntBlue=ctx.blueQuotaActive~=false
    local keep,protected,temporary,needs,candidates={},{},{},{},{}
    local bear=P.count(cells,"Bear")>0
    local babyGoal=P.babyLoveGoal(cells)
    local releasedBabies=4-babyGoal
    local optionalMissing=0
    for _,name in ipairs(P.layoutEvents)do if not P.eventRequired(cells,name)then optionalMissing+=1 end end
    local base=42+#P.layoutEvents+(bear and 1 or 0)-optionalMissing
    local diamondGoal=1+math.min(50-base,math.max(0,ctx.slots-base))+releasedBabies
    local task=ctx.activeRollTask
    local function reserve(name,amount,giftedOnly)
        local ranked={}
        for _,c in ipairs(cells)do
            if c.bee.Type==name and(not giftedOnly or P.gifted(c))then ranked[#ranked+1]=c end
        end
        table.sort(ranked,function(a,b)
            if P.gifted(a)~=P.gifted(b)then return P.gifted(a)end
            local aa=task and task.Rolled and P.key(a)==P.key(task)or false
            local bb=task and task.Rolled and P.key(b)==P.key(task)or false
            local lease=ctx.activeDiscoveryLease
            aa=aa or lease and P.key(a)==P.key(lease)or false
            bb=bb or lease and P.key(b)==P.key(lease)or false
            if aa~=bb then return not aa end
            return P.key(a)<P.key(b)
        end)
        for i=1,math.min(amount,#ranked)do local k=P.key(ranked[i]);keep[k]=true;protected[k]=true end
    end
    local goals={}
    local function goal(name,amount,gifted,hunt)
        goals[name]={amount=amount,gifted=gifted==true}
        reserve(name,amount,gifted)
        local count=P.count(cells,name,gifted)
        if hunt~=false and count<amount then needs[#needs+1]={name=name,amount=amount-count,gifted=gifted==true}end
    end
    local shyReduced=P.layoutShyReduced(ctx.slots)
    goal("Baby",babyGoal,false);goal("Music",4,false);goal("Shy",shyReduced and 1 or 3,shyReduced)
    for _,name in ipairs(P.layoutSingles)do
        goal(name,name=="Diamond"and diamondGoal or 1,true,name~="Diamond"or huntBlue or releasedBabies>0)
        if name=="Diamond"and not huntBlue and P.count(cells,name,true)<1 then
            needs[#needs+1]={name=name,amount=1,gifted=true}
        end
    end
    for _,name in ipairs(P.layoutEvents)do if P.eventRequired(cells,name)then goal(name,1,false)end end
    if bear then goal("Bear",1,false)end
    reserve("Lion",1,true)
    reserve("Demon",P.count(cells,"Demon",true),true)
    local discoveryPrerequisites
    if ctx.discoveryPrerequisites and not ctx.activeDiscoveryLease then
        for _,name in ipairs({"Music","Baby","Shy","Diamond","Lion","Demon"})do
            if not(name=="Demon"and ctx.discoveryIgnoreDemon)and P.count(cells,name,true)==0
                and not(ctx.discoverySeen and ctx.discoverySeen[name])then
                discoveryPrerequisites=discoveryPrerequisites or{}
                discoveryPrerequisites[#discoveryPrerequisites+1]=name
                needs[#needs+1]={name=name,amount=1,gifted=true,discoveryPrerequisite=true}
            end
        end
    end
    if discoveryPrerequisites then
        -- The higher-rarity stop is a real keep, not an intermediate to roll over.
        for name,info in pairs(types)do if info.Rarity=="Mythic"then reserve(name,1,false)end end
    end
    goal("Tadpole",10,false,huntBlue);goal("Buoyant",15,false,huntBlue)
    if not huntBlue then
        -- Original post-egg rebuild: gifted flexible fillers finish their cells.
        -- Blue Mythics remain opportunistic keeps until SSA is equipped.
        for _,c in ipairs(cells)do
            if P.gifted(c)and(c.bee.Type=="Bubble"or c.bee.Type=="Frosty")then
                keep[P.key(c)],protected[P.key(c)]=true,true
            end
        end
    end
    local shyReplacement
    if not huntBlue and P.count(cells,"Shy",shyReduced)<(shyReduced and 1 or 3)then
        local pool={}
        for _,c in ipairs(cells)do
            local name=c.bee.Type
            local spare=name=="Frosty"or name=="Bubble"and(not P.gifted(c)or P.count(cells,"Bubble",true)>1)
            if spare and not(ctx.activeDiscoveryLease and P.key(c)==P.key(ctx.activeDiscoveryLease))then
                pool[#pool+1]=c
            end
        end
        if task and task.Reason=="post-star-shy-quota"then
            -- Never select a second cell while the original quota task is active.
            for _,c in ipairs(pool)do if P.key(c)==P.key(task)then shyReplacement=c;break end end
        elseif not task and #pool>0 then shyReplacement=pool[math.random(#pool)]end
        if shyReplacement then keep[P.key(shyReplacement)]=nil;protected[P.key(shyReplacement)]=nil end
    end
    -- Event gifting remains the existing Star Treat workflow, without extra cells.
    if huntBlue and stage=="final"then for _,name in ipairs(P.layoutEvents)do
        if P.eventGiftAllowed(name)and P.eventRequired(cells,name)and P.count(cells,name,true)==0 then needs[#needs+1]={name=name,amount=1,gifted=true}end
    end end
    local frosties={}
    for _,c in ipairs(cells)do
        if c.bee.Type=="Frosty"and P.gifted(c)then frosties[#frosties+1]=c end
        if not keep[P.key(c)]then candidates[#candidates+1]=c end
    end
    table.sort(frosties,function(a,b)return P.key(a)<P.key(b)end)
    if frosties[1]then temporary[P.key(frosties[1])]=true end
    local function priority(c)
        if(c.bee.Type=="Baby"or c.bee.Type=="Music")and P.count(cells,c.bee.Type)>(c.bee.Type=="Baby"and babyGoal or 4)then return 0 end
        if temporary[P.key(c)]then return 9 end
        local rarity=assert(types[c.bee.Type],"Unknown bee type").Rarity
        if rarity=="Event"or rarity=="Mythic"then return 1 end
        return 2
    end
    table.sort(candidates,function(a,b)
        if priority(a)~=priority(b)then return priority(a)<priority(b)end
        return P.key(a)<P.key(b)
    end)
    if not huntBlue then
        local fixedDemand=0
        for _,n in ipairs(needs)do if types[n.name].Rarity~="Event"then fixedDemand+=n.amount end end
        local filler=math.max(0,#candidates-fixedDemand)
        if filler>0 then needs[#needs+1]={name="Bubble",amount=filler,gifted=true,filler=true,flexible=true}end
    end
    local fallback={}
    for _,c in ipairs(candidates)do if not P.isUsableCollector(c,cells,{questRetired={Shy=true}})then fallback[#fallback+1]=c end end
    local recovery=ctx.collectorFallback==true and #fallback>0
    local royalNeed=false
    for _,n in ipairs(needs)do if n.name~="Basic"and types[n.name].Rarity~="Event"then royalNeed=true end end
    local target=royalNeed and candidates[1]or nil
    local reason=target and(huntBlue and "layout50-targets"or "post-star-honey-rebuild")or nil
    if shyReplacement then target=shyReplacement;reason="post-star-shy-quota"end
    if candidates[1]and priority(candidates[1])==0 then target=candidates[1];reason="layout50-surplus"end
    local mode="gifted"
    if recovery and target then mode,reason=P.recoveryMode(ctx.honey);target=fallback[1]end
    local rebuilt=not huntBlue and P.rebuiltHive(cells,types,ctx.slots)
    if rebuilt and task and task.Rolled and not keep[P.key(task)]then rebuilt=false end
    if rebuilt and not ctx.enforceCleanup then target=nil;reason=nil end
    local capacity=P.capacityStatus(cells,keep,needs,ctx.slots)
    return {layout50=true,blueQuotaActive=huntBlue,honeyRebuildComplete=rebuilt,
        stage=stage,keep=keep,protected=protected,temporary=temporary,needs=needs,candidates=candidates,
        target=target,reason=reason,mode=mode,legendaryHunt=false,legendaryRoute=ctx.legendaryRoute,
        discoveryPrerequisites=not recovery and discoveryPrerequisites or nil,ssaStatsReady=ctx.ssaStatsReady==true,
        questRetired={Shy=shyReduced,Ninja=(ctx.questRetired or{}).Ninja},babyGoal=babyGoal,
        forceQuotasReady=P.count(cells,"Baby")>=babyGoal and P.count(cells,"Music")>=4 and P.count(cells,"Shy",shyReduced)>= (shyReduced and 1 or 3),
        failsafeGoalsActive=true,giftedBasicCount=P.count(cells,"Basic",true),growth=P.growth(cells,ctx.slots,ctx.eggs),
        capacityStatus=capacity,fallbackCandidates=fallback,collectorFallback=recovery,recoveryGifted=mode=="gifted",
        complete=huntBlue and stage=="final"and ctx.slots==50 and #cells==50 and #needs==0 and #candidates==0,
        layout={Bear=bear,FixedSlots=17+#P.layoutEvents+(bear and 1 or 0)-releasedBabies-optionalMissing,Tadpole=10,Buoyant=15,Diamond=diamondGoal,Required=capacity.Minimum}}
end
function P.plan(cells, types, ctx)
    local stage = P.stage(ctx)
    local lateCleanup=ctx.layout50==true and stage=="late"and ctx.slots>=45
        and type(ctx.starUsed)=="number"and ctx.starUsed>=2 and type(ctx.eggs)=="table"
        and ctx.eggs.Star==0 and not ctx.starPrepare and ctx.legendaryRoute~="eggs"
    if lateCleanup then
        local cleanup=table.clone(ctx);cleanup.blueQuotaActive=false;cleanup.enforceCleanup=true
        local p=P.planLayout50(cells,types,cleanup);p.lateCleanup=true
        p.honeyRebuildComplete=p.target==nil
        local cellNeeds={}
        for _,need in ipairs(p.needs)do
            if types[need.name].Rarity~="Event"then cellNeeds[#cellNeeds+1]=need end
        end
        p.capacityStatus=P.capacityStatus(cells,p.keep,cellNeeds,ctx.slots)
        p.layout.Required=p.capacityStatus.Minimum
        return p
    end
    if ctx.layout50==true and not ctx.starPrepare and(stage=="blue"or stage=="final")then return P.planLayout50(cells,types,ctx)end
    local questRetired,slotCaps={},table.clone(P.slotCaps)
    for _,name in ipairs({"Ninja","Shy"})do
        if(ctx.questRetired or{})[name]==true and (name~="Shy"or P.shyRetired(ctx.questRetired,ctx.slots))then
            questRetired[name]=true;slotCaps[name]=1
        end
    end
    if ctx.layout50==true and P.layoutShyReduced(ctx.slots)then questRetired.Shy=true;slotCaps.Shy=1 end
    local starCollectorsHeld=stage=="late"and ctx.slots>=44 and ctx.legendaryRoute=="eggs"
        and #P.missingStarLegendaries(cells)==0
    local collectorFallback=not starCollectorsHeld and P.refill(ctx.slots)>100 and ctx.collectorFallback==true
    local recoveryMode,recoveryReason=P.recoveryMode(ctx.honey)
    local post = stage == "blue" or stage == "final"
    local forceQuotasReady=P.forceQuotasReady(cells,questRetired,ctx.slots,ctx.layout50)
    local quotaRolling=P.quotaRolling(cells,ctx)
    local failsafeGoalsActive=ctx.bubbleMaskOwned==true and (post or forceQuotasReady)
    local sixOnly=ctx.legendaryRoute=="six"
    local legendaryReady=(stage=="late" and (ctx.legendaryRoute==nil or ctx.legendaryRoute=="eggs" or sixOnly)
        or post and sixOnly) and (post or starCollectorsHeld or not P.hasCollectorUpgrade(cells))
    local starLegendaryCollectors=ctx.legendaryRoute=="eggs" and ctx.slots>=44
        and (legendaryReady or ctx.activeRollTask and ctx.activeRollTask.LegendaryHunt==true
            and ctx.activeRollTask.LegendaryRoute=="eggs")
    local legendaryMissing=false
    local keep, needs, protected, temporary = {}, {}, {}, {}
    local function reserve(name, amount, giftedOnly)
        local kept = 0
        for _, pass in ipairs({true, false}) do
            for _, c in ipairs(cells) do
                if kept < amount and c.bee and c.bee.Type == name and P.gifted(c) == pass
                    and (not giftedOnly or pass) then
                    keep[P.key(c)] = true
                    kept = kept + 1
                end
            end
        end
        return kept
    end
    local function need(name, amount, giftedOnly)
        local n = P.count(cells, name, giftedOnly)
        if n < amount then needs[#needs + 1] = {name=name, amount=amount-n, gifted=giftedOnly == true} end
    end
    local function reserveNormal(name, amount)
        local kept = 0
        for _, c in ipairs(cells) do
            if keep[P.key(c)] and c.bee and c.bee.Type == name then kept = kept + 1 end
        end
        for _, c in ipairs(cells) do
            if kept < amount and c.bee and c.bee.Type == name and not P.gifted(c)
                and not keep[P.key(c)] then
                keep[P.key(c)] = true
                kept = kept + 1
            end
        end
        return kept
    end
    for _, c in ipairs(cells) do
        if c.bee then
            local rarity = assert(types[c.bee.Type], "Unknown bee " .. c.bee.Type).Rarity
            if rarity == "Event"and P.eventKeeps[c.bee.Type]or (rarity == "Mythic" and not (stage=="mid"and c.bee.Type=="Spicy")) then
                keep[P.key(c)], protected[P.key(c)] = true, true
            end
        end
    end
    for _, name in ipairs(post and P.trueSingles or P.singles) do
        if P.giftedLimit(name,stage,nil,ctx.legendaryRoute,ctx.starPrepare,questRetired.Shy)~=0 then reserve(name,1,true) end
    end
    -- Match the existing final roll guard: its configured gifted baselines
    -- cannot be selected as repair/fill targets merely because a later-stage
    -- goal list omits that species. This adds no new gifted hunting goals.
    for name in pairs(P.exactGifted) do
        local limit=P.giftedLimit(name,stage,nil,ctx.legendaryRoute,ctx.starPrepare,questRetired.Shy)
        if limit and limit>0 then reserve(name,1,true) end
    end
    for name in pairs(questRetired)do reserve(name,1,true)end
    -- Ordinary keeps are the configured failsafes/forces only. Historical
    -- preserveUniqueGifted overrides never promote unlisted gifted species.
    local uniqueGifted = {}
    for k,v in pairs(keep) do uniqueGifted[k] = v end
    local babyGoal = stage == "final" and math.max(0, 4 - P.count(cells, "Tadpole", true)) or 4
    if stage == "final" and ctx.replaceGiftedBabyOnly then
        babyGoal = math.max(babyGoal, P.count(cells, "Baby") - P.count(cells, "Baby", true))
    end
    reserve("Baby", babyGoal, false)
    reserve("Music", 4, false)
    if not questRetired.Shy then reserve("Shy",3,false)end
    if stage=="mid"then reserve("Spicy",1,false)end
    if post then
        -- The final roll guard requires four OTHER collectors and another
        -- gifted copy before a fixed task may consume a gifted collector.
        -- Reserve those existing gifted copies here too, so initial selection
        -- cannot repeatedly choose one of the four the guard must hold.
        reserve("Bubble",4,true);reserve("Frosty",4,true)
    end
    if not post then
        -- Cheap crit/red placeholders compete by rank; gifted failsafes are additional keeps.
        local crit, red = 0, 0
        for _, c in ipairs(cells) do
            if keep[P.key(c)] and c.bee then
                if c.bee.Type == "Music" or c.bee.Type == "Commander" or c.bee.Type == "Looker" then
                    crit = crit + 1
                elseif c.bee.Type == "Shy" or c.bee.Type == "Fire" then
                    red = red + 1
                end
            end
        end
        for _, name in ipairs({"Music", "Commander", "Looker"}) do
            for _, pass in ipairs({true, false}) do
                for _, c in ipairs(cells) do
                    local exactDuplicate = pass and P.exactGifted[name] and P.count(cells, name, true) >= 1
                    if crit < 4 and c.bee and c.bee.Type == name and P.gifted(c) == pass
                        and not keep[P.key(c)] and not exactDuplicate then
                        keep[P.key(c)], crit = true, crit + 1
                    end
                end
            end
        end
        for _, name in ipairs({"Shy", "Fire"}) do
            for _, pass in ipairs({true, false}) do
                for _, c in ipairs(cells) do
                    local exactDuplicate = pass and P.exactGifted[name] and P.count(cells, name, true) >= 1
                    if red < 3 and c.bee and c.bee.Type == name and P.gifted(c) == pass
                        and not questRetired.Shy
                        and not keep[P.key(c)] and not exactDuplicate then
                        keep[P.key(c)], red = true, red + 1
                    end
                end
            end
        end
        if not starLegendaryCollectors then reserve("Bubble",4,false);reserve("Frosty",4,false)end
        -- Ninja has two collector force slots, but only one gifted Ninja is a
        -- failsafe copy. Fill the second force slot with a normal Ninja when
        -- possible, leaving any extra gifted copy eligible for reroll.
        reserve("Ninja", 1, true); if not questRetired.Ninja then reserveNormal("Ninja", 2)end
        -- Only opportunistically keep collectors. They can be consumed for fixed targets.
        need("Baby", 4, false); need("Music", 4, false); if not questRetired.Shy then need("Shy", 3, false)end
        if ctx.layout50==true and P.layoutShyReduced(ctx.slots)then need("Shy",1,true)end
        if failsafeGoalsActive then
            for _, name in ipairs(P.mid) do need(name, 1, true) end
        end
        if ctx.starPrepare then
            for name, info in pairs(types) do
                if info.Rarity ~= "Event" and info.Rarity ~= "Mythic" and name ~= "Basic" then
                    reserve(name, 1, true); need(name, 1, true)
                end
            end
            for _,c in ipairs(cells) do
                if c.bee and P.gifted(c) and keep[P.key(c)] then uniqueGifted[P.key(c)]=true end
            end
        end
    else
        for _,name in ipairs(P.trueSingles) do need(name, 1, true) end
        if stage == "blue" then reserve("Ninja", 1, true); reserve("Shy", 1, true) end
        need("Baby", babyGoal, false); need("Music", 4, false)
        if not questRetired.Shy then need("Shy",3,false)end
        if stage == "final" then
            if not sixOnly then reserve("Diamond", 4, true); need("Diamond", 4, true) end
            need("Fuzzy", 1, true)
            if not sixOnly then
                need("Music", 1, true)
                if babyGoal > 0 then need("Baby", 1, true) end
            end
            for _,name in ipairs(P.layoutEvents)do if P.eventRequired(cells,name)then need(name,1,P.eventGiftAllowed(name))end end
        end
        local tadGoal = stage == "final" and 10 or 10
        local buoyGoal = stage == "final" and 17 or 15
        need("Tadpole", tadGoal, false); need("Buoyant", buoyGoal, false)
        if stage == "final" then need("Tadpole", 1, true); need("Buoyant", 1, true) end
        local tadCap, buoyCap = stage == "final" and 10 or 14, 17
        for _, spec in ipairs({{"Tadpole", tadCap}, {"Buoyant", buoyCap}}) do
            local ranked = {}
            for _, c in ipairs(cells) do if c.bee and c.bee.Type == spec[1] then ranked[#ranked+1] = c end end
            table.sort(ranked, function(a,b)
                if P.gifted(a) ~= P.gifted(b) then return P.gifted(a) end
                return P.key(a) < P.key(b)
            end)
            for i = spec[2]+1, #ranked do
                local c = ranked[i]
                local release = stage == "final" or spec[1] == "Buoyant" or ctx.jelly >= 25000 or ctx.canRefill30k
                if release then keep[P.key(c)], protected[P.key(c)] = nil, nil end
                if not release and spec[1] == "Tadpole" and ctx.jelly < 10000 then temporary[P.key(c)] = true end
            end
        end
    end
    local excess = {}
    local forceExcess={}
    for _,spec in ipairs({{"Baby",babyGoal},{"Music",4},{"Shy",questRetired.Shy and 1 or 3}})do
        if P.count(cells,spec[1])>spec[2]then
            for _,c in ipairs(cells)do
                if c.bee and c.bee.Type==spec[1] and not keep[P.key(c)]then
                    excess[P.key(c)]=true;forceExcess[P.key(c)]=true
                end
            end
        end
    end
    if questRetired.Shy then
        for _,c in ipairs(cells)do
            if c.bee and c.bee.Type=="Fire"and not keep[P.key(c)]then excess[P.key(c)]=true end
        end
    end
    for name,cap in pairs(slotCaps) do
        local ranked={}
        for _,c in ipairs(cells) do if c.bee and c.bee.Type==name then ranked[#ranked+1]=c end end
        table.sort(ranked,function(a,b)
            if name=="Fuzzy"and P.gifted(a)~=P.gifted(b)then return P.gifted(a)end
            local ak,bk=keep[P.key(a)]==true,keep[P.key(b)]==true
            if ak~=bk then return ak end
            return P.key(a)<P.key(b)
        end)
        for i=cap+1,#ranked do
            local c=ranked[i]
            if not protected[P.key(c)]or name=="Fuzzy"then keep[P.key(c)],protected[P.key(c)]=nil,nil; excess[P.key(c)]=true end
        end
        if questRetired[name]then
            for _,c in ipairs(ranked)do if not keep[P.key(c)]then excess[P.key(c)]=true end end
        end
    end
    -- Only the host's freshly funded Star workflow may authorize this narrow
    -- Mythic exception. Never release other rarities through this map.
    for _,c in ipairs(cells)do
        if(ctx.starReleased or{})[P.key(c)]and c.bee and types[c.bee.Type].Rarity=="Mythic"then
            keep[P.key(c)],protected[P.key(c)]=nil,nil
        end
    end
    if legendaryReady then
        for _,name in ipairs(sixOnly and P.noStarEggLegendary or P.legendary) do
            if P.count(cells,name,true)==0 then legendaryMissing=true end
            reserve(name,1,true)
            need(name,1,true)
        end
        if post and legendaryMissing then reserve("Bubble",4,false); reserve("Frosty",4,false) end
    end
    local candidates, conversion = {}, {}
    for _, c in ipairs(cells) do
        if c.bee and not keep[P.key(c)] then candidates[#candidates+1] = c end
        if not starCollectorsHeld and not post and stage ~= "early" and c.bee and not P.gifted(c)
            and (c.bee.Type == "Bubble" or c.bee.Type == "Frosty") then conversion[#conversion+1] = c end
    end
    local function priority(c)
        if c.bee.Type == "Lion" then return 1 end
        if c.bee.Type == "Ninja" then return 2 end
        if c.bee.Type == "Bubble" or c.bee.Type == "Frosty" then return 3 end
        return 4
    end
    table.sort(candidates, function(a,b)
        local ar,br=(ctx.starReleased or{})[P.key(a)]==true,(ctx.starReleased or{})[P.key(b)]==true
        if ar~=br then return not ar end -- Existing safe slots before Mythic exceptions.
        local ae,be=excess[P.key(a)]==true,excess[P.key(b)]==true
        if ae~=be then return ae end
        if priority(a) ~= priority(b) then return priority(a) < priority(b) end
        return P.key(a) < P.key(b)
    end)
    -- Temporary crit/red placeholders must eventually yield to Music/Shy. When
    -- collector extras are exhausted, release one lowest-ranked placeholder;
    -- retain the unique gifted failsafes reserved above.
    if not post and #candidates == 0 then
        local upgrades = {}
        if P.count(cells, "Music") < 4 then
            upgrades[#upgrades+1] = "Looker"; upgrades[#upgrades+1] = "Commander"
        end
        if not questRetired.Shy and P.count(cells, "Shy") < 3 then upgrades[#upgrades+1] = "Fire" end
        for _, name in ipairs(upgrades) do
            for _, c in ipairs(cells) do
                if c.bee and c.bee.Type == name and not uniqueGifted[P.key(c)] then
                    keep[P.key(c)] = nil
                    candidates[1] = c
                    break
                end
            end
            if candidates[1] then break end
        end
    end
    if P.singleJelly(cells) then
        for i,c in ipairs(candidates) do
            if c.bee.Type=="Basic" and not P.gifted(c) then
                candidates[1],candidates[i]=c,candidates[1];break
            end
        end
    end
    local fallbackCandidates = {}
    for _, c in ipairs(candidates) do
        if not P.isUsableCollector(c,cells,{questRetired=questRetired}) then fallbackCandidates[#fallbackCandidates + 1] = c end
    end
    local quotaRecovery=P.collectorQuotaRecovery(cells,candidates,{post=post,starPrepare=ctx.starPrepare,
        starCollectorsHeld=starCollectorsHeld,activeDiscoveryLease=ctx.activeDiscoveryLease})
    local collectorQuotaPriority=#quotaRecovery>0
    if collectorQuotaPriority then
        fallbackCandidates=quotaRecovery;collectorFallback=true
        recoveryMode,recoveryReason="off","collector-fallback"
        failsafeGoalsActive=false
    end
    local target, mode, reason = nil, "off", nil
    local forceCleanup
    for _,c in ipairs(candidates)do if forceExcess[P.key(c)]then forceCleanup=c;break end end
    local legendaryHunt=false
    local royalNeeds = false
    for _,n in ipairs(needs) do
        if types[n.name].Rarity ~= "Event" and n.name ~= "Basic" then royalNeeds = true end
    end
    if collectorFallback and #fallbackCandidates > 0 then
        -- Repair safe noncollectors before returning to the normal stage refill.
        target, mode, reason = fallbackCandidates[1], recoveryMode, recoveryReason
    elseif forceCleanup then
        -- Gifted force upgrades may release an old normal copy. Repair that
        -- total before selecting another collector or fixed gifted goal.
        target,mode,reason=forceCleanup,stage=="early" and "off" or "gifted","force-surplus"
    elseif legendaryMissing then
        local surplus={}
        for _,c in ipairs(candidates) do
            local name=c.bee.Type
            if P.gifted(c) and not protected[P.key(c)] and (name=="Bubble" or name=="Frosty")
                and P.count(cells,name)>(starLegendaryCollectors and 1 or 4) and P.count(cells,name,true)>1 then
                surplus[#surplus+1]=c
            end
        end
        target=surplus[math.floor((ctx.legendaryChoice or 0)*#surplus)+1]
        if not target then
            for _,c in ipairs(candidates) do
                if not P.gifted(c) or (c.bee.Type~="Bubble" and c.bee.Type~="Frosty") then target=c;break end
            end
        end
        if target then mode,reason,legendaryHunt="gifted","fixed-targets",true end
    elseif #needs > 0 and royalNeeds then
        target, reason = candidates[1], "fixed-targets"
        local normalNeed = false
        for _, n in ipairs(needs) do if not n.gifted then normalNeed = true end end
        mode = normalNeed and (ctx.slots >= 35 and not post and "legendary" or "off") or "gifted"
        if post then mode = "gifted" end
    elseif candidates[1] and excess[P.key(candidates[1])] then
        target,mode,reason=candidates[1],stage=="early" and "off" or "gifted","slot-cap"
    elseif not post and stage ~= "early" and #conversion > 0 then
        -- Surplus normals first; once exhausted release one of the four force copies.
        table.sort(conversion, function(a,b)
            local ak, bk = keep[P.key(a)] == true, keep[P.key(b)] == true
            if ak ~= bk then return not ak end
            if ctx.nextFlexible and a.bee.Type ~= b.bee.Type then return a.bee.Type == ctx.nextFlexible end
            return P.key(a) < P.key(b)
        end)
        target, mode, reason = conversion[1], "gifted", "convert-flexible"
    elseif not post then
        for _, c in ipairs(candidates) do
            local t = c.bee.Type
            if t ~= "Bubble" and t ~= "Frosty" and (stage ~= "early" or (t ~= "Lion" and t ~= "Ninja")) then
                target, reason = c, stage == "early" and "collector" or "gifted-collector"
                mode = stage == "early" and "off" or "gifted"
                break
            end
        end
    elseif stage == "blue" and #candidates > 0 then target, mode, reason = candidates[1], "gifted", "blue-fill" end
    local cleanupTarget
    if stage == "final" then
        for _,c in ipairs(candidates) do
            if excess[P.key(c)] or c.bee.Type == "Baby" or c.bee.Type == "Tadpole" or c.bee.Type == "Buoyant" then cleanupTarget=c; break end
        end
        if #needs == 0 and cleanupTarget then target, mode, reason=cleanupTarget,"gifted","final-surplus" end
    end
    local growth=P.growth(cells,ctx.slots,ctx.eggs)
    local starter=ctx.enforceGrowth and P.singleJelly(cells)
    local basicOnly,basicCleanup=false,false
    local ordinary=P.canBuyRollJelly(cells)and not post and not ctx.starPrepare and not starCollectorsHeld
        and not ctx.activeDiscoveryLease and ordinaryTask(ctx.activeRollTask)and not legendaryHunt
        and not collectorFallback
    if starter or ordinary then
        for _,candidate in ipairs(candidates) do
            if normalBasic(candidate) and not keep[P.key(candidate)]and not protected[P.key(candidate)] then
                target,reason,basicOnly=candidate,starterBasicReason,true
                basicCleanup=ordinary
                mode="off"
                break
            end
        end
    end
    if P.singleJelly(cells) or quotaRolling then mode="off" end
    if ctx.enforceGrowth and not growth.CanReroll then target=nil; reason="hive-growth" end
    if starCollectorsHeld and not ctx.starPrepare then
        -- The Star workflow owns any remaining prerequisite preparation.
        -- Keep its safe candidate list intact, but do not start another roll.
        target=nil;reason="star-egg-funding";legendaryHunt=false
    end
    local capacityStatus=P.capacityStatus(cells,keep,needs,ctx.slots)
    return {stage=stage, keep=keep, protected=protected, temporary=temporary, needs=needs, candidates=candidates,
        giftedBasicCount=P.count(cells,"Basic",true),
        questRetired=questRetired,basicOnly=basicOnly,basicCleanup=basicCleanup,starter=starter,quotaRolling=quotaRolling,failsafeGoalsActive=failsafeGoalsActive,forceQuotasReady=forceQuotasReady,
        growth=growth,capacityStatus=capacityStatus,starPrepare=ctx.starPrepare==true and not post,
        fallbackCandidates=fallbackCandidates, collectorQuotaPriority=collectorQuotaPriority,collectorFallback=not basicOnly and collectorFallback and #fallbackCandidates>0,
        recoveryGifted=recoveryMode=="gifted",
        target=target, mode=mode, reason=reason, babyGoal=babyGoal,legendaryHunt=legendaryHunt,legendaryRoute=ctx.legendaryRoute,
        starLegendaryCollectors=starLegendaryCollectors==true,starCollectorsHeld=starCollectorsHeld,
        complete=stage == "final" and ctx.slots == 50 and growth.Occupied == 50
            and #needs == 0 and not cleanupTarget and not capacityStatus.Conflict}
end
return P

