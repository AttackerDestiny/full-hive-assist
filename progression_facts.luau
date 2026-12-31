-- Read-only normalization. All game interfaces are injected by the host.
-- This module never invokes remotes, moves, touches, equips, or changes Cache.
return function(deps)
    local Policy=assert(deps.Policy,"Progression policy required")
    local aliases=table.clone(Policy.gearAliases)
    for name,id in pairs(deps.ItemAliases or {}) do aliases[name]=id end
    local function integer(n) return type(n)=="number" and n>=0 and n<math.huge and n%1==0 end
    local function finite(n) return type(n)=="number" and n==n and n>-math.huge and n<math.huge end
    local function read(object,name)
        if not object then return nil end
        local ok,child=pcall(function() return object:FindFirstChild(name) end)
        return ok and child or nil
    end
    local function value(object,name)
        local child=read(object,name)
        if not child then return nil end
        local ok,v=pcall(function() return child.Value end)
        if ok then return v end
        return nil
    end
    local function children(object)
        if not object then return {} end
        local ok,list=pcall(function() return object:GetChildren() end)
        return ok and type(list)=="table" and list or {}
    end
    local function part(object)
        if not object then return nil end
        local ok,is=pcall(function() return object:IsA("BasePart") end)
        return ok and is and object or nil
    end
    local function unique(parent,name)
        local found
        for _,child in ipairs(children(parent))do
            if child.Name==name then
                if found then return false end
                found=child
            end
        end
        return found
    end
    local function floor(shop)
        if not shop then return nil end
        local path=Policy.shopPaths[shop.Name]
        if not path then return nil end
        local f=unique(shop,"Floor")
        if shop.Name=="ProShop"or shop.Name=="DapperPlanterShop"then
            if f~=nil then return nil end
            f=unique(shop,"Terrain")
        else
            if not f or not f:IsA("ObjectValue")then return nil end
            f=f.Value
        end
        if part(f)and f:GetFullName()==path then return f end
        return nil
    end
    local function call(module,name,...)
        if type(module)~="table" or type(module[name])~="function" then return nil,false end
        local ok,result=pcall(module[name],...)
        return result,ok
    end
    local function normalizeCost(raw,defaultCurrency)
        if type(raw)~="table" then return nil end
        local rows=raw.Amount~=nil and {raw} or raw
        local honey,items,count=0,{},0
        for key,row in pairs(rows) do
            if type(key)~="number" or type(row)~="table" or not integer(row.Amount) then return nil end
            local currency=row.Category
            if currency==nil then currency=defaultCurrency=="Ticket" and "Eggs" or defaultCurrency end
            if currency=="Honey" then honey+=row.Amount
            elseif currency=="Eggs" then
                local id=row.Type or (defaultCurrency=="Ticket" and "Ticket")
                if type(id)~="string" then return nil end
                items[id]=(items[id] or 0)+row.Amount
            else return nil end
            count+=1
        end
        if count==0 then return nil end
        return {honey=honey,items=items}
    end
    local function currencyCost(cost)
        if not cost then return nil end
        local result={}
        if cost.honey>0 then result.Honey=cost.honey end
        for id,n in pairs(cost.items) do if id~="Ticket" then return nil end;result.Ticket=n end
        if next(result)==nil then result.Honey=0 end
        return result
    end
    local function packageOf(node)
        local category,id=value(node,"ItemCategory"),value(node,"ItemType")
        local amount=value(node,"ItemAmount") or 1
        if type(category)~="string" or type(id)~="string" or not integer(amount) or amount<1 then return nil end
        return {Category=category,Type=id,Amount=amount}
    end
    local shopCache,shopCacheAt,shopRoot
    local clock=deps.Clock or os.clock
    local function catalogShops()
        if shopCache and shopRoot==deps.Shops and clock()-shopCacheAt<5 then
            if deps.Performance then deps.Performance.ShopIndexHits=(deps.Performance.ShopIndexHits or 0)+1 end
            return shopCache.index,shopCache.shops
        end
        local index,shops={},{}
        for _,shop in ipairs(children(deps.Shops)) do
            local name=shop.Name
            if shops[name]~=nil then shops[name]=false else shops[name]=shop end
            local items=unique(shop,"Items")
            local destination=floor(shop)
            for _,node in ipairs(children(items)) do
                local pack=packageOf(node)
                if pack then
                    local entry={package=pack,part=destination,shop=shop,shopName=name,node=node}
                    index[pack.Type]=index[pack.Type] or {};table.insert(index[pack.Type],entry)
                end
            end
        end
        shopCache={index=index,shops=shops};shopCacheAt=clock();shopRoot=deps.Shops
        if deps.Performance then deps.Performance.ShopIndexBuilds=(deps.Performance.ShopIndexBuilds or 0)+1 end
        return index,shops
    end
    -- Re-read just the selected vendor before walking and at dispatch. The
    -- cached index cannot prove that its physical target still exists.
    local function verifyShop(entry,expected,s,custom)
        if not expected or not entry or entry.shopName~=expected or not entry.package then return false end
        local shop=unique(deps.Shops,expected)
        if not shop or shop~=entry.shop or not entry.part or floor(shop)~=entry.part then return false end
        if deps.ShopAccess and deps.ShopAccess(expected,s)==false then return false end
        local pack=entry.package
        local found
        for _,node in ipairs(children(unique(shop,"Items")))do
            local p=packageOf(node)
            if p and p.Type==pack.Type and (pack.Category~="Eggs"or p.Amount==(custom and 1 or pack.Amount))then
                if found or p.Category~=pack.Category then return false end
                if p.Amount~=(custom and 1 or pack.Amount)then return false end
                found=node
            end
        end
        return found~=nil and found==entry.node
    end
    local ownershipMemo={}
    local function knownOwnership(pack,s)
        local key=pack.Category..":"..pack.Type..":"..tostring(pack.Amount)
        local memo=ownershipMemo[key]
        if memo~=nil then return memo end
        local collection=pack.Category=="Accessory"and s.Accessories or pack.Category=="Collector"and s.Collectors or pack.Category=="Sprinkler"and s.Sprinklers
        if type(collection)=="table"and(table.find(collection,pack.Type)or collection[pack.Type]==true)then ownershipMemo[key]=true;return true end
        local result,ok=call(deps.Packages,"PlayerHas",pack,s)
        if ok and type(result)=="boolean" then ownershipMemo[key]=result;return result end
        return nil
    end
    local function requirements(pack,s,facts,id)
        local reqs,ok=call(deps.Packages,"PurchaseRequirements",pack,s)
        if not ok then return nil end
        if reqs==nil then reqs={} end
        if type(reqs)~="table" then return nil end
        local checked,good=call(deps.Reqs,"Check",s,reqs)
        if not good or type(checked)~="boolean" then return nil end
        local key="purchase:"..id;facts.conditions[key]=checked
        local descriptions={}
        if not checked then
            for _,requirement in ipairs(reqs)do
                local text,known=call(deps.Reqs,"Description",requirement)
                if known and type(text)=="string"then descriptions[#descriptions+1]=text end
            end
        end
        return {key},#descriptions>0 and table.concat(descriptions,"; ")or nil
    end
    local function descriptor(entry,s,facts,id,currency)
        if not entry or not entry.part then return nil end
        local raw,ok=call(deps.Packages,"GetCost",entry.package,s)
        if not ok then return nil end
        local cost=normalizeCost(raw,currency)
        if not cost then return nil end
        local req,requirementText=requirements(entry.package,s,facts,id)
        if not req then return nil end
        local canGive,giveKnown=call(deps.Packages,"CanGive",entry.package,s)
        if not giveKnown or type(canGive)~="boolean" then return nil end
        local giveKey="give:"..id;facts.conditions[giveKey]=canGive;req[#req+1]=giveKey
        local unlockConditions={};for _,key in ipairs(req)do unlockConditions[#unlockConditions+1]=key end
        local purchasable,purchaseKnown=call(deps.Packages,"CanPurchase",entry.package,s)
        if not purchaseKnown or type(purchasable)~="boolean" then return nil end
        local purchaseKey="can-purchase:"..id;facts.conditions[purchaseKey]=purchasable;req[#req+1]=purchaseKey
        return {honey=cost.honey,items=cost.items,conditions=req,unlockConditions=unlockConditions,requirementText=requirementText,
            canPurchase=purchasable,package=entry.package,
            part=entry.part,shop=entry.shop,shopName=entry.shopName,node=entry.node}
    end
    -- Only the explicit shared ordered collector path is a lower-bound proof;
    -- alternate endgame collectors all supersede Porcelain without ordering
    -- those distinct endgame tools against each other.
    local collectorRanks={Clippers=1,Magnet=2,Vacuum=3,["Super-Scooper"]=4,Pulsar=5,["Electro-Magnet"]=6,
        ["Honey Dipper"]=7,["Bubble Wand"]=8,Scythe=8,["Golden Rake"]=9,["Spark Staff"]=10,
        ["Porcelain Dipper"]=11,["Petal Wand"]=12,["Tide Popper"]=13,["Dark Scythe"]=13,Gummyballer=13}
    local sprinklerRanks={["Basic Sprinkler"]=1,["Silver Soakers"]=2,["Golden Gushers"]=3,
        ["Diamond Drenchers"]=4,["The Supreme Saturator"]=5}
    local accessoryChains={
        {"Basic Boots","Hiking Boots","Beekeeper's Boots","Coconut Clogs"},
        {"Helmet","Propeller Hat","Beekeeper's Mask","Bubble Mask","Diamond Mask"},
        {"Jar","Canister","Compressor","Port-O-Hive","Blue Port-O-Hive","Porcelain Port-O-Hive","Coconut Canister"},
        {"Belt Pocket","Belt Bag","Mondo Belt Bag","Honeycomb Belt","Petal Belt"},
        -- Read-only Accessories definitions verify Brave is RIGHT/blue and
        -- Looker is LEFT/red. Cross-shoulder ownership proves no upgrade.
        {"Brave Guard","Blue Guard","Elite Blue Guard","Bucko Guard","Cobalt Guard"},
        {"Looker Guard","Red Guard","Elite Red Guard","Riley Guard","Crimson Guard"},
    }
    return function(s,includeRoute)
        -- Ownership/funds/requirements are fresh per snapshot; only immutable
        -- physical shop discovery and repeated reads within this build reuse data.
        ownershipMemo={}
        local facts={honey=finite(s.Honey) and s.Honey>=0 and math.floor(s.Honey) or nil,
            honeyReserve=finite(deps.HoneyReserve or 0) and math.ceil(deps.HoneyReserve or 0) or nil,inventory={},conditions={},ownedGear={},
            redeemedCodes={},inventoryKnown=type(s.Eggs)=="table",codesKnown=type(s.Codes)=="table",craft=nil}
        local catalog={gear={},recipes={},recipeBlockers={},useSuppliedRecipes=false,packs={},purchases={},sources={},verifyShop=verifyShop}
        if includeRoute then catalog.routeGear={} end
        if type(s.Eggs)=="table" then for id,n in pairs(s.Eggs) do facts.inventory[id]=n end end
        -- Starter saves omit Codes until their first redemption. Only accept
        -- that omission from a complete player snapshot, never partial data.
        facts.gearQueues=true
        facts.slotPricePriority=true
        local codes=s.Codes
        if codes==nil and facts.honey~=nil and facts.inventoryKnown and type(s.Honeycomb)=="table" then
            codes={}
        end
        if type(codes)=="table" then
            local redeemed,validCodes={},true
            for key,v in pairs(codes) do
                if type(key)=="number" and integer(key) and key>0 and type(v)=="string" then
                    redeemed[string.lower(v)]=true
                elseif type(key)=="string" and type(v)=="boolean" then
                    if v then redeemed[string.lower(key)]=true end
                else validCodes=false end
            end
            facts.codesKnown=validCodes
            for _,code in ipairs(Policy.codes) do
                local key=string.lower(code)
                if validCodes then facts.redeemedCodes[code]=redeemed[key]==true end
            end
        end
        if deps.Uncertain then
            local ok,state=pcall(deps.Uncertain)
            facts.uncertain=not ok or state~=false and state~=nil
        end
        if type(deps.HiveRetirements)=="function"then
            local ok,retired=pcall(deps.HiveRetirements,s)
            if ok and type(retired)=="table"then
                facts.questRetired={Shy=retired.Shy==true,Ninja=retired.Ninja==true}
            end
        end
        facts.layout50=type(deps.Layout50)=="function"and deps.Layout50()==true
        local cells=0
        local beeCounts={Baby=0,Music=0,Shy=0,Tadpole=0,Buoyant=0};local giftedBeeCounts={Baby=0,Music=0,Shy=0,Tadpole=0,Buoyant=0}
        if type(s.Honeycomb)=="table" then
            local valid=true
            for _,col in pairs(s.Honeycomb) do
                if type(col)~="table" then valid=false;break end
                for _,bee in pairs(col) do
                    if type(bee)~="table" or type(bee.Type)~="string" then valid=false;break end
                    cells+=1
                    if beeCounts[bee.Type]~=nil then beeCounts[bee.Type]+=1;if table.find(bee.Traits or{},"Gifted")then giftedBeeCounts[bee.Type]+=1 end end
                end
            end
            if valid then facts.occupied=cells;facts.beeCounts=beeCounts;facts.giftedBeeCounts=giftedBeeCounts end
        end
        if integer(s.UnlockedCells) and s.UnlockedCells>=25 and s.UnlockedCells<=50 then facts.capacity=s.UnlockedCells end
        local index,shops=catalogShops()
        local entries={}
        local purchases=s.Totals and s.Totals.Purchases and s.Totals.Purchases.Eggs
        for _,stage in ipairs(Policy.stages) do for _,id in ipairs(stage.gear) do
            local internal=aliases[id] or id
            local name=Policy.gearShops[id]
            local entry
            for _,candidate in ipairs(index[internal]or{})do
                if candidate.shopName==name and shops[name]==candidate.shop then
                    if entry then entry=nil;break end
                    entry=candidate
                end
            end
            local permanent=internal=="PlasticPlanter"or internal=="CandyPlanter" or internal=="Blue ClayPlanter"
                or internal=="Red ClayPlanter" or internal=="TackyPlanter" or internal=="PesticidePlanter"
            local bought=permanent and type(purchases)=="table" and purchases[internal]
            if integer(bought) and bought>=1 then facts.ownedGear[id]=true end
            local category=permanent and "Eggs"or id=="Glider"and "Parachute"or collectorRanks[id]and "Collector"
                or sprinklerRanks[id]and "Sprinkler"or "Accessory"
            if entry and (entry.package.Amount~=1 or entry.package.Category~=category)then entry=nil end
            if not entry and not permanent then
                facts.ownedGear[id]=knownOwnership({Category=category,Type=internal,Amount=1},s)
            end
            if entry then
                entries[id]=entry
                local owned=knownOwnership(entry.package,s)
                if facts.ownedGear[id]==true then owned=true end
                facts.ownedGear[id]=owned
                if not owned or includeRoute then
                    local gear=descriptor(entry,s,facts,id,"Honey")
                    if gear and deps.ShopAccess then gear.shopAccess=deps.ShopAccess(entry.shopName,s) end
                    if not owned then catalog.gear[id]=gear end
                    if includeRoute then
                        if gear then
                            local icon,known=call(deps.Packages,"Icon",entry.package,s)
                            if known and type(icon)=="string" then gear.icon=icon end
                            if deps.PreviewModel then
                                local ok,model=pcall(deps.PreviewModel,entry.package)
                                if ok then gear.model=model end
                            end
                        end
                        catalog.routeGear[id]=gear
                    end
                end
            end
        end end
        local ownedCollectorRank,ownedSprinklerRank=0,0
        for id,rank in pairs(collectorRanks) do
            local entry=(index[aliases[id] or id] or {})[1]
            if entry and knownOwnership(entry.package,s) then ownedCollectorRank=math.max(ownedCollectorRank,rank) end
            if type(s.Collectors)=="table" and s.Collectors[id]==true then ownedCollectorRank=math.max(ownedCollectorRank,rank) end
            if s.EquippedCollector==id then ownedCollectorRank=math.max(ownedCollectorRank,rank) end
        end
        for id,rank in pairs(sprinklerRanks) do
            local entry=(index[id] or {})[1]
            if entry and knownOwnership(entry.package,s) then ownedSprinklerRank=math.max(ownedSprinklerRank,rank) end
        end
        for id,rank in pairs(collectorRanks) do if rank<=ownedCollectorRank then facts.ownedGear[id]=true end end
        for id,rank in pairs(sprinklerRanks) do if rank<=ownedSprinklerRank then facts.ownedGear[id]=true end end
        for _,chain in ipairs(accessoryChains) do
            local slots,highest={},0
            for i,id in ipairs(chain) do
                local internal=aliases[id] or id
                local def,ok=call(deps.Accessories,"Get",internal)
                if ok and type(def)=="table" and type(def.Slot)=="string" then slots[i]=def.Slot end
                local entry=entries[id] or (index[internal] or {})[1]
                if entry and knownOwnership(entry.package,s)==true then highest=math.max(highest,i) end
            end
            if highest>0 and slots[highest] then
                for i=1,highest do if slots[i]==slots[highest] then facts.ownedGear[chain[i]]=true end end
            end
        end
        facts.equippedGear={}
        local inspected={}
        local requirements={};for _,id in pairs(Policy.ownershipRequirements or{})do
            if type(id)=="table"then for _,name in ipairs(id)do requirements[#requirements+1]=name end
            else requirements[#requirements+1]=id end
        end
        for _,ids in pairs(Policy.loadoutRequirements or{})do for _,id in ipairs(ids)do requirements[#requirements+1]=id end end
        for _,required in ipairs(requirements)do
            if not inspected[required]then
                inspected[required]=true
                local package={Category=collectorRanks[required]and"Collector"or sprinklerRanks[required]and"Sprinkler"or"Accessory",Type=required}
                facts.ownedGear[required]=knownOwnership(package,s)
                local equipped,known=call(deps.Packages,"PlayerHasEquipped",package,s)
                if known and type(equipped)=="boolean"then facts.equippedGear[required]=equipped end
            end
        end
        local exactOwned,exactEquipped={},{}
        for _,group in ipairs(Policy.gearTiers or {})do
            for _,tier in ipairs(group.tiers)do for _,id in ipairs(tier)do
                local package={Category=group.category,Type=aliases[id]or id,Amount=1}
                exactOwned[id]=knownOwnership(package,s)
                if exactOwned[id]==true then
                    local equipped,known=call(deps.Packages,"PlayerHasEquipped",package,s)
                    if known and type(equipped)=="boolean"then exactEquipped[id]=equipped end
                end
            end end
        end
        facts.gearUpgrades,facts.supersededGear=Policy.gearLoadout(exactOwned,exactEquipped)
        catalog.equipment={}
        for _,upgrade in ipairs(facts.gearUpgrades)do
            local found
            for _,entry in ipairs(index[aliases[upgrade.item]or upgrade.item]or {})do
                if entry.package.Category==upgrade.category and entry.package.Amount==1 then
                    if found then found=nil;break end
                    found=entry
                end
            end
            if found then catalog.equipment[upgrade.slot]=found end
        end
        -- Only the specific verified10-Master-Badges restriction waives Drenchers for Diamond Mask.
        local badgeReqs,known=call(deps.Packages,"PurchaseRequirements",{Category="Sprinkler",Type="Diamond Drenchers",Amount=1},s)
        if known and type(badgeReqs)=="table"then
            for _,requirement in ipairs(badgeReqs)do
                if type(requirement)=="table"and requirement.Type=="Earn Badges"and requirement.Amount==10 and requirement.Tier==4 then
                    local met,checked=call(deps.Reqs,"Check",s,{requirement})
                    if checked and type(met)=="boolean"then facts.diamondDrenchersBadgeBlocked=not met end
                end
            end
        end
        -- Read physical options, including the base row for native custom amounts.
        for _,spec in ipairs({{"RoyalJelly","JellyDispenser","Honey"},{"Gumdrops","GumdropDispenser","Ticket"},{"Ticket","TicketDispenser","Honey"}}) do
            catalog.packs[spec[1]]={}
            for _,entry in ipairs(index[spec[1]] or {}) do
                if entry.shopName==spec[2] and shops[spec[2]]==entry.shop and entry.package.Category=="Eggs" and entry.package.Amount<=1000000 then
                    local d=descriptor(entry,s,facts,spec[1]..":"..entry.package.Amount,spec[3])
                    local cost=d and currencyCost(d)
                    if cost then catalog.packs[spec[1]][#catalog.packs[spec[1]]+1]={id=entry.part.Name,amount=entry.package.Amount,
                        cost=cost,package=entry.package,part=entry.part,shop=entry.shop,shopName=entry.shopName,node=entry.node,conditions=d.conditions} end
                    if spec[1]=="RoyalJelly" and entry.package.Amount==1 and cost then
                        catalog.customRoyalJelly=function(amount)
                            local custom=table.clone(entry)
                            custom.package={Category="Eggs",Type="RoyalJelly",Amount=amount}
                            local quote=descriptor(custom,s,facts,"custom-royal-jelly","Honey")
                            local quotedCost=quote and currencyCost(quote)
                            if quotedCost then
                                return {id="custom-royal-jelly",amount=amount,cost=quotedCost,
                                    package=custom.package,part=entry.part,shop=entry.shop,shopName=entry.shopName,node=entry.node,conditions=quote.conditions}
                            end
                        end
                    end
                end
            end
        end
        for _,packs in pairs(catalog.packs) do table.sort(packs,function(a,b) return a.amount<b.amount end) end
        if type(purchases)=="table" and (purchases.RoyalJelly==nil or integer(purchases.RoyalJelly)) then
            catalog.royalJellyPricing={purchased=purchases.RoyalJelly or 0,baseHoney=250000,stepHoney=10000,maxHoney=1000000}
        end
        if type(purchases)=="table"and(purchases.Ticket==nil or integer(purchases.Ticket))then catalog.ticketPurchased=purchases.Ticket or 0 end
        for _,spec in ipairs({{"Basic","EggDispenser","basicEgg","Honey"},{"Diamond","TicketShop","Diamond","Ticket"}}) do
            for _,entry in ipairs(index[spec[1]] or {}) do
                if entry.shopName==spec[2] and shops[spec[2]]==entry.shop and entry.package.Category=="Eggs" and entry.package.Amount==1 then
                    local d=descriptor(entry,s,facts,spec[1],spec[4]);local cost=d and currencyCost(d)
                    if cost then
                        local descriptorValue={cost=cost,amount=1,package=entry.package,part=entry.part,shop=entry.shop,shopName=entry.shopName,node=entry.node,conditions=d.conditions}
                        if spec[1]=="Basic" then catalog.basicEgg=descriptorValue else catalog.purchases.Diamond=descriptorValue end
                    end
                end
            end
        end
        -- Use the same Category, Type and Amount as the game's shop menu.
        local shop=shops[Policy.hiveSlotShop]
        for _,node in ipairs(children(unique(shop,"Items"))) do
            local package=packageOf(node)
            if package and package.Category=="HiveSlot" and package.Type=="Hive Slot" and package.Amount==1 then
                if catalog.hiveSlot then catalog.hiveSlot=nil;break end
                local entry={package=package,part=floor(shop),shop=shop,shopName=shop.Name,node=node}
                local d=descriptor(entry,s,facts,"HiveSlot","Honey");local cost=d and currencyCost(d)
                if cost then catalog.hiveSlot={cost=cost,conditions=d.conditions,package=entry.package,part=entry.part,shop=shop,shopName=shop.Name,node=node} end
            end
        end
        for _,item in ipairs(Policy.recipeOrder) do
            local recipe,ok=call(deps.Recipes,"Get",item)
            local requirements=ok and type(recipe)=="table" and Policy.craftingRequirements(recipe.Requirements)
            if ok and type(recipe)=="table" and type(recipe.Ingredients)=="table" and requirements then
                local met,checked=true,true
                if #requirements>0 then met,checked=call(deps.Reqs,"Check",s,requirements)end
                if not checked or met~=true then
                    local reasons={}
                    if checked then
                        for _,requirement in ipairs(requirements) do
                            local passed,known=call(deps.Reqs,"Check",s,{requirement})
                            if not known or passed~=true then
                                local description,described=call(deps.Reqs,"Description",requirement)
                                reasons[#reasons+1]=described and type(description)=="string" and description
                                    or "Recipe requirement not verified"
                            end
                        end
                    end
                    catalog.recipeBlockers[item]=#reasons>0 and table.concat(reasons,"; ")
                        or checked and "Recipe requirements not met"or"Recipe requirements could not be read"
                end
                if checked and met==true then
                    local ingredients,order={},{}
                    local valid=true
                    for _,ingredient in ipairs(recipe.Ingredients) do
                        if ingredient.Category~="Eggs" or type(ingredient.Type)~="string" or not integer(ingredient.Amount) then valid=false;break end
                        ingredients[ingredient.Type]=(ingredients[ingredient.Type] or 0)+ingredient.Amount
                        order[#order+1]=ingredient.Type
                    end
                    if valid and #order>0 then catalog.recipes[item]={yield=1,ingredients=ingredients,order=order,time=recipe.Time} end
                end
            end
            if not catalog.recipes[item] then
                catalog.recipes[item]=false
                catalog.recipeBlockers[item]=catalog.recipeBlockers[item]or(ok and type(recipe)=="table"
                    and "Recipe definition could not be verified"or"Recipe definition unavailable")
            end
        end
        local blender=s.BlenderState
        if blender==nil or blender==false then facts.craft=false
        elseif type(blender)=="table" then
            facts.craft={unknown=true}
            local craftUnknown=true
            if type(blender.Recipe)=="string" and integer(blender.Count) and blender.Count>0
            and finite(blender.StartTime) then
            local recipe,ok=call(deps.Recipes,"Get",blender.Recipe)
            local got,now=pcall(deps.OsTime or function() return nil end)
            local elapsed
            if got and finite(now) and finite(s.PlaytimeAtLoad) and finite(s.LoadTime)
                and finite(s.OfflineProgressTime or 0) then
                elapsed=s.PlaytimeAtLoad+(now-s.LoadTime)+(s.OfflineProgressTime or 0)-blender.StartTime
            end
            if ok and type(recipe)=="table" and finite(recipe.Time) and recipe.Time>0 and elapsed then
                local total=blender.Count*recipe.Time
                local completed=math.floor(math.clamp(elapsed/total,0,1)*blender.Count)
                local perTicket=recipe.AutoCompletePerTicket
                local remainingUnits
                if integer(perTicket) and perTicket>0 then
                    remainingUnits=math.max(0,blender.Count-math.floor(completed/perTicket)*perTicket)
                end
                facts.craft={item=blender.Recipe,count=blender.Count,startTime=blender.StartTime,ready=elapsed>=total,
                    elapsedSeconds=math.max(0,elapsed),totalSeconds=total,
                    remainingSeconds=math.max(0,total-elapsed),completedUnits=completed,
                    remainingUnits=remainingUnits,autoCompletePerTicket=perTicket,
                    tickets=type(s.Eggs)=="table" and s.Eggs.Ticket or nil,
                    speedupEnabled=(type(deps.UseBlenderTickets)=="function" and deps.UseBlenderTickets() or deps.UseBlenderTickets)==true,
                    output=blender.Recipe}
                if type(deps.BlenderGoal)=="function"then
                    local known,goal=pcall(deps.BlenderGoal)
                    if known and type(goal)=="table"and type(goal.Gear)=="string"and goal.Recipe==blender.Recipe
                        and goal.Count==blender.Count and goal.StartTime==blender.StartTime then facts.craft.goalGear=goal.Gear end
                end
                craftUnknown=false
            end
            if craftUnknown then facts.craft={unknown=true} end
            end
        else facts.craft={unknown=true}
        end
        local ok,h=pcall(deps.Hive or function() return nil end)
        if ok and h then
            local choices={}
            for _,cell in ipairs(children(read(h,"Cells"))) do
                local x,y=value(cell,"CellX"),value(cell,"CellY")
                if value(cell,"CellType")=="Empty" and value(cell,"CellLocked")==false and integer(x) and x>0 and integer(y) and y>0 then
                    local neighbor,known=call(deps.CellTools,"HasActiveNeighbor",deps.CellTools,cell)
                    local occupied=s.Honeycomb and s.Honeycomb["x"..x] and s.Honeycomb["x"..x]["y"..y]
                    if not occupied and (y==1 or known and neighbor==true) then
                        choices[#choices+1]={verified=true,x=x,y=y,part=part(read(cell,"Part")),cell=cell}
                    end
                end
            end
            table.sort(choices,function(a,b) if a.y~=b.y then return a.y<b.y end;return a.x<b.x end)
            facts.emptyCell=choices[1]
            -- Source-verified hatch rule allows the bottom row without an
            -- active neighbor, including the first bee in an empty hive.
        end
        return facts,catalog
    end
end
