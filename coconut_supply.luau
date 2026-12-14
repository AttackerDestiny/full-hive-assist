-- Serialized Coconut Canister sprout farming using the supplied Atlas routines.
local M={}
function M.crabBlocks(user,health,finished,hunter,knownPlayer)
    if finished==true or type(health)=="number"and health<=0 then return false end
    if knownPlayer==true and type(hunter)=="number"and hunter>0 and hunter~=user then return false end
    return true -- Own or unverified ownership remains blocking.
end
local function count(t,k)
    local n=t and t[k]
    if type(n)~="number"or n<0 or n%1~=0 or n==math.huge then return nil end
    return n
end
function M.evaluate(inventory,spec)
    if type(spec)~="table"or spec.eligible~=true then return nil,"Canister is not eligible"end
    local held={}
    for _,k in ipairs({"TropicalDrink","Coconut","Oil","Enzymes","MagicBean"})do
        held[k]=type(inventory)=="table"and inventory[k]==nil and 0 or count(inventory,k)
        if held[k]==nil then return nil,"Inventory unavailable: "..k end
    end
    local recipe=spec.recipe
    if type(recipe)~="table"or recipe.yield~=1 or type(recipe.ingredients)~="table"
        or recipe.ingredients.Coconut~=10 or recipe.ingredients.Oil~=2 or recipe.ingredients.Enzymes~=2 then
        return nil,"Tropical Drink recipe unavailable"
    end
    for k in pairs(recipe.ingredients)do
        if k~="Coconut"and k~="Oil"and k~="Enzymes"then return nil,"Tropical Drink recipe changed"end
    end
    local neededTropical=count(spec,"TropicalDrink")
    local neededCoconut=count(spec,"Coconut")
    if not neededTropical or not neededCoconut then return nil,"Canister cost unavailable"end
    local craftable=math.min(math.floor(held.Coconut/10),math.floor(held.Oil/2),math.floor(held.Enzymes/2))
    local result={held=held,craftable=craftable,potential=held.TropicalDrink+craftable,
        tropicalMissing=math.max(0,neededTropical-held.TropicalDrink),
        coconutMissing=math.max(0,neededCoconut-held.Coconut)}
    if spec.excessTropicalOrder==true then return result,"Yielding to resize excess Tropical Drink order at Blender"end
    if result.tropicalMissing==0 and result.coconutMissing==0 then return result,"Supplies complete"end
    if result.potential<100 then return result,"Waiting for 100 held or craftable Tropical Drinks"end
    -- Let the existing bounded Blender job free storage; never raise the500 cap.
    if held.Coconut>=500 and result.tropicalMissing>0 and craftable>0 then
        return result,"Coconut storage full; yielding to Tropical Drink crafting"
    end
    result.ready=true
    return result
