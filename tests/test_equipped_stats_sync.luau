return function(runtime)
    local body=assert(runtime:match('(for _,k in ipairs%(%{"Honey","Eggs".-)\n    infoUpdates.sample%(s%)'))
    local sync=assert(loadstring('return function(Cache,s) '..body..' end'))()
    local cache={EquippedSprinkler="Basic Sprinkler",EquippedCollector="Clippers",EquippedAccessories={Hat="Helmet"}}
    local fresh={Eggs={},EquippedSprinkler="Diamond Drenchers",EquippedCollector="Porcelain Dipper",EquippedAccessories={Hat="Diamond Mask"},EquippedParachute="Glider"}
    sync({Set=function(_,key,value)cache[key]=value end},fresh)
    for _,key in ipairs({"EquippedSprinkler","EquippedCollector","EquippedAccessories","EquippedParachute"})do
        assert(cache[key]==fresh[key],"Refresh must publish authoritative equipment: "..key)
    end
    return {passed=4}
end
