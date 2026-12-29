-- Pure hive tables and the configuration preamble only. Never runs a workflow,
-- transport wrapper, service, remote, task, or connected-client fixture.
return function(source, types)
    local passed = 0
    local function check(value, message)
        assert(value, message)
        passed += 1
    end
    local function rejects(fn, message)
        check(not pcall(fn), message)
    end
    local body = assert(source:match("local Policy = %(function%(%)%s*(.-)\nend%)%(%)\nlocal required = Policy.starRequirements"),
        "Embedded pure policy boundary changed")
    local progressBody=assert(source:match("local StarProgress = %(function%(%)\n(.-)\nend%)%(%)"))
    local Progress=assert(loadstring(progressBody))()
    local P = assert(loadstring("return function(StarProgress)\n"..body.."\nend"))()(Progress)
    local required = P.starRequirements(types)
    check(not source:find('Bee Hive',1,true)and not source:find('Instance.new("ScreenGui")',1,true),"Star worker never creates the retired standalone UI")
    check(not source:find('key(current)',1,true),"Outer Star worker coordinate guards never call the policy-private key helper")
    do
        P.ignoreNormalMythics=true
        for _,name in ipairs({"Bubble","Frosty"})do
            local normal={x=3,y=1,bee={Type=name,Traits={}}}
            check(P.prepSafe(normal,{normal},types),'Funded preparation admits normal '..name)
            check(P.starSafe(normal,{normal},types,required),'Funded egg placement admits normal '..name)
            local a={x=1,y=1,bee={Type=name,Traits={"Gifted"}}}
            local b={x=2,y=1,bee={Type=name,Traits={"Gifted"}}}
            check(P.prepSafe(b,{a,b},types),"Funded Star preparation can use an extra gifted "..name)
            check(P.starSafe(b,{a,b},types,required),"Extra gifted collector can also provide the Star Egg cell")
            check(not P.prepSafe(a,{a},types)and not P.starSafe(a,{a},types,required),"Last gifted collector remains for coverage")
        end
        for name,info in pairs(types)do if info.Rarity=="Mythic"then
            local c={x=1,y=1,bee={Type=name,Traits={}}}
            local safe=true
            check(P.prepSafe(c,{c},types)==safe,"Funded Star rolling normal Mythic rule: "..name)
            check(P.permanent(c,types)==not safe,"Baseline protection agrees with normal Mythic rule: "..name)
            c.bee.Traits={"Gifted"}
            local protected=name=="Tadpole"or name=="Buoyant";check(P.permanent(c,types)==protected and P.prepSafe(c,{c},types)==not protected,"Only gifted blue Mythics remain protected in funded preparation: "..name)
        end end
        P.refreshStarSafety({Amulets={Star={Type="Supreme Star Amulet",Mods={}}}})
        for name,info in pairs(types)do if info.Rarity=="Mythic"then
            for _,gifted in ipairs({false,true})do
                local c={x=1,y=1,bee={Type=name,Traits=gifted and {"Gifted"}or{}}}
                check(not P.prepSafe(c,{c},types)and not P.starSafe(c,{c},types,required),"Equipped SSA disables Mythic preparation exception: "..name)
            end
        end end
        P.refreshStarSafety({Amulets={Star={Type="Diamond Star Amulet",Mods={}}}})
        check(not P.starSSAEquipped,"Diamond Star does not disable the qualified exception")
        P.ignoreNormalMythics=false
        local c={x=1,y=1,bee={Type="Fuzzy",Traits={}}}
        check(P.permanent(c,types)and not P.prepSafe(c,{c},types),"Outside funded Star preparation normal Mythics retain existing protection")
    end
    check(#required == 29, "All 29 non-Event/non-Mythic species are required")
    check(table.find(required, "Basic") ~= nil, "Gifted Basic belongs in Star coverage")
    for name, info in pairs(types) do
        local excluded = info.Rarity == "Event" or info.Rarity == "Mythic"
        check((table.find(required, name) == nil) == excluded, "Rarity coverage: " .. name)
    end
    local off = {enabled=false,selected={},requireGiftedOnly=false}
    local function hive()
        local cells = {}
        for i, name in ipairs(required) do
            cells[i] = {x=i, y=1, bee={Type=name, Traits={"Gifted"}}}
        end
        return cells
    end
    check(P.starPreflight(hive(), types, off), "Complete gifted current hive is ready")
    rejects(function() P.starPreflight(hive(), types, {})end,"Unreadable Auto Jelly status cannot authorize an egg")
    for i, name in ipairs(required) do
        local cells = hive()
        table.remove(cells, i)
        rejects(function() P.starPreflight(cells, types, off) end, "Missing current gifted " .. name)
        cells = hive()
        cells[i].bee.Traits = {}
        rejects(function() P.starPreflight(cells, types, off) end, "Normal does not satisfy gifted " .. name)
        cells = hive()
        cells[i].bee = nil
        rejects(function() P.starPreflight(cells, types, off) end, "Empty does not satisfy gifted " .. name)
    end
    P.giftedDiscovered = {}
    for _, name in ipairs(required) do P.giftedDiscovered[name] = true end
    rejects(function() P.starPreflight({}, types, off) end, "Discovery history cannot replace current hive coverage")
    local cells = hive()
    cells[2].bee.Type = cells[1].bee.Type
    rejects(function() P.starPreflight(cells, types, off) end, "Duplicate cannot replace another required type")
    local active = {enabled=true,selected={Fire=true},requireGiftedOnly=true}
    rejects(function() P.starPreflight(hive(), types, active) end, "Active Auto Jelly selection blocks Star Egg")
    rejects(function() P.starPreflight(hive(), types, nil) end, "Unknown settings stop before spending")
    cells = hive()
    check(P.starPreflight(cells, types, off), "First egg has full coverage")
    cells[1].bee.Traits = {}
    rejects(function() P.starPreflight(cells, types, off) end, "Second egg rechecks changed coverage")
    local extended = table.clone(types)
    extended.FutureEpic = {Rarity="Epic"}
    check(#P.starRequirements(extended) == 30, "Metadata additions become prerequisites")
    rejects(function() P.starPreflight(hive(), extended, off) end, "New prerequisite cannot be ignored")
    cells = hive()
    cells[#cells + 1] = {x=30, y=1, bee={Type="FutureEpic", Traits={"Gifted"}}}
    check(P.starPreflight(cells, extended, off), "Future complete metadata coverage is accepted")
    local common = table.clone(types)
    common.Basic = {Rarity="Common"}
    check(P.starPreflight(hive(), common, off), "Common rarity spelling includes Basic")
    for _, name in ipairs(required) do
        local incomplete = table.clone(types)
        incomplete[name] = nil
        rejects(function() P.starRequirements(incomplete) end, "Incomplete baseline metadata: " .. name)
    end
    local noBasic = table.clone(extended)
    noBasic.Basic = nil
    rejects(function() P.starRequirements(noBasic) end, "Larger metadata still requires Basic")
    rejects(function() P.starRequirements(nil) end, "Missing metadata stops")
    for _, cell in ipairs(hive()) do
        check(not P.starSafe(cell, hive(), types, required), "Unique gifted prerequisite stays protected: " .. cell.bee.Type)
    end
    cells = hive()
    local spare = {x=30, y=1, bee={Type="Brave", Traits={}}}
    cells[#cells + 1] = spare
    check(P.starSafe(spare, cells, types, required), "Normal unreserved spare remains eligible")
    for _, name in ipairs({"Tabby", "Buoyant"}) do
        local cell = {x=31, y=1, bee={Type=name, Traits={}}}
        check(not P.starSafe(cell, cells, types, required), "Event/Mythic protection: " .. name)
    end
    -- Execute only the preamble ending before its first running-state branch.
    local prefix = assert(source:match("^(.-)if env.AutoGiftedStarRunning then"))
    local function budget(shared, useGetgenv)
        local config = assert(loadstring(prefix .. "\nreturn Config"))
        local scope = setmetatable({_G=shared}, {__index=getfenv(0)})
        scope.getgenv = useGetgenv and function() return shared end or false
        setfenv(config, scope)
        return config().MaxStarEggs
    end
    check(budget({FullHiveStarBudget=1}, true) == 1, "Host budget resolves before Config initialization")
    check(budget({}, true) == 2, "Standalone default budget remains two")
    check(budget({FullHiveStarBudget=0}, true) == 0, "Zero host budget stays zero")
    check(budget({FullHiveStarBudget=1}, false) == 1, "Global fallback honors host budget")
    local itemBody = assert(source:match("local function useItem%(target, item, phase%)(.-)\nlocal function ensureJelly"))
    local freshAt = assert(itemBody:find("refreshStats()", 1, true))
    local scanAt = assert(itemBody:find("local stats, cells = scan()", 1, true))
    local uiAt = assert(itemBody:find('assert(env.FullHiveAutoJelly,"Native Auto Jelly UI unavailable").read()',1,true))
    local guardAt = assert(itemBody:find("Policy.starPreflight(cells, Types, settings)", 1, true))
    check(scanAt<uiAt and uiAt<guardAt,"Final egg check uses actual native panel after fresh hive scan")
    local requestAt = assert(itemBody:find("invokeServer(remote,", 1, true))
    check(freshAt < scanAt and scanAt < guardAt and guardAt < requestAt, "Fresh per-egg preflight precedes the item request")
    check(itemBody:find('item == "RoyalJelly" and env.FullHiveJellyReady', 1, true) ~= nil,
        "Host Royal Jelly admission hook remains present")
    check(itemBody:find("env.FullHiveJellySpent(remaining)", 1, true) ~= nil,
        "Host Royal Jelly consumption hook remains present")
    do
        local function cell(name,gift,x)return{x=x,y=1,bee={Type=name,Traits=gift and{"Gifted"}or{}}}end
        local function key(c)return c.x..","..c.y end
        local base={cell("Tadpole",true,101),cell("Tadpole",false,102),cell("Tadpole",false,103),
            cell("Buoyant",true,104),cell("Buoyant",false,105),cell("Buoyant",false,106),
            cell("Fuzzy",false,107),cell("Fuzzy",true,108),cell("Spicy",false,109),cell("Vector",true,110),cell("Tabby",false,111)}
        local safe={["109,1"]=true}
        local space=Progress.slotPressure(base,types,safe,1)
        check(next(space.released)==nil,"Enough existing safe capacity releases no Mythic")
        for demand=1,10 do
            space=Progress.slotPressure(base,types,{},demand)
            local released,keptTad,keptBou,keptFuzzy=0,0,0,0
            for _,c in ipairs(base)do
                local free=space.released[key(c)]==true
                if free then released+=1 end
                if c.bee.Type=="Tabby"then check(not free,"Event never participates in pressure fallback")end
                if c.bee.Type=="Tadpole"and not free then keptTad+=1 end
                if c.bee.Type=="Buoyant"and not free then keptBou+=1 end
                if c.bee.Type=="Fuzzy"and not free then keptFuzzy+=1;check(table.find(c.bee.Traits,"Gifted"),"One gifted Fuzzy is preferred to a normal copy")end
            end
            check(keptTad>=1 and keptBou>=1 and keptFuzzy==1,"At least one Tad/Buoyant and exactly one Fuzzy survive pressure")
            check(not space.released["101,1"]and not space.released["104,1"]and not space.released["108,1"],"Gifted primary copies rank ahead of normals")
            check(released==math.min(demand,7)and space.shortfall==math.max(0,demand-7),"Only needed extras are released; impossible shortage remains explicit")
            if demand<=3 then check(keptTad==3 and keptBou==3,"Other Mythics and extra Fuzzy precede Tad/Buoyant")end
            if demand==5 then check(keptTad==2 and keptBou==2,"Keep two Tad/Buoyant when that is sufficient")end
            if demand==6 then check(keptTad==1 and keptBou==2,"Release only one second copy when one extra slot is needed")end
        end
        local blocked=hive();table.remove(blocked,2)
        for _,c in ipairs(base)do blocked[#blocked+1]=c end
        P.starPressureEnabled=true
        local choice=P.choose(blocked,function(c)return P.prepSafe(c,blocked,types)end)
        check(choice and types[choice.bee.Type].Rarity=="Mythic","Blocked Star preparation gains an explicitly authorized Mythic candidate")
        local ordinary=cell("Brave",false,112);blocked[#blocked+1]=ordinary
        check(not P.prepSafe(base[9],blocked,types),"A normal safe slot delays Mythic release")
        check(P.prepSafe(ordinary,blocked,types),"Existing normal slot remains the first route")
        local impossible=hive();table.remove(impossible,2)
        for i,name in ipairs({"Tadpole","Buoyant","Fuzzy"})do impossible[#impossible+1]=cell(name,true,120+i)end
        check(not P.choose(impossible,function(c)return P.prepSafe(c,impossible,types)end),"If one Tad/Buoyant/Fuzzy each still cannot fit, preserve them and stop")
        P.starPressureEnabled=false
        check(not P.prepSafe(base[9],blocked,types),"Outside active Star preparation Mythics remain protected")
        rejects(function()Progress.slotPressure(base,types,{},-1)end,"Invalid pressure demand fails closed")
    end
    return {passed=passed}
end
