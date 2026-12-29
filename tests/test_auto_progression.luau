-- Pure tables only. The caller supplies the planner; this file contains no
-- transport, game services, movement, or live executor access.
return function(P,workerSource,BlenderReceipt)
    local passed=0
    local function check(value,message) assert(value,message);passed+=1 end
    for _,id in ipairs({'Plastic Planter','Candy Planter','Red Clay Planter','Blue Clay Planter','TackyPlanter','Pesticide Planter'})do
        check(not P.gearPrerequisite({disablePlanters=true},id),'Atlas-owned planters are not purchased or reserved by Feather: '..id)
    end
    local function copy(t) local r={};for k,v in pairs(t) do r[k]=type(v)=="table" and copy(v) or v end;return r end
    check(table.find(P.stages[6].gear,"Crimson Guard")==table.find(P.stages[6].gear,"Coconut Canister")+1,
        "Crimson Guard follows Coconut Canister directly in the route")
    check(P.needsHiveSlot({Conflict=true,Minimum=48},46),"A 46/48 capacity conflict reserves honey priority for the next hive slot")
    check(not P.needsHiveSlot({Conflict=true,Minimum=48},48),"Slot priority clears when capacity reaches the required count")
    check(not P.needsHiveSlot({Conflict=false,Minimum=48},46),"No capacity conflict leaves normal refill priority unchanged")
    check(not P.needsHiveSlot({Conflict=true,Minimum=52},50),"Impossible capacity conflicts at the 50-slot cap do not reserve honey forever")
    local function facts()
        local f={honey=1e12,honeyReserve=0,inventory={},inventoryKnown=true,
            ownedGear={},ownedGearKnown=true,redeemedCodes={},codesKnown=true,
            conditions={},occupied=25,capacity=25,craft=false,beeCounts={Baby=4,Music=4,Shy=3,Tadpole=10,Buoyant=0}}
        for _,code in ipairs(P.codes) do f.redeemedCodes[code]=true end
        return f
    end
    local function ownedThrough(f,last)
        for _,stage in ipairs(P.stages) do for _,name in ipairs(stage.gear) do
            if name==last then return end;f.ownedGear[name]=true
        end end
    end
    local function catalog(name,honey,items)
        return {gear={[name]={honey=honey or 0,items=items or {}}}}
    end
    do
        local f=facts();f.occupied=0;f.honey=0;f.inventory.Basic=1;f.emptyCell={x=1,y=1,verified=true}
        local c=catalog("Clippers",100,{})
        local r=P.plan(f,c)
        check(r.action.reason=="saving-gear-honey" and r.optionalHiveAllowed and r.reserveHoney==100,"Gear funding keeps its reservation while allowing inventory-only hive work")
        f.craft={item="Oil",count=1,ready=false}
        local busy=P.plan(f,c)
        check(busy.action.reason=="blender-busy" and busy.savingGearHoney and busy.reserveHoney==100,
            "An unrelated Blender order preserves the price of gear whose materials are ready")
        f.craft=false
        check(P.growth(f,c,1,r.reserveHoney,r.reservedItems).kind=="hatch-basic","Owned egg can hatch without spending gear funds")
        f.inventory.Basic=0;f.honey=100;c.basicEgg={cost={Honey=1000}}
        check(P.plan(f,c).action.kind=="buy-gear","Affordable gear precedes a more expensive next egg")
        f.honey=99;r=P.plan(f,c)
        check(P.growth(f,c,1,r.reserveHoney,r.reservedItems).kind=="wait","Egg cannot consume planned gear savings")
        f.honey=1099
        check(P.growth(f,c,1,100,{}).kind=="wait","Egg purchase needs full cost above the gear reservation")
        f.honey=1100
        check(P.growth(f,c,1,100,{}).kind=="buy-basic-egg","Egg may use funds above the full gear reservation")
        f.emptyCell=nil
        check(P.growth(f,c,1,100,{}).reason=="need-verified-empty-cell","Hatching still requires a verified empty coordinate")
    end
    do
        local f=facts();ownedThrough(f,"Bubble Wand");f.occupied=16
        local c=catalog("Bubble Wand",3000000)
        c.gear["Bubble Wand"].shopName="BlueHQ"
        c.gear["Bubble Wand"].shopAccess=false
        local blocked=P.plan(f,c)
        check(blocked.action.reason=="waiting-shop-access:BlueHQ" and blocked.action.parallelHive,
            "Closed shop waits without monopolizing hive work")
        check(blocked.optionalHiveAllowed and blocked.reserveHoney==3000000,
            "Closed shop preserves the gear budget")
        c.gear["Bubble Wand"].shopAccess=true
        check(P.plan(f,c).action.kind=="buy-gear","Gear resumes priority as soon as the shop opens")
    end
    do
        local f=facts();f.redeemedCodes.Wax=false
        local r=P.plan(f,{})
        check(r.action.kind=="redeem-code" and r.action.code=="Wax","Codes precede purchases")
        f.redeemedCodes.Wax=true;f.redeemedCodes.Roof=false
        check(P.plan(f,{}).action.code=="Roof","Redeemed code is skipped")
        f.redeemedCodes.Roof=nil;f.codesKnown=false
        check(P.plan(f,{}).action.kind=="wait","Unknown code state cannot be redeemed blindly")
    end
    do
        local f=facts();ownedThrough(f,"Basic Sprinkler");f.occupied=22
        for _,expected in ipairs({"Basic Sprinkler","Candy Planter","Blue Port-O-Hive","Beekeeper's Mask","Mondo Belt Bag",
            "Beekeeper's Boots","Blue Clay Planter","Red Clay Planter"}) do
            if expected=="Blue Clay Planter"then f.ownedGear["Porcelain Dipper"]=true;f.equippedGear={["Porcelain Dipper"]=true}end
            check(P.nextGear(f).id==expected,"Follows the requested gear order at 22 bees: "..expected)
            f.ownedGear[expected]=true
        end
    end
    for stageIndex,stage in ipairs(P.stages) do
        for _,name in ipairs(stage.gear) do
            local f=facts();ownedThrough(f,name);f.occupied=50;f.capacity=50;f.inventory.SpiritPetal=1;f.equippedGear={["Diamond Mask"]=true}
            if name=="Plastic Planter"then f.featherPlanters=true end
            -- Isolate normal route order; 36+ catch-up has its own cases below.
            for _,planter in ipairs(P.planterCatchup) do f.ownedGear[planter]=true end
            f.ownedGear[name]=false
            if name=="Crimson Guard"then f.ownedGear["Cobalt Guard"]=true;f.equippedGear["Cobalt Guard"]=true end
            if name=="Coconut Canister"then f.capacity=46;f.occupied=25;for _,id in ipairs(P.loadoutRequirements[name])do f.ownedGear[id]=true;f.equippedGear[id]=true end end
            if name=="Diamond Mask"then for _,id in ipairs(P.loadoutRequirements[name])do f.ownedGear[id]=true;f.equippedGear[id]=true end end
            if name=="Bubble Mask"then for _,id in ipairs(P.loadoutRequirements[name])do f.ownedGear[id]=true;f.equippedGear[id]=true end end
            if name=="Blue Clay Planter"or name=="Red Clay Planter"then f.ownedGear["Porcelain Dipper"]=true;f.equippedGear["Porcelain Dipper"]=true end
            local r=P.plan(f,catalog(name,100,{}))
            check(r.gear==name and r.stage==stageIndex and r.action.kind=="buy-gear","Exact ordered next gear: "..name)
            check(not r.optionalHiveAllowed and r.reserveHoney==100,"Gear reserves honey before optional hive spending")
        end
    end
    do
        local f=facts();f.capacity=35;f.occupied=35
        check(P.nextGear(f).id=="Clippers","35-slot account retains the original route before catch-up threshold")
        f.capacity=36;f.occupied=25
        f.ownedGear["Porcelain Dipper"]=true;f.equippedGear={["Porcelain Dipper"]=true}
        for _,expected in ipairs({"Candy Planter","Red Clay Planter","Blue Clay Planter","TackyPlanter"}) do
            local next=P.nextGear(f)
            check(next.id==expected and next.catchup and next.gate==0,"36-slot catch-up follows the latest planter priority without requiring 36 occupied bees")
            local r=P.plan(f,catalog(expected,100,{}))
            check(r.gear==expected and r.planterCatchup and r.action.kind=="buy-gear","Missing earlier ordinary gear cannot block planter catch-up")
            f.ownedGear[expected]=true
        end
        check(P.nextGear(f).id=="Clippers","Completed catch-up returns to the original next unowned gear once")
        for _,capacity in ipairs({37,50}) do
            f=facts();f.capacity=capacity;f.occupied=25
            for _,name in ipairs({"Candy Planter","Red Clay Planter","Blue Clay Planter"}) do f.ownedGear[name]=true end
            check(P.nextGear(f).id=="TackyPlanter","Prefarmed 37/50-slot account skips already-owned planters and aims for Tacky")
        end
        f=facts();f.capacity=36;f.ownedGearKnown=false
        check(P.nextGear(f)==nil,"Unknown catch-up ownership cannot be treated as missing or skipped")
        local route=P.stages[6].gear
        local at=table.find(route,"Petal Belt")
        check(route[at+1]=="Coconut Canister" and route[at+2]=="Crimson Guard"and route[at+3]=="The Supreme Saturator" and route[at+4]=="Pesticide Planter","Pesticide Planter follows Supreme Saturator")
    end
    do
        local f=facts()
        -- The host has verified stronger same-slot equipment and normalized
        -- obsolete earlier entries as owned; the pure policy never equips it.
        for _,name in ipairs(P.stages[1].gear) do f.ownedGear[name]=true end
        f.ownedGear["Porcelain Dipper"]=true;f.ownedGear["Porcelain Port-O-Hive"]=true
        local r=P.plan(f,catalog("Basic Sprinkler",100,{}))
        check(r.gear=="Basic Sprinkler" and r.action.kind=="buy-gear","Normalized stronger gear never triggers Jar/Boots/Bubble Wand retrograde purchases")
    end
    do
        local f=facts();ownedThrough(f,"Basic Sprinkler");f.occupied=22
        local c=catalog("Basic Sprinkler",1111111)
        c.gear["Basic Sprinkler"].conditions={"sprinkler-badges"}
        f.conditions["sprinkler-badges"]=true
        check(P.plan(f,c).action.kind=="buy-gear","An affordable Basic Sprinkler takes priority at 22 occupied bees")
        f.conditions["sprinkler-badges"]=false
        check(P.plan(f,c).action.kind=="wait","Removing the hive gate still requires the game's badges")
    end
    for _,name in ipairs({"Bubble Mask","Silver Soakers","Cobalt Guard"})do
        local f=facts();ownedThrough(f,name);f.occupied=20;f.capacity=28
        if name=="Bubble Mask"then f.equippedGear={};for _,id in ipairs(P.loadoutRequirements[name])do f.ownedGear[id]=true;f.equippedGear[id]=true end end
        local c=catalog(name,100,{})
        check(P.plan(f,c).action.kind=="buy-gear","No custom bee or capacity gate for "..name)
        c.gear[name].conditions={"game-unlock"};f.conditions["game-unlock"]=false
        check(P.plan(f,c).action.kind=="wait","Actual game requirement still enforced for "..name)
    end

    do
        local f=facts();ownedThrough(f,"Red Clay Planter")
        f.occupied=33;f.capacity=33;f.honey=150000000
        local c=catalog("Porcelain Dipper",150000000,{})
        c.gear["Red Clay Planter"]={honey=10000000,items={SoftWax=20}}
        f.inventory.SoftWax=13
        local r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.action.gear=="Porcelain Dipper" and not P.gearPrerequisite(f,"Red Clay Planter"),
            "Unowned Dipper excludes Red Clay and permits the actual Dipper purchase")
        f.ownedGear["Red Clay Planter"]=true
        f.honey=149999999
        r=P.plan(f,c)
        check(r.action.reason=="saving-gear-honey" and r.reserveHoney==150000000,
            "Porcelain Dipper still needs its full quoted honey cost")
    end
    do
        local f=facts();f.honey=50;f.inventory.Blueberry=100;f.inventory.RoyalJelly=20
        local r=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(r.action.kind=="craft" and r.action.item=="BlueExtract" and r.action.amount==2 and r.optionalHiveAllowed==true,"Craft existing inputs while allowing parallel hive")
        check(r.reserveHoney==0 and r.reservedItems.RoyalJelly==20,"Material phase reserves only the safety reserve")
        f.inventory.BlueExtract=1
        r=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(r.action.amount==1 and r.reservedItems.Blueberry==50,"Existing output reduces exact craft deficit")
        f.craft={item="Oil",count=7,ready=false}
        check(P.plan(f,catalog("Clippers",100,{BlueExtract=2})).action.reason=="blender-busy" and P.plan(f,catalog("Clippers",100,{BlueExtract=2})).action.parallelHive,"Existing craft is not replaced and farming remains parallel")
        f.craft.ready=true
        local collected=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(collected.action.kind=="collect-craft" and collected.action.amount==7,"Collect a ready existing craft before starting another")
        f.craft=nil
        check(P.plan(f,catalog("Clippers",100,{BlueExtract=2})).action.kind=="wait","A new craft needs verified idle blender state")
        f.craft=false
        f.inventory.Blueberry=0
        local waiting=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(waiting.action.parallelHive==true and waiting.optionalHiveAllowed==true,"Missing material currency waits while hive remains optional")
        f.inventory.Blueberry=100;f.inventory.RoyalJelly=20
        local ready=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(ready.action.kind=="craft" and ready.action.parallelHive==true and ready.optionalHiveAllowed==true,"Material craft phase remains parallel")
        f.inventory.BlueExtract=2
        local gear=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(gear.action.kind=="wait" and gear.action.reason=="saving-gear-honey" and gear.optionalHiveAllowed==true and gear.action.parallelHive and gear.reserveHoney==100,"Gear savings permit existing jelly while retaining honey reservation")
        f.craft={item="Oil",count=7,ready=false,speedupEnabled=false,remainingUnits=2,tickets=20,startTime=500}
        local disabled=P.plan(f,catalog("Clippers",100,{BlueExtract=2}))
        check(disabled.action.kind=="wait" and disabled.action.reason=="blender-busy","Blender ticket speedup is disabled by default")
        f.craft.speedupEnabled=true
        local sped=P.plan(f,setmetatable({blenderSpeedUp={perTicket=1}},{__index=catalog("Clippers",100,{BlueExtract=2})}))
        check(sped.action.kind=="speedup-blender" and sped.action.amount==7 and sped.action.remainingUnits==2 and sped.action.tickets==2,
            "Explicit speedup separates full output from exact ticket-billed remaining units")
        f.craft.tickets=1
        check(P.plan(f,setmetatable({blenderSpeedUp={perTicket=1}},{__index=catalog("Clippers",100,{BlueExtract=2})})).action.reason=="waiting-tickets-for-blender","Insufficient tickets waits without speedup")
    end
    do
        local f=facts();local c=catalog("Clippers",100,{BlueExtract=250})
        f.craft={item="BlueExtract",count=231,ready=false,speedupEnabled=true,remainingUnits=118,
            autoCompletePerTicket=1,tickets=118,startTime=1000.5}
        local r=P.plan(f,c)
        check(r.action.kind=="speedup-blender" and r.action.amount==231 and r.action.remainingUnits==118
            and r.action.tickets==118,"231-output order with 118 billable units expects full 231 output")
        check(r.action.orderStartTime==1000.5 and r.action.orderCount==231,"Speedup action binds the exact order start and count")
        f.craft={item="BlueExtract",count=15,ready=false,speedupEnabled=true,remainingUnits=15,
            autoCompletePerTicket=10,tickets=2,startTime=2000}
        r=P.plan(f,c)
        check(r.action.amount==15 and r.action.remainingUnits==15 and r.action.tickets==2,"Partial ten-unit ticket block preserves full output and rounds ticket quote up")
        f.craft.remainingUnits=5;f.craft.tickets=1;r=P.plan(f,c)
        check(r.action.amount==15 and r.action.tickets==1,"Elapsed ten-unit block reduces ticket charge without reducing output")
        f.craft.remainingUnits=16
        check(P.plan(f,c).action.reason=="unknown-blender-speedup","Remaining billable units cannot exceed the original order")
        f.craft.remainingUnits=5;f.craft.startTime=nil
        check(P.plan(f,c).action.reason=="unknown-blender-speedup","Enabled speedup requires source order identity")
        f.craft.startTime=math.huge
        check(P.plan(f,c).action.reason=="unknown-blender-speedup","Nonfinite order start cannot authorize speedup")
        f.craft.speedupEnabled=false
        check(P.plan(f,c).action.reason=="blender-busy","Disabled speedup ignores optional quote identity and remains a parallel timer wait")
        f.craft.ready=true;r=P.plan(f,c)
        check(r.action.kind=="collect-craft" and r.action.amount==15,"Ready collection continues to expect the full order output")
    end
    do
        local f=facts();f.inventory.Oil=10;f.inventory.SunflowerSeed=7000;f.inventory.RoyalJelly=1400
        local r=P.plan(f,catalog("Clippers",0,{Oil=150}))
        check(r.action.kind=="craft" and r.action.amount==140,"150 oil target with 10 owned crafts 140")
        f.inventory.Oil=150
        check(P.plan(f,catalog("Clippers",0,{Oil=150})).action.kind=="buy-gear","Already owned material is not crafted")
    end
    do
        local f=facts();f.inventory.Oil=1;f.inventory.Enzymes=1;f.inventory.SunflowerSeed=50
        f.inventory.Pineapple=50;f.inventory.RoyalJelly=20;f.inventory.Coconut=10
        local r=P.plan(f,catalog("Clippers",0,{TropicalDrink=1}))
        check(r.action.kind=="craft" and r.action.item~="TropicalDrink","Child material must exist before parent craft")
        check(r.reservedItems.RoyalJelly==20,"Recursive siblings share exact Royal Jelly reservation")
    end
    do
        local f=facts();f.inventory.RoyalJelly=10;f.inventory.Blueberry=50;f.inventory.SunflowerSeed=50
        local m=assert(P.materials({BlueExtract=1,Oil=1},f,{}))
        check(m.reservedItems.RoyalJelly==10 and m.missingItems.RoyalJelly==10,"Shared inventory cannot fund two recipes twice")
        check(#m.crafts==2 and m.crafts[1].ready and not m.crafts[2].ready,"Only actually funded recipe is ready")
    end
    for _,item in ipairs({"Gumdrops","MoonCharm","StarJelly","MagicBean","SoftWax","HardWax"}) do
        local f=facts();local c=catalog("Clippers",0,{[item]=1})
        c.recipes={[item]={yield=1,ingredients={Pineapple=1}}};f.inventory.Pineapple=100
        local r=P.plan(f,c)
        check(r.action.kind=="wait" and r.action.item~=item,"Banned/wait-only material is never crafted: "..item)
        if P.waitOnly[item] then
            c.sources={[item]={id="forbidden-source",kind="nectar-vial",readyCondition="ready"}}
            f.conditions.ready=true
            check(P.plan(f,c).action.kind=="wait","Wait-only material cannot be acquired from an alternate source: "..item)
        end
    end
    do
        local f=facts();f.inventory.SoftWax=3;f.inventory.Enzymes=8
        f.inventory.Bitterberry=33;f.inventory.Neonberry=25;f.inventory.RoyalJelly=5500
        local c=catalog("Clippers",0,{CausticWax=1})
        local r=P.plan(f,c)
        check(r.action.kind=="wait" and r.missingItems.HardWax==5 and r.reservedItems.SoftWax==nil,
            "A Caustic Wax recipe waits for Hard Wax without funding or scheduling its recipe")
        f.inventory.HardWax=5
        r=P.plan(f,c)
        check(r.action.kind=="craft" and r.action.item=="CausticWax",
            "Owned Hard Wax can still be used in an otherwise allowed gear recipe")
    end
    do
        local pack=assert(P.pack("Gumdrops",1,{{id="one",amount=3,cost={Ticket=1}},{id="ten",amount=30,cost={Ticket=10}}}))
        check(pack.amount==3,"Minimum verified Gumdrop pack handles sub-pack deficit")
        check(P.pack("Gumdrops",10,{{amount=10,cost={Ticket=4}}})==nil,"Custom Gumdrop amount is forbidden")
        check(P.pack("RoyalJelly",99,{{amount=1,cost={Honey=1}},{amount=10,cost={Honey=10}},{amount=100,cost={Honey=100}}}).amount==10,
            "Royal Jelly selects an existing pack rather than custom 99")
    end
    do
        local f=facts();f.honey=5;f.inventory.Blueberry=50
        local c=catalog("Clippers",100,{BlueExtract=1});c.packs={RoyalJelly={{id="ten",amount=10,cost={Honey=10}}}}
        local r=P.plan(f,c)
        check(r.action.kind=="wait" and r.action.reason=="saving-crafting-jelly" and not r.optionalHiveAllowed and r.reserveHoney==0,"Current recipe jelly funding blocks hive without reserving gear honey")
        f.honey=10;r=P.plan(f,c)
        check(r.action.kind=="purchase-pack" and r.action.amount==10,"Fixed jelly pack is affordable above full gear reserve")
        c.packs.RoyalJelly[1].conditions={"unknown-pack-unlock"}
        check(P.plan(f,c).action.kind=="wait","Unknown pack requirements block purchase")
        c.packs.RoyalJelly[1].conditions=nil
        f.pending=true
        check(P.plan(f,c).action.kind=="wait","Pending transaction blocks every next action")
    end
    do
        local pricing={purchased=0,baseHoney=250000,stepHoney=10000,maxHoney=1000000}
        check(P.royalJellyCost(2,pricing)==510000,"Verified escalating Royal Jelly cost covers each purchased unit")
        pricing.purchased=75
        check(P.royalJellyCost(20,pricing)==20000000,"Royal Jelly capped prices remain exact")
        local costs,err,complete=P.materialCosts({RoyalJelly=11,Gumdrops=31},
            {royalJellyPricing=pricing,packs={RoyalJelly={{amount=10,cost={Honey=10000000}},{amount=1,cost={Honey=1000000}}},
                Gumdrops={{amount=3,cost={Ticket=1}},{amount=30,cost={Ticket=10}},{amount=300,cost={Ticket=100}}}}})
        check(not err and complete and costs.Honey==11000000 and costs.Ticket==11,"Reserve complete known leaf costs including fixed-pack remainder")
        local _,_,known=P.materialCosts({RoyalJelly=11},{packs={RoyalJelly={{amount=10,cost={Honey=10000000}},{amount=1,cost={Honey=1000000}}}}})
        check(not known,"One current quote cannot establish changing costs of future packs")
    end
    do
        local f=facts();f.inventory.Ticket=400
        local c=catalog("Clippers",0,{Diamond=1});c.purchases={Diamond={amount=1,cost={Ticket=400}}}
        check(P.plan(f,c).action.kind=="purchase-material","Diamond purchase uses supplied verified price")
        c.purchases.Diamond.conditions={"diamond-unlock"}
        check(P.plan(f,c).action.kind=="wait","Unknown Diamond purchase condition fails closed")
        c.purchases.Diamond.conditions=nil
        c.purchases.Diamond.cost=nil
        check(P.plan(f,c).action.kind=="wait","Unknown Diamond price does not fall back to guessed 400")
    end
    do
        local f=facts();f.inventory.Glitter=1;f.inventory.MoonCharm=25
        local r=P.plan(f,catalog("Clippers",0,{Glitter=2}))
        check(r.action.kind=="wait" and r.missingItems.MagicBean==1,"Missing Magic Bean waits without buying")
        local c=catalog("Clippers",0,{ComfortingVial=1})
        c.sources={ComfortingVial={id="verified-condenser",kind="nectar-vial",readyCondition="nectar-12h"}}
        check(P.plan(f,c).action.kind=="wait","Unknown nectar readiness cannot produce a vial action")
        f.conditions["nectar-12h"]=true
        check(P.plan(f,c).action.kind=="acquire-material","Verified ready nectar source creates inert host action")
    end
    do
        local f=facts();local before=copy(f);P.plan(f,catalog("Clippers",0,{}))
        check(f.honey==before.honey and next(f.inventory)==nil,"Planning never mutates supplied inventory")
        f.ownedGearKnown=false
        check(P.plan(f,catalog("Clippers",0,{})).action.kind=="wait","Unknown ownership never skips a progression item")
        f=facts();local c=catalog("Clippers",0,{A=1});c.recipes={A={yield=1,ingredients={B=1}},B={yield=1,ingredients={A=1}}}
        check(P.plan(f,c).reason=="cyclic-recipe:A","Cyclic catalog fails closed")
    end
    do
        local f=facts()
        for _,stage in ipairs(P.stages) do for _,name in ipairs(stage.gear) do f.ownedGear[name]=true end end
        local r=P.plan(f,{})
        check(r.action.kind=="hive" and r.optionalHiveAllowed,"Existing hive scheduler resumes after ordered gear completion")
    end
    do
        local f=facts();f.inventory.BlueExtract=19;f.craft={item="BlueExtract",count=231,ready=false}
        local r=P.plan(f,catalog("Clippers",5000000000,{BlueExtract=250,Oil=150}))
        check(r.action.reason=="blender-busy" and r.materialPhase and r.optionalHiveAllowed,"Queued gear output remains material phase before honey saving")
        check(r.queuedItems.BlueExtract==231 and not r.materialDemand.Blueberry,"Queued output does not demand its already-consumed ingredients again")
        check(r.status.materials[1].actual==19 and r.status.materials[1].queued==231 and r.status.materials[1].deficit==0,"Status separates actual 19 from queued 231")
        check(r.reserveHoney==0 and r.status.phase=="materials","Timed material phase does not reserve the 5B gear price")
        f.craft.ready=true
        check(P.plan(f,catalog("Clippers",5000000000,{BlueExtract=250,Oil=150})).action.kind=="collect-craft","Ready output collects before remaining gear materials")
        f.craft=false;f.inventory.BlueExtract=250;f.inventory.Oil=150;f.honey=1
        r=P.plan(f,catalog("Clippers",5000000000,{BlueExtract=250,Oil=150}))
        check(r.action.reason=="saving-gear-honey" and r.optionalHiveAllowed and r.reserveHoney==5000000000,"Gear honey remains reserved while qualified existing-jelly rolls continue")
    end
    do
        local f=facts();f.inventory.Blueberry=50;f.inventory.SunflowerSeed=500;f.honey=5
        local c=catalog("Clippers",100,{BlueExtract=1,Oil=10})
        c.packs={RoyalJelly={{amount=1,cost={Honey=1}},{amount=10,cost={Honey=10}},{amount=100,cost={Honey=100}}}}
        local r=P.plan(f,c)
        check(r.nextCraft.item=="BlueExtract" and r.nextCraft.missingInputs.RoyalJelly==10,"Funding demand belongs to next recipe, not every future recipe")
        check(r.action.reason=="saving-crafting-jelly" and r.fundsRequired==10 and not r.optionalHiveAllowed,"Current recipe must be fully funded before any supported pack purchase")
        f.honey=10;r=P.plan(f,c)
        check(r.action.kind=="purchase-pack" and r.action.amount==10 and r.status.phase=="materials" and r.status.label=="Buying crafting supplies","Fully funded current recipe selects its largest fixed pack")
        f.honey=0;r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly" and not r.action.parallelHive and not r.optionalHiveAllowed,"Current recipe jelly currency wait protects accumulated craft inventory")
        c.packs.RoyalJelly[1].conditions={"unknown-condition"};f.honey=1
        r=P.plan(f,c)
        check(r.action.kind=="wait" and not r.optionalHiveAllowed,"Current recipe jelly remains protected during requirement waits")
    end
    do
        local f=facts();f.inventory.Blueberry=10600;f.inventory.RoyalJelly=1100;f.honey=0
        local c=catalog("Clippers",5000000000,{BlueExtract=212})
        c.packs={RoyalJelly={{amount=1,cost={Honey=1000000}},{amount=10,cost={Honey=10000000}},
            {amount=100,cost={Honey=100000000}},{amount=1000,cost={Honey=1000000000}}}}
        local r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly" and not r.optionalHiveAllowed and r.action.parallelHive==false,
            "Partial 1100 of 2120 crafting jelly is protected from auto-hive while saving funds")
        check(r.materialPhase and r.reserveHoney==0 and r.craftingJellyDeficit==1020
            and r.status.phase=="materials" and r.status.label=="Saving honey for crafting jelly",
            "Craft jelly funding is a materials phase rather than saving the 5B gear cost")
        f.craft={item="BlueExtract",count=212,ready=false};f.inventory.RoyalJelly=0
        r=P.plan(f,c)
        check(r.action.reason=="blender-busy" and r.optionalHiveAllowed and r.action.parallelHive,
            "Once the current recipe is queued its timed wait releases auto-hive")
        f.craft=false;f.inventory.Blueberry=0
        r=P.plan(f,c)
        check(not r.saveCraftingJelly and r.action.reason=="waiting-material:Blueberry","A recipe cannot reserve or buy jelly before its own non-jelly inputs are ready")
    end
    do
        local f=facts();f.inventory.Blueberry=150;f.inventory.RoyalJelly=7;f.honey=230
        local c=catalog("Clippers",1000,{BlueExtract=3})
        c.royalJellyPricing={purchased=0,baseHoney=10,stepHoney=0,maxHoney=10}
        c.customRoyalJelly=function(n)return {id="custom-royal-jelly",amount=n,cost={Honey=n*10}} end
        local r=P.plan(f,c)
        check(r.action.kind=="purchase-pack" and r.action.packId=="custom-royal-jelly" and r.action.amount==23,
            "Crafting buys the exact custom jelly deficit")
        f.honey=229
        check(P.plan(f,c).action.reason=="saving-crafting-jelly","Custom quantity still needs the entire deficit funded")
    end
    do
        local f=facts();ownedThrough(f,"Red Clay Planter")
        f.ownedGear["Porcelain Dipper"]=true;f.equippedGear={["Porcelain Dipper"]=true}
        f.inventory={Strawberry=750,MagicBean=5,SoftWax=19,RoyalJelly=20}
        local c=catalog("Red Clay Planter",10000000,{RedExtract=15,SoftWax=20,MagicBean=5})
        c.packs={RoyalJelly={{amount=1,cost={Honey=10}},{amount=10,cost={Honey=100}},{amount=100,cost={Honey=1000}}}}
        f.honey=0
        local r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly" and r.saveCraftingJelly and r.missingRJ==130,
            "An unrelated Soft Wax deficit does not block a ready Red Extract recipe")
        f.honey=1300
        r=P.plan(f,c)
        check(r.action.kind=="purchase-pack" and r.action.item=="RoyalJelly" and r.action.amount==100,
            "Buy only a supported pack toward the ready recipe shortfall")
    end
    do
        local f=facts();f.honey=0
        f.inventory={BlueExtract=42,Oil=21,Glitter=26,ComfortingVial=3,Diamond=1,Blueberry=10639,SunflowerSeed=4179}
        local c=catalog("Clippers",5000000000,{BlueExtract=250,Oil=150,Glitter=100,ComfortingVial=1,Diamond=5})
        c.packs={RoyalJelly={{amount=1,cost={Honey=1000000}},{amount=1000,cost={Honey=1000000000}}}}
        local r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly" and r.nextCraft.item=="BlueExtract" and r.nextCraft.amount==208
            and r.missingRJ==2080 and r.fundsRequired==2080000000,
            "Fund exactly the 208 missing Blue Extract despite unrelated Diamond Mask inputs")
        f.inventory.RoyalJelly=2080
        r=P.plan(f,c)
        check(r.action.kind=="craft" and r.action.item=="BlueExtract" and r.action.amount==208,"Queue the complete extract deficit")
        f.inventory.BlueExtract=250;f.inventory.RoyalJelly=0
        r=P.plan(f,c)
        check(not r.saveCraftingJelly,"Partial sunflower supply cannot start an Oil order")
        f.inventory.SunflowerSeed=6450
        r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly" and r.nextCraft.item=="Oil" and r.nextCraft.amount==129
            and r.missingRJ==1290,"Fund the full Oil deficit once its sunflower seeds are ready")
        f.inventory.BlueExtract=42;f.inventory.Blueberry=0
        r=P.plan(f,c)
        check(r.nextCraft.item=="Oil" and r.missingRJ==1290,"An unready earlier recipe does not block the ready Oil recipe")
    end
    do
        local f=facts();f.honey=662465095
        f.inventory={BlueExtract=261,Oil=32,Glitter=39,ComfortingVial=3,Diamond=1,
            SunflowerSeed=5900,RoyalJelly=1180}
        local c=catalog("Clippers",5000000000,{BlueExtract=250,Oil=150,Glitter=100,ComfortingVial=1,Diamond=5})
        local r=P.plan(f,c)
        check(r.action.kind=="craft" and r.action.item=="Oil" and r.action.amount==118,
            "Craft all 118 missing Oil despite missing Diamond Eggs, Glitter and gear honey")
        check(r.action.ingredients.SunflowerSeed==5900 and r.action.ingredients.RoyalJelly==1180,
            "The complete Oil deficit uses exactly 5900 seeds and 1180 jelly")
        f.inventory.SunflowerSeed=5899
        check(P.plan(f,c).action.kind~="craft","One missing seed cannot start a partial Oil batch")
        f.inventory.SunflowerSeed=5900;f.inventory.RoyalJelly=1179
        check(P.plan(f,c).action.kind~="craft","One missing jelly cannot start a partial Oil batch")
    end
    do
        local f=facts();f.inventory.Blueberry=12500;f.honey=2499999999
        local c=catalog("Clippers",5000000000,{BlueExtract=250})
        local function quote(purchased)
            c.royalJellyPricing={purchased=purchased,baseHoney=250000,stepHoney=10000,maxHoney=1000000}
            c.packs={RoyalJelly={}}
            for _,n in ipairs({1,10,100,1000}) do c.packs.RoyalJelly[#c.packs.RoyalJelly+1]={id=tostring(n),amount=n,cost={Honey=P.royalJellyCost(n,c.royalJellyPricing)}} end
        end
        quote(75)
        local r=P.plan(f,c)
        check(r.action.kind=="wait" and r.action.reason=="saving-crafting-jelly" and r.action.fundsRequired==2500000000
            and r.action.requiredRJ==2500 and r.action.missingRJ==2500,"2500 RJ requires 2.5B and one honey short sends no pack")
        f.honey=2500000000
        local trace={1000,1000,100,100,100,100,100}
        for _,expected in ipairs(trace) do
            r=P.plan(f,c)
            check(r.action.kind=="purchase-pack" and r.action.amount==expected,"Full recipe batch uses two 1000 and five 100 fixed packs")
            f.inventory.RoyalJelly=(f.inventory.RoyalJelly or 0)+r.action.amount
            f.honey-=r.action.cost.Honey
        end
        r=P.plan(f,c)
        check(f.inventory.RoyalJelly==2500 and f.honey==0 and r.action.kind=="craft","Exact fixed pack trace ends with funded craft")
        f.inventory.RoyalJelly=1000;f.honeyReserve=7;f.honey=1500000006
        r=P.plan(f,c)
        check(r.action.kind=="wait" and r.fundsRequired==1500000007 and r.missingRJ==1500,"Existing jelly reduces full deficit and honey reserve remains untouched")
        f.honey+=1
        check(P.plan(f,c).action.amount==1000,"Exact reserve-plus-deficit boundary admits largest fixed pack")
        f.inventory.RoyalJelly=2250;f.honeyReserve=0;f.honey=250000000
        r=P.plan(f,c)
        check(r.fundsRequired==250000000 and r.action.amount==100,"250 missing RJ costs 250M rather than 2.5B")
        f.inventory.RoyalJelly=2490;f.honey=2949999;quote(0)
        r=P.plan(f,c)
        check(r.action.kind=="wait" and r.fundsRequired==2950000,"Escalating initial prices fund all ten units before first pack")
        f.honey=2950000
        check(P.plan(f,c).action.amount==10,"Escalating full-deficit boundary admits verified pack")
        f.inventory.RoyalJelly=2495;f.honey=2850000;quote(5)
        r=P.plan(f,c)
        check(r.fundsRequired==1600000 and r.action.amount==1,"Partially purchased early batch reprices only remaining units with fresh purchased counter")
    end
    do
        -- Read-only observed Diamond Mask inventory, represented as inert
        -- fixture data. It must fund Blue Extract before missing Diamond eggs.
        local f=facts();f.honey=1999000000;f.inventory.BlueExtract=19;f.inventory.Oil=148
        f.inventory.RoyalJelly=2007;f.inventory.Blueberry=11550;f.inventory.SunflowerSeed=100
        f.inventory.Glitter=100;f.inventory.Diamond=3;f.inventory.Ticket=145;f.inventory.ComfortingVial=1
        local c=catalog("Clippers",5000000000,{BlueExtract=250,Oil=150,Glitter=100,Diamond=5,ComfortingVial=1})
        c.purchases={Diamond={amount=1,cost={Ticket=400}}}
        c.packs={RoyalJelly={{amount=1,cost={Honey=1000000}},{amount=10,cost={Honey=10000000}},
            {amount=100,cost={Honey=100000000}},{amount=1000,cost={Honey=1000000000}}}}
        c.royalJellyPricing={purchased=75,baseHoney=250000,stepHoney=10000,maxHoney=1000000}
        local r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="Oil"and r.action.amount==2,"Actual owned jelly completes the ready Oil recipe before funding extracts")
        f.inventory.Oil=150;f.inventory.RoyalJelly=1987;r=P.plan(f,c)
        check(r.nextCraft.item=="BlueExtract" and r.nextCraft.amount==231 and r.nextCraft.missingInputs.RoyalJelly==323,"After Oil queues the current extract deficit is repriced from actual remaining jelly")
        check(r.action.kind=="purchase-pack" and r.action.item=="RoyalJelly" and r.action.amount==100,"Current recipe funding precedes waiting on Diamond tickets")
        check(r.reserveHoney==0 and r.status.phase=="materials" and r.status.materials[1].actual==19,"19 of 250 extracts is a material phase, never 5B honey saving")
        f.craft={item="BlueExtract",count=231,ready=true};c.packs.RoyalJelly=nil
        r=P.plan(f,c)
        check(r.action.kind=="collect-craft" and r.queuedItems.BlueExtract==231,"Unknown future recipe pack quotes cannot hide ready collection")
    end
    do
        local f=facts();f.inventory.Oil=1;f.inventory.Enzymes=1;f.inventory.Coconut=10
        f.craft={item="Oil",count=1,ready=false}
        local m=assert(P.materials({TropicalDrink=1},f,{}))
        check(m.queuedItems.Oil==1 and not m.missingItems.SunflowerSeed,"Queued nested Oil satisfies only its own future parent demand")
        check(m.nextCraft.item=="Enzymes" and m.crafts[#m.crafts].item=="TropicalDrink" and not m.crafts[#m.crafts].ready,"Queued nested output is not consumable before collection")
    end
    do
        local function ticketCatalog(bought)
            local c=catalog("Clippers",5000000000,{Diamond=1})
            c.purchases={Diamond={amount=1,cost={Ticket=400}}};c.ticketPurchased=bought;c.packs={Ticket={}}
            for _,n in ipairs({1,10,100})do c.packs.Ticket[#c.packs.Ticket+1]={id="ticket"..n,amount=n,cost={Honey=P.ticketCost(bought,n)}}end
            return c
        end
        check(P.ticketCost(500,1)==38847000 and P.ticketCost(500,100)==4566725000,"Ticket curve matches current game quotes")
        for _,bought in ipairs({0,498,500,49999,50000})do
            local f=facts();f.inventory.Ticket=95;local c=ticketCatalog(bought)
            local total=assert(P.ticketCost(bought,305));f.honey=total-1
            local r=P.plan(f,c)
            check(r.action.reason=="saving-diamond-tickets"and not r.optionalHiveAllowed,"Full remaining one-egg ticket cost must be funded first")
            check(r.requiredTickets==305 and r.fundsRequired==total,"Report exposes the exact one-egg deficit and honey requirement")
            f.honey=total;r=P.plan(f,c)
            check(r.action.item=="Ticket"and r.action.amount==100 and r.action.kind=="purchase-pack","Funded route chooses a real100-ticket option")
            f.inventory.Ticket=395;f.honey=P.ticketCost(bought,5);r=P.plan(f,c)
            check(r.action.amount==1 and r.action.item=="Ticket","Five-ticket deficit uses1-ticket requests, never a custom5")
            f.inventory.Ticket=400;r=P.plan(f,c)
            check(r.action.kind=="purchase-material"and r.action.item=="Diamond","Owned tickets buy the egg without buying extra tickets")
            f.inventory.Diamond=1;r=P.plan(f,c)
            check(r.action.reason=="saving-gear-honey"or r.action.kind=="buy-gear","Enough eggs stops ticket acquisition and moves to the gear honey phase")
        end
        local f=facts();f.inventory.Ticket=95;local c=ticketCatalog(500)
        c.packs.Ticket[1].cost.Honey+=1;f.inventory.Ticket=399
        check(P.plan(f,c).action.reason=="inconsistent-ticket-price","Changed actual ticket quote blocks the modeled route")
        c=ticketCatalog(500);c.ticketPurchased=nil
        check(P.plan(f,c).action.reason=="unknown-ticket-funding-cost","Unknown purchase counter cannot price future packs")
        check(P.pack("Ticket",5,{{amount=5,cost={Honey=1}}})==nil,"Custom ticket amount rejected")
        check(P.ticketCost(-1,1)==nil and P.ticketCost(99999,2)==nil,"Invalid or over-limit ticket counters fail closed")
    end
    do
        local f=facts()
        ownedThrough(f,"Helmet")
        f.honey=100000;f.inventory.MoonCharm=1
        local c=catalog("Helmet",30000,{MoonCharm=5})
        c.gear["Super-Scooper"]={honey=40000,items={}}
        local r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="Super-Scooper" and r.deferredGear=="Helmet","Missing materials defer Helmet for an affordable upgrade")
        c.gear["Super-Scooper"].items={MoonCharm=1}
        check(P.plan(f,c).action.kind=="wait","Deferred gear retains its reserved materials")
        f.inventory.MoonCharm=5
        check(P.plan(f,c).action.gear=="Helmet","Previously deferred gear regains priority when funded")
    end
    do
        local f=facts();ownedThrough(f,"Candy Planter");f.occupied=22
        local c=catalog("Candy Planter",5000000,{MagicBean=5,Gumdrops=30,SoftWax=5})
        local mask="Beekeeper's Mask"
        c.gear[mask]={honey=20000000,items={Enzymes=5,Glue=3,Glitter=1}}
        c.packs={RoyalJelly={{id="RJ1",amount=1,cost={Honey=10}},
            {id="RJ10",amount=10,cost={Honey=100}},{id="RJ100",amount=100,cost={Honey=1000}}}}
        f.inventory={Pineapple=250,Gumdrops=150,MoonCharm=25,MagicBean=1}
        local r=P.plan(f,c)
        check(r.gear==mask and r.action.kind=="craft"and r.action.item=="Glitter","Ready Glitter crafts before funding another Mask recipe")
        f.inventory.Glitter=1;f.inventory.MoonCharm=0;f.inventory.MagicBean=0;r=P.plan(f,c)
        check(r.gear==mask and r.deferredGear=="Candy Planter" and r.action.kind=="purchase-pack",
            "Ready non-jelly recipe ingredients advance the Mask while Candy Planter waits")
        check(r.missingRJ==50 and r.action.amount==10 and r.reserveHoney==20000000,
            "Funds Enzymes first through fixed packs while reserving the Mask price")
        f.inventory.RoyalJelly=20
        r=P.plan(f,c)
        check(r.missingRJ==30 and r.action.amount==10 and r.fundsRequired==20000300,
            "Existing jelly offsets the full recipe bill")
        f.honey=20000299
        r=P.plan(f,c)
        check(r.gear==mask and r.action.reason=="saving-crafting-jelly" and not r.optionalHiveAllowed
            and r.saveCraftingJelly and r.reservedItems.RoyalJelly==20,
            "An eligible later recipe saves owned jelly until the full purchase fits")
        f.honey=0
        check(P.plan(f,c).saveCraftingJelly,"The reserve starts even when the gear price itself is unaffordable")
        f.honey=20000600;f.inventory.Pineapple=249
        check(P.plan(f,c).gear=="Candy Planter","Missing non-jelly ingredients prevent a fallback")
        f.inventory.Pineapple=250;f.inventory.RoyalJelly=80;f.honey=20000000
        r=P.plan(f,c)
        check(r.gear==mask and r.action.kind=="craft" and r.action.item=="Enzymes","Fully funded fallback starts crafting")
        f.inventory.Enzymes=5;f.inventory.Pineapple=0;f.inventory.RoyalJelly=30
        check(P.plan(f,c).action.item=="Glue","Replans with the remaining ingredients after crafting Enzymes")
        f.inventory.Enzymes=0;f.craft={item="Enzymes",count=5,ready=false}
        r=P.plan(f,c)
        check(r.gear==mask and r.saveCraftingJelly and r.reservedItems.RoyalJelly==30,
            "The remaining jelly stays reserved during a Blender order")
        f.inventory.Enzymes=5;f.craft=false
        f.inventory.Glue=3;f.inventory.Gumdrops=0;f.inventory.RoyalJelly=0
        f.inventory.Glitter=0;f.inventory.MoonCharm=25;f.inventory.MagicBean=1
        check(P.plan(f,c).action.item=="Glitter","Uses the shared Magic Bean to finish the fallback recipe")
        f.inventory.Glitter=1;f.inventory.MoonCharm=0;f.inventory.MagicBean=0
        r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear==mask,"Ready crafted materials lead to the Mask purchase")
    end
    do
        local f=facts()
        f.occupied=24;f.emptyCell={x=1,y=1,verified=true}
        f.inventory={Silver=1,Gold=1}
        check(P.growth(f,{},25).item=="Silver","Hatch an owned Silver Egg in an empty slot")
        f.inventory.Silver=0
        check(P.growth(f,{},25).item=="Gold","Hatch an unreserved Gold Egg in an empty slot")
        f.questGoldReserve=1
        check(P.growth(f,{},25).kind=="wait","Keep a Gold Egg reserved for donation")
        f.inventory.Gold=2
        check(P.growth(f,{},25).item=="Gold","A spare Gold Egg remains eligible")
    end
    do
        local f=facts();ownedThrough(f,"Canister");f.occupied=3;f.honey=8110
        f.emptyCell={x=1,y=1,verified=true}
        local c=catalog("Canister",22000,{})
        c.basicEgg={cost={Honey=2500}}
        local r=P.plan(f,c)
        check(r.action.kind=="buy-basic-egg" and r.reserveHoney==0 and not r.savingGearHoney,"Cheap egg precedes Canister savings")
        f.honey=30000
        check(P.plan(f,c).action.kind=="buy-basic-egg","Cheap egg precedes affordable starter gear")
        f.inventory.Basic=1
        check(P.plan(f,c).action.kind=="hatch-basic","Owned egg fills the cell first")
        f.inventory.Basic=0
        for _,price in ipairs({22000,22001}) do
            c.basicEgg.cost.Honey=price
            check(P.plan(f,c).action.kind=="buy-gear","Equality or higher egg price restores gear priority")
            f.honey=8110;r=P.plan(f,c)
            check(r.savingGearHoney and r.reserveHoney==22000,"Equality or higher price saves the gear budget")
            f.honey=30000
        end
        c.basicEgg.cost.Honey=2500;f.honey=8110;f.honeyReserve=6000
        check(P.plan(f,c).action.kind=="wait","Cheap eggs respect the safety reserve")
        f.honeyReserve=0;f.emptyCell=nil
        check(P.plan(f,c).action.reason=="need-verified-empty-cell","Cheap egg needs a verified empty cell")
        f.emptyCell={x=1,y=1,verified=true};f.occupied=25
        check(P.plan(f,c).savingGearHoney,"Full hive does not stall gear for cheaper eggs")
        f.occupied=3;c.basicEgg=nil
        check(P.plan(f,c).savingGearHoney,"Unknown egg price preserves gear savings")
        c.basicEgg={cost={Honey=2500}};c.gear.Canister.items={SoftWax=1}
        check(not P.plan(f,c).eggBeforeGear,"Missing gear materials do not enter honey-only exception")
        c.gear.Canister.items={};f.ownedGear.Canister=true;ownedThrough(f,"Silver Soakers");f.occupied=36;f.capacity=36
        for _,planter in ipairs(P.planterCatchup) do f.ownedGear[planter]=true end
        c.gear["Silver Soakers"]={honey=22000,items={}}
        check(P.plan(f,c).savingGearHoney and not P.plan(f,c).eggBeforeGear,"Later route preserves ordinary gear priority")
    end
    do
        local f=facts();ownedThrough(f,"Blue Port-O-Hive");f.honey=300000000
        local c=catalog("Blue Port-O-Hive",300000000,{})
        c.hiveSlot={cost={Honey=200000000}};c.basicEgg={cost={Honey=10000000}}
        local r=P.plan(f,c)
        check(r.action.kind=="buy-hive-slot" and r.growthHoney==210000000,"Slot26 includes an egg in gear comparison")
        for _,egg in ipairs({"Basic","Silver","Gold"}) do
            f.inventory={[egg]=1};r=P.plan(f,c)
            check(r.action.kind=="buy-hive-slot" and r.growthHoney==200000000,"Owned "..egg.." removes egg funding")
        end
        f.questGoldReserve=1;r=P.plan(f,c)
        check(r.growthHoney==210000000,"Reserved quest Gold cannot fund a new cell")
        f.questGoldReserve=0;f.inventory={}
        for _,slotPrice in ipairs({290000000,300000000}) do
            c.hiveSlot.cost.Honey=slotPrice
            check(P.plan(f,c).action.kind=="buy-gear","Combined equality or higher restores gear")
        end
        c.hiveSlot.cost.Honey=200000000;f.honey=209999999
        check(P.plan(f,c).action.kind=="wait","Save entire slot plus egg budget before slot purchase")
        f.honey=210000000;r=P.plan(f,c)
        check(r.action.kind=="buy-hive-slot","Exact slot plus egg budget qualifies")
        f.honeyReserve=1
        check(P.plan(f,c).action.kind=="wait","Slot and egg respect safety reserve")
        f.honeyReserve=0;c.hiveSlot=nil
        check(P.plan(f,c).savingGearHoney,"Unknown slot quote cannot redirect gear funds")
        c.hiveSlot={cost={Honey=200000000},conditions={"slot-open"}}
        f.conditions["slot-open"]=false
        check(P.plan(f,c).action.kind=="wait","Closed expansion condition cannot purchase")
        f.conditions["slot-open"]=true;f.capacity=26;f.occupied=25;f.emptyCell={x=1,y=1,verified=true}
        check(P.plan(f,c).action.kind=="buy-basic-egg" and P.plan(f,c).growthHoney==10000000,"After expansion only egg remains")
        f.inventory.Silver=1
        check(P.plan(f,c).action.kind=="hatch-egg","Owned Silver hatches after expansion")
        f.capacity=50;f.occupied=50
        check(not P.plan(f,c).eggBeforeGear,"Maximum capacity cannot defer gear for growth")
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"A1","B1","A2","B2","A3","B3","A4","B4","A5","B5","A6","B6"}}}
        local f=facts();f.gearQueues=true;f.honey=1000
        local c={gear={A1={honey=100,items={}},A2={honey=200,items={}},A3={honey=300,items={}},A4={honey=400,items={}},
            B1={honey=500,items={SunflowerSeed=3}},B2={honey=450,items={Strawberry=2}},
            B3={honey=600,items={SoftWax=1}},B4={honey=700,items={Blueberry=5}},
            A5={honey=500,items={}},A6={honey=600,items={}},B5={honey=800,items={Pineapple=5}},B6={honey=900,items={Oil=1}}}}
        local r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="A1","Ready honey gear takes its turn while materials grow")
        check(#r.gearQueues.A==5 and #r.gearQueues.B==5,"Both queues contain five targets")
        check(r.gearQueues.B[1].id=="B3" and r.gearQueues.B[2].id=="B2" and r.gearQueues.B[1].priority==1,"Material priority follows outstanding ingredient quantities")
        check(r.farmMissing.Strawberry==2 and r.materialFarmGear=="B2","Farm follows material queue even during honey purchases")
        c.gear.A1.honey=300;c.gear.A2.honey=100;c.gear.A3.honey=200;r=P.plan(f,c)
        check(r.gear=="A2" and r.gearQueues.A[1].priority==1 and r.gearQueues.A[3].id=="A1","Honey queue ranks by price rather than route position")
        c.gear.A1.honey=100;c.gear.A3.honey=100;r=P.plan(f,c)
        check(r.gearQueues.A[1].id=="A1" and r.gearQueues.A[2].id=="A2" and r.gearQueues.A[3].id=="A3","Equal honey prices retain route order")
        c.gear.A2.honey=200;c.gear.A3.honey=300
        f.ownedGear.A1=true;r=P.plan(f,c)
        check(r.gear=="A2" and r.gearQueues.A[3].id=="A4","Honey queue replenishes from its own category")
        check(r.gearQueues.A[5].id=="A6","Honey queue replaces purchased gear with its sixth candidate")
        f.honey=0;r=P.plan(f,c)
        check(r.gear=="B2" and r.farmMissing.Strawberry==2,"Unfunded honey gear cannot block material collection")
        c.gear.B1.items={SunflowerSeed=1000};c.gear.B4.items={Blueberry=1000};c.gear.B5.items={Pineapple=1000}
        c.gear.B2.items={RedExtract=1};r=P.plan(f,c)
        check(r.farmMissing.Strawberry==50 and r.farmMissing.RoyalJelly==10,"Queued Red Extract expands into its complete fruit and jelly recipe")
        f.inventory.Strawberry=50;r=P.plan(f,c)
        check(not r.farmMissing.Strawberry and r.saveCraftingJelly,"Enough fruit ends farming and funds crafting jelly")
        c.gear.B2.items={Strawberry=2};f.inventory={}
        c.gear.B1.items={SunflowerSeed=3};c.gear.B4.items={Blueberry=5};c.gear.B5.items={Pineapple=5}
        f.ownedGear.B2=true;r=P.plan(f,c)
        check(r.gearQueues.B[3].id=="B4" and r.materialFarmGear=="B1","Material queue replenishes from its own category")
        check(r.gearQueues.B[5].id=="B6","Material queue replaces owned gear with its sixth candidate")
        f.ownedGear.A2=true;f.ownedGear.A3=true;f.ownedGear.A4=true
        f.ownedGear.A5=true;f.ownedGear.A6=true
        f.honey=1000;f.inventory.SunflowerSeed=3;r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="B1","Complete priority1 buys immediately")
        c.gear.B1.items.SoftWax=1;c.gear.B3.items={SunflowerSeed=3};r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="B3","A ready queued purchase may use blocked priority1 ingredients")
        c.gear.B3.items={Blueberry=1};f.inventory.Blueberry=1;r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="B3","Independent ready material gear may buy while priority1 is blocked")
        check(r.materialFarmGear=="B3" and not r.farmMissing.SoftWax,"Passive priority1 shortage yields preparation to the next queue target")
        c.gear.B3.shopAccess=false;f.inventory.Oil=1;r=P.plan(f,c)
        check(r.action.kind=="buy-gear"and r.gear=="B6"and r.gearQueues.B[1].id=="B6","Ready material target ranks first with zero outstanding ingredients")
        f.pending=true;r=P.plan(f,c)
        check(r.action.reason=="unresolved-progression-request","Queues preserve unresolved request guard")
        f.pending=false;f.redeemedCodes.Wax=false
        check(P.plan(f,c).action.kind=="redeem-code","Queues preserve code task ordering")
        f.redeemedCodes.Wax=true;c.gear.B1=nil
        check(not P.plan(f,c).gearQueues,"Unknown primary gear quote retains fail-closed planning")
        P.stages=stages
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"Candy Planter","Blue Port-O-Hive","Beekeeper's Mask","HoneyGear"}}}
        local f=facts();f.gearQueues=true;f.honey=30746216
        f.inventory={SoftWax=5,Gumdrops=253,JellyBeans=5,MagicBean=4,BlueExtract=2,Oil=2}
        local c={gear={
            ["Candy Planter"]={honey=5000000,items={SoftWax=5,Gumdrops=30,JellyBeans=3,MagicBean=5}},
            ["Blue Port-O-Hive"]={honey=12500000,items={BlueExtract=2,Oil=2},conditions={"blue-open"}},
            ["Beekeeper's Mask"]={honey=20000000,items={Oil=2,MagicBean=5}},
            HoneyGear={honey=60000000,items={}}}}
        f.conditions["blue-open"]=true
        local r=P.plan(f,c)
        check(r.action.kind=="buy-gear" and r.gear=="Blue Port-O-Hive","Screenshot case buys ready Blue backpack before blocked Candy")
        check(not r.deferredGear and not r.reservedItems.MagicBean,"Ready purchase does not inherit blocked target reservations")
        f.craft={item="Oil",count=5,ready=false}
        check(P.plan(f,c).gear=="Blue Port-O-Hive" and P.plan(f,c).action.kind=="buy-gear","Unrelated running Blender order cannot block ready purchase")
        f.craft.ready=true
        check(P.plan(f,c).action.kind=="buy-gear","Ready purchase can precede Blender collection")
        f.craft=false;f.inventory.Oil=1
        check(P.plan(f,c).action.kind~="buy-gear","Missing actual gear material cannot purchase")
        f.craft={item="Oil",count=1,ready=false}
        check(P.plan(f,c).action.kind~="buy-gear","Queued output cannot count as actual inventory")
        f.craft=false;f.inventory.Oil=2;f.honey=12500000;f.honeyReserve=1
        check(P.plan(f,c).action.kind~="buy-gear","Safety honey reserve is preserved")
        f.honeyReserve=0
        check(P.plan(f,c).action.kind=="buy-gear","Exact affordable cost buys")
        c.gear["Blue Port-O-Hive"].shopAccess=false
        check(P.plan(f,c).action.kind~="buy-gear","Locked shop cannot be bypassed")
        c.gear["Blue Port-O-Hive"].shopAccess=true;f.conditions["blue-open"]=false
        check(P.plan(f,c).action.kind~="buy-gear","Unmet purchase requirement cannot be bypassed")
        f.conditions["blue-open"]=nil
        check(P.plan(f,c).action.kind~="buy-gear","Unknown requirement fails closed")
        f.conditions["blue-open"]=true;f.uncertain=true
        check(P.plan(f,c).action.reason=="unresolved-progression-request","Uncertain receipt blocks ready queue purchase")
        f.uncertain=false;f.ownedGear["Blue Port-O-Hive"]=true;f.inventory.Oil=0;f.inventory.BlueExtract=0
        check(P.plan(f,c).gearQueues.B[1].id=="Candy Planter","After ownership update blocked Candy remains queued for later")
        f.honey=30746216;f.inventory.MagicBean=5
        check(P.plan(f,c).gear=="Candy Planter" and P.plan(f,c).action.kind=="buy-gear","Skipped Candy returns once its own requirements are met")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Material1","Material2","Material3"}}}
        local f=facts();f.gearQueues=true;f.discoveryPreparation=true;f.honey=0
        f.inventory={SunflowerSeed=250,RoyalJelly=60,Gumdrops=50}
        local c={gear={Material1={honey=100,items={Oil=2,MagicBean=1}},Material2={honey=200,items={Oil=3,SoftWax=2}},Material3={honey=300,items={Glue=1}}}}
        local r=P.plan(f,c)
        check(r.queueMaterialRequirements.Oil==5 and r.queueMaterialRequirements.SoftWax==2,"Combined queue sums shared and uncraftable ingredients")
        check(r.action.kind=="craft" and r.action.item=="Oil" and r.action.amount==5,"Craft the full combined output rather than first gear amount")
        check(not r.queueMaterialsReady and r.queueMaterialMissing.SoftWax==2 and r.queueMaterialMissing.MagicBean==1,"Uncraftable shortages block Mythic fruit use")
        check(r.reservedItems.SunflowerSeed==250,"All combined recipe fruit is reserved")
        f.craft={item="Oil",count=5,ready=false};f.inventory={Glue=1,MagicBean=1,SoftWax=2}
        check(not P.plan(f,c).queueMaterialsReady,"Queued output is not actual ready gear inventory")
        f.craft=false;f.inventory.Oil=5;r=P.plan(f,c)
        check(r.queueMaterialsReady and r.discoveryPreparation,"All actual combined materials unlock the feeding gate")
        f.ownedGear.Material1=true;r=P.plan(f,c)
        check(r.queueMaterialRequirements.Oil==3,"Queue totals refresh after gear ownership changes")
        for _,vial in ipairs({"ComfortingVial","InvigoratingVial","MotivatingVial","RefreshingVial","SatisfyingVial"})do
            c.gear.Material2.items[vial]=2;f.inventory[vial]=1
            r=P.plan(f,c)
            check(r.queueMaterialsReady,"Missing nectar vial does not block Mythic discovery: "..vial)
            check(r.queueMaterialMissing[vial]==1 and r.queueMaterialRequirements[vial]==2,"Actual vial requirement remains visible")
            check(r.action.kind~="buy-gear","Missing vial still prevents gear purchase")
            f.inventory.Oil=2;r=P.plan(f,c)
            check(not r.queueMaterialsReady,"Non-vial shortage still blocks discovery alongside vial")
            f.inventory.Oil=5;c.gear.Material2.items[vial]=nil;f.inventory[vial]=nil
        end
        P.stages=stages
    end
    do
        local f=facts();f.inventory.Oil=2;f.ownedGear.Clippers=true
        local c={gear={Jar={honey=100,items={Oil=3},conditions={"open"}}},routeGear={
            Clippers={honey=10,items={}},Jar={honey=100,items={Oil=3},conditions={"open"}}}}
        f.conditions.open=false
        local r=P.routeStatus(f,c,{gear="Jar",stage=1})
        check(#r.stages==#P.stages and r.currentStage==1 and r.currentGear=="Jar","Route includes all configured stages and active queued target")
        local clip,jar=r.stages[1].gear[1],r.stages[1].gear[2]
        check(clip.owned and clip.honey==10,"Owned gear retains its available cost")
        check(jar.current and jar.items[1].actual==2 and jar.items[1].required==3,"Route reports actual material progress")
        check(jar.requirementsMet==false,"Unmet prerequisites are exposed")
        check(not r.stages[1].complete and r.stages[2].gear[1].honey==nil,"Unknown prices remain unknown")
        check(f.inventory.Oil==2 and not f.pending,"Route generation never consumes or requests")
        f.inventory.Oil=3;f.conditions.open=true
        check(P.routeStatus(f,c,{gear="Jar",stage=1}).stages[1].gear[2].items[1].actual==3,"Refreshed snapshot follows actual inventory")
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"M1","M2","M3","M4","M5"}}}
        local f=facts();f.gearQueues=true;f.discoveryPreparation=true;f.honey=0
        local c={gear={}}
        for i=1,5 do c.gear["M"..i]={honey=i*100,items={Oil=i}}end
        local r=P.plan(f,c)
        check(#r.gearQueues.B==5 and r.queueMaterialRequirements.Oil==15,"Combined material preparation includes all five targets")
        f.ownedGear.M1=true;r=P.plan(f,c)
        check(r.queueMaterialRequirements.Oil==14,"Combined materials refresh after ownership changes")
        P.stages=stages
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"Candy Planter","Next Mask","Third Gear"}}}
        local f=facts();f.gearQueues=true;f.honey=11653997
        f.inventory={SoftWax=2,Gumdrops=268,JellyBeans=7,MagicBean=5}
        local c={gear={
            ["Candy Planter"]={honey=5000000,items={SoftWax=5,Gumdrops=30,JellyBeans=3,MagicBean=5}},
            ["Next Mask"]={honey=20000000,items={BlueExtract=2}},
            ["Third Gear"]={honey=30000000,items={Pineapple=500}}}}
        local r=P.plan(f,c)
        check(r.gear=="Next Mask"and r.materialFarmGear=="Next Mask","Screenshot Candy wax shortage yields to the next material target")
        check(r.farmMissing.Blueberry==100 and r.farmMissing.RoyalJelly==20,"Next target expands its own complete recipe requirements")
        check(r.deferredMaterialGear[1]=="Candy Planter"and not r.reservedItems.MagicBean,"Deferred Candy is reported without holding its unrelated ingredients")
        f.inventory.Gumdrops=0;r=P.plan(f,c)
        check(r.gear=="Candy Planter","Missing actively purchasable Gumdrops keep current preparation")
        f.inventory.Gumdrops=268;f.inventory.SoftWax=5;f.inventory.JellyBeans=0;f.inventory.MagicBean=0;r=P.plan(f,c)
        check(r.gear=="Next Mask","Jelly Beans and Magic Beans are passive shortages too")
        f.inventory.JellyBeans=7;f.inventory.MagicBean=5;r=P.plan(f,c)
        check(r.gear=="Candy Planter"and r.action.kind=="buy-gear","Skipped Candy returns immediately when all actual materials arrive")
        f.inventory.SoftWax=2;f.inventory.Blueberry=100;r=P.plan(f,c)
        check(r.gear=="Next Mask"and r.saveCraftingJelly,"Next recipe may reserve crafting jelly while earlier gear awaits drops")
        f.inventory.RoyalJelly=20;r=P.plan(f,c)
        check(r.gear=="Next Mask"and r.action.kind=="craft","Ready next-target recipe crafts before passive Candy")
        f.inventory.BlueExtract=2;f.honey=20000000;r=P.plan(f,c)
        check(r.gear=="Next Mask"and r.action.kind=="buy-gear","Completed next target buys with original live guard path")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Passive skipping never bypasses pending requests")
        f.pending=false;f.uncertain=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Passive skipping never bypasses uncertain receipts")
        f.uncertain=false;f.inventory={MoonCharm=25}
        c.gear["Candy Planter"].items={Glitter=1}
        r=P.plan(f,c)
        check(r.gear=="Next Mask","An unready nested craft blocked solely by a passive ingredient may defer")
        f.inventory.MagicBean=1;r=P.plan(f,c)
        check(r.gear=="Candy Planter"and r.action.kind=="craft","An actually ready current recipe is completed before deferral")
        c.gear["Candy Planter"].items={SoftWax=5};c.gear["Next Mask"].items={HardWax=1}
        f.inventory={};r=P.plan(f,c)
        check(r.gear=="Third Gear"and #r.deferredMaterialGear==2,"Multiple passive-only targets yield to an obtainable third target")
        c.gear["Third Gear"].items={MagicBean=2};r=P.plan(f,c)
        check(not r.gear and not r.materialFarmGear and r.allMaterialDeferred and #r.deferredMaterialGear==3,"All-passive queue has no falsely active material target")
        check(r.action.reason=="waiting-passive-materials"and r.optionalHiveAllowed,"All-passive wait keeps hive progression available")
        check(r.deferredMaterialReasons["Candy Planter"].SoftWax==5,"Deferred target reports its exact remaining drop requirement")
        P.stages[1].gear[#P.stages[1].gear+1]="Honey Gear"
        c.gear["Honey Gear"]={honey=200000000,items={}};f.honey=100000000
        r=P.plan(f,c)
        check(r.gear=="Honey Gear"and r.savingGearHoney and r.allMaterialDeferred,"All-passive material queues yield to real honey gear funding")
        check(not r.materialFarmGear and not next(r.farmMissing),"No material field is falsely selected for passive drops")
        f.ownedGear["Honey Gear"]=true
        f.discoveryPreparation=true;r=P.plan(f,c)
        check(r.discoveryPreparation and r.queueMaterialRequirements.SoftWax==5 and #r.deferredMaterialGear==0,"Combined SSA material accounting remains intact")
        P.stages=stages
    end
    do
        local f=facts();f.gearQueues=true;f.honey=1e12
        for _,stage in ipairs(P.stages)do for _,id in ipairs(stage.gear)do f.ownedGear[id]=true end end
        f.ownedGear["Pesticide Planter"]=false
        local c=catalog("Pesticide Planter",100,{SoftWax=1})
        f.inventory.SoftWax=1
        for _,capacity in ipairs({25,44})do
            f.capacity=capacity;f.occupied=25
            check(P.nextGear(f)==false,"Pesticide stays excluded below its new45-slot gate")
            local r=P.plan(f,c)
            check(r.action.kind~="buy-gear"and not r.gear,"No Pesticide purchase below45")
        end
        f.capacity=45;f.occupied=25
        local r=P.plan(f,c)
        check(r.gear=="Pesticide Planter"and r.action.kind=="buy-gear","Owned Diamond Mask and45 unlocked slots admit Pesticide")
        check(#r.gearQueues.B==1,"Pesticide enters the material queue at45")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","The new prerequisite cannot bypass pending work")
        f.pending=false;f.capacity=44
        local row=P.routeStatus(f,c,{}).stages[6].gear[#P.stages[6].gear]
        check(row.capacityRequired==45 and not row.hiveReady,"Route exposes the new45-slot Pesticide requirement")
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"Candy Planter","Blue Clay Planter","Red Clay Planter","Beekeeper's Boots","Beekeeper's Mask","Honey1","Honey2"}}}
        local f=facts();f.gearQueues=true;f.honey=0
        f.ownedGear["Porcelain Dipper"]=true;f.equippedGear={["Porcelain Dipper"]=true}
        local c={useSuppliedRecipes=false,gear={
            ["Candy Planter"]={honey=5000000,items={SoftWax=3}},
            ["Blue Clay Planter"]={honey=10000000,items={BlueExtract=14,SoftWax=18}},
            ["Red Clay Planter"]={honey=10000000,items={RedExtract=10,SoftWax=18}},
            ["Beekeeper's Boots"]={honey=15000000,items={BlueExtract=2,Oil=3}},
            ["Beekeeper's Mask"]={honey=20000000,items={Glue=2}},
            Honey1={honey=500,items={}},Honey2={honey=100,items={}}}}
        local r=P.plan(f,c);local q=r.gearQueues.B
        check(q[1].id=="Beekeeper's Mask"and q[2].id=="Candy Planter"and q[3].id=="Beekeeper's Boots","Small outstanding material counts precede expensive material demands")
        check(q[4].id=="Red Clay Planter"and q[5].id=="Blue Clay Planter","Larger material deficits follow smaller deficits")
        check(q[1].materialShortfall==2 and q[5].materialShortfall==32,"Priority reports the exact summed remaining ingredients")
        check(r.gearQueues.A[1].id=="Honey2","Honey queue remains ranked by honey price")
        c.useSuppliedRecipes=true;r=P.plan(f,c);q=r.gearQueues.B
        check(q[1].id=="Candy Planter"and q[2].id=="Beekeeper's Mask"and q[3].id=="Beekeeper's Boots","Available recipes expand into outstanding leaf ingredients")
        check(q[2].materialShortfall==120 and q[3].materialShortfall==300,"Recipe quantities include fruit and Royal Jelly deficits")
        check(r.materialFarmGear=="Beekeeper's Mask"and r.deferredMaterialGear[1]=="Candy Planter","Passive Candy yields to the smallest actionable material deficit")
        f.inventory={Gumdrops=100,RoyalJelly=20};r=P.plan(f,c)
        check(r.gearQueues.B[1].id=="Beekeeper's Mask"and r.gear=="Beekeeper's Mask"and r.action.kind=="craft","Ready crafting can execute without changing displayed queue priorities")
        f.ownedGear["Beekeeper's Mask"]=true;f.inventory={};r=P.plan(f,c)
        check(r.materialFarmGear=="Beekeeper's Boots","After a craft finishes farming selects the smallest remaining actionable deficit")
        f.ownedGear.Honey1=true;f.ownedGear.Honey2=true
        f.inventory={BlueExtract=14,Oil=3};f.honey=15000000;r=P.plan(f,c)
        check(r.gear=="Beekeeper's Boots"and r.action.kind=="buy-gear","Actual completed gear remains purchasable after dynamic ranking")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","New material ranking retains pending guard")
        f.pending=false;f.uncertain=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","New material ranking retains uncertain guard")
        P.stages=stages
    end
    do
        local f=facts();f.gearQueues=true;f.capacity=46
        for _,stage in ipairs(P.stages)do for _,id in ipairs(stage.gear)do f.ownedGear[id]=true end end
        f.ownedGear["Petal Belt"]=false
        local c=catalog("Petal Belt",100,{SpiritPetal=1})
        for _,amount in ipairs({0,1,2})do
            f.inventory.SpiritPetal=amount
            local r=P.plan(f,c)
            check((r.gear=="Petal Belt")== (amount>=1),"Petal Belt enters only with at least one actual Spirit Petal")
            check((r.action.kind=="buy-gear")== (amount>=1),"Direct purchase shares the inventory gate")
        end
        f.inventory.SpiritPetal=nil
        local blocked=P.plan(f,c)
        check(not blocked.gear,"Missing inventory field cannot admit Petal Belt")
        check(blocked.action.reason=="waiting-gear-unlocks"and blocked.optionalHiveAllowed,"Petal absence is a recoverable wait, not route completion")
        check(not blocked.saveCraftingJelly and blocked.requiredRJ==nil and not next(blocked.reservedItems),"Excluded Petal Belt cannot save crafting jelly or reserve ingredients")
        check(blocked.deferredRequirementGear["Petal Belt"]=="Requires 1 Spirit Petal in inventory","Queue explains the restored prerequisite")
        f.inventory.SpiritPetal=1;f.craft={item="SpiritPetal",count=1,ready=false};f.inventory.SpiritPetal=0
        check(P.plan(f,c).action.kind~="buy-gear","Queued or expected Spirit Petals cannot pay the actual cost")
        local row=P.routeStatus(f,c,{}).stages[6].gear[table.find(P.stages[6].gear,"Petal Belt")]
        check(row.id=="Petal Belt"and row.inventoryRequired.item=="SpiritPetal"and not row.hiveReady,"Route shows the restored Spirit Petal prerequisite")
        f.craft=false;f.discoveryPreparation=true
        local aggregate=P.plan(f,c)
        check(not aggregate.queueMaterialRequirements or aggregate.queueMaterialRequirements.SpiritPetal==nil,"Excluded Petal Belt is absent from aggregate preparation")
        f.discoveryPreparation=false;f.inventory.SpiritPetal=1;f.pending=true
        check(P.plan(f,c).action.reason=="unresolved-progression-request","Owned petal does not bypass pending guard")
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Silver Soakers","Next Honey"}}}
        local f=facts();f.gearQueues=true;f.honey=23871059;f.conditions.badges=false
        local c={gear={["Silver Soakers"]={honey=22222222,items={},conditions={"badges"},requirementText="Earn 10 Hotshot Badges"},["Next Honey"]={honey=150000000,items={}}}}
        local r=P.plan(f,c)
        check(r.gear=="Next Honey"and r.savingGearHoney,"Funded badge-locked Silver Soakers yields funding to next honey gear")
        check(r.deferredRequirementGear["Silver Soakers"]=="Earn 10 Hotshot Badges"and #r.gearQueues.A==1 and r.gearQueues.A[1].id=="Next Honey","Locked Silver stays outside the queue with its exact requirement")
        check(r.reserveHoney==150000000,"Skipped locked gear does not retain an independent honey reservation")
        f.conditions.badges=true;r=P.plan(f,c)
        check(r.gear=="Silver Soakers"and r.action.kind=="buy-gear","Rechecked badge completion returns to affordable Silver Soakers")
        f.conditions.badges=false;f.honey=100
        check(P.plan(f,c).deferredRequirementGear["Silver Soakers"]~=nil,"Unfunded but badge-locked gear is excluded too")
        f.honey=23871059;f.honeyReserve=2000000
        check(P.plan(f,c).deferredRequirementGear["Silver Soakers"]~=nil,"Unlock admission remains separate from the honey reserve")
        f.honeyReserve=0;f.conditions.badges=nil;r=P.plan(f,c)
        check(r.gear=="Next Honey"and r.action.kind~="buy-gear","Unknown requirement never permits a purchase or blocks independent planning")
        P.stages={{gate=0,gear={"Locked Mat","Prep Mat"}}}
        c={gear={["Locked Mat"]={honey=100,items={Oil=1},conditions={"badges"}},["Prep Mat"]={honey=200,items={BlueExtract=2}}}}
        f.honey=1000;f.inventory={Oil=1};f.conditions.badges=false;r=P.plan(f,c)
        check(r.gear=="Prep Mat"and r.materialFarmGear=="Prep Mat","Funded locked material gear yields to another recipe's preparation")
        f.discoveryPreparation=true;r=P.plan(f,c)
        check(r.gear=="Prep Mat"and not r.queueMaterialRequirements.Oil and r.queueMaterialRequirements.BlueExtract==2,"Combined preparation includes eligible queue targets only")
        f.discoveryPreparation=false;f.inventory.Oil=0;f.craft={item="Oil",count=1,ready=false};r=P.plan(f,c)
        check(r.deferredRequirementGear["Locked Mat"]~=nil and #r.gearQueues.B==1,"Queued output cannot admit requirement-locked gear")
        f.craft=false;f.inventory={Oil=1,BlueExtract=2};c.gear["Prep Mat"].conditions={"badges"};r=P.plan(f,c)
        check(not r.gear and r.action.reason=="waiting-gear-unlocks"and r.optionalHiveAllowed,"All funded but locked gear yields safely to hive work")
        c.gear["Prep Mat"].conditions={};c.gear["Prep Mat"].shopAccess=false;r=P.plan(f,c)
        check(r.deferredRequirementGear["Prep Mat"]=="Shop entry requirements not met","Funded locked shops are deferred too")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Unlock skipping preserves pending guard")
        f.pending=false;f.uncertain=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Unlock skipping preserves uncertain guard")
        P.stages=stages
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"Locked Honey","Locked Material","H1","B1","H2","B2","H3","B3","H4","B4","H5","B5"}}}
        local f=facts();f.gearQueues=true;f.honey=0;f.conditions.lock=false;f.conditions.open=true
        local c={gear={["Locked Honey"]={honey=1,items={},conditions={"lock"}},["Locked Material"]={honey=1,items={Oil=1},conditions={"lock"}}}}
        for i=1,5 do c.gear["H"..i]={honey=i*100,items={}};c.gear["B"..i]={honey=i*100,items={Blueberry=i}}end
        local r=P.plan(f,c)
        check(#r.gearQueues.A==5 and #r.gearQueues.B==5,"Locked items never consume queue capacity; later eligible gear fills all five slots")
        check(r.gearQueues.A[1].id=="H1"and r.gearQueues.B[1].id=="B1","Both honey and material queue exclude locked items without needing funds")
        f.conditions.lock=true;r=P.plan(f,c)
        check(r.gearQueues.A[1].id=="Locked Honey"and #r.gearQueues.A==5,"Newly unlocked gear enters automatically and queue cap stays five")
        f.conditions.lock=false;f.conditions["can-purchase:H1"]=false
        c.gear.H1.conditions={"open","can-purchase:H1"};c.gear.H1.unlockConditions={"open"}
        r=P.plan(f,c)
        check(r.gearQueues.A[1].id=="H1","Unlocked gear remains queued when CanPurchase is false only because it lacks funds")
        f.honey=100;r=P.plan(f,c)
        check(r.gearQueues.A[1].id=="H2"and r.deferredRequirementGear.H1,"Funded residual purchase ineligibility is excluded safely")
        f.conditions.lock=nil;r=P.plan(f,c)
        check(r.deferredRequirementGear["Locked Honey"]=="Purchase requirements not verified","Unknown unlock evidence cannot admit a target")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Honey","Fruit Gear","Craft Gear"}}}
        local f=facts();f.gearQueues=true;f.honey=0;f.honeyReserve=5
        f.inventory={SunflowerSeed=100,RoyalJelly=10}
        local c={gear={Honey={honey=1000,items={}},["Fruit Gear"]={honey=2000,items={Strawberry=1}},
            ["Craft Gear"]={honey=3000,items={Oil=2,SoftWax=100}}},
            packs={RoyalJelly={{id="ten",amount=10,cost={Honey=10}}}}}
        local r=P.plan(f,c)
        check(r.gear=="Craft Gear" and r.saveCraftingJelly and not r.optionalHiveAllowed,"An independently complete non-jelly recipe wins over fruit and honey waits")
        check(r.missingRJ==10 and r.fundsRequired==15 and r.reserveHoney==5,"Recipe funding needs only its deficit and safety reserve, not the honey queue price")
        f.honey=14;check(P.plan(f,c).action.reason=="saving-crafting-jelly","Never buy a partial unaffordable recipe deficit")
        f.honey=15;r=P.plan(f,c)
        check(r.action.kind=="purchase-pack"and r.action.amount==10 and r.gear=="Craft Gear","Affordable missing recipe jelly is purchased despite unfunded honey gear")
        f.inventory.RoyalJelly=20;r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="Oil"and r.action.amount==2,"Whole Oil deficit crafts before waiting for unrelated Soft Wax or fruit")
        f.craft={item="Oil",count=2,ready=false};r=P.plan(f,c)
        check(r.action.kind=="wait"and r.action.reason=="blender-busy","Busy Blender cannot receive a second order")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Craft selection cannot bypass a pending request")
        f.pending=false;f.uncertain=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Craft selection cannot bypass an uncertain receipt")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Porcelain Dipper","Beekeeper's Boots","Beekeeper's Mask"}}}
        local f=facts();f.capacity=33;f.occupied=33;f.gearQueues=true;f.honey=150000000;f.honeyReserve=1000000;f.ownedGear["Beekeeper's Mask"]=true
        f.inventory={Blueberry=100,SunflowerSeed=150,Gumdrops=100,RoyalJelly=10}
        local c={gear={["Porcelain Dipper"]={honey=150000000,items={}},["Beekeeper's Boots"]={honey=15000000,items={BlueExtract=2,Oil=3}},
            ["Beekeeper's Mask"]={honey=20000000,items={Glue=2}}},packs={RoyalJelly={{id="one",amount=1,cost={Honey=1000000}},{id="ten",amount=10,cost={Honey=10000000}}}}}
        local r=P.plan(f,c)
        check(r.action.kind=="purchase-pack"and r.gear=="Beekeeper's Boots"and r.missingRJ==10,"Boots recipe jelly takes priority over Dipper savings")
        f.honey=200000000;r=P.plan(f,c)
        check(r.action.kind=="purchase-pack"and r.saveCraftingJelly and not r.optionalHiveAllowed,"Recipe funding outranks even an affordable Dipper purchase")
        f.inventory.RoyalJelly=20;r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="BlueExtract"and r.action.amount==2,"Craft full Blue Extract deficit before buying honey gear")
        f.inventory.BlueExtract=2;f.inventory.RoyalJelly=5;r=P.plan(f,c)
        check(r.requiredRJ==30 and r.missingRJ==25,"Oil recipe uses the actual jelly already owned")
        f.honey=25000000;r=P.plan(f,c)
        check(r.action.reason=="saving-crafting-jelly"and r.fundsRequired==26000000,"Full recipe funding retains only safety reserve plus missing jelly cost")
        f.honey=26000000;r=P.plan(f,c)
        check(r.action.kind=="purchase-pack"and r.action.amount==10,"Existing supported pack path purchases recipe deficit when fully affordable")
        f.inventory.Oil=3;f.inventory.RoyalJelly=0;f.ownedGear["Beekeeper's Boots"]=true;f.ownedGear["Beekeeper's Mask"]=nil;r=P.plan(f,c)
        check(r.gear=="Beekeeper's Mask"and r.requiredRJ==20,"Next independently ready Glue recipe becomes the funding target")
        c.useSuppliedRecipes=false;c.recipes={Glue=false,Oil=false,BlueExtract=false};r=P.plan(f,c)
        check(r.action.kind~="craft"and r.action.item~="RoyalJelly"and not r.saveCraftingJelly,"Unavailable game recipes cannot authorize jelly purchases or crafting")
        P.stages=stages
    end
    do
        local f=facts();f.honey=1e12;f.inventory={Blueberry=0,SunflowerSeed=150,RoyalJelly=20}
        local c=catalog("Clippers",100,{BlueExtract=20,Oil=3})
        c.packs={RoyalJelly={{id="ten",amount=10,cost={Honey=10}}}}
        local r=P.plan(f,c)
        check(r.requiredRJ==30 and r.missingRJ==10,"An unready earlier Blue Extract recipe cannot hide 20 owned jelly from Oil")
        f.inventory.RoyalJelly=30;r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="Oil"and r.action.amount==3,"Owned jelly can craft Oil while Blue Extract fruit is missing")
        f.inventory={Blueberry=100,SunflowerSeed=150,RoyalJelly=30};c.gear.Clippers.items={BlueExtract=2,Oil=3};r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="BlueExtract","A ready recipe is preferred to funding another recipe")
        f.craft={item="BlueExtract",count=2,ready=false};r=P.plan(f,c)
        check(r.action.kind=="wait"and r.action.reason=="blender-busy","Independent selection never double-books the Blender")
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Porcelain Dipper","Boots"}}}
        local f=facts();f.capacity=33;f.occupied=33;f.gearQueues=true;f.honey=100;f.inventory={SunflowerSeed=150,RoyalJelly=0}
        local c={useSuppliedRecipes=false,recipes={Oil=false},recipeBlockers={Oil="Earn 3 Ability Badges"},
            gear={["Porcelain Dipper"]={honey=150000000,items={}},Boots={honey=15000000,items={Oil=3}}},
            packs={RoyalJelly={{id="one",amount=1,cost={Honey=1}}}}}
        local r=P.plan(f,c)
        check(r.gear=="Porcelain Dipper"and r.allMaterialDeferred and r.craftingBlocked.Oil=="Earn 3 Ability Badges","Screenshot fallback identifies unavailable recipe rather than silently ignoring Boots")
        check(r.gearQueues.B[1].recipeBlocks.Oil=="Earn 3 Ability Badges"and not r.saveCraftingJelly,"Actual recipe locks stay enforced and explain the queue")
        c.recipes.Oil=P.recipes.Oil;c.recipeBlockers.Oil=nil;r=P.plan(f,c)
        check(r.gear=="Boots"and r.saveCraftingJelly and r.action.kind=="purchase-pack"and not next(r.craftingBlocked),"Fresh unlock automatically restores crafting-jelly priority")
        P.stages=stages
    end
    do
        local other={Type="Test game requirement"}
        local filtered=P.craftingRequirements({{Type="Earn Badges",Amount=3},other})
        check(#filtered==1 and filtered[1]==other,"Crafting ignores obsolete badge metadata while preserving other conditions")
        check(#P.craftingRequirements(nil)==0 and P.craftingRequirements("bad")==nil,"Absent recipe metadata is allowed but malformed metadata fails closed")
        for _,stage in ipairs(P.stages)do check(stage.gate==0,"Default gear stages never impose custom bee counts")end
        check(P.capacityRequirements["Pesticide Planter"]==45 and P.capacityRequirements["Porcelain Dipper"]==33 and P.inventoryRequirements["Petal Belt"].amount==1,"Latest requested Pesticide capacity and Petal inventory gates remain explicit")
    end
    if workerSource then
        local source=assert(workerSource:match("(    local function craft%(a,c,s%).-)\n    local function collect"))
        local make=assert(loadstring("return function(H,P,env,finishReceipt) "..source.." return craft end"))()
        local definition={Requirements={{Type="Earn Badges",Amount=3}},Ingredients={{Category="Eggs",Type="SunflowerSeed",Amount=50},{Category="Eggs",Type="RoyalJelly",Amount=10}}}
        local function exercise(change)
            local s={Eggs={SunflowerSeed=100,RoyalJelly=20}};local env={};local calls=0
            local action={item="Oil",amount=2};local catalog={recipes={Oil={}}}
            local H={Recipes={Get=function()return definition end},Reqs={Check=function()error("Badge metadata must not be checked")end},Events={BlenderCommand={}}}
            H.invoke=function(_,command,order)
                calls+=1;check(command=="PlaceOrder"and order.Count==2,"Actual worker places the exact whole recipe deficit once")
                env.FullHiveUncertain={};s.Eggs.SunflowerSeed-=100;s.Eggs.RoyalJelly-=20
                s.BlenderState={Recipe="Oil",Count=2};return s.BlenderState
            end
            H.refresh=function()return s end
            if change then change(H,s,env,action,catalog)end
            local worker=make(H,P,env,function(_,_,receipt)check(receipt==env.FullHiveUncertain,"Worker reconciles its original receipt");return true end)
            local ok,result=pcall(worker,action,catalog,s)
            return ok,result,calls,env
        end
        local ok,result,calls=exercise()
        check(ok and result and calls==1,"Both final craft validation and receipt permit a badge-free Oil order")
        ok,result,calls=exercise(function(H,s)s.Eggs.RoyalJelly=19 end)
        check(not ok and calls==0,"Missing actual jelly still blocks the worker before sending")
        ok,result,calls=exercise(function(H,s)s.BlenderState={Recipe="Oil",Count=1}end)
        check(not ok and calls==0,"Existing Blender order still blocks duplicate craft")
        definition.Requirements={{Type="Test game condition"}}
        ok,result,calls=exercise(function(H)H.Reqs.Check=function()return false end end)
        check(not ok and calls==0,"Other explicit recipe conditions remain enforced at the final guard")
        definition.Requirements={{Type="Earn Badges",Amount=3}}
        local env;ok,result,calls,env=exercise(function(H)
            H.refresh=function()return {Eggs={SunflowerSeed=1,RoyalJelly=0},BlenderState={Recipe="Oil",Count=2}}end
        end)
        check(not ok and calls==1 and env.FullHiveUncertain~=nil,"Changed receipt delta stops without replaying or clearing uncertainty")
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Coconut Canister","Pesticide Planter","Other"}}}
        local f=facts();f.gearQueues=true;f.capacity=46;f.occupied=25;f.inventory.SoftWax=1;f.inventory.SpiritPetal=1;f.ownedGear["Petal Belt"]=true
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        local c={gear={["Coconut Canister"]={honey=100,items={Oil=1}},["Pesticide Planter"]={honey=100,items={SoftWax=1}},Other={honey=100,items={}}}}
        local function contains(r,id)for _,v in ipairs(r.gearQueues.B)do if v.id==id then return true end end;return false end
        f.inventory.Oil=1
        for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.ownedGear[id]=true end
        f.equippedGear={};for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.equippedGear[id]=true end
        for _,owned in ipairs({false,true})do for _,equipped in ipairs({false,true})do
            f.ownedGear["Diamond Mask"]=owned;f.equippedGear={ ["Diamond Mask"]=equipped,["Petal Belt"]=true }
            local r=P.plan(f,c)
            check(contains(r,"Coconut Canister")== owned,"Canister queue requires both actual ownership and equipment")
            check(contains(r,"Pesticide Planter")==owned,"Pesticide requires ownership but not equipment")
        end end
        f.ownedGear["Diamond Mask"]=true;f.equippedGear=nil
        check(contains(P.plan(f,c),"Coconut Canister"),"Owned gear despite unknown equipment is not an unlocked Canister prerequisite")
        f.equippedGear={["Diamond Mask"]=true,["Petal Belt"]=true,["Diamond Drenchers"]=true,["Crimson Guard"]=true,["Cobalt Guard"]=true};f.capacity=44
        check(not contains(P.plan(f,c),"Pesticide Planter"),"44 unlocked cells do not admit Pesticide")
        f.capacity=45;f.occupied=25
        check(contains(P.plan(f,c),"Pesticide Planter"),"Capacity45 qualifies independently of occupancy")
        f.equippedGear["Diamond Mask"]=false
        check(not contains(P.plan(f,c),"Coconut Canister"),"Unequipping Diamond Mask removes Canister again on the next snapshot")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","New queue prerequisites preserve pending work")
        f.pending=false;f.discoveryPreparation=true
        local r=P.plan(f,c)
        check(r.queueMaterialRequirements.Oil==nil,"Excluded Canister never reserves ingredients in combined preparation")
        f.discoveryPreparation=false;f.ownedGear.Other=true;f.ownedGear["Pesticide Planter"]=true
        r=P.plan(f,c)
        check(r.action.reason=="waiting-gear-unlocks"and r.optionalHiveAllowed,"Only a locked Canister remaining is an unlock wait, not route completion")
        check(r.deferredRequirementGear["Coconut Canister"]=="Requires 46 unlocked hive slots","All-deferred state explains both required equipped items")
        P.stages=stages
    end
    do
        local f=facts();f.craft={item="RedExtract",count=3,startTime=100,completedUnits=1,ready=false}
        local c=catalog("Clippers",100,{BlueExtract=2})
        local r=P.plan(f,c)
        check(r.action.kind=="cancel-craft"and r.action.item=="RedExtract"and r.action.orderStartTime==100,"Unrelated in-progress order is cancelled for the selected gear")
        f.craft.item="BlueExtract";r=P.plan(f,c)
        check(r.action.kind=="wait"and r.action.reason=="blender-busy","Matching Blue Extract order remains running")
        c.gear.Clippers.items={TropicalDrink=1};f.craft.item="Oil"
        check(P.plan(f,c).action.kind=="wait","Oil needed by a nested Tropical Drink recipe is relevant")
        c.recipes={TropicalDrink=false};c.useSuppliedRecipes=false
        check(P.plan(f,c).action.kind~="cancel-craft","Unknown recipe graph cannot authorize cancellation")
        c.recipes=nil;c.useSuppliedRecipes=nil;c.gear.Clippers.items={BlueExtract=2};f.craft.item="RedExtract"
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Pending request prevents cancellation")
        f.pending=false;f.uncertain=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Uncertain receipt prevents cancellation")
        f.uncertain=false;f.craft.ready=true
        check(P.plan(f,c).action.kind=="collect-craft","Finished unrelated output is collected normally")
        f.craft.ready=false;f.craft.startTime=nil
        check(P.plan(f,c).action.kind~="cancel-craft","Unknown order identity cannot be cancelled")
        check(P.materialRelevant("Oil",{Oil=1},{})==true,"Direct material membership is relevant regardless of stock")
        check(P.materialRelevant("RedExtract",{BlueExtract=1},{})==false,"Verified disjoint recipe graph is unrelated")
        check(P.materialRelevant("Oil",{TropicalDrink=1},{})==true,"Nested recipe membership is recognized")
        check(P.materialRelevant("Oil",{SoftWax=1},{})==false,"Forbidden wax crafting does not invent an ingredient goal")
        local stages=P.stages;P.stages={{gate=0,gear={"Clippers","Jar"}}}
        f=facts();f.gearQueues=true;f.discoveryPreparation=true;f.craft={item="Oil",count=3,startTime=100,completedUnits=1,ready=false}
        c={gear={Clippers={honey=100,items={BlueExtract=2}},Jar={honey=200,items={Oil=2}}}}
        r=P.plan(f,c)
        check(r.gear=="Jar"and r.action.kind~="cancel-craft","Explicit combined-queue preparation keeps an order needed by its active aggregate goal")
        P.stages=stages
    end
    do
        local f=facts();f.inventory={TropicalDrink=148};f.craft={item="TropicalDrink",count=8,startTime=100,completedUnits=3,ready=false}
        local c=catalog("Clippers",100,{TropicalDrink=150})
        local r=P.plan(f,c)
        check(r.action.kind=="cancel-craft"and r.reason=="blender-order-exceeds-tropical-deficit","New sprout drops resize an oversized eight-drink order")
        f.craft.count=2;f.craft.completedUnits=0
        check(P.plan(f,c).action.kind~="cancel-craft","Exact fresh deficit order is kept")
        f.inventory.TropicalDrink=150;r=P.plan(f,c)
        check(r.action.kind=="cancel-craft","Fully held Tropical Drink target cancels remaining unfinished output")
        f.pending=true;check(P.plan(f,c).action.kind~="cancel-craft","Pending work blocks excess-order cancellation")
        f.pending=false;f.craft.ready=true
        check(P.plan(f,c).action.kind=="collect-craft","Finished order is collected normally")
        f.craft=false;f.inventory={TropicalDrink=148,Coconut=20,Oil=4,Enzymes=4}
        r=P.plan(f,c)
        check(r.action.kind=="craft"and r.action.item=="TropicalDrink"and r.action.amount==2,"After verified cancel only the actual remaining two drinks are replanned")
    end
    if workerSource and BlenderReceipt then
        local source=assert(workerSource:match("(    local function cancel%(a,c,s,facts%).-)\n    local function speedup"))
        local make=assert(loadstring("return function(H,env,report,finishReceipt) "..source.." return cancel end"))()
        local definition={Ingredients={{Category="Eggs",Type="Strawberry",Amount=50},{Category="Eggs",Type="RoyalJelly",Amount=10}}}
        local s={Eggs={RedExtract=2,Strawberry=1,RoyalJelly=3},BlenderState={Recipe="RedExtract",Count=3,StartTime=100}}
        local a={kind="cancel-craft",gear="Clippers",item="RedExtract",amount=3,orderCount=3,orderStartTime=100}
        local env,report={},{};local sent=0
        local fresh={Eggs={RedExtract=3,Strawberry=101,RoyalJelly=23},BlenderState=false}
        local H={Recipes={Get=function()return definition end},BlenderReceipt=BlenderReceipt,
            invokeCancel=function(before)sent+=1;env.FullHiveUncertain={BlenderBefore=before}end,refresh=function()return fresh end}
        local worker=make(H,env,report,function(_,_,receipt)check(receipt==env.FullHiveUncertain,"Original cancel receipt is reconciled");return true end)
        check(worker(a,{},s,{craft={completedUnits=1}})==true and sent==1,"Actual worker cancels once with verified output and refund")
        check(report.LastBlenderCancellation.Completed==1 and report.LastBlenderCancellation.Refunded.RoyalJelly==20,"Cancellation reports completed output and returned ingredients")
        sent=0;fresh.Eggs.RoyalJelly=22
        local ok=pcall(worker,a,{},s,{craft={completedUnits=1}})
        check(not ok and sent==1 and env.FullHiveUncertain~=nil,"Incorrect refund stops with original uncertainty intact and no replay")
        local factory=assert(loadstring(workerSource))()
        local part={};local released=0;local requests=0
        local host={Policy=P,env={},Report={Actions=0},Config={AutoPurchase=true,MaxActions=100},
            toyPart=function()return part end,checkStop=function()end,move=function()end,near=function()end,
            refresh=function()return s end,release=function()released+=1 end,
            invokeCancel=function()requests+=1 end,assertAtlasPaused=function()end}
        local workerR=factory(host)
        local did=workerR.perform({gear="Clippers",action=a},s,{}, {},function()return {action={kind="wait"}},{},{}end)
        check(did and released==1 and requests==0,"Changed target during travel releases Atlas without cancellation")
        local changed={};for k,v in pairs(a)do changed[k]=v end;changed.orderStartTime=101
        workerR.perform({gear="Clippers",action=a},s,{}, {},function()return {action=changed},{},{}end)
        check(released==2 and requests==0,"Replacement order during travel is never cancelled with an old action")
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Clippers","Jar","Canister"}}}
        local f=facts();f.gearQueues=true;f.inventory={SunflowerSeed=50,RoyalJelly=10}
        local c={gear={Clippers={honey=100,items={BlueExtract=2}},Jar={honey=200,items={Oil=1}},Canister={honey=1000000,items={}}}}
        f.honey=0
        local r=P.plan(f,c)
        check(r.gear=="Jar"and r.action.kind=="craft","Another gear's complete recipe can start while first gear lacks fruit")
        f.inventory.SunflowerSeed=0;f.inventory.RoyalJelly=0
        f.craft={item="Oil",count=1,startTime=100,completedUnits=0,ready=false,goalGear="Jar"}
        r=P.plan(f,c)
        check(r.gear=="Jar"and r.action.reason=="blender-busy","Verified original goal survives queued-output reranking without a start/cancel loop")
        f.honey=1000000;r=P.plan(f,c)
        check(r.gear=="Canister"and r.action.kind=="buy-gear","Ready purchase can finish without interrupting the related order")
        f.ownedGear.Jar=true;f.honey=0;r=P.plan(f,c)
        check(r.gear=="Clippers"and r.action.kind=="cancel-craft","Order goal no longer eligible falls back and cancels when unrelated")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Clippers","Jar","Canister"}}}
        local f=facts();f.gearQueues=true;f.honey=0
        local c={useSuppliedRecipes=false,gear={Clippers={honey=100,items={Oil=5}},Jar={honey=200,items={Glue=5}},Canister={honey=200,items={BlueExtract=5}}}}
        local r=P.plan(f,c)
        check(r.gearQueues.B[1].id=="Clippers"and r.gearQueues.B[2].id=="Jar","Equal material counts use honey then stable route order")
        f.inventory.Glue=4;r=P.plan(f,c)
        check(r.gearQueues.B[1].id=="Jar"and r.gearQueues.B[1].materialShortfall==1,"Owned materials immediately reduce ranking deficit")
        f.craft={item="Oil",count=5,startTime=100,completedUnits=0,ready=false};r=P.plan(f,c)
        check(r.gearQueues.B[1].id=="Clippers"and r.gearQueues.B[1].materialShortfall==0,"Queued output reduces future preparation deficit")
        check(r.action.kind~="buy-gear","Queued output never authorizes a purchase before collection")
        f.craft=false;f.inventory={Glue=5};r=P.plan(f,c)
        check(r.gearQueues.B[1].id=="Jar"and r.gearQueues.B[1].materialShortfall==0,"Fully held materials outrank missing requirements")
        f.inventoryKnown=false;f.inventory={};r=P.plan(f,c)
        check(not r.gearQueues or r.gearQueues.B[1].materialShortfall==math.huge,"Unknown material evidence cannot gain a low priority score")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Cobalt Guard","Next Gear"}}}
        local f=facts();for _,id in ipairs(P.loadoutRequirements["Cobalt Guard"])do f.ownedGear[id]=true end;f.gearQueues=true;f.honey=100000;f.inventory={Blueberry=100,RoyalJelly=10}
        local c={gear={["Cobalt Guard"]={honey=100,items={BlueExtract=2}},["Next Gear"]={honey=200000,items={}}},packs={RoyalJelly={{id="ten",amount=10,cost={Honey=10}}}}}
        for _,counts in ipairs({{Baby=0,Music=4,Shy=3},{Baby=4,Music=3,Shy=3},{Baby=4,Music=4,Shy=2},{Baby=4,Music=4},{Baby=-1,Music=4,Shy=3}})do
            f.beeCounts=counts;local r=P.plan(f,c)
            check(r.gear=="Next Gear"and not r.saveCraftingJelly and not r.reservedItems.RoyalJelly,"Incomplete forces cannot reserve Cobalt crafting jelly")
            check(r.deferredRequirementGear["Cobalt Guard"]~=nil and #r.gearQueues.B==0,"Cobalt remains outside queues with an explicit quota reason")
        end
        f.beeCounts={Baby=4,Music=4,Shy=3};local r=P.plan(f,c)
        for _,id in ipairs(P.loadoutRequirements['Cobalt Guard'])do
            f.ownedGear[id]=false
            check(not P.gearPrerequisite(f,'Cobalt Guard'),'Cobalt waits for purchased '..id)
            f.ownedGear[id]=true
        end
        f.equippedGear={}
        check(P.gearPrerequisite(f,'Cobalt Guard'),'Purchased unequipped Cobalt prerequisites qualify')
        check(r.gear=="Cobalt Guard"and r.saveCraftingJelly,"Complete forces restore ordinary Cobalt funding")
        f.beeCounts.Baby=3;f.discoveryPreparation=true;r=P.plan(f,c)
        check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.BlueExtract,"Excluded Cobalt cannot reserve combined preparation materials")
        f.ownedGear["Next Gear"]=true;r=P.plan(f,c)
        check(r.action.reason=="waiting-gear-unlocks"and r.optionalHiveAllowed,"Only quota-blocked Cobalt remaining yields to hive work")
        f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Quota gate never bypasses pending work")
        P.stages=stages
    end
    do
        local stages=P.stages
        for _,guard in ipairs({"Cobalt Guard","Crimson Guard"})do
            P.stages={{gate=0,gear={guard,"Next Gear"}}}
            local f=facts();for _,id in ipairs(P.loadoutRequirements["Cobalt Guard"])do f.ownedGear[id]=true end;f.gearQueues=true;f.honey=0;f.beeCounts={Baby=4,Music=4,Shy=0}
            if guard=="Crimson Guard"then f.ownedGear["Cobalt Guard"]=true;f.equippedGear={["Cobalt Guard"]=true}end
            local c={gear={[guard]={honey=100,items={Oil=2}},["Next Gear"]={honey=200,items={}}}}
            local r=P.plan(f,c)
            check(r.gear=="Next Gear"and #r.gearQueues.B==0,"Both guards wait before verified Shy retirement")
            f.capacity=48;f.occupied=48;for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end;f.questRetired={Shy=true};r=P.plan(f,c)
            check(r.gear==guard and #r.gearQueues.B==1,"Verified Shy retirement admits either guard with Baby4 Music4 and no Shy")
            f.beeCounts.Music=3;r=P.plan(f,c)
            check(r.gear=="Next Gear"and r.deferredRequirementGear[guard]~=nil,"Retired path still requires at least4 Music")
            f.beeCounts.Music=4;f.beeCounts.Baby=3;r=P.plan(f,c)
            check(r.gear=="Next Gear","Retired path still requires4 Baby")
            f.beeCounts={Baby=4,Music=4,Shy=3};f.questRetired={Shy=false};r=P.plan(f,c)
            check(r.gear==guard,"Original4/4/3 admits both guards before completion")
            f.beeCounts.Shy=0;f.questRetired={Shy="completed"};r=P.plan(f,c)
            check(r.gear=="Next Gear"and not r.reservedItems.RoyalJelly,"Unknown retirement evidence cannot reserve guard jelly")
            f.discoveryPreparation=true;r=P.plan(f,c)
            check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.Oil,"Excluded guard never contributes aggregate recipe demand")
            f.pending=true;check(P.plan(f,c).action.reason=="unresolved-progression-request","Guard eligibility never bypasses a pending request")
        end
        P.stages=stages
    end
    do
        local stages=P.stages
        for _,planter in ipairs({"Red Clay Planter","Blue Clay Planter"})do
            P.stages={{gate=0,gear={planter,"Next Gear"}}}
            local f=facts();f.gearQueues=true;f.honey=0
            local c={useSuppliedRecipes=true,gear={[planter]={honey=100,items={Oil=2}},["Next Gear"]={honey=200,items={}}}}
            for _,owned in ipairs({false,true})do for _,equipped in ipairs({false,true})do
                f.ownedGear["Porcelain Dipper"]=owned;f.equippedGear={["Porcelain Dipper"]=equipped}
                local r=P.plan(f,c)
                check((r.gear==planter)==owned,"Clay admission requires actual ownership AND equipment")
                if not owned then
                    check(#r.gearQueues.B==0 and not r.reservedItems.RoyalJelly,"Excluded clay cannot reserve crafting jelly or enter material queue")
                    f.discoveryPreparation=true;local prep=P.plan(f,c);f.discoveryPreparation=nil
                    check(not prep.queueMaterialRequirements or not prep.queueMaterialRequirements.Oil,"Combined preparation excludes ineligible clay ingredients")
                end
            end end
            f.ownedGear["Porcelain Dipper"]=true;f.equippedGear=nil
            check(P.gearPrerequisite(f,planter),"Unknown equipment fails closed")
            f.equippedGear={["Porcelain Dipper"]="yes"}
            check(P.gearPrerequisite(f,planter),"Malformed equipment never admits clay")
            f.equippedGear={["Porcelain Dipper"]=true};check(P.gearPrerequisite(f,planter),"Exact equipped Dipper admits clay")
            f.equippedGear["Porcelain Dipper"]=false
            check(P.gearPrerequisite(f,planter),"Last-moment unequip immediately removes eligibility")
        end
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Bubble Mask","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.honey=0;f.equippedGear={}
        for _,id in ipairs(P.loadoutRequirements["Bubble Mask"])do f.ownedGear[id]=true;f.equippedGear[id]=true end
        local c={useSuppliedRecipes=true,gear={["Bubble Mask"]={honey=100,items={Oil=2}},["Next Gear"]={honey=200,items={}}}}
        check(P.plan(f,c).gear=="Bubble Mask","Complete bought/equipped loadout admits Bubble Mask")
        for _,id in ipairs(P.loadoutRequirements["Bubble Mask"])do
            for _,state in ipairs({false,"unknown"})do
                f.ownedGear[id]=state
                local r=P.plan(f,c)
                check(r.gear=="Next Gear"and #r.gearQueues.B==0,"Missing owned prerequisite excludes Bubble Mask: "..id)
                check(not r.reservedItems.RoyalJelly and r.reserveHoney~=100,"Excluded mask reserves neither its crafting jelly nor its honey price")
                f.ownedGear[id]=true;f.equippedGear[id]=state;r=P.plan(f,c)
                check(r.gear=="Bubble Mask"and #r.gearQueues.B>0,"Owned prerequisite permits Bubble Mask while unequipped: "..id)
                f.discoveryPreparation=true;local prep=P.plan(f,c);f.discoveryPreparation=nil
                check(prep.queueMaterialRequirements and prep.queueMaterialRequirements.Oil,"Owned mask prerequisites contribute combined materials")
                f.equippedGear[id]=true
            end
            f.equippedGear[id]=nil
            check(P.gearPrerequisite(f,"Bubble Mask"),"Unknown equipment fails closed: "..id)
            f.equippedGear[id]=true
            check(P.gearPrerequisite(f,"Bubble Mask"),"Fresh restored loadout qualifies again")
        end
        local route=P.routeStatus(f,c,P.plan(f,c)).stages[1].gear[1]
        check(type(route.ownershipRequired)=="string"and route.ownershipRequired:find("Porcelain Port-O-Hive",1,true),"Route description renders every prerequisite as text")
        f.ownedGear["Bubble Mask"]=true;f.equippedGear["Beekeeper's Mask"]=false
        check(P.plan(f,c).gear~="Bubble Mask","Owned Bubble Mask is never repurchased after a mask swap")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Porcelain Port-O-Hive","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.occupied=20;f.honey=1000
        local c={gear={["Porcelain Port-O-Hive"]={honey=100,items={Glitter=3}},["Next Gear"]={honey=2000,items={}}}}
        for _,capacity in ipairs({25,30,34})do
            f.capacity=capacity;local r=P.plan(f,c)
            check(r.gear=="Next Gear"and #r.gearQueues.B==0,"Port waits for unlocked slot35 at "..capacity)
            check(not r.reservedItems.Glitter and not r.reservedItems.RoyalJelly,"Excluded Port cannot reserve materials/jelly")
            check(r.deferredRequirementGear["Porcelain Port-O-Hive"]=="Requires 35 unlocked hive slots","Status explains Port capacity gate")
            f.discoveryPreparation=true;r=P.plan(f,c)
            check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.Glitter,"Excluded Port contributes no aggregate demand")
            f.discoveryPreparation=nil
        end
        f.capacity=35;f.inventory.Glitter=3;local r=P.plan(f,c)
        check(r.gear=="Porcelain Port-O-Hive"and r.action.kind=="buy-gear","Slot35 admits purchase even with only20 occupied bees")
        f.ownedGear["Porcelain Port-O-Hive"]=true;f.capacity=34
        check(P.plan(f,c).gear~="Porcelain Port-O-Hive","Owned Port is not repurchased")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Diamond Mask","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.occupied=25;f.honey=1000
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        local c={gear={["Diamond Mask"]={honey=100,items={Glitter=3}},["Next Gear"]={honey=2000,items={}}}}
        for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.ownedGear[id]=true end
        f.equippedGear={};for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.equippedGear[id]=true end
        for _,capacity in ipairs({25,35,39})do
            f.capacity=capacity;local r=P.plan(f,c)
            check(r.gear=="Next Gear"and #r.gearQueues.B==0,"Diamond Mask waits for slot40 at "..capacity)
            check(not r.reservedItems.Glitter and not r.reservedItems.RoyalJelly,"Excluded Diamond Mask reserves no materials or jelly")
            check(r.deferredRequirementGear["Diamond Mask"]=="Requires 40 unlocked hive slots","Diamond Mask explains its capacity gate")
            f.discoveryPreparation=true;r=P.plan(f,c)
            check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.Glitter,"Excluded Diamond Mask contributes no aggregate demand")
            f.discoveryPreparation=nil
        end
        f.capacity=40;f.inventory.Glitter=3;local r=P.plan(f,c)
        check(r.gear=="Diamond Mask"and r.action.kind=="buy-gear","Slot40 admits Diamond Mask with only25 occupied bees")
        f.ownedGear["Diamond Mask"]=true;f.capacity=40
        check(P.plan(f,c).gear~="Diamond Mask","Existing Diamond Mask is not repurchased")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Diamond Mask","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.capacity=40;f.occupied=25;f.honey=0
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        local c={gear={["Diamond Mask"]={honey=100,items={Oil=2}},["Next Gear"]={honey=200,items={}}}}
        for _,owned in ipairs({false,true})do for _,equipped in ipairs({false,true})do
            for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.ownedGear[id]=true end
            f.equippedGear={};for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.equippedGear[id]=true end
            f.ownedGear["Diamond Drenchers"]=owned;f.equippedGear["Diamond Drenchers"]=equipped
            local r=P.plan(f,c)
            check((r.gear=="Diamond Mask")== owned,"Diamond Mask requires Drenchers, Crimson and Cobalt owned/equipped")
            for _,id in ipairs({"Crimson Guard","Cobalt Guard"})do
                f.ownedGear[id]=false;r=P.plan(f,c);check(r.gear~="Diamond Mask"and #r.gearQueues.B==0,"Missing owned "..id.." excludes Mask")
                f.ownedGear[id]=true;f.equippedGear[id]=false;r=P.plan(f,c);check((r.gear=="Diamond Mask")==owned,"Unequipped "..id.." keeps ownership eligibility");f.equippedGear[id]=true
            end
            if not owned then
                check(not r.reservedItems.RoyalJelly and #r.gearQueues.B==0,"Excluded mask reserves no recipe jelly")
                f.discoveryPreparation=true;r=P.plan(f,c);f.discoveryPreparation=nil
                check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.Oil,"Excluded mask demands no aggregate materials")
            end
        end end
        for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.ownedGear[id]=true end
        f.equippedGear={};for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.equippedGear[id]=true end
        f.equippedGear["Diamond Drenchers"]="unknown"
        check(P.gearPrerequisite(f,"Diamond Mask"),"Unknown sprinkler equipment fails closed")
        f.equippedGear["Diamond Drenchers"]=nil
        check(P.gearPrerequisite(f,"Diamond Mask"),"Absent equipment cannot authorize the mask")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Clippers"}}}
        local f=facts();f.gearQueues=true;f.honey=0
        local c={gear={Clippers={honey=100,items={Coconut=20,SoftWax=2}}}}
        local r=P.plan(f,c)
        check(r.materialFarmGear=="Clippers"and r.farmMissing.Coconut==20,"Coconut demand remains active for material farming")
        check(not r.allMaterialDeferred,"Farmable Coconut is not treated as passive-only drops")
        f.inventory.Coconut=20;r=P.plan(f,c)
        check(r.allMaterialDeferred and not r.materialFarmGear,"After Coconut goal only passive shortage remains deferred")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Crimson Guard","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.honey=0
        local c={gear={["Crimson Guard"]={honey=100,items={RedExtract=2}},["Next Gear"]={honey=200,items={}}}}
        for _,owned in ipairs({false,true})do for _,equipped in ipairs({false,true})do
            f.ownedGear["Cobalt Guard"]=owned;f.equippedGear={["Cobalt Guard"]=equipped}
            local r=P.plan(f,c)
            check((r.gear=="Crimson Guard")== owned,"Crimson needs Cobalt actually owned AND equipped")
            if not owned then
                check(not r.reservedItems.RoyalJelly and #r.gearQueues.B==0,"Blocked Crimson reserves no crafting jelly")
                f.discoveryPreparation=true;r=P.plan(f,c);f.discoveryPreparation=nil
                check(not r.queueMaterialRequirements or not r.queueMaterialRequirements.RedExtract,"Blocked Crimson creates no aggregate demand")
            end
        end end
        f.ownedGear["Cobalt Guard"]=true;f.equippedGear={["Cobalt Guard"]="unknown"}
        check(P.gearPrerequisite(f,"Crimson Guard"),"Owned Cobalt despite unknown equipment blocks admission")
        f.equippedGear["Cobalt Guard"]=true;f.beeCounts.Baby=3
        check(not P.gearPrerequisite(f,"Crimson Guard"),"Cobalt dependency does not remove existing force quota gate")
        f.ownedGear["Crimson Guard"]=true
        check(P.plan(f,c).gear~="Crimson Guard","Owned Crimson is not repurchased")
        P.stages=stages
    end
    do
        do
            local f=facts()
            for _,pair in ipairs({{0,0},{4,5},{0,9}})do f.beeCounts.Tadpole=pair[1];f.beeCounts.Buoyant=pair[2];check(not P.gearPrerequisite(f,"The Supreme Saturator"),"Saturator excludes fewer than ten blue Mythics")end
            for _,pair in ipairs({{10,0},{0,10},{3,7},{6,5}})do f.beeCounts.Tadpole=pair[1];f.beeCounts.Buoyant=pair[2];check(P.gearPrerequisite(f,"The Supreme Saturator"),"Mixed normal/gifted totals admit Saturator at ten")end
            for _,bad in ipairs({false,-1,1.5,math.huge})do f.beeCounts.Tadpole=bad;check(not P.gearPrerequisite(f,"The Supreme Saturator"),"Malformed blue counts fail closed")end
        end
        local stages=P.stages;P.stages={{gate=0,gear={"Golden Gushers","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.occupied=25;f.honey=1000
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        local c={gear={["Golden Gushers"]={honey=100,items={}},["Next Gear"]={honey=2000,items={}}}}
        for _,capacity in ipairs({25,33,35})do
            f.capacity=capacity;local r=P.plan(f,c)
            check(r.gear=="Next Gear"and r.gearQueues.A[1].id=="Next Gear","Gushers excluded below unlocked36")
            check(r.reserveHoney~=100 and r.deferredRequirementGear["Golden Gushers"]=="Requires 36 unlocked hive slots","Excluded Gushers do not reserve their price and explain the gate")
        end
        f.capacity=36;local r=P.plan(f,c)
        check(r.gear=="Golden Gushers"and r.action.kind=="buy-gear","Unlocked36 admits Gushers with only25 occupied bees")
        c.gear["Golden Gushers"].shopAccess=false
        check(P.plan(f,c).gear~="Golden Gushers","Actual shop requirements still apply at36")
        f.ownedGear["Golden Gushers"]=true
        check(P.plan(f,c).gear~="Golden Gushers","Owned sprinklers are never repurchased")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Diamond Mask","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.capacity=40;f.occupied=40;f.honey=0;f.equippedGear={}
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        for _,id in ipairs({"Diamond Drenchers","Crimson Guard","Cobalt Guard"})do f.ownedGear[id]=true;f.equippedGear[id]=true end
        local c={gear={["Diamond Mask"]={honey=100,items={Oil=1}},["Next Gear"]={honey=200,items={}}}}
        f.ownedGear['Diamond Drenchers']=false;f.equippedGear['Diamond Drenchers']=false
        f.diamondDrenchersBadgeBlocked=true;local r=P.plan(f,c)
        check(r.gear=='Diamond Mask','Verified Master badge restriction waives missing Drenchers')
        for _,guard in ipairs({'Crimson Guard','Cobalt Guard'})do f.ownedGear[guard]=false;check(P.plan(f,c).gear~='Diamond Mask','Drenchers exception preserves guard ownership');f.ownedGear[guard]=true end
        f.capacity=39;check(P.plan(f,c).gear~='Diamond Mask','Badge exception never waives40-capacity')
        f.capacity=40
        for _,state in ipairs({false,'unknown'})do f.diamondDrenchersBadgeBlocked=state;f.ownedGear['Diamond Drenchers']=false;f.equippedGear['Diamond Drenchers']=false;check(P.plan(f,c).gear=='Next Gear','Known eligible or unknown badge status retains Drenchers prerequisite')end
        f.ownedGear['Diamond Drenchers']=true;f.equippedGear={['Diamond Drenchers']=true};for _,id in ipairs({'Crimson Guard','Cobalt Guard'})do f.ownedGear[id]=true;f.equippedGear[id]=true end;f.diamondDrenchersBadgeBlocked=false
        check(P.plan(f,c).gear=='Diamond Mask','Actual owned/equipped Drenchers still qualify normally')
        P.stages=stages
    end
    do
        for _,required in ipairs({1,20,49,50,51,100,150})do
            local held=0;local rounds=0
            while held<required do
                local batch=math.min(50,required-held)
                local f=facts();f.inventory={TropicalDrink=held,Coconut=500,Oil=100,Enzymes=100}
                local m=assert(P.materials({TropicalDrink=required},f,{}));local craft=m.nextCraft
                check(craft.item=='TropicalDrink'and craft.amount==batch and craft.ready,'Tropical batches respect remaining deficit and max50')
                check(craft.ingredients.Coconut<=500 and craft.ingredients.Oil<=100 and craft.ingredients.Enzymes<=100,'Every Tropical batch fits storage and full recipe costs')
                held+=craft.amount;rounds+=1
            end
            check(held==required and rounds==math.ceil(required/50),'Tropical preparation finishes exact requirement without overcrafting')
        end
        local f=facts();f.inventory={Coconut=500,Oil=99,Enzymes=100}
        local m=assert(P.materials({TropicalDrink=150},f,{}))
        check(not m.missingItems.Coconut and m.materialDemand.Coconut==500,'At500 Coconut stops demanding unreachable1500 storage')
        local tropical;for _,craft in ipairs(m.crafts)do if craft.item=='TropicalDrink'then tropical=craft end end
        check(tropical and not tropical.ready,'A full50 batch still waits for missing Oil')
        f.inventory.Oil=100;f.craft={item='TropicalDrink',count=50,ready=false};m=assert(P.materials({TropicalDrink=150},f,{}))
        check(m.queuedItems.TropicalDrink==50 and m.nextCraft.amount==50,'Queued output is separate from next bounded batch')
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={'Coconut Canister'}}}
        local f=facts();f.gearQueues=true;f.capacity=46;f.occupied=40;f.ownedGear['Diamond Mask']=true;f.ownedGear['Petal Belt']=true;f.equippedGear={['Diamond Mask']=true,['Petal Belt']=true}
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        f.inventory={Coconut=500,Oil=100,Enzymes=100,TropicalDrink=22}
        local c={gear={['Coconut Canister']={honey=25000000000,items={Coconut=250,TropicalDrink=150}}}}
        local r=P.plan(f,c)
        check(r.action.kind=='craft'and r.action.item=='TropicalDrink'and r.action.amount==50,'Full500 Coco queues50 Tropical despite final gear Coconut cost')
        check(not r.farmMissing.Coconut,'At storage cap farm does not demand extra direct purchase Coconut')
        check(r.missingItems.Coconut==250,'Final direct Coconut deficit is preserved separately from capped farming')
        f.inventory.Coconut=358;r=P.plan(f,c)
        check(r.farmMissing.Coconut==142,'Coconut field goal stops at500 rather than total750')
        f.inventory.TropicalDrink=150;f.inventory.Coconut=250;r=P.plan(f,c)
        check(r.action.kind=='buy-gear','After actual ingredients exist final gear purchase qualifies normally')
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Coconut Canister","Next Gear"}}}
        local f=facts();f.gearQueues=true;f.honey=0;f.capacity=46;f.equippedGear={};f.inventory={SpiritPetal=1}
        for _,planter in ipairs(P.planterCatchup)do f.ownedGear[planter]=true end
        for _,id in ipairs(P.loadoutRequirements["Diamond Mask"])do f.ownedGear[id]=true;f.equippedGear[id]=true end
        for _,id in ipairs(P.loadoutRequirements["Coconut Canister"])do f.ownedGear[id]=true;f.equippedGear[id]=true end
        local c={gear={["Coconut Canister"]={honey=100,items={Coconut=2}},["Next Gear"]={honey=200,items={}}}}
        check(P.plan(f,c).gear=="Coconut Canister","46 slots and equipped Petal Belt admit Canister")
        for _,capacity in ipairs({25,35,45})do
            f.capacity=capacity;local r=P.plan(f,c)
            check(r.gear=="Next Gear"and #r.gearQueues.B==0,"Coconut Canister prerequisite gate keeps it out of the queue")
            check(not r.reservedItems.Coconut,"Capacity exclusion reserves no Canister materials")
        end
        f.capacity=46
        for _,id in ipairs(P.loadoutRequirements["Coconut Canister"])do
            f.equippedGear[id]=false;check(P.plan(f,c).gear=="Coconut Canister","Owned unequipped Canister prerequisite admits queue: "..id);f.equippedGear[id]=true
            f.ownedGear[id]=false;check(P.plan(f,c).gear=="Next Gear","Unowned Canister prerequisite excludes queue: "..id);f.ownedGear[id]=true
        end
        f.capacity=45;check(P.plan(f,c).gear=="Next Gear","Canister remains capacity-gated below46")
        f.capacity=46;f.ownedGear["Coconut Canister"]=true
        check(P.plan(f,c).gear=="Next Gear","Owned Canister is not repurchased")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={}}}
        local f=facts();f.gearQueues=true;f.discoveryPreparation=true;f.discoveryFundedException=true;f.ssaFundedPriority=true
        local r=P.plan(f,{gear={}})
        check(r.discoveryPreparation==true,"Empty gear queue preserves verified discovery readiness")
        check(r.discoveryFundedException==true,"Empty gear queue preserves the funded discovery exception")
        f.discoveryPreparation=false;f.discoveryFundedException=false;f.ssaFundedPriority=false
        r=P.plan(f,{gear={}})
        check(r.discoveryPreparation==false and not r.discoveryFundedException,"No readiness fabricated for an ineligible hive")
        P.stages=stages
    end
    do
        local stages=P.stages
        P.stages={{gate=0,gear={"Queued Gear"}}}
        local f=facts();f.gearQueues=true;f.occupied=44;f.capacity=44;f.honeyReserve=123
        f.discoveryPreparation=true;f.ssaFundedPriority=true;f.inventory.RoyalJelly=15
        for _,id in ipairs(P.planterCatchup)do f.ownedGear[id]=true end
        local c={gear={["Queued Gear"]={honey=1000,items={RoyalJelly=20}}}}
        local r=P.plan(f,c)
        check(r.ssaFundedPriority and r.action.kind=="wait"and r.action.reason=="funded-ssa-discovery","Funded SSA defers gear actions")
        check(r.reserveHoney==123 and not r.reservedItems.RoyalJelly,"Gear honey/jelly reservations yield to funded SSA")
        check(r.optionalHiveAllowed and r.action.parallelHive and not r.saveCraftingJelly,"Normal admitted hive/refill work stays eligible")
        check(next(r.materialDemand)==nil and next(r.farmMissing)==nil,"Combined material farming pauses")
        check(not r.queueMaterialsReady and r.queueMaterialMissing.RoyalJelly==5,"Actual material deficit is not fabricated as complete")
        check(f.inventory.RoyalJelly==15,"Planner cannot fabricate or spend inventory")
        f.discoveryFundedException=true
        f.inventory.StarTreat=2;f.inventory.Ticket=1250
        c.gear["Queued Gear"].items.StarTreat=1;c.gear["Queued Gear"].items.Ticket=250
        r=P.plan(f,c)
        check(r.discoveryFundedException and r.reservedItems.Ticket==250 and r.reservedItems.StarTreat==1,
            "Dispatch preserves ticket and treat deductions from the quote while deferring gear")
        f.pending=true;r=P.plan(f,c)
        check(not r.ssaFundedPriority and not r.discoveryFundedException,"Pending work blocks the shortcut")
        f.pending=nil;f.uncertain=true;r=P.plan(f,c)
        check(not r.ssaFundedPriority and not r.discoveryFundedException,"Uncertainty blocks the shortcut")
        f.uncertain=nil;f.ssaFundedPriority=false;r=P.plan(f,c)
        check(not r.ssaFundedPriority and r.reservedItems.RoyalJelly==15,"Unfunded account keeps normal gear reservations")
        f.discoveryPreparation=false;f.ssaRestorePriority=true;f.ssaFundedPriority=true
        r=P.plan(f,c)
        check(r.action.reason=="ssa-restore"and not r.discoveryFundedException,"Restoration takes priority independently of funding")
        P.stages=stages
    end
    do
        local stages=P.stages;P.stages={{gate=0,gear={"Blue Port-O-Hive"}}}
        local f=facts();f.slotPricePriority=true;f.gearQueues=true;f.inventory.Basic=1;f.honey=200000000
        local c=catalog("Blue Port-O-Hive",150000000,{});c.hiveSlot={cost={Honey=3000000}};c.basicEgg={cost={Honey=1000000}}
        local r=P.plan(f,c)
        check(r.action.kind=="buy-hive-slot"and r.reserveHoney==0,"Queued gear yields to cheaper slots even when gear affordable")
        f.honey=2000000;r=P.plan(f,c)
        check(r.action.kind=="wait"and r.reserveHoney==0 and r.eggBeforeGear,"Save for next slot rather than reserve150M")
        f.capacity=33;f.occupied=33;f.honey=160000000;c.hiveSlot.cost.Honey=152902986
        check(P.plan(f,c).action.kind=="buy-hive-slot","Ordinary gear retains the 110 percent comparison")
        P.stages={{gate=0,gear={"Porcelain Dipper"}}}
        c.gear["Porcelain Dipper"]=c.gear["Blue Port-O-Hive"]
        f.capacity=32;f.occupied=32
        check(P.plan(f,c).gear~="Porcelain Dipper","Slot 32 cannot queue Dipper")
        f.capacity=33;f.occupied=33;f.honey=118795502
        check(P.plan(f,c).savingGearHoney,"Slot 33 saves toward Dipper ahead of slot 34")
        f.honey=150000000
        check(P.plan(f,c).action.kind=="buy-gear","Slot 33 buys Dipper with full cost")
        f.capacity=34;f.occupied=34;f.honey=160000000;c.hiveSlot.cost.Honey=216902986
        check(P.plan(f,c).action.kind=="buy-gear","At34 slots the next quote exceeds comparable budget; buy Dipper")
        f.honey=100000000
        check(P.plan(f,c).savingGearHoney,"After comparable slot threshold reserve gear honey")
        P.stages={{gate=0,gear={"Blue Port-O-Hive"}}}
        f.capacity=25;f.occupied=25;f.honey=10000000;c.hiveSlot.cost.Honey=3000000;c.hiveSlot.conditions={"slot-open"};f.conditions["slot-open"]=false
        check(P.plan(f,c).action.kind=="wait","Slot prerequisites never bypassed")
        f.pending=true
        check(not P.plan(f,c).eggBeforeGear,"Pending receipt prevents priority redirection")
        P.stages=stages
    end
    return {passed=passed}
end



