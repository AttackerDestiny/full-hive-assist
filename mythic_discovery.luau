-- Pure post-Star eligibility, discovery and feeding decisions.
local M={}
M.fruit={Spicy="Strawberry",Vector="SunflowerSeed",Precise="SunflowerSeed",Tadpole="Blueberry",Buoyant="Blueberry",Fuzzy="Pineapple"}
M.order={"Spicy","Vector","Precise","Tadpole","Buoyant","Fuzzy"}
function M.beginRestore(lease,task,blocked)
    if blocked or not lease or lease.Phase~="acquire"then return false,"Unresolved work before restoration"end
    if task then
        if task.Owner~=lease.Owner or task.Job~=lease.Job or task.Hive~=lease.Hive
            or task.x~=lease.x or task.y~=lease.y or task.DiscoveryMythic~=lease.Mythic then
            return false,"Active task does not match the borrowed Mythic cell"
        end
        task.DiscoveryMythic=lease.Original
        task.Reason="ssa-mythic-restore"
    end
    lease.Phase="restore";lease.Rolled=false
    return true
end
function M.borrow(cells,random,allowCollectors)
    local eligible,collectors={},{}
    for _,c in ipairs(cells)do
        if (c.bee.Type=="Tadpole"or c.bee.Type=="Buoyant")and not table.find(c.bee.Traits or{},"Gifted")then eligible[#eligible+1]=c end
        if allowCollectors and(c.bee.Type=="Bubble"or c.bee.Type=="Frosty")and not table.find(c.bee.Traits or{},"Gifted")then collectors[#collectors+1]=c end
    end
    if #eligible==0 then eligible=collectors end
    if #eligible==0 then return nil end
    return eligible[(random or math.random)(#eligible)]
end
-- Release only the borrowed coordinate. Fresh force reservations still win.
function M.applyLease(p,cells,lease,seen)
    if not lease then return end
    local c
    for _,v in ipairs(cells)do if v.x==lease.x and v.y==lease.y then c=v;break end end
    p.complete=false;p.discoveryLease=lease;p.target=nil
    if not c then p.discoveryBlocked="Borrowed Mythic cell is unavailable";return end
    local gifted=table.find(c.bee.Traits or{},"Gifted")~=nil
    local goal=lease.Phase=="restore"and lease.Original or lease.Mythic
    if c.bee.Type==goal then return end
    local original=lease.Phase=="acquire"and not lease.Rolled and c.bee.Type==lease.Original
        and not gifted and c.bee.Birth==lease.Birth
    if lease.Phase=="acquire"and not lease.Rolled and not original then
        p.discoveryBlocked="Borrowed cell changed before the first roll";return
    end
    local giftedTarget=lease.Phase=="restore"and c.bee.Type==lease.Mythic and gifted and seen and seen[lease.Mythic]
    local blueIntermediate=lease.Rolled and not gifted and (c.bee.Type=="Tadpole"or c.bee.Type=="Buoyant")
    local k=c.x..","..c.y
    if (p.keep[k]or p.protected[k])and not original and not giftedTarget and not blueIntermediate then
        p.discoveryBlocked="Borrowed cell contains a kept bee; waiting safely";return
    end
    p.keep[k]=nil;p.protected[k]=nil;p.temporary[k]=nil
    p.target=c;p.mode="off";p.collectorFallback=false
    p.basicOnly=false;p.basicCleanup=false;p.failsafeGoalsActive=false
    p.reason=lease.Phase=="restore"and "ssa-mythic-restore"or "ssa-mythic-acquire"
    p.discoveryMythic=goal
end
function M.unlocked(history,stats,cells,capacity,child,layout50,giftedHistory,ignoreLion,ignoreDemon)
    if not history or history.earned~=2 or capacity<44 or type(stats.Eggs)~="table" or (stats.Eggs.Star or 0)~=0 then return false end
    if child and child.Phase~="complete" then return false end
    local gifted={}
    for _,c in ipairs(cells) do if c.bee and table.find(c.bee.Traits or {},"Gifted") then gifted[c.bee.Type]=true end end
    for _,name in ipairs({"Music","Baby","Shy","Diamond","Lion","Demon"}) do
        if not(name=="Lion"and ignoreLion==true)and not(name=="Demon"and ignoreDemon==true)and not gifted[name]and not(layout50 and giftedHistory and giftedHistory[name])then return false end
    end
    return true
end
function M.discovered(stats,types)
    if type(stats.DiscGiftTypes)~="table" then return nil end
    local aliases,out={},{}
    for name,info in pairs(types) do if info.ID~=nil then aliases[name]=name;aliases[info.ID]=name;aliases[tostring(info.ID)]=name end end
    for key,value in pairs(stats.DiscGiftTypes) do
        local token=value==true and key or (type(value)=="number" or type(value)=="string") and value
        if token and aliases[token] then out[aliases[token]]=true end
    end
    return out
end
function M.completion(stats,types,available)
    local star=(stats.Amulets or{}).Star
    if type(star)=="table"and star.Type=="Supreme Star Amulet"and type(star.Mods)=="table"then
        return "Complete · Supreme Star Amulet equipped; discovery feeding stopped"
    end
    local seen=M.discovered(stats,types);local count=0
    for _ in pairs(seen or{})do count+=1 end
    if count>=40 then return "Complete · 40 gifted types discovered; discovery feeding stopped"end
    if available==true then return "Complete · Supreme Star Amulet unlocked; discovery feeding stopped"end
end
function M.status(stats,types,report,progression,lease,context)
    context=context or {}
    local function materials()
        local lines={}
        for item,amount in pairs(progression.QueueMaterialRequirements or{})do
            local held=(stats.Eggs or{})[item]
            if type(amount)=="number"and type(held)=="number"and held<amount then
                lines[#lines+1]=item.." "..tostring(held).."/"..tostring(amount).." (missing "..tostring(amount-held)..")"
            end
        end
        table.sort(lines)
        return #lines>0 and table.concat(lines,"\n")or "Material requirements are not available yet"
    end
    local done=M.completion(stats,types)
    if done then
        if lease then return "SSA ready · restoring borrowed "..tostring(lease.Original).." before finishing"end
        return done
    end
    if lease and lease.Phase=="restore"then return "Restoring borrowed "..tostring(lease.Original)end
    if progression.SSAFundedPriority or progression.DiscoveryFundedException then
        return "SSA discovery first · "..tostring(report and(report.Reason or report.Type)or "waiting for Royal Jelly")
    end
    if progression.DiscoveryPreparation and not progression.QueueMaterialsReady and not(report and report.StarTreatFunded)then
        return "Preparing combined gear materials\n"..materials()
    end
    if report then return report.Reason or(report.Action.." · "..tostring(report.Type or""))end
    local missing={}
    local history=context.history
    if history then
        if history.mother==false then missing[#missing+1]="Complete Mother Bear's Star Egg reward quest"end
        if history.panda==false then missing[#missing+1]="Complete Panda Bear's Star Egg reward quest"end
        if history.earned~=2 and #missing==0 then missing[#missing+1]="Verify both quest Star Egg rewards"end
    else missing[#missing+1]="Star Egg quest history is not available yet"end
    local capacity=context.capacity
    if type(capacity)~="number"then missing[#missing+1]="Hive slot count is not available yet"
    elseif capacity<44 then missing[#missing+1]="Hive slots "..capacity.."/44 (missing "..(44-capacity)..")"end
    local eggs=(stats.Eggs or{}).Star
    if type(eggs)~="number"then missing[#missing+1]="Star Egg inventory is not available yet"
    elseif eggs>0 then missing[#missing+1]="Finish Star Egg preparation and use "..eggs.." remaining Star Egg(s)"end
    if context.rebuild then
        missing[#missing+1]="Complete the post-Star hive rebuild"
        for _,need in ipairs(context.needs or{})do
            if type(need.amount)=="number"and need.amount>0 then
                missing[#missing+1]=(need.gifted and "Gifted "or "")..tostring(need.name or need.type or "Bee").." missing "..need.amount
            end
        end
    end
    if context.pending then missing[#missing+1]="Resolve the current "..tostring(context.pending).." request"end
    if progression.DiscoveryPreparation~=true then
        local gifted={};for _,col in pairs(stats.Honeycomb or{})do for _,bee in pairs(col)do
            if type(bee)=="table"and table.find(bee.Traits or{},"Gifted")then gifted[bee.Type]=true end
        end end
        local discovered=M.discovered(stats,types)or{}
        for _,name in ipairs({'Music','Baby','Shy','Diamond','Lion','Demon'})do
            if not(name=="Demon"and context.ignoreDemon)and not gifted[name]and not(context.layout50 and discovered[name])then missing[#missing+1]="Gifted "..name.." prerequisite missing"end
        end
    end
    if #missing==0 then return "Checking SSA discovery eligibility from fresh hive and inventory data"end
    return "SSA discovery waiting\n"..table.concat(missing,"\n")
end
function M.eventsGifted(cells,types,allowed)
    allowed=allowed or{Vicious=true,Bear=true,Festive=true,Tabby=true,Cobalt=true,Puppy=true}
    for _,c in ipairs(cells) do
        local info=c.bee and types[c.bee.Type]
        if info and info.Rarity=="Event" and (not allowed or allowed[c.bee.Type]or c.bee.Type=="Puppy")and not table.find(c.bee.Traits or {},"Gifted") then return false end
    end
    return true
end
-- Existing, unreserved Star Treats/tickets can finish SSA without spending crafting fruit.
function M.fundedSSA(stats,cells,types,decision)
    if not decision.discoveryPreparation or not M.eventsGifted(cells,types,decision.layoutEvents) then return false end
    local seen=M.discovered(stats,types)
    if not seen then return false end
    local discovered=0;for _ in pairs(seen)do discovered+=1 end
    if discovered>=40 then return false end
    local eggs,reserved=stats.Eggs or{},decision.reservedItems or{}
    local function free(name)
        local stock,reserve=eggs[name]or 0,reserved[name]or 0
        if type(stock)~="number"or stock<0 or stock%1~=0 or stock==math.huge
            or type(reserve)~="number"or reserve<0 or reserve%1~=0 or reserve==math.huge then return nil end
        return math.max(0,stock-reserve)
    end
    local treats,tickets=free("StarTreat"),free("Ticket")
    return treats~=nil and tickets~=nil and treats+math.floor(tickets/1000)>=40-discovered
end
function M.canFundMissingMythics(stats,cells,types,decision)
    if not M.fundedSSA(stats,cells,types,decision)then return false end
    local seen=M.discovered(stats,types)
    local count,missing=0,0
    for _ in pairs(seen)do count+=1 end
    for _,name in ipairs(M.order)do
        if not types[name] or types[name].Rarity~="Mythic"or types[name].ID==nil then return false end
        if not seen[name]then missing+=1 end
    end
    return missing>=40-count
end
-- A funded gap can replace composition prerequisites only. StarState.ready
-- proves both quest rewards, the recorded uses and an empty Star Egg inventory.
function M.fundedPostStar(history,stats,cells,capacity,child,types,decision)
    if not history or history.ready~=true or history.earned~=2 or type(history.used)~="number"or history.used<2
        or type(capacity)~="number"or capacity<25 or capacity>50 or capacity%1~=0 or #cells>capacity
        or not stats.Eggs or stats.Eggs.Star~=0 or child and child.Phase~="complete"
        or not decision or type(decision.reservedItems)~="table"or decision.ssaAvailable
        or M.completion(stats,types)then return false end
    if not M.canFundMissingMythics(stats,cells,types,{discoveryPreparation=true,
        reservedItems=decision.reservedItems,layoutEvents=decision.layoutEvents})then return false end
    local seen=M.discovered(stats,types)
    local lease=decision.discoveryLease
    for _,cell in ipairs(cells)do
        if lease then
            -- A verified lease can hold an intermediate roll. Never require a
            -- second borrowable slot or redirect it while its task is open.
            if cell.x==lease.x and cell.y==lease.y then return lease.Phase=="acquire"end
        elseif cell.bee and M.fruit[cell.bee.Type]and not seen[cell.bee.Type]
            and not table.find(cell.bee.Traits or{},"Gifted")then return true end
    end
    return not lease and M.borrow(cells,function()return 1 end,true)~=nil
end
function M.plan(stats,cells,types,decision)
    local done=M.completion(stats,types,decision.ssaAvailable)
    if done then return {kind="complete",reason=done}end
    if not decision.discoveryPreparation then return {kind="wait",reason="post-Star goals incomplete"} end
    local funded=M.fundedSSA(stats,cells,types,decision)
    if not decision.queueMaterialsReady and not funded then return {kind="wait",reason="preparing combined material queue"} end
    local seen=M.discovered(stats,types)
    if not seen then return {kind="wait",reason="discovery history unavailable"} end
    local missing,first={}
    local order=decision.discoveryLease and {decision.discoveryLease.Mythic}or M.order
    for _,name in ipairs(order) do if not seen[name] then
        missing[#missing+1]=name;first=first or name
        for _,c in ipairs(cells) do if c.bee.Type==name and table.find(c.bee.Traits or {},"Gifted") then
            return {kind="wait",reason="waiting for gifted discovery history to synchronize",name=name}
        end end
        for _,c in ipairs(cells) do if c.bee.Type==name and not table.find(c.bee.Traits or {},"Gifted") then
            if funded then
                local treats=math.max(0,(stats.Eggs.StarTreat or 0)-((decision.reservedItems or{}).StarTreat or 0))
                if treats>0 then return {kind="feed",name=name,item="StarTreat",amount=1,x=c.x,y=c.y,starTreatFunded=true}end
                return {kind="fund-star-treat",name=name,starTreatFunded=true}
            end
            local item=M.fruit[name]
            local available=math.max(0,(stats.Eggs[item] or 0)-((decision.reservedItems or {})[item] or 0))
            if available>=2000 then return {kind="feed",name=name,item=item,amount=2000,x=c.x,y=c.y} end
            if available>0 then return {kind="wait",reason="Waiting for 2000 unreserved "..item,name=name}end
            if not M.eventsGifted(cells,types,decision.layoutEvents) then return {kind="wait",reason="Event bees need Star Treats first",name=name} end
            if (stats.Eggs.StarTreat or 0)>((decision.reservedItems or{}).StarTreat or 0)then return {kind="feed",name=name,item="StarTreat",amount=1,x=c.x,y=c.y} end
            return {kind="fund-star-treat",name=name}
        end end
    end end
    return first and {kind="acquire",name=first,starTreatFunded=funded} or {kind="complete",reason="all six gifted Mythics discovered"}
end
function M.feedBaseline(stats,cells,action)
    local before={Kind="ssa-feed",Item=action.item,Amount=action.amount,Name=action.name,X=action.x,Y=action.y,
        Inventory=stats.Eggs[action.item] or 0,Capacity=stats.UnlockedCells,Cells={}}
    for _,c in ipairs(cells) do before.Cells[c.x..","..c.y]={X=c.x,Y=c.y,Type=c.bee.Type,Birth=c.bee.Birth,Gifted=table.find(c.bee.Traits or {},"Gifted")~=nil} end
    return before
end
function M.validateFeed(before,remaining,accepted,comb,fresh)
    if accepted~=true or type(remaining)~="number" or type(comb)~="table" or type(fresh.Honeycomb)~="table" then return false,"invalid feeding response" end
    local consumed=before.Inventory-remaining
    if consumed<1 or consumed%1~=0 or consumed>before.Amount or fresh.Eggs[before.Item]~=remaining then return false,"feeding inventory mismatch" end
    if fresh.UnlockedCells~=before.Capacity then return false,"feeding capacity changed" end
    local target
    local count=0
    for _,col in pairs(fresh.Honeycomb) do for _ in pairs(col) do count+=1 end end
    local oldCount=0
    for _,old in pairs(before.Cells) do
        oldCount+=1
        local bee=fresh.Honeycomb["x"..old.X] and fresh.Honeycomb["x"..old.X]["y"..old.Y]
        local returned=comb["x"..old.X] and comb["x"..old.X]["y"..old.Y]
        if not bee or bee.Type~=old.Type or old.Birth~=nil and bee.Birth~=old.Birth
            or old.Gifted and not table.find(bee.Traits or {},"Gifted") then return false,"bee identity changed during feeding" end
        if not returned or returned.Type~=bee.Type or old.Birth~=nil and returned.Birth~=bee.Birth
            or (table.find(returned.Traits or {},"Gifted")~=nil)~=(table.find(bee.Traits or {},"Gifted")~=nil) then
            return false,"feeding response and fresh hive disagree"
        end
        if old.X==before.X and old.Y==before.Y then target=bee end
    end
    if count~=oldCount or not target or target.Type~=before.Name then return false,"feeding target changed" end
    local gifted=table.find(target.Traits or {},"Gifted")~=nil
    if before.Item=="StarTreat" and not gifted then return false,"Star Treat gift unconfirmed" end
    if consumed~=before.Amount and not gifted then return false,"partial feed without gifted result" end
    return true,consumed,gifted
end
return M
