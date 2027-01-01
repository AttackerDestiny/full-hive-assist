-- One serialized progression worker. Uses the host's Atlas lease, proximity,
-- native walking and durable uncertain-request receipt.
return function(H)
    local P,env,report=H.Policy,H.env,H.Report
    local R={}
    local function vendor(a)
        if a.kind=="buy-gear"then return P.gearShops[a.gear] end
        if a.kind=="buy-hive-slot"then return P.hiveSlotShop end
        if a.kind=="buy-basic-egg"then return P.itemShops.Basic end
        if a.kind=="purchase-pack"or a.kind=="purchase-material"then return P.itemShops[a.item] end
    end
    function R.route(s)
        local facts,catalog=H.buildFacts(s,true)
        return P.routeStatus(facts,catalog,P.plan(facts,catalog))
    end
    local function read(s)
        local facts,catalog=H.buildFacts(s)
        local slot=catalog.hiveSlot
        report.NextHiveSlotPrice=slot and slot.cost and slot.cost.Honey
        local decision=P.plan(facts,catalog)
        report.Progression={Gear=decision.gear,DeferredGear=decision.deferredGear,Stage=decision.stage,Action=decision.action.kind,
            ShopName=vendor(decision.action)or P.gearShops[decision.gear],
            Reason=decision.reason or decision.action.reason,ReserveHoney=decision.reserveHoney,
            ReservedItems=decision.reservedItems,MissingItems=decision.missingItems,GrowthHoney=decision.growthHoney,
            GearQueues=decision.gearQueues,CraftingBlocked=decision.craftingBlocked,MaterialFarmGear=decision.materialFarmGear,
            DeferredMaterialGear=decision.deferredMaterialGear,
            DeferredMaterialReasons=decision.deferredMaterialReasons,AllMaterialDeferred=decision.allMaterialDeferred,
            DeferredRequirementGear=decision.deferredRequirementGear,
            DiscoveryPreparation=decision.discoveryPreparation,QueueMaterialsReady=decision.queueMaterialsReady,
            DiscoveryFundedException=decision.discoveryFundedException==true,
            SSAFundedPriority=decision.ssaFundedPriority==true,
            QueueMaterialRequirements=decision.queueMaterialRequirements,QueueMaterialMissing=decision.queueMaterialMissing,
            MaterialFarmEnabled=H.Config.SuperMaterialFarm==true,MaterialFarmStatus=env.FullHiveMaterialFarm and env.FullHiveMaterialFarm.error,
            CostReservations=decision.costReservations,OptionalHiveAllowed=decision.optionalHiveAllowed,
            SavingCraftingJelly=decision.saveCraftingJelly==true,SavingGearHoney=decision.savingGearHoney==true,
            Status=decision.status,PlanterCatchup=decision.planterCatchup,FundsRequired=decision.fundsRequired,
            RequiredRJ=decision.requiredRJ,MissingRJ=decision.missingRJ,RequiredTickets=decision.requiredTickets,Honey=facts.honey}
        local craft=facts.craft
        report.Blender=craft and {Recipe=craft.item,Count=craft.count,ElapsedSeconds=craft.elapsedSeconds,
            TotalSeconds=craft.totalSeconds,RemainingSeconds=craft.remainingSeconds,Complete=craft.ready,
            Output=craft.output,Tickets=craft.tickets,SpeedupEnabled=craft.speedupEnabled,
            SpeedupTickets=craft.remainingUnits and craft.autoCompletePerTicket
                and math.ceil(craft.remainingUnits/craft.autoCompletePerTicket) or 0} or nil
        return decision,facts,catalog
    end
    function R.allowsHive(s,item)
        if H.rebuildPriority and H.rebuildPriority(s)then return true end
        if H.Config.AutoProgression==false then return true end
        local d=read(s)
        if d.saveCraftingJelly then return item=="StarJelly" and d.action.kind=="wait" end
        return d.optionalHiveAllowed==true
    end
    function R.needsHiveSlot(s)
        if H.rebuildTarget and H.rebuildTarget(s)then return false end
        return H.Config.AutoProgression~=false and P.needsHiveSlot(report.CapacityStatus,s and s.UnlockedCells)
    end
    function R.eventCurrency(s,currency)
        if H.Config.AutoProgression==false then return s.Eggs[currency] or 0 end
        local d=read(s)
        if d.action.kind~="wait" and d.action.kind~="hive" then return nil end
        return math.max(0,(s.Eggs[currency] or 0)-(d.reservedItems[currency] or 0))
    end
    function R.allowsEventPurchase(s,currency,cost)
        local available=R.eventCurrency(s,currency)
        return available~=nil and available>=cost
    end
    R.inspect=read
    function R.equipBest(s)
        if H.Config.DryRun or H.Config.AutoProgression==false or env.FullHivePending or env.AutoHivePendingRequest
            or env.FullHiveUncertain or env.AutoHiveUncertain or env.FullHiveStarRunning or env.AutoGiftedStarRunning then return false end
        local facts,catalog=H.buildFacts(s)
        env.FullHiveEquippedUpgrades=env.FullHiveEquippedUpgrades or {}
        local function confirmed(upgrade,key,already)
            env.FullHiveEquippedUpgrades[key]={Item=upgrade.item,Category=upgrade.category,At=os.time(),NoReplay=true,AlreadyEquipped=already}
            report.LastEquipment={Item=upgrade.item,Category=upgrade.category,AlreadyEquipped=already}
        end
        for _,upgrade in ipairs(facts.gearUpgrades or {})do
            -- One verified installation per detected upgrade. Atlas may still
            -- equip a temporary quest tool/mask later without a settings fight.
            local key=upgrade.slot..":"..upgrade.item
            local entry=catalog.equipment[upgrade.slot]
            if not env.FullHiveEquippedUpgrades[key]and entry and catalog.verifyShop(entry,entry.shopName,s)then
                H.checkStop()
                report.Phase="equipping";report.Activity="Checking owned "..upgrade.item
                local beforeTravel=H.refresh()
                local expected={Category=upgrade.category,Type=entry.package.Type,Amount=1}
                if H.Packages.PlayerHas(expected,beforeTravel)==true and H.Packages.PlayerHasEquipped(expected,beforeTravel)==true then
                    confirmed(upgrade,key,true);return true -- No trip or item action for stale cached equipment.
                end
                local checked,checkedCatalog=H.buildFacts(beforeTravel)
                local stillNeeded=false
                for _,candidate in ipairs(checked.gearUpgrades or {})do
                    if candidate.slot==upgrade.slot and candidate.item==upgrade.item then stillNeeded=true end
                end
                local checkedEntry=checkedCatalog.equipment[upgrade.slot]
                if not stillNeeded or not checkedEntry or checkedEntry.part~=entry.part or checkedEntry.node~=entry.node
                    or checkedEntry.shop~=entry.shop or not checkedCatalog.verifyShop(checkedEntry,checkedEntry.shopName,beforeTravel)then return true end
                report.Phase="equipping";report.Activity="Equipping owned "..upgrade.item
                H.move(entry.part);H.near(entry.part)
                report.Activity="Confirming equipment state: "..upgrade.item
                local fresh=H.refresh()
                if H.Packages.PlayerHas(expected,fresh)==true and H.Packages.PlayerHasEquipped(expected,fresh)==true then
                    confirmed(upgrade,key,true);H.release();return true
                end
                local nextFacts,nextCatalog=H.buildFacts(fresh)
                local sameTarget=false
                for _,nextUpgrade in ipairs(nextFacts.gearUpgrades or {})do
                    if nextUpgrade.slot==upgrade.slot and nextUpgrade.item==upgrade.item then sameTarget=true end
                end
                local current=nextCatalog.equipment[upgrade.slot]
                if not sameTarget or not current or current.part~=entry.part or current.node~=entry.node
                    or current.shop~=entry.shop or not nextCatalog.verifyShop(current,current.shopName,fresh)then H.release();return true end
                local package={Category=upgrade.category,Type=current.package.Type,Amount=1}
                assert(H.Packages.PlayerHas(package,fresh)==true,"Owned upgrade is no longer verified")
                H.near(current.part);H.assertAtlasPaused()
                report.Activity="Equipping "..upgrade.item
                H.invoke(H.Events.ItemPackageEvent,"Equip",package)
                local receipt=assert(env.FullHiveUncertain,"Equipment receipt missing")
                report.Activity="Confirming equipped "..upgrade.item
                local after=H.refresh()
                assert(H.Packages.PlayerHas(package,after)==true and H.Packages.PlayerHasEquipped(package,after)==true,
                    "Equipment change unconfirmed; retain receipt without replay")
                assert(env.FullHiveUncertain==receipt,"Equipment receipt changed")
                receipt.Kind="equip-owned-upgrade"
                confirmed(upgrade,key,false)
                env.FullHiveUncertain=nil
                report.Actions+=1
                H.release();return true
            end
        end
        return false
    end
    function R.materials(s)
        local facts,catalog=H.buildFacts(s)
        H.materialFarm(s,P.plan(facts,catalog))
    end
    local function same(a,b)
        for _,k in ipairs({"kind","gear","item","amount","code","x","y","sourceId","packId","tickets","remainingUnits","orderCount","orderStartTime"}) do
            if a[k]~=b[k] then return false end
        end
        return true
    end
    local function shopEntry(a,c)
        if a.kind=="buy-gear" then return c.gear[a.gear] end
        if a.kind=="purchase-pack" then
            if a.packId=="custom-royal-jelly" then
                return c.customRoyalJelly and c.customRoyalJelly(a.amount)
            end
            for _,pack in ipairs((c.packs or {})[a.item] or {}) do
                if pack.amount==a.amount and pack.id==a.packId then return pack end
            end
        end
        if a.kind=="purchase-material" then return c.purchases[a.item] end
        if a.kind=="buy-hive-slot" then return c.hiveSlot end
        if a.kind=="buy-basic-egg" then return c.basicEgg end
    end
    local function destination(a,c,s)
        if a.kind=="buy-gear"or a.kind=="purchase-pack"or a.kind=="purchase-material"
            or a.kind=="buy-hive-slot"or a.kind=="buy-basic-egg"then
            local entry=shopEntry(a,c)
            local expected=vendor(a)
            if not expected or not entry or entry.shopName~=expected or not entry.part
                or not c.verifyShop(entry,expected,s,a.packId=="custom-royal-jelly")then return nil end
            local p=entry.package
            local item=a.kind=="buy-gear"and (P.gearAliases[a.gear]or a.gear)
                or a.kind=="buy-basic-egg"and "Basic"or a.item
            if a.kind=="buy-hive-slot"then
                if p.Category~="HiveSlot"or p.Type~="Hive Slot"then return nil end
            elseif p.Type~=item or a.kind~="buy-gear"and p.Category~="Eggs"then return nil end
            if p.Amount~=(a.amount or 1)then return nil end
            return entry.part,{shop=entry.shop,node=entry.node,category=p.Category,item=p.Type,amount=p.Amount,entry=entry}
        end
        if a.kind=="craft" or a.kind=="collect-craft" or a.kind=="speedup-blender" or a.kind=="cancel-craft" then return H.toyPart("Blender") end
        if a.kind=="acquire-material" then return (c.sources[a.item] or {}).part end
        return H.hiveFloor()
    end
    local function codeHas(s,code)
        for k,v in pairs(s.Codes or {}) do
            if type(v)=="string" and v:lower()==code:lower()
                or type(k)=="string" and k:lower()==code:lower() and v==true then return true end
        end
        return false
    end
    local function finishReceipt(before,s,receipt)
        assert(env.FullHiveUncertain==receipt,"Progression receipt changed; reconciliation required")
        env.FullHiveUncertain=nil
        H.jellyBatchSpent(s.Eggs.RoyalJelly or 0)
        report.Actions+=1
        report.LastProgressionAction={Kind=receipt.Kind,Item=receipt.Item,Amount=receipt.Amount,At=os.time()}
        return s
    end
    local function event(remote,args,proof,receipt)
        H.checkStop()
        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain,
            "Unresolved request before progression action")
        env.FullHiveUncertain=receipt
        env.FullHivePending=receipt
        local ok,err=pcall(function() remote:FireServer(table.unpack(args)) end)
        if env.FullHivePending==receipt then env.FullHivePending=nil end
        assert(ok,"Progression event uncertain; no retry: "..tostring(err))
        local deadline=os.clock()+12
        repeat
            task.wait(0.25)
            local fresh=H.refresh()
            if proof(fresh) then return finishReceipt(nil,fresh,receipt) end
        until os.clock()>=deadline
        error("Progression outcome uncertain; receipt retained; no retry",0)
    end
    local function purchase(a,c,s,decision,part,route)
        local entry=route.entry
        assert(entry and entry.package,"Verified shop package unavailable")
        local package=entry.package
        if package.Category=="Eggs" and a.packId~="custom-royal-jelly" then
            package=H.fixedShopPackage(package.Type,package.Amount,entry.shopName or entry.shop.Name)
        end
        assert(H.Packages.CanPurchase(package,s)==true and H.Packages.CanGive(package,s)==true,
            "Package can no longer be purchased")
        local reqs=H.Packages.PurchaseRequirements(package,s)
        assert(not reqs or H.Reqs.Check(s,reqs),"Purchase requirements changed")
        local reserve=H.Config.HoneyReserve
        if (a.kind=="buy-hive-slot"or a.kind=="buy-basic-egg")and H.honeyReserve then
            reserve=math.max(reserve,H.honeyReserve(s))
        end
        local funded,why=H.Funds.check(a,decision,H.Packages.GetCost(package,s),s,reserve)
        if not funded then return false,why end
        local beforeAmount=package.Category=="Eggs" and (s.Eggs[package.Type] or 0) or nil
        local beforeSlots=s.UnlockedCells
        local beforePurchased=((s.Totals or {}).Purchases or {}).HiveSlots or 0
        if package.Type~=route.item or package.Category~=route.category or package.Amount~=route.amount
            or entry.part~=part or entry.node~=route.node or entry.shop~=route.shop
            or not c.verifyShop(entry,vendor(a),s,a.packId=="custom-royal-jelly")then
            return false,"Shop or package changed before purchase"
        end
        H.near(part)
        local accepted=H.invoke(H.Events.ItemPackageEvent,"Purchase",package)
        local receipt=env.FullHiveUncertain
        if a.kind=="buy-hive-slot" and receipt then
            receipt.ResponseReceived=true
            receipt.Accepted=accepted==true
        end
        assert(accepted,"Progression purchase rejected; reconcile receipt before retry")
        local fresh=H.refresh()
        if a.kind=="buy-hive-slot" then
            assert(fresh.UnlockedCells==beforeSlots+1,"Hive slot purchase uncertain")
            assert((((fresh.Totals or {}).Purchases or {}).HiveSlots or 0)==beforePurchased+1,"Hive slot counter uncertain")
        elseif package.Category=="Eggs" then
            assert((fresh.Eggs[package.Type] or 0)-beforeAmount==package.Amount,"Purchased item delta uncertain")
            if package.Type=="Ticket"then
                local old=assert(receipt.TicketBefore,"Ticket purchase baseline missing")
                local bought=((((fresh.Totals or{}).Purchases or{}).Eggs or{}).Ticket or 0)
                assert(bought==old.Purchased+package.Amount,"Ticket purchase counter uncertain; no retry")
            end
        else
            assert(H.Packages.PlayerHas(package,fresh),"Gear ownership not confirmed")
            -- Verified gear PurchaseEffect equips the purchased item.
            assert(H.Packages.PlayerHasEquipped(package,fresh),"Gear equipment not confirmed")
        end
        receipt.Kind=a.kind;receipt.Item=package.Type;receipt.Amount=package.Amount or 1
        return finishReceipt(s,fresh,receipt)
    end
    local function craft(a,c,s)
        local definition=H.Recipes.Get(a.item)
        assert(definition and not P.bannedCraft[a.item],"Recipe is not permitted")
        local recipe=c.recipes[a.item]
        local requirements=P.craftingRequirements(definition.Requirements)
        assert(type(recipe)=="table" and requirements and (#requirements==0 or H.Reqs.Check(s,requirements)),"Recipe requirements changed")
        assert(not s.BlenderState,"Blender already has an order")
        assert(a.amount>0 and a.amount%1==0,"Invalid craft count")
        for _,v in ipairs(definition.Ingredients) do
            assert(v.Category=="Eggs" and (s.Eggs[v.Type] or 0)>=v.Amount*a.amount,"Craft ingredients changed")
        end
        local beforeIngredients={}
        for _,v in ipairs(definition.Ingredients) do beforeIngredients[v.Type]=s.Eggs[v.Type] or 0 end
        local result=H.invoke(H.Events.BlenderCommand,"PlaceOrder",{Recipe=a.item,Count=a.amount})
        local receipt=env.FullHiveUncertain
        assert(type(result)=="table" and result.Recipe==a.item and result.Count==a.amount,"Blender order uncertain")
        local fresh=H.refresh()
        assert(fresh.BlenderState and fresh.BlenderState.Recipe==a.item and fresh.BlenderState.Count==a.amount,
            "Blender order not confirmed by server stats")
        for _,v in ipairs(definition.Ingredients) do
            assert(beforeIngredients[v.Type]-(fresh.Eggs[v.Type] or 0)==v.Amount*a.amount,"Blender ingredient delta uncertain")
        end
        receipt.Kind="craft";receipt.Item=a.item;receipt.Amount=a.amount
        if H.rememberBlenderGoal then H.rememberBlenderGoal(a,fresh.BlenderState)end
        return finishReceipt(s,fresh,receipt)
    end
    local function collect(a,s)
        local current=s.BlenderState
        assert(current and current.Recipe==a.item and current.Count==a.amount,"Craft order changed")
        local beforeOutput=s.Eggs[a.item] or 0
        H.invoke(H.Events.BlenderCommand,"StopOrder")
        local receipt=env.FullHiveUncertain
        local fresh=H.refresh()
        assert(not fresh.BlenderState and (fresh.Eggs[a.item] or 0)-beforeOutput==a.amount,
            "Completed craft collection uncertain")
        receipt.Kind="collect-craft";receipt.Item=a.item;receipt.Amount=a.amount
        env.FullHiveBlenderGoal=nil
        return finishReceipt(s,fresh,receipt)
    end
    local function cancel(a,c,s,facts)
        local definition=H.Recipes.Get(a.item)
        local before,why=H.BlenderReceipt.captureCancel(s,a,definition,facts.craft and facts.craft.completedUnits)
        assert(before,why)
        H.invokeCancel(before)
        local receipt=env.FullHiveUncertain
        assert(receipt and receipt.BlenderBefore==before,"Blender cancellation baseline missing; reconciliation required")
        local fresh=H.refresh()
        local reconciled,reason,proof=H.BlenderReceipt.validateCancel(before,fresh)
        assert(reconciled,"Blender cancellation uncertain: "..tostring(reason))
        receipt.Kind="cancel-craft";receipt.Item=a.item;receipt.Amount=a.amount
        env.FullHiveBlenderGoal=nil
        report.LastBlenderCancellation={Item=a.item,Count=a.amount,Gear=a.gear,Completed=proof.Completed,Refunded=proof.Refunded}
        return finishReceipt(s,fresh,receipt)
    end
    local function speedup(a,s)
        assert(H.Config.UseBlenderTickets==true,"Blender ticket speedup is disabled")
        local before,why=H.BlenderReceipt.capture(s,a)
        assert(before,why)
        H.invokeSpeedup(before)
        local receipt=env.FullHiveUncertain
        local fresh=H.refresh()
        local reconciled,reason=H.BlenderReceipt.validate(before,fresh)
        assert(reconciled,"Blender speedup output not reconciled: "..tostring(reason))
        receipt.Kind="speedup-blender";receipt.Item=a.item;receipt.Amount=a.amount;receipt.Tickets=a.tickets
        env.FullHiveBlenderGoal=nil
        return finishReceipt(s,fresh,receipt)
    end
    local function hatch(a,s,facts)
        local empty=facts.emptyCell
        assert(empty and empty.verified and empty.x==a.x and empty.y==a.y,"Empty cell changed")
        assert(not (s.Honeycomb["x"..a.x] or {})["y"..a.y],"Hatch cell is already occupied")
        -- Stats/cache tables may change while InvokeServer yields. Capture all
        -- receipt baselines first and retain them with the uncertain request.
        local before,why=H.HatchReceipt.capture(s,a.x,a.y,a.item)
        assert(before,why)
        local remaining,accepted,comb=H.invokeHatch(before,a.x,a.y,a.item)
        local receipt=env.FullHiveUncertain
        receipt.HatchResponse={Remaining=remaining,Accepted=accepted,HasComb=type(comb)=="table"}
        local fresh=H.refresh()
        local reconciled,reason=H.HatchReceipt.validate(before,
            {remaining=remaining,accepted=accepted,comb=comb},fresh)
        assert(reconciled,"Hatch result uncertain: "..tostring(reason))
        receipt.Kind=a.kind;receipt.Item=a.item;receipt.Amount=1
        return finishReceipt(s,fresh,receipt)
    end
    function R.perform(decision,s,facts,catalog,replan)
        local action=decision.action
        if action.kind=="wait" then
            if decision.saveCraftingJelly then
                if (s.Eggs.StarJelly or 0)>0 then return false end
                return true,"Saving Royal Jelly for "..tostring(decision.gear)
            end
            if action.parallelHive==true then return false end
            if facts and facts.craft and not facts.craft.ready then
                return true,"Waiting for Blender: "..facts.craft.item.." ("..math.ceil(facts.craft.remainingSeconds).."s remaining)"
            end
            return true,action.reason or decision.reason
        end
        if action.kind=="hive" then return false end
        if H.Config.DryRun then return true,"dry-run:"..action.kind end
        if H.Config.AutoPurchase==false and (action.kind=="buy-gear" or action.kind=="buy-hive-slot"
            or action.kind=="buy-basic-egg" or action.kind=="purchase-pack" or action.kind=="purchase-material") then
            return true,"Purchases disabled; saving for "..tostring(decision.gear or action.item)
        end
        H.checkStop()
        local part,route=destination(action,catalog,s)
        if not part then return true,"Verified progression destination unavailable" end
        H.move(part);H.near(part)
        s=H.refresh()
        local fresh,f,c=replan(s)
        if not same(action,fresh.action) then H.release();return true,"Progression decision changed during travel" end
        local freshPart,freshRoute=destination(fresh.action,c,s)
        if freshPart~=part or route and (not freshRoute or route.shop~=freshRoute.shop or route.node~=freshRoute.node
            or route.item~=freshRoute.item or route.category~=freshRoute.category or route.amount~=freshRoute.amount)then
            H.release();return true,"Progression destination changed during travel"
        end
        assert(report.Actions<H.Config.MaxActions,"Action limit reached")
        H.near(freshPart)
        H.assertAtlasPaused()
        report.Phase="progression";report.Activity=action.kind..": "..tostring(fresh.gear or action.item or action.code or "hive growth")
        if action.kind=="redeem-code" then
            if codeHas(s,action.code) then return true end
            event(H.Events.PromoCodeEvent,{action.code},function(after) return codeHas(after,action.code) end,
                {Name="PromoCodeEvent",Kind="redeem-code",Item=action.code,Amount=1,Started=os.clock()})
        elseif action.kind=="craft" then craft(action,c,s)
        elseif action.kind=="collect-craft" then collect(action,s)
        elseif action.kind=="cancel-craft" then cancel(fresh.action,c,s,f)
        elseif action.kind=="speedup-blender" then speedup(action,s)
        elseif action.kind=="hatch-basic" or action.kind=="hatch-egg" then hatch(action,s,f)
        elseif action.kind=="acquire-material" then
            local source=c.sources[action.item]
            assert(source and source.kind=="nectar-vial","Unverified material claim interface")
            local duration=H.nectarSeconds(source.nectar)
            assert(duration and duration>=43200,"Nectar duration changed")
            local beforeVial=s.Eggs[action.item] or 0
            env.FullHiveLastNectarCondenserAt=H.OsTime()
            event(H.Events.NectarCondenser,{source.nectar},function(after)
                local left=H.nectarSeconds(source.nectar)
                return (after.Eggs[action.item] or 0)==beforeVial+1
                    and left and duration-left>=43199
            end,{Name="NectarCondenser",Kind="acquire-material",Item=action.item,Amount=1,Started=os.clock()})
        else
            local purchased,why=purchase(action,c,s,fresh,freshPart,freshRoute)
            if purchased==false then H.release();return true,why end
        end
        if (action.kind=="cancel-craft"or action.kind=="collect-craft")and not env.FullHivePending
            and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
            and not env.FullHiveStop and not report.PauseRequested then
            local after=H.refresh()
            local nextDecision,_,nextCatalog=replan(after)
            local nextAction=nextDecision.action
            if nextAction and(nextAction.kind=="craft"or nextAction.kind=="collect-craft"or nextAction.kind=="speedup-blender")
                and destination(nextAction,nextCatalog)==freshPart then
                H.near(freshPart)
                report.WorkLeaseHeld="Continuing Blender job"
                return true
            end
        end
        report.WorkLeaseHeld=nil
        H.release()
        return true
    end
    function R.step(s)
        if not H.Config.AutoProgression then return false end
        local d,f,c=read(s)
        if d.ssaFundedPriority then return false end
        if (d.action.kind=="wait"or d.action.kind=="hive")and H.collectDiamond and H.collectDiamond(s,d.gear)then return true end
        if d.action.kind=="wait"and H.collectCoconut and H.collectCoconut(s,d,f,c)then return true end
        if d.action.kind=="wait" and (d.saveCraftingJelly or
            type(d.action.reason)=="string" and d.action.reason:match("^saving%-")) and f.occupied and f.capacity
            and f.occupied<f.capacity and R.grow(s,f.capacity) then return true end
        return R.perform(d,s,f,c,read)
    end
    function R.hatchEvent(s,egg,bee,validate)
        local function replan(fresh)
            local f,c=H.buildFacts(fresh)
            local current=P.plan(f,c)
            if validate and not validate(fresh)then return {action={kind="wait"}},f,c end
            local empty=f.emptyCell
            local ready=not H.Config.AutoProgression or current.action.kind=="wait" or current.action.kind=="hive"
            if ready and empty and empty.verified and (fresh.Eggs[egg] or 0)>0 then
                for _,cell in ipairs(H.scan(fresh)) do
                    if cell.bee.Type==bee then return {action={kind="wait"}},f,c end
                end
                return {action={kind="hatch-egg",item=egg,x=empty.x,y=empty.y,amount=1}},f,c
            end
            return {action={kind="wait"}},f,c
        end
        local d,f,c=replan(s)
        if d.action.kind=="wait" then return false,nil,f.emptyCell~=nil end
        return R.perform(d,s,f,c,replan)
    end
    function R.grow(s,target)
        local function replan(fresh)
            local f,c=H.buildFacts(fresh)
            local current=P.plan(f,c)
            local rebuild=H.rebuildPriority and H.rebuildPriority(fresh)
            if current.action.kind=="buy-gear"and not rebuild then
                return {action={kind="wait",reason="gear-ready"}},f,c
            end
            local reserve=rebuild and H.Config.HoneyReserve or math.max(H.Config.HoneyReserve,current.reserveHoney or 0)
            if H.honeyReserve then reserve=math.max(reserve,H.honeyReserve(fresh))end
            local d={action=P.growth(f,c,target,reserve,rebuild and {}or current.reservedItems)}
            return d,f,c
        end
        local d,f,c=replan(s)
        if d.action.kind=="wait" or d.action.kind=="gate-ready" then return false end
        return R.perform(d,s,f,c,replan)
    end
    return R
end
