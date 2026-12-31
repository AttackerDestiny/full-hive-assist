-- Read-only adapter cases against injected tables and fake physical nodes.
-- No game, transport, real services, or executor globals are available here.
return function(factory,Policy)
    local passed=0
    local function check(v,m) assert(v,m);passed+=1 end
    local function node(name,class,list,v)
        local o={Name=name,ClassName=class,Value=v,list=list or {}}
        function o:FindFirstChild(key) for _,c in ipairs(self.list) do if c.Name==key then return c end end end
        function o:GetChildren() return self.list end
        function o:IsA(kind) return self.ClassName==kind or kind=="BasePart" and self.ClassName=="Part" end
        return o
    end
    local function val(name,v) return node(name,"Value",nil,v) end
    do
        local name="Red HQ Gate"
        local function gate(rule)return node(name,"Model",{val("Requirements",{rule})})end
        local red={Type="Discover Bees",Color="Red",Amount=4}
        local entrance=gate(red)
        local riley=gate({Type="Complete Quests",Pool="Riley Bee",Amount=250})
        local function resolve(list)return Policy.shopGate(node("Gates","Folder",list),name,function(m)return m.Value end)end
        check(resolve({riley,entrance})==entrance and resolve({entrance,riley})==entrance,"Red HQ entrance is independent of door order")
        check(not resolve({riley}),"Riley room is not the shop entrance")
        check(not resolve({entrance,gate(red)}),"Ambiguous Red HQ entrances fail closed")
    end
    local function item(id,category,amount)
        return node(id,"Part",{val("ItemCategory",category),val("ItemType",id),val("ItemAmount",amount or 1)})
    end
    -- Independent shop inventory, in the same order as the native route.
    local vendors={
        BasicShop={"Clippers","Jar","Canister","Vacuum","Basic Boots","Belt Pocket","Helmet"},
        ProShop={"Super-Scooper","Compressor","Electro-Magnet","Port-O-Hive","Honey Dipper","Propeller Hat","Hiking Boots","Brave Guard","Looker Guard"},
        BlueHQ={"Bubble Wand","Blue Port-O-Hive","Blue Clay Planter","Bubble Mask"},
        Mountaintop={"Beekeeper's Mask","Glider","Mondo Belt Bag","Beekeeper's Boots","Porcelain Dipper","Porcelain Port-O-Hive"},
        DapperPlanterShop={"Plastic Planter","Candy Planter","TackyPlanter","Pesticide Planter"},
        RedHQ={"Red Clay Planter"},MasterRoomShop={"Cobalt Guard","Crimson Guard"},
        BadgeBearersGuild={"Basic Sprinkler","Silver Soakers","Golden Gushers","Diamond Drenchers","The Supreme Saturator"},
        DiamondMaskShop={"Diamond Mask"},["Petal Shop"]={"Petal Belt"},CoconutShop={"Coconut Canister"},
    }
    local function shop(name,list)
        local terrain=name=="DapperPlanterShop"or name=="ProShop"
        local physical=node(terrain and "Terrain"or name.."Floor","Part")
        physical.path=Policy.shopPaths[name]or "Workspace.Shops."..name..".Floor"
        function physical:GetFullName()return self.path end
        return node(name,"Folder",{terrain and physical or node("Floor","ObjectValue",nil,physical),node("Items","Folder",list)})
    end
    local function fixture()
        local packages={}
        function packages.PlayerHas(pack,s) return s.owns[pack.Type]==true end
        function packages.GetCost(pack,s)
            if (pack.Type=="Blue ClayPlanter" or pack.Type=="PesticidePlanter")
                and s.Totals.Purchases.Eggs[pack.Type] then return nil end
            if pack.Category=="HiveSlot" then return {Category="Honey",Amount=3000000} end
            if pack.Type=="Diamond" then return {Category="Eggs",Type="Ticket",Amount=400} end
            if pack.Type=="Ticket"then return {Category="Honey",Amount=Policy.ticketCost(s.Totals.Purchases.Eggs.Ticket or 0,pack.Amount)}end
            if pack.Type=="Gumdrops" then return {Category="Eggs",Type="Ticket",Amount=pack.Amount/3} end
            return {Category="Honey",Amount=pack.Type=="RoyalJelly" and pack.Amount*1000000 or 100}
        end
        function packages.PurchaseRequirements() return {} end
        function packages.CanGive() return true end
        function packages.CanPurchase() return true end
        local top={item("Hive Slot","HiveSlot")}
        for _,id in ipairs({"Blue Guard","Elite Blue Guard","Bucko Guard","Red Guard","Elite Red Guard","Riley Guard","Belt Bag","Honeycomb Belt"})do
            top[#top+1]=item(id,"Accessory")
        end
        local shops=node("Shops","Folder",{shop("Mountaintop",top),shop("EggDispenser",{item("Basic","Eggs")}),
            shop("JellyDispenser",{item("RoyalJelly","Eggs",1),item("RoyalJelly","Eggs",10)}),
            shop("GumdropDispenser",{item("Gumdrops","Eggs",3),item("Gumdrops","Eggs",30),item("Gumdrops","Eggs",300)}),
            shop("TicketShop",{item("Diamond","Eggs")}),shop("TicketDispenser",{item("Ticket","Eggs",1),item("Ticket","Eggs",10),item("Ticket","Eggs",100)})})
        local collectors={Clippers=true,Vacuum=true,["Super-Scooper"]=true,["Electro-Magnet"]=true,
            ["Honey Dipper"]=true,["Bubble Wand"]=true,["Porcelain Dipper"]=true}
        for name,items in pairs(vendors)do for _,id in ipairs(items)do
            local vendor=shops:FindFirstChild(name)
            if not vendor then vendor=shop(name,{});table.insert(shops.list,vendor)end
            local category=collectors[id]and "Collector"or name=="BadgeBearersGuild"and "Sprinkler"
                or id=="Glider"and "Parachute"or id:find("Planter",1,true)and "Eggs"or "Accessory"
            table.insert(vendor:FindFirstChild("Items").list,item(Policy.gearAliases[id]or id,category))
        end end
        local defs={Oil={Time=300,AutoCompletePerTicket=1,Ingredients={{Category="Eggs",Type="SunflowerSeed",Amount=50},{Category="Eggs",Type="RoyalJelly",Amount=10}},Requirements={}}}
        local cells=node("Cells","Folder",{})
        local deps={Policy=Policy,Packages=packages,Recipes={Get=function(id) return defs[id] end},
            Reqs={Check=function() return true end},Accessories={Get=function(id)
                if id=="Jar" or id=="Porcelain Port-O-Hive" then return {Slot="Container"} end
                if id=="Basic Boots" or id=="Beekeeper's Boots" then return {Slot="Boots"} end
                for _,name in ipairs({"Brave Guard","Blue Guard","Elite Blue Guard","Bucko Guard","Cobalt Guard"}) do
                    if id==name then return {Slot="RightShoulder"} end
                end
                for _,name in ipairs({"Looker Guard","Red Guard","Elite Red Guard","Riley Guard","Crimson Guard"}) do
                    if id==name then return {Slot="LeftShoulder"} end
                end
                for _,name in ipairs({"Belt Pocket","Belt Bag","Mondo Belt Bag","Honeycomb Belt","Petal Belt"}) do
                    if id==name then return {Slot="Belt"} end
                end
            end},CellTools={HasActiveNeighbor=function() return false end},OsTime=function() return 1100 end,
            Shops=shops,Hive=function() return node("Hive","Model",{cells}) end,HoneyReserve=1.2,Uncertain=function() return false end}
        local s={Honey=1000.9,Eggs={},Codes={},Honeycomb={},UnlockedCells=25,owns={},
            Totals={Purchases={Eggs={RoyalJelly=75},HiveSlots=0}},BlenderState=false,PlaytimeAtLoad=500,LoadTime=1000}
        for _,code in ipairs(Policy.codes) do s.Codes[#s.Codes+1]=string.lower(code) end
        return deps,s,cells,defs
    end
    do
        local deps,s=fixture()
        local build=factory(deps)
        local f,c=build(s,true)
        local route=Policy.routeStatus(f,c,{gear="Beekeeper's Mask"})
        for _,group in ipairs(route.stages)do for _,row in ipairs(group.gear)do
            local entry=c.routeGear[row.id]
            check(entry and row.shopName==entry.shopName and table.find(vendors[row.shopName],row.id),"Physical shop for "..row.id)
            check(c.verifyShop(entry,row.shopName,s)and entry.part:GetFullName()==Policy.shopPaths[row.shopName],"Verified floor for "..row.id)
        end end
        check(c.verifyShop(c.hiveSlot,"Mountaintop",s)and c.hiveSlot.package.Type=="Hive Slot","Hive slots use the Mountain Top vendor")
        check(c.verifyShop(c.basicEgg,"EggDispenser",s)and c.verifyShop(c.purchases.Diamond,"TicketShop",s),"Egg and ticket vendor floors")
        for id,packs in pairs(c.packs)do for _,entry in ipairs(packs)do
            check(c.verifyShop(entry,Policy.itemShops[id],s),"Fixed pack physical destination for "..id)
        end end
        check(c.verifyShop(c.customRoyalJelly(23),"JellyDispenser",s,true),"Custom amount retains native base row")
        local name="Beekeeper's Mask"
        local mask=c.gear[name]
        local top=mask.shop
        local floor=top:FindFirstChild("Floor")
        local list=top:FindFirstChild("Items").list
        local original=floor.Value
        floor.Value=c.gear.Clippers.part
        check(not c.verifyShop(mask,"Mountaintop",s),"Changed floor invalidates cached route")
        local _,wrong=factory(deps)(s)
        check(not wrong.gear[name]and not wrong.hiveSlot,"Wrong floor blocks both package and hive slot")
        floor.Value=nil
        local _,missing=factory(deps)(s)
        check(not missing.gear[name],"Item display part cannot substitute for a missing shop floor")
        floor.Value=original
        table.insert(list,item(name,"Accessory"))
        local _,duplicate=factory(deps)(s)
        check(not duplicate.gear[name]and not c.verifyShop(mask,"Mountaintop",s),"Duplicate listing blocks stale and fresh routes")
        table.remove(list)
        table.insert(deps.Shops.list,shop("Mountaintop",{item(name,"Accessory")}))
        local _,ambiguous=factory(deps)(s)
        check(not ambiguous.gear[name]and not c.verifyShop(mask,"Mountaintop",s),"Ambiguous vendor fails closed")
        table.remove(deps.Shops.list)
        local moved=table.remove(list,assert(table.find(list,mask.node)))
        table.insert(c.gear.Clippers.shop:FindFirstChild("Items").list,moved)
        local _,misplaced=factory(deps)(s)
        check(not misplaced.gear[name]and not c.verifyShop(mask,"Mountaintop",s),"No matching-item fallback to a different shop")
        s.Accessories={name}
        check(factory(deps)(s).ownedGear[name]==true,"Purchased unequipped ownership survives unavailable route")
    end
    do
        local deps,s=fixture();s.owns["Cobalt Guard"]=true
        local f=factory(deps)(s)
        check(f.ownedGear["Brave Guard"]==true,"Cobalt on verified right shoulder supersedes Brave Guard")
        check(f.ownedGear["Looker Guard"]==false,"Cobalt cannot skip the opposite left Looker Guard")
        check(f.ownedGear["Crimson Guard"]==false,"Owning blue Cobalt never implies red Crimson ownership")
        s.owns["Cobalt Guard"]=false;s.owns["Riley Guard"]=true
        f=factory(deps)(s)
        check(f.ownedGear["Looker Guard"]==true and f.ownedGear["Brave Guard"]==false,"Intermediate Riley Guard supersedes only its verified left shoulder chain")
        s.owns["Riley Guard"]=false;s.owns["Bucko Guard"]=true
        f=factory(deps)(s)
        check(f.ownedGear["Brave Guard"]==true and f.ownedGear["Cobalt Guard"]==false,"Intermediate Bucko ownership skips weaker blue guard without skipping Cobalt")
        s.owns["Belt Bag"]=true
        f=factory(deps)(s)
        check(f.ownedGear["Belt Pocket"]==true and f.ownedGear["Mondo Belt Bag"]==false,"Belt Bag supersedes Pocket but not the later Mondo bag")
    end
    do
        local deps,s=fixture();local f,c=factory(deps)(s)
        check(f.honey==1000 and f.honeyReserve==2,"Honey floors and reserve rounds up conservatively")
        check(f.codesKnown and f.redeemedCodes.Wax and f.redeemedCodes.BeesBuzz123,"Actual lowercase server code array normalizes to requested names")
        check(f.occupied==0 and f.capacity==25 and f.craft==false,"Sparse starter facts stay distinct from capacity")
        check(c.basicEgg.cost.Honey==100 and c.hiveSlot.cost.Honey==3000000,"Verified shop package costs normalize")
        check(c.hiveSlot.package.Category=="HiveSlot" and c.hiveSlot.package.Type=="Hive Slot"
            and c.hiveSlot.package.Amount==1,"Hive-slot package matches the game's shop item metadata")
        check(c.purchases.Diamond.cost.Ticket==400,"Diamond price comes from package metadata")
        check(#c.packs.Ticket==3 and c.ticketPurchased==0,"Only observed fixed ticket options and actual purchase counters are emitted")
        check(c.packs.Ticket[1].shop.Name=="TicketDispenser"and c.packs.Ticket[1].cost.Honey==100000,"Ticket pack binds its physical vendor and current cost")
        check(c.basicEgg.part~=nil,"Shop movement uses a verified vendor floor or terrain part")
        check(#c.packs.Gumdrops==3 and #c.packs.RoyalJelly==2,"Only physical fixed pack options are emitted")
        check(c.recipes.Oil.ingredients.RoyalJelly==10 and c.recipes.Oil.time==300,"Verified recipe ingredients and time normalize")
        check(c.recipes.Glue==false and c.useSuppliedRecipes==false,"Missing live recipe never falls back to supplied guesses")
        check(f.ownedGear.Clippers==false,"Known missing item ownership remains false")
    end
    do
        local deps,s=fixture();s.owns["Porcelain Dipper"]=true;s.owns["Porcelain Port-O-Hive"]=true;s.owns["Beekeeper's Boots"]=true
        s.Totals.Purchases.Eggs["Blue ClayPlanter"]=1
        local f,c=factory(deps)(s)
        check(f.ownedGear["Bubble Wand"] and f.ownedGear.Clippers,"Verified stronger collector skips obsolete collectors")
        check(f.ownedGear.Jar and f.ownedGear["Basic Boots"],"Same accessory slot chain prevents retrograde gear")
        check(f.ownedGear["Blue Clay Planter"] and f.ownedGear["Red Clay Planter"]==false,"Permanent planted planter ownership uses ledger without skipping distinct planter")
        check(c.gear["Blue Clay Planter"]==nil,"Owned one-time planter may legitimately have no remaining purchase cost")
    end
    do
        local deps,s=fixture()
        local planterId
        for _,stage in ipairs(Policy.stages) do for _,id in ipairs(stage.gear) do
            if id=="PesticidePlanter" or id=="Pesticide Planter" then planterId=id end
        end end
        check(planterId~=nil,"Ordered policy includes the Pesticide planter")
        local build=factory(deps)
        local facts,catalog=build(s)
        check(facts.ownedGear[planterId]==false,"Missing Pesticide remains distinct from previous planters")
        check(catalog.gear[planterId] and catalog.gear[planterId].package.Type=="PesticidePlanter",
            "Pesticide display identity resolves to its canonical shop package")
        s.Totals.Purchases.Eggs.PesticidePlanter=1
        facts,catalog=build(s)
        check(facts.ownedGear[planterId]==true and catalog.gear[planterId]==nil,
            "Pesticide ledger proves ownership while inventory is empty and price is unavailable")
        check(facts.ownedGear["Candy Planter"]==false and facts.ownedGear.TackyPlanter==false,
            "Pesticide purchase cannot hide missing Candy or Tacky ownership")
        s.Totals.Purchases.Eggs.PesticidePlanter=0
        s.Totals.Purchases.Eggs.CandyPlanter=1
        s.Totals.Purchases.Eggs["Red ClayPlanter"]=1
        s.Totals.Purchases.Eggs.TackyPlanter=1
        facts=build(s)
        check(facts.ownedGear["Candy Planter"] and facts.ownedGear["Red Clay Planter"]
            and facts.ownedGear.TackyPlanter and facts.ownedGear["Blue Clay Planter"]==false,
            "Backfill ownership reads each permanent planter's own ledger")
        s.Totals.Purchases.Eggs.PesticidePlanter="1"
        check(build(s).ownedGear[planterId]==false,"Malformed Pesticide ledger cannot imply ownership")
    end
    do
        local deps,s,cells=fixture()
        cells.list={node("C1,1","Model",{val("CellX",1),val("CellY",1),val("CellType","Empty"),val("CellLocked",false)}),
            node("C2,2","Model",{val("CellX",2),val("CellY",2),val("CellType","Empty"),val("CellLocked",false)})}
        local f=factory(deps)(s)
        check(f.emptyCell and f.emptyCell.x==1 and f.emptyCell.y==1,"Source-verified bottom row allows first zero-bee hatch")
        s.Honeycomb={x1={y1={Type="Basic",Traits={}}}}
        f=factory(deps)(s)
        check(f.emptyCell==nil,"Cache occupancy overrides stale empty physical label")
        deps.CellTools.HasActiveNeighbor=function() return true end
        f=factory(deps)(s)
        check(f.emptyCell.x==2 and f.emptyCell.y==2,"Other empty rows need verified active neighbor")
    end
    do
        local deps,s=fixture();s.BlenderState={Recipe="Oil",Count=2,StartTime=0}
        local f=factory(deps)(s)
        check(f.craft.ready and f.craft.count==2,"Craft elapsed time uses verified playtime/load clock")
        s.BlenderState.StartTime=1
        f=factory(deps)(s)
        check(not f.craft.ready,"Unfinished craft waits rather than claiming early")
        s.BlenderState.StartTime=0;s.PlaytimeAtLoad=nil
        check(factory(deps)(s).craft and factory(deps)(s).craft.unknown,"Unknown craft clock fails closed")
        s.BlenderState={Recipe="Oil",Count="unknown"}
        check(factory(deps)(s).craft.unknown,"Malformed nonempty Blender state never becomes idle or absent")
        deps.Reqs.Check=function() return false end
        local _,c=factory(deps)(s)
        check(type(c.recipes.Oil)=="table","No recipe conditions does not call unrelated generic requirement checks")
        deps.Recipes.Get("Oil").Requirements={{Type="Earn Badges",Set="Ability",Amount=3}}
        _,c=factory(deps)(s)
        check(type(c.recipes.Oil)=="table"and not c.recipeBlockers.Oil,"False badge checks cannot hide a valid Oil recipe")
        deps.Recipes.Get("Oil").Requirements={{Type="Test game requirement"}}
        deps.Reqs.Description=function()return "Actual game condition"end
        _,c=factory(deps)(s)
        check(c.recipes.Oil==false and c.recipeBlockers.Oil=="Actual game condition","Non-badge recipe conditions remain enforced and described")
        deps.Reqs.Check=function()error("unavailable")end;_,c=factory(deps)(s)
        check(c.recipeBlockers.Oil=="Recipe requirements could not be read","Other-condition read failures remain distinct")
        deps.Recipes.Get("Oil").Requirements=nil;_,c=factory(deps)(s)
        check(type(c.recipes.Oil)=="table","Absent optional requirements cannot disable valid recipe ingredients")
    end
    do
        local deps,s,_,defs=fixture();s.BlenderState={Recipe="Oil",Count=15,StartTime=0}
        defs.Oil.AutoCompletePerTicket=10;s.PlaytimeAtLoad=1400
        local f=factory(deps)(s)
        check(f.craft.completedUnits==5 and f.craft.autoCompletePerTicket==10,"Speedup uses verified recipe units per ticket")
        check(f.craft.startTime==s.BlenderState.StartTime,"Blender facts preserve the server order identity for travel revalidation")
        check(f.craft.remainingUnits==15,"Partial ten-unit ticket block does not underquote two remaining tickets")
        s.PlaytimeAtLoad=2900
        f=factory(deps)(s)
        check(f.craft.completedUnits==10 and f.craft.remainingUnits==5,"Fully elapsed ticket block reduces remaining speedup charge")
    end
    do
        local deps,s=fixture();deps.Uncertain=function() return {Item="RoyalJelly"} end
        check(factory(deps)(s).uncertain,"Unresolved host transaction blocks the pure planner")
        s.Codes=nil
        local starter=factory(deps)(s)
        check(starter.codesKnown and starter.redeemedCodes.Wax==false,"Complete starter snapshot with omitted Codes admits first redemption")
        s.Honeycomb=nil
        check(not factory(deps)(s).codesKnown,"Partial snapshot with omitted Codes stays unknown")
        s.Codes={wax="ambiguous"}
        check(not factory(deps)(s).codesKnown,"Malformed code record cannot be treated as unredeemed")
    end
    do
        local deps,s=fixture();local now=0;local perf={}
        deps.Clock=function() return now end;deps.Performance=perf
        local build=factory(deps)
        local _,first=build(s)
        s.owns.Clippers=true
        local original=deps.Packages.GetCost
        deps.Packages.GetCost=function(pack,stats)
            if pack.Type=="Basic" then return {Category="Honey",Amount=125} end
            return original(pack,stats)
        end
        local second,catalog=build(s)
        check(perf.ShopIndexBuilds==1 and perf.ShopIndexHits==1,"Repeated facts reuse physical shop discovery")
        check(second.ownedGear.Clippers==true,"Ownership remains fresh while the shop index is cached")
        check(first.basicEgg.cost.Honey==100 and catalog.basicEgg.cost.Honey==125,"Costs remain fresh while physical discovery is cached")
        now=6;build(s)
        check(perf.ShopIndexBuilds==2,"Physical shop discovery expires and rebuilds")
    end
    do
        local deps,s=fixture();s.owns.Clippers=true
        local model={};local previews=0
        deps.PreviewModel=function()previews+=1;return model end
        deps.Packages.Icon=function()return "rbxassetid://123"end
        local build=factory(deps)
        local _,ordinary=build(s)
        check(not ordinary.routeGear and not ordinary.gear.Clippers,"Normal planning does not quote owned gear")
        check(previews==0,"Normal planning never clones or requests gear previews")
        local f,c=build(s,true)
        check(f.ownedGear.Clippers and c.routeGear.Clippers.honey==100,"Route view quotes owned gear without changing ownership")
        check(c.routeGear.Jar.honey==100 and c.gear.Jar.honey==100,"Route and planner share fresh unowned quotes")
        check(not c.gear.Clippers,"Read-only owned quote never adds a planner target")
        check(c.routeGear.Clippers.icon=="rbxassetid://123"and c.routeGear.Clippers.model==model,"Route carries cached game art and model references")
    end
    do
        local deps,s=fixture()
        deps.Packages.PurchaseRequirements=function()return {{Type="Earn Badges",Amount=10,Tier=2}}end
        deps.Reqs.Check=function()return false end
        deps.Reqs.Description=function()return "Earn 10 Hotshot Badges"end
        local _,c=factory(deps)(s)
        check(c.gear.Clippers.requirementText=="Earn 10 Hotshot Badges","Catalog preserves game-supplied locked requirement descriptions")
        check(#c.gear.Clippers.unlockConditions==2 and #c.gear.Clippers.conditions==3,"Unlock checks separate badge/grant requirements from affordability")
    end
    do
        local deps,s=fixture();s.owns["Diamond Mask"]=true
        deps.Packages.PlayerHasEquipped=function(pack)return pack.Type=="Diamond Mask"end
        local f=factory(deps)(s)
        check(f.ownedGear["Diamond Mask"]==true and f.equippedGear["Diamond Mask"]==true,"Dependency reads actual Diamond Mask ownership and equipment without relying on shop discovery")
        deps.Packages.PlayerHasEquipped=function()return false end;f=factory(deps)(s)
        check(f.ownedGear["Diamond Mask"]==true and f.equippedGear["Diamond Mask"]==false,"Owned but unequipped mask stays distinct")
        deps.Packages.PlayerHasEquipped=function()error("unavailable")end;f=factory(deps)(s)
        check(f.equippedGear["Diamond Mask"]==nil,"Unknown equipment fails closed")
        s.owns["Diamond Mask"]=false;deps.Packages.PlayerHasEquipped=function()return true end;f=factory(deps)(s)
        check(f.ownedGear["Diamond Mask"]==false,"Equipment alone cannot manufacture ownership or erase a known false ownership")
    end
    do
        local deps,s=fixture();s.BlenderState={Recipe="Oil",Count=2,StartTime=100}
        deps.BlenderGoal=function()return {Gear="Mask",Recipe="Oil",Count=2,StartTime=100}end
        check(factory(deps)(s).craft.goalGear=="Mask","Only the original verified order can retain its gear goal")
        s.BlenderState.StartTime=101
        check(factory(deps)(s).craft.goalGear==nil,"Replacement order cannot inherit an old material goal")
    end
    do
        local deps,s=fixture();s.Honeycomb={x1={}}
        for i,name in ipairs({"Baby","Baby","Baby","Baby","Music","Music","Music","Music","Shy","Shy","Shy"})do
            s.Honeycomb.x1["y"..i]={Type=name,Traits={Gifted=i%2==0}}
        end
        local f=factory(deps)(s)
        check(f.beeCounts.Baby==4 and f.beeCounts.Music==4 and f.beeCounts.Shy==3,"Live hive species counts include normal and gifted force copies")
        s.Honeycomb.x1.y1={Type="Basic"};f=factory(deps)(s)
        check(f.beeCounts.Baby==3,"Fresh species changes immediately update force count")
        s.Honeycomb.x1.y2=false;f=factory(deps)(s)
        check(f.beeCounts==nil,"Malformed hive never supplies partial force counts")
        s.Honeycomb=nil;check(factory(deps)(s).beeCounts==nil,"Absent hive counts remain unknown")
    end
    do
        local deps,s=fixture();local seen
        deps.HiveRetirements=function(snapshot)seen=snapshot;return {Shy=true,Ninja=false}end
        local f=factory(deps)(s)
        check(seen==s and f.questRetired.Shy==true,"Guard facts use retirement evidence for the same fresh stats snapshot")
        deps.HiveRetirements=function()return {Shy="unknown"}end
        check(factory(deps)(s).questRetired.Shy==false,"Nonboolean retirement never qualifies")
        deps.HiveRetirements=function()error("unavailable")end
        check(factory(deps)(s).questRetired==nil,"Failed retirement read stays conservative")
        deps.HiveRetirements=nil
        check(factory(deps)(s).questRetired==nil,"Missing retirement reader retains original force requirements")
    end
    do
        local deps,s=fixture();s.owns["Porcelain Dipper"]=true
        local ownedCategory,equippedCategory,seen
        local has=deps.Packages.PlayerHas
        deps.Packages.PlayerHas=function(pack,snapshot)
            if pack.Type=="Porcelain Dipper"then ownedCategory=pack.Category;seen=snapshot end
            return has(pack,snapshot)
        end
        deps.Packages.PlayerHasEquipped=function(pack,snapshot)
            if pack.Type=="Porcelain Dipper"then equippedCategory=pack.Category;seen=snapshot;return true end
            return false
        end
        local f=factory(deps)(s)
        check(ownedCategory=="Collector"and equippedCategory=="Collector"and seen==s,"Dipper dependency uses real Collector package and same fresh snapshot")
        check(f.ownedGear["Porcelain Dipper"]==true and f.equippedGear["Porcelain Dipper"]==true,"Actual Dipper ownership and equipment normalized")
        deps.Packages.PlayerHasEquipped=function()return false end;f=factory(deps)(s)
        check(f.ownedGear["Porcelain Dipper"]and f.equippedGear["Porcelain Dipper"]==false,"Unequipped owned Dipper stays ineligible")
        deps.Packages.PlayerHasEquipped=function()error("unknown")end;f=factory(deps)(s)
        check(f.equippedGear["Porcelain Dipper"]==nil,"Dipper equipment read errors retain unknown state")
        deps.Shops=nil;deps.Packages.PlayerHasEquipped=function()return true end;f=factory(deps)(s)
        check(f.ownedGear["Porcelain Dipper"]and f.equippedGear["Porcelain Dipper"],"Dependency remains observable before physical shops load")
    end
    do
        local deps,s=fixture();local equipped={};local reads={}
        for _,id in ipairs(Policy.loadoutRequirements["Bubble Mask"])do s.owns[id]=true;equipped[id]=true end
        local has=deps.Packages.PlayerHas
        deps.Packages.PlayerHas=function(pack,snapshot)
            reads[pack.Type]=pack.Category;check(snapshot==s,"Loadout ownership uses the fresh snapshot")
            return has(pack,snapshot)
        end
        deps.Packages.PlayerHasEquipped=function(pack,snapshot)
            check(snapshot==s,"Loadout equipment uses the same fresh snapshot")
            return equipped[pack.Type]==true
        end
        local f=factory(deps)(s)
        for _,id in ipairs(Policy.loadoutRequirements["Bubble Mask"])do
            check(f.ownedGear[id]and f.equippedGear[id],"Every loadout member normalized: "..id)
            check(reads[id]==(id=="Porcelain Dipper"and"Collector"or"Accessory"),"Correct package category: "..id)
        end
        equipped["Beekeeper's Mask"]=false;f=factory(deps)(s)
        check(f.ownedGear["Beekeeper's Mask"]and f.equippedGear["Beekeeper's Mask"]==false,"Owned-but-swapped mask remains a valid owned prerequisite")
        s.owns["Beekeeper's Mask"]=false;s.Accessories={"Beekeeper's Mask"};f=factory(deps)(s)
        check(f.ownedGear["Beekeeper's Mask"]==true and f.equippedGear["Beekeeper's Mask"]==false,"Saved bought-item list proves ownership despite a negative package check and unequipped state")
        -- Stronger same-slot gear cannot manufacture the exact prerequisite.
        s.owns["Beekeeper's Boots"]=false;s.owns["Coconut Clogs"]=true;f=factory(deps)(s)
        check(f.ownedGear["Beekeeper's Boots"]==false,"Dependency normalization preserves actual false ownership after upgrade-chain normalization")
        check(f.supersededGear["Beekeeper's Boots"]=="Coconut Clogs","Higher purchased boots separately suppress the lower purchase")
        local clogs=false
        for _,upgrade in ipairs(f.gearUpgrades)do if upgrade.item=="Coconut Clogs"then clogs=true end end
        check(clogs,"Owned unequipped higher boots produce equipment work without fabricating lower ownership")
    end
    do
        local deps,s=fixture();local original=deps.Packages.PlayerHas;local category
        deps.Packages.PlayerHas=function(package,snapshot)
            if package.Type=="Diamond Drenchers"then category=package.Category;return true end
            return original(package,snapshot)
        end
        deps.Packages.PlayerHasEquipped=function(package,snapshot)
            if package.Type=="Diamond Drenchers"then assert(snapshot==s);return true end
            return false
        end
        local f=factory(deps)(s)
        check(category=="Sprinkler"and f.ownedGear["Diamond Drenchers"]and f.equippedGear["Diamond Drenchers"],"Drenchers dependency uses actual Sprinkler package and fresh equipment")
        deps.Packages.PlayerHasEquipped=function()return false end
        check(factory(deps)(s).equippedGear["Diamond Drenchers"]==false,"Unequipped sprinkler remains false")
        deps.Packages.PlayerHasEquipped=function()return "yes"end
        check(factory(deps)(s).equippedGear["Diamond Drenchers"]==nil,"Malformed equipment stays unknown")
        deps.Packages.PlayerHasEquipped=function()error("unavailable")end
        check(factory(deps)(s).equippedGear["Diamond Drenchers"]==nil,"Failed equipment read cannot admit the mask")
    end
    do
        local deps,s=fixture();local has=deps.Packages.PlayerHas;local seen
        deps.Packages.PlayerHas=function(package,snapshot)
            if package.Type=="Cobalt Guard"then seen=package.Category;return true end
            return has(package,snapshot)
        end
        deps.Packages.PlayerHasEquipped=function(package,snapshot)
            if package.Type=="Cobalt Guard"then assert(snapshot==s);return true end
            return false
        end
        local f=factory(deps)(s)
        check(seen=="Accessory"and f.ownedGear["Cobalt Guard"]and f.equippedGear["Cobalt Guard"],"Cobalt dependency uses fresh Accessory ownership/equipment")
        deps.Packages.PlayerHasEquipped=function()return false end
        check(factory(deps)(s).equippedGear["Cobalt Guard"]==false,"Unequipped Cobalt stays false")
        deps.Packages.PlayerHasEquipped=function()error("unavailable")end
        check(factory(deps)(s).equippedGear["Cobalt Guard"]==nil,"Failed Cobalt equipment cannot qualify")
    end
    do
        local deps,s=fixture();deps.Layout50=function()return true end;s.UnlockedCells=45;s.Honeycomb={x1={}}
        for i,name in ipairs({"Baby","Baby","Baby","Baby","Music","Music","Music","Music","Shy"})do s.Honeycomb.x1['y'..i]={Type=name,Traits=name=='Shy'and{'Gifted'}or{}}end
        local f=factory(deps)(s)
        for _,id in ipairs(Policy.loadoutRequirements['Cobalt Guard'])do f.ownedGear[id]=true end
        check(f.layout50 and f.giftedBeeCounts.Shy==1 and Policy.gearPrerequisite(f,'Cobalt Guard'),"Fresh host opt-in and gifted Shy admit the45-slot force rule")
        s.Honeycomb.x1.y9.Traits={};f=factory(deps)(s)
        check(f.giftedBeeCounts.Shy==0 and not Policy.gearPrerequisite(f,'Cobalt Guard'),"Normal Shy cannot impersonate the gifted force")
        s.Honeycomb.x1.y9=false;f=factory(deps)(s)
        check(f.giftedBeeCounts==nil,"Malformed hive never creates gifted force evidence")
    end
    do
        local deps,s=fixture();local original=deps.Packages.PurchaseRequirements;local tier=4;local met=false
        deps.Packages.PurchaseRequirements=function(pack,snapshot)
            if pack.Type=='Diamond Drenchers'then assert(pack.Category=='Sprinkler'and snapshot==s);return {{Type='Earn Badges',Amount=10,Tier=tier}}end
            return original(pack,snapshot)
        end
        deps.Reqs.Check=function(snapshot,requirements)if requirements[1]and requirements[1].Type=='Earn Badges'then return met end;return true end
        check(factory(deps)(s).diamondDrenchersBadgeBlocked==true,'Fresh unmet10Master requirement enables specific exception')
        met=true;check(factory(deps)(s).diamondDrenchersBadgeBlocked==false,'Meeting Master badges removes exception automatically')
        tier=3;met=false;check(factory(deps)(s).diamondDrenchersBadgeBlocked==nil,'Another badge tier cannot authorize bypass')
        tier=4;met='unknown';check(factory(deps)(s).diamondDrenchersBadgeBlocked==nil,'Nonboolean requirement result stays unknown')
    end
    return {passed=passed}
end
