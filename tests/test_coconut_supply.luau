return function(M,runtime)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local recipe={yield=1,ingredients={Coconut=10,Oil=2,Enzymes=2}}
    local spec={eligible=true,TropicalDrink=150,Coconut=250,recipe=recipe}
    local stock={TropicalDrink=75,Coconut=250,Oil=50,Enzymes=50,MagicBean=1}
    local need=M.evaluate(stock,spec)
    check(need.ready and need.potential==100 and need.craftable==25,"75held plus25fully craftable opens the job")
    for _,key in ipairs({"Coconut","Oil","Enzymes"})do
        local t=table.clone(stock);t[key]-=1
        local n=M.evaluate(t,spec)
        check(not n.ready and n.potential==99,"Each actual ingredient is required: "..key)
    end
    local n=M.evaluate({TropicalDrink=99,Coconut=0,Oil=500,Enzymes=500},spec)
    check(not n.ready and n.potential==99,"No counting future Coconut or queued output")
    n=M.evaluate({TropicalDrink=100,Coconut=0,MagicBean=1},spec)
    check(n.ready,"100held qualifies without crafting ingredients")
    check(not M.evaluate(stock,{eligible=false}),"Ineligible Canister cannot start")
    check(not M.evaluate(stock,{eligible=true,recipe=recipe}),"Unknown cost cannot start")
    check(not M.evaluate(stock,{eligible=true,TropicalDrink=150,Coconut=250,recipe={yield=1,ingredients={Coconut=10,Oil=2,Enzymes=2,RoyalJelly=1}}}),"Changed native recipe fails closed")
    for _,bad in ipairs({-1,0.5,math.huge,"150"})do
        local t=table.clone(stock);t.TropicalDrink=bad
        check(not M.evaluate(t,spec),"Malformed stock rejected")
    end
    n=M.evaluate({TropicalDrink=150,Coconut=250},spec)
    check(not n.ready and n.tropicalMissing==0 and n.coconutMissing==0,"Actual supply completion stops farming")
    n=M.evaluate({TropicalDrink=100,Coconut=500,Oil=100,Enzymes=100},spec)
    check(not n.ready and n.craftable==50,"500storage yields to existing50drink Blender job")
    local function fixture(options)
        options=options or{}
        local clock=0;local env={};local report={};local calls={acquire=0,release=0,plant=0,speed=0,restore=0,farm=0,collect=0}
        local inv={TropicalDrink=100,Coconut=200,Oil=0,Enzymes=0,MagicBean=options.multi and 4 or 2}
        local present=options.existing==true
        local moved=false;local plantChecked=false
        local H={env=env,report=report,owner=1,job="test",clock=function()return clock end,
            wait=function(dt)clock+=dt or 0.1 end,check=function()end,
            refresh=function()return {Eggs=inv}end,spec=function()return spec end,
            disabled=function()return options.disabled==true end,pending=function()return env.FullHivePending or env.FullHiveUncertain or options.pending end,
            allowed=function()return not options.crab and not(options.lockAfterMove and moved)end,
            day=function()return not options.night and not(options.nightAtPlant and plantChecked)end,sprout=function()return present and {}end,
            prepare=function()return not options.noBridge,"Tracker unavailable"end,
            acquire=function()calls.acquire+=1 end,release=function()calls.release+=1 end,
            move=function()moved=true end,land=function()end,
            speed=function(speed)check(speed==nil,"No WalkSpeed override requested");calls.speed+=1;return function()calls.restore+=1 end end,
            walk=function()end,canPlant=function()plantChecked=true;return not options.cannotPlant end,
            plant=function()calls.plant+=1;if options.fireError then error("dispatch failure")end;if not options.uncertain then inv.MagicBean-=1;present=true end end,
            token=function()return options.token and {}end,
            collect=function()calls.collect+=1;inv.TropicalDrink=150;inv.Coconut=250 end,
            farm=function()check(report.CoconutSupplyRunning==true,"Background field changes suspended during serialized supply job");calls.farm+=1;if options.sentinel then error(options.sentinel)end;if options.farmError then error("collector failure")end;if options.multi then inv.TropicalDrink+=20;inv.Coconut+=20;present=false else inv.TropicalDrink=150;inv.Coconut=250 end end}
        return M.new(H),calls,env,report,inv
    end
    for _,options in ipairs({{crab=true},{night=true},{disabled=true},{pending=true},{noBridge=true}})do
        local w,c=fixture(options)
        check(not w.step()and c.acquire==0 and c.plant==0,"Blocked job cannot move or spend")
    end
    local w,c,e,r=fixture()
    check(w.step(),"Daytime supply job runs")
    check(c.plant==1 and c.farm>0,"Exactly one native bean request then break sprout")
    check(c.release==1 and c.restore==1,"Movement/speed/Atlas cleaned up")
    check(r.CoconutSupplyRunning==false,"Supply ownership ends after cleanup")
    check(e.FullHiveCoconutPlantReceipt.State=="verified"and not e.FullHiveUncertain and not e.FullHivePending,"Verified one-bean delta closes only its receipt")
    check(r.CoconutSupply.reason=="Supplies complete","Stops on actual Canister supplies")
    w,c=fixture({existing=true,night=true,token=true})
    check(w.step()and c.plant==0 and c.collect>0,"Existing sprout loot can be collected at night without planting")
    w,c=fixture({lockAfterMove=true})
    check(w.step()and c.plant==0 and c.speed==0 and c.release==1,"Recheck crab/access after travel")
    w,c=fixture({nightAtPlant=true})
    check(w.step()and c.plant==0 and c.release==1 and c.restore==1,"Daylight is rechecked after fresh stats and native activation check, before spending")
    for _,options in ipairs({{uncertain=true},{fireError=true}})do
        w,c,e=fixture(options)
        check(not pcall(w.step),"Unknown bean outcome blocks")
        check(c.plant==1 and e.FullHiveUncertain and not e.FullHivePending,"Uncertain receipt preserved without replay")
        check(c.release==1 and c.restore==1,"Unknown outcome restores speed/Atlas")
        check(not w.step()and c.plant==1,"Subsequent step cannot retry uncertainty")
    end
    w,c=fixture({existing=true,farmError=true})
    check(not pcall(w.step)and c.release==1 and c.restore==1,"Collector failure always cleans up")
    local sentinel={}
    w,c=fixture({existing=true,sentinel=sentinel})
    local ok,err=pcall(w.step)
    check(not ok and err==sentinel and c.release==1 and c.restore==1,"Character recovery sentinel survives cleanup without conversion to text")
    check(runtime:find('return false\n            end\n            if not route.gate',1,true)~=nil,"Coconut never uses main-field setter")
    check(not M.crabBlocks(1,192951,false,2,true),"Verified other-player Crab does not block local cooldown")
    check(M.crabBlocks(1,192951,false,1,true),"Own living Crab blocks")
    check(M.crabBlocks(1,192951,false,nil,false),"Unknown owner remains blocked")
    check(not M.crabBlocks(1,0,false,1,true),"Dead model does not block")
    check(not M.crabBlocks(1,192951,true,1,true),"Finished model does not block")
    w,c,e,r=fixture({multi=true})
    check(w.step()and c.plant==3 and c.farm==3,"Three consecutive sprouts run in one serialized lease until supplies complete")
    check(c.acquire==1 and c.release==1 and c.restore==1,"No repeated Atlas/movement handoff between sprouts")
    local excess=table.clone(spec);excess.excessTropicalOrder=true;local resize,why=M.evaluate(stock,excess)
    check(not resize.ready and why=="Yielding to resize excess Tropical Drink order at Blender","Sprout worker yields to physical Blender resizing")
    return {passed=passed}
end
