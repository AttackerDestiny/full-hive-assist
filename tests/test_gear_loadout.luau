return function(P,create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local upgrades,skips=P.gearLoadout({["Diamond Mask"]=true,["Cobalt Guard"]=true,["Petal Wand"]=true},
        {["Diamond Mask"]=false,["Cobalt Guard"]=false,["Petal Wand"]=false})
    check(#upgrades==3 and skips["Bubble Mask"]=="Diamond Mask"and skips["Porcelain Dipper"]=="Petal Wand","Owned higher tiers skip lower tiers and produce equip work")
    check(skips["Crimson Guard"]==nil,"Opposite shoulders do not supersede each other")
    local peers=P.gearLoadout({["Bubble Mask"]=true,["Honey Mask"]=true},{["Bubble Mask"]=false,["Honey Mask"]=true})
    check(#peers==0,"Keep equipped equal-tier alternative")
    local unknown=P.gearLoadout({["Diamond Mask"]=true},{})
    check(#unknown==0,"Unknown equipment cannot authorize an equip")
    local f={ownedGear={["Porcelain Dipper"]=false},supersededGear={["Porcelain Dipper"]="Petal Wand"}}
    check(P.gearPrerequisite(f,"Red Clay Planter"),"Higher collector satisfies ordinary lower-tier dependency without buying it")
    f.ownedGear["Bubble Mask"]=false;f.equippedGear={["Bubble Mask"]=true};f.supersededGear["Bubble Mask"]="Diamond Mask"
    check(not P.gearPrerequisite(f,"TackyPlanter"),"Tacky retains explicit purchased Bubble Mask requirement")
    local function trial(mode)
        local env,report={}, {Actions=0}
        local calls,moves=0,0
        local before,arrived,after={},{},{}
        local reads=0
        local entry={part={},node={},shop={},shopName="BlueHQ",package={Category="Accessory",Type="Bubble Mask"}}
        local target={slot="Mask",category="Accessory",item="Bubble Mask"}
        local H={Policy=P,env=env,Report=report,Config={AutoProgression=true,DryRun=false},Events={ItemPackageEvent={}},
            buildFacts=function(s)
                return {gearUpgrades=mode=="changed"and s~=before and {}or{target}},
                    {equipment={Mask=entry},verifyShop=function()return mode~="bad-shop"end}
            end,
            move=function(part)assert(part==entry.part);moves+=1 end,near=function(part)assert(part==entry.part)end,
            refresh=function()
                reads+=1
                if mode=="already-equipped"then return after end
                return reads==1 and before or reads==2 and arrived or after
            end,checkStop=function()end,assertAtlasPaused=function()end,release=function()end,
            Packages={PlayerHas=function()return true end,PlayerHasEquipped=function(_,s)
                return mode~="unconfirmed"and(s==after or mode=="arrived-equipped"and s==arrived)
            end},
            invoke=function(_,operation,package)
                assert(operation=="Equip"and package.Type=="Bubble Mask","Only native equipment action is allowed")
                calls+=1;env.FullHiveUncertain={Operation="Equip"}
            end}
        if mode=="pending"then env.FullHivePending={}end
        local R=create(H)
        local ok,result=pcall(R.equipBest,before)
        if mode=="good"then
            check(ok and result and calls==1 and moves==1 and report.Actions==1,"Travel once, equip once and verify")
            check(env.FullHiveUncertain==nil and report.LastEquipment.Item=="Bubble Mask","Clear only confirmed equipment receipt")
            R.equipBest(before)
            check(calls==1,"Do not fight later temporary Atlas equipment switches")
        elseif mode=="already-equipped"or mode=="arrived-equipped"then
            check(ok and result and calls==0 and report.Actions==0,"Already equipped never sends another item action")
            check(moves==(mode=="already-equipped"and 0 or 1),"Fresh preflight prevents unnecessary Guild trips")
            R.equipBest(before)
            check(calls==0 and moves==(mode=="already-equipped"and 0 or 1),"Verified arrival cannot repeat the equip trip")
        elseif mode=="unconfirmed"then
            check(not ok and env.FullHiveUncertain~=nil and calls==1,"Unconfirmed outcome keeps receipt and cannot replay")
        else
            check(ok and calls==0,"Invalidated/pending/unverified shop blocks equipment dispatch: "..mode)
        end
    end
    for _,mode in ipairs({"good","changed","unconfirmed","pending","bad-shop","already-equipped","arrived-equipped"})do trial(mode)end
    return {passed=passed}
end
