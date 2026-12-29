-- Read-only thresholds requested by the user. Discovery counts are unique species.
local P={}
P.featureList={
    {group="Config",label="Use Jump Shortcuts",key="jumpshortcuts"},
    {group="Config",label="Use Red Cannon",key="cannon"},
    {group="Toys",label="Auto Wealth Clock",key="wealthclock"},
    {group="Toys",label="Auto Sprout Summoner",key="sproutsummoner"},
    {group="Toys",label="Auto Meteor Shower",key="meteor"},
    {group="Toys",label="Auto Mega Memory Match",key="mega"},
    {group="Toys",label="Auto Night Memory Match",key="night"},
    {group="Toys",label="Auto Extreme Memory Match",key="extreme"},
    {group="Quests",label="Auto Polar Bear",key="polarbear"},
    {group="Quests",label="Auto Black Bear",key="blackbear"},
    {group="Quests",label="Auto Panda Bear",key="pandabear"},
    {group="Quests",label="Auto Science Bear",key="sciencebear"},
    {group="Quests",label="Auto Brown Bear",key="brownbear"},
    {group="Quests",label="Auto Spirit Bear",key="spiritbear"},
    {group="Combat",label="Auto Kill King Beetle",key="killkingbeetle"},
    {group="Combat",label="Auto Coconut Crab (Vicious level 12)",key="coconutcrab",nativeLabel="Auto Kill Coconut Crab"},
    {group="Combat",label="Auto Kill Tunnel Bear",key="killtunnelbear"},
    {group="Combat",label="Auto Kill Vicious Bee",key="killvicious"},
    {group="Combat",label="Auto Kill Windy Bee",key="killwindy"},
    {group="Combat",label="Vicious Bee Max Level",key="viciousmax"},
    {group="Combat",label="Windy Bee Max Level",key="windymax"},
    {group="Combat",label="Mondo Chick Time",key="mondochicktime"},
    {group="Combat",label="Auto Kill Mondo Chick",key="killmondochick"},
    {group="Combat",label="Collect Mondo Chick Loot",key="lootmondo"},
    {group="Farming",label="Farm Puffshrooms",key="enabled"},
    {group="Farming",label="High Level Puffshroom Priority",key="highlvlpriority",nativeLabel="High Level Priority"},
    {group="Farming",label="Maintain 100x Blessing",key="maintain"},
}
function P.preferences(saved,overrides,sessionRevision)
    local state={}
    -- Earlier sessions filled every feature with true during startup. Their
    -- explicit OFF choices are still usable, including keys omitted on disk.
    local current=(tonumber(sessionRevision)or 0)>=3
    for _,feature in ipairs(P.featureList)do
        local key=feature.key
        local value
        if type(saved)=="table" then value=saved[key] end
        if type(overrides)=="table" and type(overrides[key])=="boolean" and (current or not overrides[key]) then
            value=overrides[key]
        end
        if type(value)~="boolean" then value=key~="killtunnelbear" end
        state[key]=false -- Temporary human instruction: all Feature tab controls OFF.
    end
    return state