end
function M.new(H)
    local R={}
    local function status(phase,why,need)
        H.report.CoconutSupply={phase=phase,reason=why,need=need,field="Coconut Field",walkSpeed=90,
            priority="Tropical Drink > Coconut",at=H.clock()}
        if phase=="breaking"or phase=="collecting"then
            H.report.Phase="coconut-supplies";H.report.Activity=why
        end
    end
    local function fresh()
        local s=H.refresh()
        local spec=H.spec(s)
        local need,why=M.evaluate(s.Eggs,spec)
        if H.disabled()or H.pending()then return nil,"Paused or unresolved work"end
        if not need or not need.ready then return nil,why,need end
        if H.allowed(s)~=true then return nil,"Coconut Crab alive or field requirements unverified",need end
        return need,nil,nil,s
    end
    function R.step()
        if H.disabled()or H.pending()then return false end
        local need,why,waiting=fresh()
        if not need then status("waiting",why,waiting);return false end
        local sprout=H.sprout()
        if not sprout and (not H.day()or need.held.MagicBean<1)then
            status("waiting",not H.day()and "Waiting for daytime"or "Waiting for a Magic Bean",need)
            return false
        end
        -- Resolve tracker/collector before taking Atlas's lease or spending.
        local ready,reason=H.prepare()
        if ready~=true then status("waiting",reason or "Atlas farming bridge unavailable",need);return false end
        local restoreSpeed
        H.report.CoconutSupplyRunning=true
        local ok,err=xpcall(function()
            H.acquire();H.move();H.land()
            need,why=fresh()
            if not need then status("waiting",why);return end
            restoreSpeed=H.speed(90)
            local started=H.clock()
            local lootIdleSince
            local nextFresh=0
            local hadSprout=false
            while H.clock()-started<300 do
                H.check()
                if H.disabled()then status("waiting","Paused");break end
                if H.clock()>=nextFresh then
                    need,why=fresh();nextFresh=H.clock()+1
                    if not need then status("waiting",why);break end
                end
                sprout=H.sprout()
                local readyToken=H.token(need)
                if sprout then
                    hadSprout=true;lootIdleSince=nil
                    status("breaking","Breaking Coconut Field sprout",need)
                elseif hadSprout then
                    if readyToken then lootIdleSince=nil else lootIdleSince=lootIdleSince or H.clock()end
                    if lootIdleSince and H.clock()-lootIdleSince>=0.6 then
                        hadSprout=false;lootIdleSince=nil
                        status("planting","Needed loot clear; preparing next sprout",need)
                        H.wait(0.1);continue
                    end
                    status("collecting","Collecting Tropical Drink, then Coconut",need)
                else
                    if not H.day()then status("waiting","Waiting for daytime",need);break end
                    need,why=fresh()
                    if not need or need.held.MagicBean<1 or not H.day()then
                        status("waiting",why or(not H.day()and "Waiting for daytime"or "Magic Bean not ready"),need);break
                    end
                    if not H.canPlant()then status("waiting","Waiting for native sprout cooldown",need);H.wait(0.1);continue end
                    if not H.day()then status("waiting","Waiting for daytime",need);break end
                    -- One durable receipt per native PlayerActivesCommand. Never replay uncertainty.
                    local receipt={Kind="coconut-sprout",Owner=H.owner,Job=H.job,Before=need.held.MagicBean,
                        State="pending",At=H.clock()}
                    H.env.FullHiveCoconutPlantReceipt=receipt
                    H.env.FullHivePending=receipt;H.env.FullHiveUncertain=receipt
                    local fired,fireError=pcall(H.plant)
                    if H.env.FullHivePending==receipt then H.env.FullHivePending=nil end
                    assert(fired,"Sprout planting uncertain: "..tostring(fireError))
                    local verified=false
                    for _=1,40 do
                        H.wait(0.25);H.check()
                        local after=H.refresh()
                        if count(after.Eggs,"MagicBean")==receipt.Before-1 then
                            assert(H.env.FullHiveUncertain==receipt,"Sprout receipt changed")
                            receipt.State="verified";receipt.After=after.Eggs.MagicBean
                            H.env.FullHiveUncertain=nil;verified=true;break
                        end
                    end
                    assert(verified,"Sprout planting unconfirmed; receipt retained without retry")
                    -- A consumed bean without a visible sprout must not cause another planting.
                    for _=1,20 do H.wait(0.1);H.check();sprout=H.sprout();if sprout then break end end
                    if not sprout then status("waiting","Bean consumed; sprout not visible");break end
                    hadSprout=true
                end
                H.walk(90)
                local token=readyToken
                if token then H.collect(token)elseif sprout then H.farm()end
                H.wait(0.1)
            end
        end,function(e)return e end)
        H.report.CoconutSupplyRunning=false
        local restored,restoreError=true,nil
        if restoreSpeed then restored,restoreError=pcall(restoreSpeed)end
        local released,releaseError=pcall(H.release)
        if not restored then error(restoreError,0)end
        if not released then error(releaseError,0)end
        if not ok then error(err,0)end
        return true
    end
    return R
end
return M
