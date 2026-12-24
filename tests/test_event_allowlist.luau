return function(P,T,starSource)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local allowed={Vicious=true,Bear=true,Festive=true,Tabby=true,Cobalt=true,Puppy=true}
    for name,info in pairs(T)do if info.Rarity=="Event"then
        check((P.eventKeeps[name]==true)==(allowed[name]==true),"Exact Event allowlist: "..name)
        for _,gifted in ipairs({false,true})do
            local cell={x=1,y=1,bee={Type=name,Traits=gifted and{"Gifted"}or{}}}
            for _,slots in ipairs({25,35,43,44,46,50})do
                local p=P.plan({cell},T,{slots=slots,layout50=true,starUsed=slots>=46 and 2 or 0,eggs={},jelly=1000000,honey=1e15})
                check((p.protected[P.key(cell)]==true)==(allowed[name]==true),"Normal/gifted protection agrees at every stage: "..name)
                if not allowed[name]then check(not p.keep[P.key(cell)],"Unlisted Events are not promoted to ordinary gifted keeps")end
            end
        end
    end end
    check(P.eventAcquisitionAllowed("Cobalt"),"Cobalt is automatically obtainable")
    check(P.eventGiftAllowed("Cobalt")and not P.eventGiftAllowed("Gummy"),"Cobalt replaces Gummy for automatic gifting")
    check(not P.eventAcquisitionAllowed("Gummy")and not P.eventAcquisitionAllowed("Puppy"),"Prior acquisition exclusions persist")
    for _,count in ipairs({1,42,43,44,50})do
        check(P.eventAcquisitionAllowed("Puppy",count)==(count>=43),"Puppy acquisition uses occupied bee boundary "..count)
        check(not P.eventAcquisitionAllowed("Gummy",count)and not P.eventAcquisitionAllowed("Bear",count),"Gummy and Bear are never acquired")
    end
    local occupied={};for i=1,42 do occupied[i]={x=i,y=1,bee={Type="Bubble",Traits={}}}end
    check(not P.eventRequired(occupied,"Puppy"),"Missing Puppy does not create a force goal below43 occupied bees")
    occupied[43]={x=43,y=1,bee={Type="Bubble",Traits={}}}
    check(P.eventRequired(occupied,"Puppy"),"Missing Puppy becomes a protected layout goal at43 occupied bees")
    occupied[43].bee={Type="Puppy",Traits={}}
    check(P.eventRequired(occupied,"Puppy"),"Existing normal Puppy remains a required keep")
    local cells={}
    for i,name in ipairs({"Tabby","Vicious","Festive","Cobalt","Gummy","Puppy"})do cells[i]={x=i,y=1,bee={Type=name,Traits={}}}end
    check(table.concat(P.eventGiftOrder(cells),",")=="Tabby,Vicious,Festive,Cobalt,Puppy","Exact non-Bear gifting order")
    for _,name in ipairs({"Tabby","Vicious","Festive","Cobalt","Puppy"})do
        local target=P.eventGiftTarget(cells);check(target and target.bee.Type==name,"Non-Bear next gifted Event "..name);target.bee.Traits={"Gifted"}
    end
    check(not P.eventGiftTarget(cells),"Gummy does not receive remaining Star Treats")
    cells[#cells+1]={x=7,y=1,bee={Type="Bear",Traits={}}}
    check(table.concat(P.eventGiftOrder(cells),",")=="Bear,Tabby,Vicious,Festive,Cobalt,Puppy","Exact owned-Bear gifting order")
    check(P.eventGiftTarget(cells).bee.Type=="Bear","Ungifted owned Bear is first")
    local body=assert(starSource:match("local Policy = %(function%(%)%s*(.-)\nend%)%(%)\nlocal required = Policy.starRequirements"))
    local progress=assert(loadstring(assert(starSource:match("local StarProgress = %(function%(%)\n(.-)\nend%)%(%)"))))()
    local star=assert(loadstring("return function(StarProgress)\n"..body.."\nend"))()(progress)
    for name,info in pairs(T)do if info.Rarity=="Event"then for _,gifted in ipairs({false,true})do
        local c={x=1,y=1,bee={Type=name,Traits=gifted and{"Gifted"}or{}}}
        check((star.permanent(c,T)==true)==(allowed[name]==true),"Star preparation protects the same six Events")
        check(star.starSafe(c,{c},T,{})==not allowed[name],"Gifted unlisted Events are safe during funded Star work")
        check(star.prepSafe(c,{c},T)==not allowed[name],"Ordinary Star preparation uses the same Event rule")
    end end end
    return{passed=n}
end