end
function P.plan(f)
    local rows={}
    local function put(tab,label,key,value,kind)
        rows[#rows+1]={tab=tab,label=label,key=key,value=value,kind=kind or "toggle"}
    end
    local n=f.bees;local levels=f.levels;local owned=f.owned or{}
    put("Config","Use Jump Shortcuts","jumpshortcuts",f.jumpPower>=75)
    put("Config","Use Red Cannon","cannon",f.discovered>=25)
    put("Toys","Auto Wealth Clock","wealthclock",f.discovered>=5)
    put("Toys","Auto Sprout Summoner","sproutsummoner",f.legendary>=8 and not owned.diamondMask)
    put("Toys","Auto Meteor Shower","meteor",f.mythic>=3)
    put("Toys","Auto Mega Memory Match","mega",n>=30 and not owned.diamondMask)
    put("Toys","Auto Night Memory Match","night",false)
    put("Toys","Auto Extreme Memory Match","extreme",n>=35 and not owned.diamondMask)
    put("Quests","Auto Polar Bear","polarbear",n>=30)
    for _,q in ipairs({
        {"Quest Of Legends","Black Bear","blackbear"},
        {"Royal Rumble","Panda Bear","pandabear"},
        {"Sway Away","Spirit Bear","spiritbear"},
    })do if f.completed[q[1]]then put("Quests","Auto "..q[2],q[3],false)end end
    if f.completed["The Power Of Information"]or f.active["The Power Of Information"]then
        put("Quests","Auto Science Bear","sciencebear",false)
    end
    if f.brownClaims>=75 then put("Quests","Auto Brown Bear","brownbear",false)end
    put("Combat","Auto Kill King Beetle","killkingbeetle",levels[6]>=12)
    put("Combat","Auto Kill Tunnel Bear","killtunnelbear",levels[9]>=15)
    put("Combat","Auto Kill Vicious Bee","killvicious",n>=10)
    put("Combat","Auto Kill Windy Bee","killwindy",n>=30 and not owned.petalBelt)
    local maxLevel=1
    for level=7,11 do if levels[level]>=10 then maxLevel=level+1 end end
    if f.vicious>=9 then maxLevel=math.min(12,f.vicious+1)end
    put("Combat","Max Level","viciousmax",maxLevel,"slider")
    put("Combat","Max Level","windymax",maxLevel,"slider")
    local mondo=2
    if f.vicious>=12 then mondo=15 elseif f.vicious==11 then mondo=13
    elseif f.vicious==10 then mondo=12 elseif f.vicious==9 then mondo=11
    elseif f.vicious==8 then mondo=8 end
    put("Combat","Time To Kill Mondo Chick At (minutes)","mondochicktime",mondo,"slider")
    put("Combat","Auto Kill Mondo Chick","killmondochick",levels[8]>=15)
    if n>=35 then put("Combat","Collect Mondo Chick Loot","lootmondo",false)end
    put("Farming","Farm Puffshrooms","enabled",n>=32)
    put("Farming","High Level Priority","highlvlpriority",n>=32)
    put("Farming","Maintain 100x Blessing","maintain",owned.diamondMask==true and owned.pesticide==true)
    return rows
end
function P.facts(s,types,jumpPower)
    assert(type(s.DiscoveredBees)=="table"and type(s.Honeycomb)=="table"and type(jumpPower)=="number","Atlas condition facts unavailable")
    local f={bees=0,levels={},vicious=0,discovered=0,legendary=0,mythic=0,jumpPower=jumpPower,
        completed={},active={},brownClaims=0}
    local function owns(list,name)
        if type(list)~="table"then return false end
        return list[name]==true or table.find(list,name)~=nil
    end
    local bought=(((s.Totals or{}).Purchases or{}).Eggs or{}).PesticidePlanter
    f.owned={diamondMask=owns(s.Accessories,"Diamond Mask"),petalBelt=owns(s.Accessories,"Petal Belt"),
        pesticide=type(bought)=="number"and bought>=1 or type(s.Eggs)=="table"and(s.Eggs.PesticidePlanter or 0)>=1}
    for i=1,25 do f.levels[i]=0 end
    local seen={}
    for _,name in ipairs(s.DiscoveredBees)do
        if type(name)=="string"and not seen[name]then
            assert(types[name],"Unknown discovered species: "..name);seen[name]=true;f.discovered+=1
            if types[name].Rarity=="Legendary"then f.legendary+=1 elseif types[name].Rarity=="Mythic"then f.mythic+=1 end
        end
    end
    for _,column in pairs(s.Honeycomb)do if type(column)=="table"then for _,bee in pairs(column)do
        if type(bee)=="table"and type(bee.Type)=="string"and type(bee.Lvl)=="number"then
            f.bees+=1;for level=1,math.min(25,bee.Lvl)do f.levels[level]+=1 end
            if bee.Type=="Vicious"then f.vicious=math.max(f.vicious,bee.Lvl)end
        end
    end end end
    for _,name in ipairs((s.Quests or{}).Completed or{})do f.completed[name]=true end
    for _,q in ipairs((s.Quests or{}).Active or{})do f.active[q.Name]=true end
    local counts=(s.Totals or{}).QuestPoolCounts or{}
    f.brownClaims=math.max(tonumber(counts["Brown Bear"])or 0,tonumber(counts["Brown Bear 2"])or 0)
    return f
end
function P.moonReady(s)
    local owns={};for _,name in ipairs(s.Accessories or{})do owns[name]=true end
    for _,name in ipairs({"Cobalt Guard","Crimson Guard","Diamond Mask","Petal Belt"})do
        if not owns[name]then return false,name end
    end
    return true
end
return P
