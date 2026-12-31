-- Exercise the real adapter with fake WindUI elements and screen layers.
return function(adapter)
    local passed=0
    local function check(ok,message) assert(ok,message); passed+=1 end
    local function signal()
        local event={}
        function event:Connect(fn) self.callback=fn;local c={};function c:Disconnect()self.disconnected=true end;self.connection=c;return c end
        function event:Fire(...) self.callback(...) end
        return event
    end
    local function instance()
        local item={Enabled=true,Destroying=signal(),Activated=signal(),attributes={}}
        function item:Destroy() self.destroyed=true end
        function item:SetAttribute(key,value) self.attributes[key]=value end
        return item
    end
    local registered,disconnects={},0
    local function element(tab,kind,config)
        local row={config=config,updates=0}
        function row:SetTitle(value) self.title=value; self.updates+=1 end
        function row:SetDesc(value) self.desc=value; self.updates+=1 end
        function row:Lock() self.locked=true end
        registered[tab.."/"..kind.."/"..config.Title]=row
        return row
    end
    local uiAccess=true
    local window={UIElements={Main={}}}
    function window:Tab(config)
        assert(uiAccess,"UI callback lost protected-layer access")
        return {
            Paragraph=function(_,args) return element(config.Title,"Paragraph",args) end,
            Button=function(_,args) return element(config.Title,"Button",args) end,
            Toggle=function(_,args) return element(config.Title,"Toggle",args) end,
            Slider=function(_,args) return element(config.Title,"Slider",args) end,
            Dropdown=function(_,args) return element(config.Title,"Dropdown",args) end,
            Select=function()window.selected=config.Title end,
        }
    end
    function window:CreateTopbarButton(name,icon,callback)self.unloadButton={name=name,icon=icon,callback=callback}end
    function window:DisableTopbarButtons(names) self.disabled=names end
    local wind={ScreenGui=instance(),NotificationGui=instance(),DropdownGui=instance(),TooltipGui=instance(),
        Creator={DisconnectAll=function() disconnects+=1 end}}
    function wind:CreateWindow(config) self.config=config; return window end
    function wind:SetParent(parent) self.parent=parent end
    local fail=false
    local lastStage
    local make=assert(loadstring("return function(loadFeatherWindUI,Instance,UDim2,Vector2,Color3,workspace,setthreadidentity,Enum)\n"..adapter.."\nend"))()
    local UI=make(function(stage) if fail then error("unavailable") end; lastStage=stage; return wind end,
        {new=instance},{fromOffset=function(...) return {...} end,fromScale=function(...) return {...} end},
        {new=function(...) return {...} end},{fromRGB=function(...) return {...} end},{},function(identity)uiAccess=identity==8 end,{UserInputType={Touch="Touch",MouseButton1="MouseButton1",MouseMovement="MouseMovement"}})
    do
        local now,draws,cleanups,queued=0,0,0,nil
        local notify
        local visible,changed,finished=true,false,false
        local function enqueue(delay,fn)
            assert(not queued,"Duplicate render scheduled")
            queued={at=now+delay,fn=fn}
        end
        local function flush()
            local item=assert(queued)
            queued=nil;now=item.at;item.fn()
        end
        local tickUI,close=UI.watchStatus({
            clock=function()return now end,delay=enqueue,defer=function(fn)enqueue(0,fn)end,
            subscribe=function(fn)notify=fn;return function()cleanups+=1 end end,
            alive=function()return true end,visible=function()return visible end,
            changed=function()return changed end,finished=function()return finished end,
            draw=function()draws+=1;changed=false;if draws==2 then notify()end;return finished end,
        })
        check(draws==0 and queued.at==0,"Initial UI read is deferred without polling delay")
        flush()
        for i=1,100 do tickUI()end
        check(draws==1 and not queued,"Unchanged status performs no further projection")
        now=2
        for i=1,100 do notify()end
        check(draws==1 and queued.at==2,"Idle notifications defer once without running a projection")
        flush()
        check(draws==2 and queued.at==2.25,"Change during render is retained and rate-limited")
        flush()
        visible=false;tickUI();notify();tickUI()
        check(draws==3 and not queued,"Hidden windows skip repeated reads")
        visible=true;tickUI();flush()
        check(draws==4,"Reopening refreshes the latest snapshot")
        changed=true;tickUI();flush()
        check(draws==5,"Direct activity changes refresh the window")
        finished=true;tickUI();flush();close();notify()
        check(draws==6 and cleanups==1 and not queued and not tickUI(),"Completion unsubscribes exactly once")
        local stats={Honey=1200,Eggs={RoyalJelly=1234,Ticket=32,BlueExtract=11}}
        local _,_,metrics=UI.inventorySummary(stats,{RoyalJelly=7,Slots=32},"Owned only")
        check(metrics:find("1,200 honey",1,true)and metrics:find("1,234 jelly",1,true)and metrics:find("32 tickets",1,true),"Overview uses current cached resources")
        local report={Gear="Diamond Mask",Honey=100,Status={gearHoney=1300,
            materials={{item="BlueExtract",actual=5,queued=2,required=20,deficit=13}}}}
        local target,requirements=UI.describeGear(report,false,stats)
        check(target==requirements and target:find("100 needed",1,true)and target:find("7 needed",1,true)
            and report.Status.materials[1].actual==5,"Fresh inventory updates deficits without changing planner facts")
    end
    local parent,overlay,button=instance(),instance(),instance()
    local types={Basic={ID=1},Cool={ID=2},Music={ID=3}}
    check(UI.giftedDiscoveryCount({DiscGiftTypes={1,"Basic",2,"Music"}},types)==3,"Discovery deduplicates names and IDs")
    check(UI.giftedDiscoveryCount({DiscGiftTypes={[1]=true,Cool=true,["3"]=true,Unknown=true}},types)==3,"Discovery accepts ID/name boolean maps")
    check(UI.giftedDiscoveryCount({DiscGiftTypes={Cool=false,Unknown=true}},types)==0,"False and unknown types are excluded")
    check(UI.giftedDiscoveryCount({DiscGiftTypes={},Honeycomb={Basic={Gifted=true}}},types)==0,"Current hive does not replace discovery history")
    check(UI.giftedDiscoveryCount({},types)==nil,"Missing discovery data is not shown as zero")
    local stop,view,tickets,restarts,unloads=0,0,true,0,0
    local routeData={currentStage=2,currentGear="Mondo Belt Bag",hiveStage="early",occupied=25,capacity=25,honey=100,
        stages={{index=2,gate=0,complete=false,gear={
            {id="Mondo Belt Bag",current=true,items={{item="Oil",actual=1,required=3}},honey=1000,hiveReady=true},
            {id="Beekeeper's Boots",owned=true,items={},honey=2000,hiveReady=true}}}}}
    local mounted=assert(UI.mount(parent,overlay,"test",{
        unload=function()unloads+=1 end,
        viewHive=function() view+=1 end,assistEnabled=function() return false end,
        setAssistEnabled=function(enabled) stop+=enabled and -1 or 1 end,
        ticketsEnabled=function() return tickets end,setTickets=function(v) tickets=v end,
        materialFarmEnabled=function() return false end,setMaterialFarm=function(v) registered.materialFarm=v end,
        tweenSpeed=function() return 6 end,setTweenSpeed=function(v) registered.speed=v end,
        movementMode=function()return"Walk"end,setMovementMode=function(v)registered.movement=v end,
        routeSnapshot=function()uiAccess=false;return routeData end,reexecute=function()restarts+=1 end,
    }))
    check(window.selected=="Overview","Mount explicitly selects visible Overview content")
    check(window.unloadButton.icon=="x","Top-right unload button uses X icon")
    window.unloadButton.callback();check(unloads==1 and stop==0,"X dispatches unload without toggling pause")
    local ticketRow=registered["Controls/Toggle/Blender tickets"]
    registered["Stats/Button/Progression route"].config.Callback()
    check(window.selected=="Route","Stats button opens a scrolling WindUI route tab")
    check(registered["Route/Paragraph/Progression route"].desc:find("Current gear stage: 2",1,true),"Route identifies current gear stage")
    check(registered["Route/Paragraph/Mondo Belt Bag"].title=="→ Mondo Belt Bag","Current gear is highlighted")
    check(registered["Route/Paragraph/Mondo Belt Bag"].desc:find("Oil  1 / 3  (2 needed)",1,true),"Route shows actual and required materials")
    check(registered["Route/Paragraph/Beekeeper's Boots"].desc:find("Owned / superseded",1,true),"Owned route gear remains visible")
    routeData.honey=200
    registered["Route/Button/Refresh route"].config.Callback()
    check(registered["Route/Paragraph/Mondo Belt Bag"].desc:find("Honey  200 / 1,000",1,true),"Refresh rereads cached route data")
    registered["Route/Button/Back to Stats"].config.Callback()
    check(window.selected=="Stats","Route can return to Stats")
    registered["Controls/Button/Re-execute script"].config.Callback()
    check(restarts==1 and stop==0,"Reload button dispatches only the safe restart callback")
    check(not registered["Controls/Slider/Tween speed"] and not registered["Controls/Dropdown/Movement mode"],"Visible UI cannot reenable removed movement hacks")
    local stopRow=registered["Controls/Toggle/Assist enabled"]
    local farmRow=registered["Controls/Toggle/Super Material Farm"]
    check(farmRow and farmRow.config.Value==false,"Material farm defaults off")
    farmRow.config.Callback(true)
    check(registered.materialFarm==true,"Material farm toggle dispatches")
    check(stopRow.config.Value==false,"Preserves the initial paused state")
    check(wind.config.Title=="Feather" and wind.config.Icon=="feather" and not wind.config.OpenButton.Enabled,"Uses the Feather WindUI window")
    check(wind.parent==parent and lastStage.destroyed and ticketRow.config.Value,"Parents only the owned layers and preserves the existing setting")
    UI.visibility(overlay,mounted.syncVisibility,button)
    check(wind.ScreenGui.Enabled and overlay.Enabled and button.attributes.FeatherVisible,"Starts visible")
    button.Activated:Fire()
    check(not overlay.Enabled and not wind.ScreenGui.Enabled and not wind.DropdownGui.Enabled and not button.attributes.FeatherVisible,"Hides all content, leaving the button alive")
    button.Activated:Fire()
    check(overlay.Enabled and wind.ScreenGui.Enabled and wind.DropdownGui.Enabled,"Restores the window")
    registered["Overview/Button/View hive"].config.Callback()
    mounted.showWindow(false)
    button.Activated:Fire()
    button.Activated:Fire()
    check(view==1 and overlay.Enabled and not wind.ScreenGui.Enabled,"Hiding and restoring preserves the open hive view")
    mounted.showWindow(true)
    check(wind.ScreenGui.Enabled and stop==0 and tickets,"Returning from the hive restores only the window")
    ticketRow.config.Callback(false)
    stopRow.config.Callback(false)
    check(not tickets and stop==1,"Existing controls still dispatch their callbacks")
    local state={phase="WAITING",activity="Farming",metrics="41 slots",progress="No rolls",gear="Tacky Planter",background="Amulets",giftedTypes=12}
    state.nextSlot=UI.describeSlot(41,152902986)
    state.jellyGoal=UI.describeJelly({Stage="mid",Reason="fixed-targets",Mode="gifted",HasTarget=true,
        Item="StarJelly",MissingFailsafes={"Cool","Frosty"}})
    state.gearTarget=UI.describeGear({Gear="Diamond Mask",Honey=3000000000,Status={
        gearHoney=5000000000,gearMaterialsKnown=true,materials={
            {item="BlueExtract",actual=19,required=250,queued=200,deficit=31},
            {item="DiamondEgg",actual=5,required=5,queued=0,deficit=0},
        },
    }})
    state.materialFarm=UI.describeMaterialFarm({enabled=true,active=true,currentField="Sunflower Field",item="SunflowerSeed",held=2,remaining=1,gear="Basic Boots"})
    mounted.render(state)
    check(registered["Progression/Paragraph/Super Material Farm"].desc:find("Sunflower Field",1,true)and registered["Progression/Paragraph/Super Material Farm"].desc:find("Sunflower Seed",1,true),"Progression shows the confirmed field and active crafting fruit")
    check(state.materialFarm:find("Inventory: 2",1,true)and state.materialFarm:find("Still needed: 1",1,true),"Material status shows owned and missing fruit amounts")
    local pending=UI.describeMaterialFarm({enabled=true,active=false,currentField="Bamboo Field",targetField="Sunflower Field",item="SunflowerSeed",error="Waiting for Atlas"})
    check(pending:find("Fruit: None",1,true)and pending:find("Switch target: Sunflower Field",1,true),"Unconfirmed switches never claim the fruit is being farmed")
    check(UI.describeMaterialFarm({active=true,currentField="Pine Tree Forest",item="Blueberry"},false):find("OFF",1,true),"Disabled toggle is shown immediately even with a previous active snapshot")
    check(UI.describeMaterialFarm({enabled=true,active=true,item="Blueberry"},true,true):find("Paused",1,true),"Paused assist does not claim active material farming")
    check(registered["Stats/Paragraph/Different Gifted type"].desc=="12 discovered gifted bee types","Stats tab shows discovered gifted count")
    check(registered["Overview/Paragraph/Hive"].desc:find("Slot 42 · 152,902,986 honey",1,true)~=nil,
        "Shows the next slot and exact quoted honey price")
    check(UI.describeSlot(50,152902986)=="Hive capacity · Maximum reached","Hides obsolete quotes when the hive is full")
    check(registered["Overview/Paragraph/Jelly rolling"].desc=="Mid | Looking for gifted failsafe bees (Star Jelly)\nGifted failsafes missing: Cool, Frosty",
        "Shows the current roll objective and missing gifted failsafes")
    local funding=UI.describeJelly({Stage="late",HasTarget=true,Reason="convert-flexible"},
        {EggBudget=2,Target=100e9,Missing=54e9,PrerequisitesMissing={"Cool"}})
    check(funding:find("2 Star Eggs",1,true)and funding:find("54.00B remaining",1,true)
        and funding:find("Cool",1,true)and not funding:find("Upgrading",1,true),"Star funding replaces stale upgrade text without hiding missing gifts")
    check(UI.describeJelly({Stage="early",HasTarget=false})=="Early | No eligible roll target",
        "Waiting does not claim that an eligible roll exists")
    local service={Stage="early",HasTarget=true,Reason="fixed-targets",Item="RoyalJelly",Mode="off",
        WaitingOwned=true,QuotaInventoryOnly=true}
    local waiting=UI.describeJelly(service)
    check(waiting:find("Waiting for owned Royal Jelly",1,true) and waiting:find("35 bees",1,true)
        and waiting:find("Porcelain Port-O-Hive equipped",1,true) and not waiting:find("Rolling",1,true),
        "Empty Service quota shows the actual refill gate")
    service.Reason="Replacing normal Basic Bee"
    check(UI.describeJelly(service):find("Normal Basic first",1,true),"Waiting keeps the Basic objective visible")
    service.QuotaInventoryOnly=false
    check(not UI.describeJelly(service):find("35 bees",1,true),"Starter mode has no quota refill promise")
    service.Item="StarJelly"
    check(UI.describeJelly(service):find("One Star Jelly",1,true),"Empty Royal Jelly does not block a permitted starter Star Jelly")
    service.WaitingOwned=false;service.Item="RoyalJelly";service.Reason="fixed-targets"
    check(UI.describeJelly(service):find("Rolling one at a time",1,true),"Resume the normal single roll status with stock")
    local overviewGear=registered["Overview/Paragraph/Gear target"]
    check(overviewGear.desc=="Diamond Mask\nHoney  3,000,000,000 / 5,000,000,000  (2,000,000,000 needed)"
        .."\nBlue Extract  19 / 250  (+200 crafting)  (31 needed)\nDiamond Egg  5 / 5",
        "Overview shows the actual balance, required honey, and material progress")
    check(UI.describeGear({Gear="Bubble Wand",Honey=0,Status={gearHoney=3500000,gearMaterialsKnown=true}})
        =="Bubble Wand\nHoney  0 / 3,500,000  (3,500,000 needed)\nNo materials required",
        "An empty material list is distinct from unavailable requirements")
    check(UI.describeGear({Gear="Beekeeper's Boots",DeferredGear="Beekeeper's Mask"})
        :find("Deferred: Beekeeper's Mask",1,true)~=nil,
        "Overview explains why the selected gear differs from the ordered target")
    local status=registered["Overview/Paragraph/Starting"]
    local queueText=UI.describeGear({Gear="Canister",GearQueues={A={{id="Canister"},{id="Vacuum"}},B={{id="Mask"}}},MaterialFarmGear="Mask"})
    check(queueText:find("Queues · 2 honey / 1 material",1,true),"Overview summarizes queue counts without long gear lists")
    check(queueText:find("Material prep: Mask",1,true),"Queue status identifies the independent farming target")
    local requirements=UI.describeGear({Gear="Silver Soakers",Honey=13000000,Status={gearHoney=22222222,gearMaterialsKnown=true},GearQueues={A={},B={}}},true)
    check(requirements=="Silver Soakers\nHoney  13,000,000 / 22,222,222  (9,222,222 needed)\nNo materials required","Gear and Blender requirements include exact honey deficit without duplicate queues")
    local full=UI.describeQueues({Gear="Canister",GearQueues={A={{id="Canister"}},B={{id="Candy Planter"}}},DeferredMaterialReasons={["Candy Planter"]={SoftWax=3,MagicBean=2}}})
    check(full:find("Canister · active",1,true)and full:find("Soft Wax ×3",1,true)and full:find("Magic Bean ×2",1,true),"Progression shows full queues with exact deferred reasons")
    check(UI.describeGear({AllMaterialDeferred=true}):find("waiting for drops",1,true),"Empty active preparation is not labeled as completed gear")
    local funded=UI.describeGear({Gear="Canister",GearQueues={A={},B={}},DiscoveryPreparation=true,SSAFundedPriority=true})
    check(funded:find("SSA discovery first",1,true)and not funded:find("Preparing combined",1,true),"Funded gear UI no longer says to prepare combined materials")
    local locked=UI.describeQueues({GearQueues={A={},B={}},DeferredRequirementGear={["Silver Soakers"]="Earn 10 Hotshot Badges"}})
    check(locked:find("LOCKED · NOT QUEUED",1,true)and locked:find("Earn 10 Hotshot Badges",1,true),"Locked gear is explained separately from active queues")
    local recipes=UI.describeQueues({GearQueues={A={{id="Porcelain Dipper"}},B={{id="Boots",recipeBlocks={Oil="Earn 3 Ability Badges"}}}}})
    check(recipes:find("Crafting blocked: Oil: Earn 3 Ability Badges",1,true),"Queue exposes actual recipe lock instead of only a material drop wait")
    check(status.title=="WAITING" and status.desc=="Farming","Shows live report values")
    check(not stopRow.locked,"Pause does not disable the resume control")
    stopRow.config.Callback(true)
    check(stop==0,"Toggle can resume the assist")
    state.finished=true
    mounted.render(state)
    check(not stopRow.locked and not ticketRow.locked,"Finished status keeps controls interactive")
    overlay.Destroying:Fire()
    check(wind.ScreenGui.destroyed and wind.TooltipGui.destroyed and disconnects==1,"Disposes only this WindUI instance")
    fail=true
    local unavailable,reason=UI.mount(parent,instance(),"test",{})
    check(not unavailable and string.find(reason,"unavailable",1,true),"Load failures return control to native fallback")
    local babyText=UI.describeJelly({Stage='final',HasTarget=true,Reason='layout50-surplus',TargetType='Baby',BabyGoal=3,GiftedTadpole=1,DiamondNeeded=true,Item='RoyalJelly'})
    check(babyText:find('Replacing a surplus Baby for a gifted Diamond',1,true),'Support release names its Diamond objective')
    check(babyText:find('Baby Love: 3 Baby + 1 gifted Tadpole',1,true),'Support quota status reflects gifted Tadpole credit')
    local coconutText=UI.describeMaterialFarm({currentField="Pine Tree Forest"},true,false,
        {phase="breaking",reason="Breaking Coconut Field sprout",need={held={TropicalDrink=75},craftable=25}})
    check(coconutText:find("Atlas field: Pine Tree Forest",1,true)and coconutText:find("Coconut Field · 90 walk speed",1,true),"Coconut job displays its actual task separately from unchanged Atlas main field")
    check(coconutText:find("75 held + 25 craftable",1,true),"Displays exact Tropical Drink admission stock")
    do
        local now=0
        local gui={AbsoluteSize={X=300,Y=200},Destroying=signal()}
        local b={InputBegan=signal(),Position={X={Scale=0,Offset=150},Y={Scale=0,Offset=40}},AbsoluteSize={X=52,Y=52},AnchorPoint={X=0.5,Y=0}}
        local input={InputChanged=signal(),InputEnded=signal()}
        local canTap=UI.dragToggle(b,gui,input,function()return now end)
        local touch={UserInputType="Touch",Position={X=150,Y=40}}
        b.InputBegan:Fire(touch)
        touch.Position={X=152,Y=41};input.InputChanged:Fire(touch)
        check(canTap(),"Small finger jitter remains a tap")
        input.InputChanged:Fire({UserInputType="Touch",Position={X=300,Y=200}})
        check(canTap(),"Another finger cannot drag the icon")
        touch.Position={X=999,Y=999};input.InputChanged:Fire(touch)
        check(b.Position[1]==274 and b.Position[2]==148,"Touch drag clamps icon inside safe-area bounds")
        check(not canTap(),"Dragging cannot activate visibility")
        input.InputEnded:Fire(touch);check(not canTap(),"Release click after drag is suppressed")
        now=1;check(canTap(),"Tap works again after drag ends")
        b.Position={X={Scale=0,Offset=150},Y={Scale=0,Offset=40}}
        local mouse={UserInputType="MouseButton1",Position={X=150,Y=40}}
        b.InputBegan:Fire(mouse)
        input.InputChanged:Fire({UserInputType="MouseMovement",Position={X=-999,Y=-999}})
        check(b.Position[1]==26 and b.Position[2]==0,"Mouse drag clamps to top-left bounds")
        gui.Destroying:Fire()
        check(input.InputChanged.connection.disconnected and input.InputEnded.connection.disconnected and b.InputBegan.connection.disconnected,"Unload disconnects all drag listeners")
    end
    local demandText=UI.describeMaterialFarm({targetField="Strawberry Field",currentField="Pine Tree Forest",item="Strawberry",
        demands={{item="RedExtract",remaining=20,required=1000,missing=700}}},true,true)
    check(demandText:find("Selected field: Strawberry Field",1,true)and demandText:find("Red Extract: 20 still needed",1,true),"Paused material status retains explicit field and material intent")
    check(demandText:find("Strawberry: 1,000 required / 700 still needed",1,true),"Material status displays exact recipe input and deficit")
    return {passed=passed}
end

