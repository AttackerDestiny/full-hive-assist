-- Serialized amulet/quest worker. All requests share the host's durable guards.
return function(H)
    local R={};local A,Q,env,report=H.AmuletPolicy,H.QuestPolicy,H.env,H.Report
    local RS,player=H.RS,H.player
    local Amulets=H.load(RS:WaitForChild("Amulets"))
    local Quests=H.load(RS:WaitForChild("Quests"))
    local BeeStats=H.load(RS:WaitForChild("BeeStats"))
    local BeeTypes=H.load(RS:WaitForChild("BeeTypes"))
    local Actives=H.load(RS:WaitForChild("PlayerActives"))
    local ToyUI=H.load(RS.Activatables:WaitForChild("Toys"))
    local Rewards=H.load(RS.Gui:WaitForChild("RewardsPopUp"))
    local state={Amulet="Inspecting amulets",Quest="Inspecting active quests",ReserveHoney=0}
    report.Background=state
    local function clone(t)
        local o={};for k,v in pairs(t or{})do o[k]=type(v)=="table"and clone(v)or v end;return o
    end
    local function key(v)
        if type(v)~="table"then return type(v)..":"..tostring(v)end
        local ks={};for k in pairs(v)do ks[#ks+1]=k end;table.sort(ks,function(a,b)return tostring(a)<tostring(b)end)
        local out={};for _,k in ipairs(ks)do out[#out+1]=key(k).."="..key(v[k])end
        return "{"..table.concat(out,";").."}"
    end
    local function fingerprint(a) return a and key({Type=a.Type,Mods=a.Mods})or"none"end
    local function pending()
        return env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain or env.AutoHiveUncertain
            or env.FullHiveStarRunning or env.AutoGiftedStarRunning
    end
    local function offers(s,serverOnly)
        local out,seen={},{}
        local function walk(v,depth)
            if type(v)~="table"or depth>4 then return end
            if type(v.Type)=="string"and type(v.Mods)=="table"then
                local g=Amulets.GetGroup(v.Type)
                if g=="Ant"or g=="King Beetle"or g=="Star"or g=="Moon"then
                    local k=fingerprint(v);if not seen[k]then seen[k]=true;out[#out+1]={group=g,package=v,key=k}end
                end
                return
            end
            for _,x in pairs(v)do walk(x,depth+1)end
        end
        walk(s.IncomingAmulets,0)
        -- Some native reward/reconnection popups have no IncomingAmulets entry.
        -- Match the exact captured package against the live title/description.
        if not serverOnly and H.Popup and H.values then
            local screen=player.PlayerGui:FindFirstChild("ScreenGui")
            local frame=screen and screen:FindFirstChild("RewardsPopUp")
            if frame and frame.Visible then
                local ok,values=pcall(H.values,Rewards.Show)
                local package=ok and H.Popup.read(frame,values,Amulets.ModsDescription,Amulets.GetGroup)
                if package then
                    local k=fingerprint(package)
                    if not seen[k]then walk(package,0)end
                    for _,offer in ipairs(out)do if offer.key==k then offer.popup=true end end
                end
            end
        end
        return out
    end
    local function hasOffer(s,k,serverOnly)for _,o in ipairs(offers(s,serverOnly))do if o.key==k then return true end end;return false end
    local function finish(receipt,s)
        assert(env.FullHiveUncertain==receipt,"Background receipt changed; reconcile before retry")
        env.FullHiveReconciledReceipts=env.FullHiveReconciledReceipts or{}
        env.FullHiveReconciledReceipts[tostring(receipt.Started)..":"..receipt.Name]={At=os.time(),Kind=receipt.Kind,Item=receipt.Item,NoReplay=true}
        if receipt.Kind=="quest-feed"and receipt.FeedBefore then
            report.LastQuestFeed={Before=clone(receipt.FeedBefore),AfterStock=s.Eggs[receipt.Item],At=os.time()}
            env.FullHiveReconciledReceipts[tostring(receipt.Started)..":"..receipt.Name].FeedBefore=clone(receipt.FeedBefore)
        end
        env.FullHiveUncertain=nil;report.Actions+=1
        report.LastBackgroundAction={Kind=receipt.Kind,Item=receipt.Item,Quest=receipt.Quest,At=os.time()}
        H.jellyBatchSpent(s.Eggs.RoyalJelly or 0)
    end
    local function event(remote,args,receipt,proof,onSent)
        H.checkStop();assert(not pending(),"Unresolved request before background action")
        assert(report.Actions<H.Config.MaxActions,"Action limit reached")
        receipt.Owner=player.UserId;receipt.Job=game.JobId;receipt.Started=os.clock();receipt.Name=remote.Name
        env.FullHiveUncertain=receipt;env.FullHivePending=receipt
        local ok,err=pcall(function()remote:FireServer(table.unpack(args))end)
        if env.FullHivePending==receipt then env.FullHivePending=nil end
        assert(ok,"Background request uncertain; no retry: "..tostring(err))
        if onSent then onSent()end
        local untilTime=os.clock()+12
        repeat
            task.wait(0.25);local fresh=H.refresh()
            if receipt.Item=="Supreme Star Amulet Generator"then
                -- Use only the verified No button for this exact optional
                -- 500B prompt. Never accept it or change a remote callback.
                for _,frame in ipairs(player.PlayerGui:QueryDescendants('Frame[Name = "QuestionBox"]'))do
                    local box=frame:FindFirstChild("Box");local text=box and box:FindFirstChild("TextBox")
                    local no=box and box:FindFirstChild("NoButton")
                    if frame.Visible and text and A.rejectDualPrompt(text.Text)and no then
                        for _,c in ipairs(getconnections(no.MouseButton1Click))do
                            if type(c.Function)=="function"then c.Function();break end
                        end
                    end
                end
            end
            if proof(fresh)then finish(receipt,fresh);return fresh end
        until os.clock()>untilTime
        error("Background outcome uncertain; receipt retained; no retry: "..receipt.Kind,0)
    end
    function R.offers(s)
        if pending()or H.Config.DryRun then return false end
        local incoming=offers(s)
        if #incoming==0 then return false end
        local o=incoming[1];local old=(s.Amulets or{})[o.group]
        local take,why=A.choose(o.group,old,o.package)
        state.Amulet=o.group..": "..tostring(why)
        if take==nil then return false end
        -- Passive King Beetle/Ant decisions do not acquire or move Atlas.
        local fresh=H.refresh();if pending()or not hasOffer(fresh,o.key)then return false end
        if fingerprint((fresh.Amulets or{})[o.group])~=fingerprint(old)then return false end
        local nowTake=A.choose(o.group,(fresh.Amulets or{})[o.group],o.package)
        if nowTake~=take then return false end
        local desc=Amulets.ModsDescription(o.package)
        local function closeThisOffer()
            local screen=player.PlayerGui:FindFirstChild("ScreenGui")
            local frame=screen and screen:FindFirstChild("RewardsPopUp")
            local body=frame and frame:FindFirstChild("AmuletFrame")
            local title=body and body:FindFirstChild("Title")
            local text=body and body:FindFirstChild("InfoNew")
            if frame and frame.Visible and body and body.Visible and title and text
                and title.Text==o.package.Type and text.Text==desc then
                pcall(Rewards.Close)
                if frame.Visible and title.Text==o.package.Type and text.Text==desc then frame.Visible=false end
            end
        end
        local remote=take and H.Events.ClientAcceptAmulet or H.Events.ClientRejectAmulet
        local expected=take and o.key or fingerprint(old)
        event(remote,take and{o.group,o.package.Type,desc}or{o.group,o.package.Type},
            {Kind=take and"replace-amulet"or"keep-amulet",Item=o.package.Type,Offer=clone(o.package),Before=clone(old)},
            function(after)return not hasOffer(after,o.key,true)and fingerprint((after.Amulets or{})[o.group])==expected end)
        closeThisOffer()
        state.Amulet=o.group..": "..(take and"replaced"or"kept current")
        return true
    end
    local function questFacts(s,requested,motherBear)
        local list={}
        for _,active in ipairs((s.Quests or{}).Active or{})do
            if motherBear or (requested or Q.rules)[active.Name]then
                local def=Quests:Get(active.Name)
                if def and (not motherBear or def.NPC=="Mother Bear") then
                    local tasks=Quests.ResolveTasks(def,s)
                    -- Omit the optional quest name: GetProgression must never
                    -- auto-send CompleteQuest during a read-only inspection.
                    local values=Quests:GetProgression(tasks,s,clone(active.StartValues))
                    local q={name=active.Name,key=key(active.StartValues),npc=def.NPC,active=true,tasks={}}
                    for i,t in ipairs(tasks)do
                        local v=values[i]
                        if v then q.tasks[#q.tasks+1]={index=i,type=t.Type,item=t.Item,toy=t.Toy,tag=t.Tag,level=t.Level,current=v[2],goal=v[3]}end
                    end
                    list[#list+1]=q
                end
            end
        end
        return list
    end
    local function questActions(s)
        local actions,res=Q.actions(questFacts(s))
        for _,a in ipairs(Q.motherFeeds(questFacts(s,nil,true)))do actions[#actions+1]=a end
        return actions,res
    end
    local function sparklesObjective(s)
        local rows={}
        for _,active in ipairs((s.Quests or{}).Active or{})do
            local ok,q=pcall(function()
                local def=Quests:Get(active.Name)
                if not def then return nil end
                local tasks=Quests.ResolveTasks(def,s)
                local values=Quests:GetProgression(tasks,s,clone(active.StartValues))
                local fact={name=active.Name,active=true,tasks={}}
                for i,t in ipairs(tasks)do
                    if t.Type=="Collect Tokens"and t.Tag=="Sparkles"then
                        local value=values[i]
                        fact.tasks[#fact.tasks+1]={type=t.Type,tag=t.Tag,index=i,
                            current=type(value)=="table"and value[2]or nil,
                            goal=type(value)=="table"and value[3]or nil}
                    end
                end
                return fact
            end)
            if ok and q and #q.tasks>0 then rows[#rows+1]=q end
        end
        return Q.sparklesTokenObjective(rows)
    end
    function R.fireflies(s)
        if H.Config.DryRun then return false end
        local objective=sparklesObjective(s)
        local owner=env.FullHiveFirefliesAssistOwner
        local ownsToggle=type(owner)=="table"and owner.Owner==player.UserId
            and owner.Place==game.PlaceId and owner.Job==game.JobId
        if owner~=nil and not ownsToggle then env.FullHiveFirefliesAssistOwner=nil end
        if not objective then
            if not ownsToggle then
                state.Fireflies="No incomplete Sparkles token task"
                return false
            end
            if pending()then state.Fireflies="Sparkles task finished · waiting to turn Farm Fireflies off";return false end
            local now=os.clock()
            if state.FirefliesAttemptAt and now-state.FirefliesAttemptAt<3 then return false end
            state.FirefliesAttemptAt=now
            local ok,before,enabled=pcall(H.setAtlasFireflies,false)
            if ok and enabled==false then
                env.FullHiveFirefliesAssistOwner=nil
                state.Fireflies="Sparkles task finished · Farm Fireflies OFF"
                return before==true
            end
            state.Fireflies="Sparkles task finished · could not turn Farm Fireflies off: "
                ..tostring(ok and "state not confirmed"or before)
            return false
        end
        state.Fireflies=objective.quest..": Sparkles "..objective.current.."/"..objective.goal
        if not H.Config.AutoQuestAssist then
            state.Fireflies=state.Fireflies.." · Quest Assist OFF"
            return false
        end
        if pending()then state.Fireflies=state.Fireflies.." · waiting for pending work";return false end
        local now=os.clock()
        if state.FirefliesAttemptAt and now-state.FirefliesAttemptAt<3 then return false end
        state.FirefliesAttemptAt=now
        if type(H.setAtlasFireflies)~="function"then
            state.Fireflies="Atlas Farm Fireflies control unavailable"
            return false
        end
        local ok,before,enabled=pcall(H.setAtlasFireflies,true)
        if not ok or enabled~=true then
            state.Fireflies="Could not enable Atlas Farm Fireflies: "..tostring(ok and "state not confirmed"or before)
            return false
        end
        if before~=true then
            env.FullHiveFirefliesAssistOwner={Owner=player.UserId,Place=game.PlaceId,Job=game.JobId,
                Quest=objective.quest,Index=objective.index,EnabledAt=os.time()}
            ownsToggle=true
        end
        state.Fireflies=objective.quest..": Farm Fireflies ON · "..objective.current.."/"..objective.goal
        return before~=true
    end
    function R.goldEggReserve(s)
        for _,action in ipairs(questActions(s)) do
            if action.item=="Gold" and action.mode=="own" then return 1 end
        end
        return 0
    end
    function R.hiveRetirements(s)
        local completed=(s.Quests or{}).Completed
        local _,capacity=H.scan(s)
        local retired,evidence=Q.hiveRetirements({},completed,capacity)
        if not retired.Ninja or not retired.Shy then
            retired,evidence=Q.hiveRetirements(questFacts(s,Q.hiveRules),completed,capacity)
        end
        if (H.Config or{}).Layout50==true and type(capacity)=="number"and capacity%1==0 and capacity>=45 and capacity<=50 then
            local questEvidence=evidence.Shy
            retired.Shy=true
            evidence.Shy={reason="stage-force-reduction",capacity=capacity,keptGifted=1,QuestEvidence=questEvidence}
        end
        report.QuestHiveRetirements={Retired=retired,Evidence=evidence}
        return retired
    end
    local function matchingQuest(s,a)
        for _,v in ipairs(questActions(s))do
            if v.quest==a.quest and v.questKey==a.questKey and v.index==a.index and v.mode==a.mode and v.item==a.item then return v end
        end
    end
    local function onField()
        local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart")
        local zones=workspace:FindFirstChild("FlowerZones")
        if not root or not zones then return false end
        local name=player:GetAttribute("CurrentZone")
        local zone=type(name)=="string"and zones:FindFirstChild(name)
        if not zone or not zone:IsA("BasePart")then return false end
        local pos=zone.CFrame:PointToObjectSpace(root.Position)
        return math.abs(pos.X)<=zone.Size.X/2 and math.abs(pos.Z)<=zone.Size.Z/2 and pos.Y>=0 and pos.Y<=12
    end
    local function toy(name,s)
        local t=workspace.Toys:FindFirstChild(name)
        local part=t and t:FindFirstChild("Platform")
        if not t or not part or not part:IsA("BasePart")or not t:FindFirstChild("ServerEffect")then return nil end
        local req=t:FindFirstChild("Requirements")
        if req and not H.Reqs.Check(s,H.load(req))then return nil end
        local _,_,disabled=ToyUI.ButtonText(player,t)
        if disabled then return nil end
        return t,part
    end
    local function canSpendHoney(s,cost)
        return s.Honey>=cost+H.honeyReserve(s)
    end
    local deferredStar
    local function generate(name,s,expected,quest)
        if name=="Moon Amulet Generator"and H.moonGearReady and not H.moonGearReady(s)then
            state.MoonAmulet="Waiting for owned Cobalt Guard, Crimson Guard, Diamond Mask and Petal Belt"
            return false
        end
        local star=name:match(" Star Amulet Generator$")~=nil
        local t,part=toy(name,s)
        if not t then
            if star then deferredStar=name;state.Amulet=name.." · Waiting for generator access"end
            return false
        end
        if H.Config.DryRun then return false end
        if expected and expected.category=="Honey" and not canSpendHoney(s,expected.amount)then return false end
        if star then
            local ok,reachable=pcall(H.starReachable,part)
            if not ok or reachable~=true then
                deferredStar=name
                state.Amulet=name.." · Waiting for a route to Star Hall"
                return false
            end
            deferredStar=nil
            if pending()or env.FullHiveStop or report.PauseRequested then return false end
        end
        H.move(part);H.near(part);s=H.refresh()
        if pending()or #offers(s)>0 then H.release();return false end
        local again,freshPart=toy(name,s)
        if again~=t or freshPart~=part then H.release();return false end
        if quest and not matchingQuest(s,quest)then H.release();return false end
        if name=="Moon Amulet Generator"and H.moonCharmGearReserve
            and H.moonCharmGearReserve(s)>0 then H.release();return false end
        if name=="Moon Amulet Generator"and H.moonGearReady and not H.moonGearReady(s)then H.release();return false end
        if expected then
            local category=t:FindFirstChild("CostCategory");local amount=t:FindFirstChild("CostAmount")
            if not category or not amount or category.Value~=expected.category or amount.Value~=expected.amount then H.release();return false end
            if expected.category=="Honey"then
                local disc=#(s.DiscGiftTypes or{})
                local target=A.starTarget(disc,(s.Amulets or{}).Star)
                if not target or target.name~=name or not canSpendHoney(s,expected.amount)
                    or(s.Transient or{}).GenerateSupremeDualPassive==true then H.release();return false end
                local req=t:FindFirstChild("GiftedReq");if not req or req.Value~=target.gifted then H.release();return false end
            else
                local typeValue=t:FindFirstChild("CostType")
                local _,res=questActions(s)
                if not typeValue or typeValue.Value~="MoonCharm"or(s.Eggs.MoonCharm or 0)<100+(quest and 0 or(res.MoonCharm or 0))then H.release();return false end
                if not quest and A.moonGood(A.read((s.Amulets or{}).Moon))then H.release();return false end
            end
        end
        local before=(((s.Totals or{}).ToyUses or{})[name]or 0)
        local amuletType=t:FindFirstChild("AmuletType")
        local expectedType=expected and amuletType and amuletType.Value
        if expected and type(expectedType)~="string"then H.release();return false end
        H.near(part);H.assertAtlasPaused()
        report.Phase="background";report.Activity="Using "..name
        event(H.Events.ToyEvent,{name},{Kind="use-toy",Item=name,Quest=quest and quest.quest,BeforeUses=before},
            function(after)return A.generated(before,(((after.Totals or{}).ToyUses or{})[name]or 0),expectedType,offers(after))end)
        H.release();return true
    end
    local feedQuest=H.QuestFeed({
        blocked=function()return pending()or env.FullHiveStop or report.PauseRequested or not H.Config.AutoQuestAssist or H.Config.DryRun end,
        available=function(s,a)return a.mother and H.questFoodAvailable(s,a.item)or(s.Eggs[a.item]or 0)end,
        move=H.move,near=H.near,hiveFloor=H.hiveFloor,refresh=H.refresh,match=matchingQuest,cells=H.scan,
        position=function()return assert(player.Character and player.Character:FindFirstChild("HumanoidRootPart")).Position end,
        hivePosition=function()return H.hiveFloor().Position end,
        paused=H.assertAtlasPaused,invoke=H.invokeFeed,receipt=function()return env.FullHiveUncertain end,
        proven=function(a,n,s)
            return Q.feedProgressProven(a,n,questFacts(s,a.mother and nil or{[a.quest]=true},a.mother), (s.Quests or{}).Completed)
        end,finish=finish,release=H.release})
    local activeNames={Stinger="Stinger",Enzymes="Enzymes",Oil="Oil",MagicBean="Magic Bean",FieldDice="Field Dice",CloudVial="Cloud Vial",Coconut="Coconut",RedExtract="Red Extract",BlueExtract="Blue Extract"}
    local function assistQuest(a,s)
        state.Quest=a.quest..": "..a.item.." ("..a.remaining.." remaining)"
        if H.Config.DryRun then return false end
        if a.mode=="toy"then
            return generate(a.item,s,a.item=="Moon Amulet Generator"and{category="Eggs",amount=100}or nil,a)
        elseif a.mode=="own"then
            if a.item=="Basic"then
                if(s.Eggs.Basic or 0)>0 then state.Quest=a.quest..": Basic Egg ready for donation";return false end
                if not H.Config.AutoPurchase then return false end
                local shop="EggDispenser"
                local found,pkg=pcall(H.fixedShopPackage,"Basic",1,shop)
                if not found then state.Quest="Basic Egg shop option unavailable; waiting";return false end
                local cost=H.Packages.GetCost(pkg,s)
                if not cost or cost.Category~="Honey"or not H.Packages.CanPurchase(pkg,s)
                    or not H.Packages.CanGive(pkg,s)
                    or not H.Funds.check({kind="purchase-material"},{reserveHoney=H.honeyReserve(s)},cost,s,H.Config.HoneyReserve)then return false end
                H.move(H.shopFloor(shop));H.near(H.shopFloor(shop));s=H.refresh()
                if not matchingQuest(s,a)or(s.Eggs.Basic or 0)>0 then H.release();return false end
                found,pkg=pcall(H.fixedShopPackage,"Basic",1,shop)
                if not found then state.Quest="Basic Egg shop option unavailable; waiting";H.release();return false end
                cost=H.Packages.GetCost(pkg,s)
                if not cost or cost.Category~="Honey"or not H.Packages.CanPurchase(pkg,s)
                    or not H.Packages.CanGive(pkg,s)
                    or not H.Funds.check({kind="purchase-material"},{reserveHoney=H.honeyReserve(s)},cost,s,H.Config.HoneyReserve)then H.release();return false end
                H.assertAtlasPaused();H.near(H.shopFloor(shop))
                local n=s.Eggs.Basic or 0;local accepted=H.invoke(H.Events.ItemPackageEvent,"Purchase",pkg);local receipt=env.FullHiveUncertain
                local fresh=H.refresh();assert(accepted and(fresh.Eggs.Basic or 0)==n+1,"Quest Basic Egg purchase uncertain; do not retry")
                receipt.Kind,receipt.Quest="quest-buy-basic-egg",a.quest
                finish(receipt,fresh);state.Quest=a.quest..": Basic Egg ready for donation";H.release();return true
            elseif a.item=="Gold"then
                if(s.Eggs.Gold or 0)>0 then state.Quest=a.quest..": Gold Egg ready for donation";return false end
            else return false end
            if not H.Config.AutoPurchase then return false end
            local found,pkg=pcall(H.fixedShopPackage,"Gold",1,"TicketShop")
            if not found then state.Quest="Gold Egg shop option unavailable; waiting";return false end
            if not H.Packages.CanPurchase(pkg,s)or not H.Packages.CanGive(pkg,s)then return false end
            if not H.Funds.check({kind="purchase-material"},{reserveHoney=H.honeyReserve(s)},H.Packages.GetCost(pkg,s),s,H.Config.HoneyReserve)then return false end
            H.move(H.shopFloor("TicketShop"));H.near(H.shopFloor("TicketShop"));s=H.refresh()
            if not matchingQuest(s,a)or(s.Eggs.Gold or 0)>0 then H.release();return false end
            found,pkg=pcall(H.fixedShopPackage,"Gold",1,"TicketShop")
            if not found then state.Quest="Gold Egg shop option unavailable; waiting";H.release();return false end
            if not H.Packages.CanPurchase(pkg,s)or not H.Packages.CanGive(pkg,s)then H.release();return false end
            if not H.Funds.check({kind="purchase-material"},{reserveHoney=H.honeyReserve(s)},H.Packages.GetCost(pkg,s),s,H.Config.HoneyReserve)then H.release();return false end
            H.assertAtlasPaused();H.near(H.shopFloor("TicketShop"))
            local n=s.Eggs.Gold or 0;local accepted=H.invoke(H.Events.ItemPackageEvent,"Purchase",pkg);local receipt=env.FullHiveUncertain
            local fresh=H.refresh();assert(accepted and(fresh.Eggs.Gold or 0)==n+1,"Quest Gold Egg purchase uncertain; do not retry")
            finish(receipt,fresh);H.release();return true
        elseif a.mode=="feed"then
            return feedQuest(a,s)
        end
        if(a.mode=="field"or a.mode=="coconut")and not onField()then return false end
        local name=activeNames[a.item];local active=name and Actives.Get(name)
        if not active or not active.Cost or active.Cost.Type~=a.item or active.Cost.Amount~=1 or not active:CanActivate()then return false end
        s=H.refresh();if not matchingQuest(s,a)or(s.Eggs[a.item]or 0)<1 or not active:CanActivate()then return false end
        if(a.mode=="field"or a.mode=="coconut")and not onField()then return false end
        local before=s.Eggs[a.item]or 0
        event(H.Events.PlayerActivesCommand,{{Name=name}},{Kind="quest-use-item",Item=a.item,Quest=a.quest,Before=before,Objective=a.index},
            function(after)return(after.Eggs[a.item]or 0)==before-1 end)
        return true
    end
    function R.inspect(s)
        local quests,res=questActions(s)
        local target,why=A.starTarget(type(s.DiscGiftTypes)=="table"and #s.DiscGiftTypes or nil,(s.Amulets or{}).Star)
        local current=A.read((s.Amulets or{}).Star)
        state.StarPollenTotal=A.starPollenTotal(current)
        state.StarMinimumTotal=target and target.minimumPollenTotal or(current and A.starMinimumTotals[current.rank]or 0)
        state.Amulet=target and("Target: "..target.name)or why
        state.Quest=quests[1]and(quests[1].quest..": "..quests[1].item)or"No requested active quest objectives"
        state.ReserveHoney=target and target.price or 0
        return target,quests,res
    end
    function R.consumables(s)
        if pending()or H.Config.DryRun then return false end
        if R.fireflies(s)then return true end
        if not H.Config.AutoQuestAssist then return false end
        for _,a in ipairs(questActions(s))do if Q.duringSaving(a)and assistQuest(a,s)then return true end end
        return false
    end
    function R.questGold(s)
        if pending() or H.Config.DryRun or not H.Config.AutoQuestAssist
            or not H.Config.AutoPurchase or (s.Eggs.Gold or 0)>0 then return false end
        for _,action in ipairs(questActions(s)) do
            if action.item=="Gold" and action.mode=="own" then return assistQuest(action,s) end
        end
        return false
    end
    function R.allowsHive(s,ownedItem)
        if H.Config.AutoAmulets==false then return true end
        local target=A.starTarget(type(s.DiscGiftTypes)=="table"and #s.DiscGiftTypes or nil,(s.Amulets or{}).Star)
        -- A deferred trip never consumes the reserved price. Only an item
        -- already in inventory may proceed while that generator is funded.
        return target==nil or not canSpendHoney(s,target.price)or (ownedItem==true and deferredStar==target.name)
    end
    local function treatMultiplier(s)
        local cells=H.scan(s)
        local multiplier=1
        for _,c in ipairs(cells) do
            if c.bee.Type=="Puppy" and table.find(c.bee.Traits or {},"Gifted") then multiplier+=0.20;break end
        end
        local moon=(s.Amulets or {}).Moon
        for _,mod in ipairs(moon and moon.Mods or {}) do
            if mod.Type=="TreatBondMultiplier" and type(mod.Value)=="number" then multiplier+=mod.Value end
        end
        return multiplier
    end
    local function levelTarget(s)
        local quests=questFacts(s,nil,true)
        if #quests==0 then return nil end
        local cells=H.scan(s)
        return Q.motherLevelTarget(quests,cells,BeeStats.LvlToTotalBond,function(name)
            local def=BeeTypes:Get(name)
            local likes=def and def.Tastes and def.Tastes.Treats and def.Tastes.Treats.Likes
            return likes and table.find(likes,"Treat") and 20 or 10
        end,treatMultiplier(s))
    end
    local function fullHiveLevelPlan(s)
        local cells,capacity=H.scan(s)
        return H.LevelPolicy.plan(s,cells,capacity,BeeStats.LvlToTotalBond(15),function(name)
            local def=BeeTypes:Get(name)
            local likes=def and def.Tastes and def.Tastes.Treats and def.Tastes.Treats.Likes
            return likes and table.find(likes,"Treat")and 20 or 10
        end,treatMultiplier(s),H.Config.HoneyReserve or 0)
    end
    function R.fullHiveLevel(s)
        local p=fullHiveLevelPlan(s)
        report.FullHiveLevel15={Active=p.active,Target=15,Complete=p.complete,Bees=p.bees and #p.bees,
            TreatsRequired=p.treats,TreatsOwned=p.owned,TreatsMissing=p.missing,HoneyRequired=p.cost,Honey=s.Honey,
            BondRemaining=p.bond,BondMultiplier=p.multiplier,BondBonusPercent=p.multiplier and(p.multiplier-1)*100,Error=p.error}
        if p.complete then
            if report.Phase=="hive-leveling" then
                report.Phase="waiting"
                report.Activity="Whole hive is level 15; continuing progression"
            end
            return false
        end
        if not p.active then return false end
        if p.error then return true,"Waiting for full-hive level 15 data: "..p.error end
        if pending()then return true,"Waiting for the pending request before full-hive leveling"end
        if H.Config.DryRun then return true,"Dry run: full-hive level 15"end
        if not p.affordable or p.missing>0 and not H.Config.AutoPurchase then
            return true,string.format("Saving honey for full hive level 15: %.2fB / %.2fB",(s.Honey or 0)/1e9,((p.cost or 0)+(H.Config.HoneyReserve or 0))/1e9)
        end
        if p.missing>0 then
            local floor=H.shopFloor("TreatShop");H.move(floor);s=H.refresh();p=fullHiveLevelPlan(s)
            if not p.active or p.complete or p.error or not p.affordable or p.missing<=0 then H.release();return true end
            local package=H.customShopPackage("Treat",p.missing,"TreatShop")
            local cost=H.Packages.GetCost(package,s)
            local requirements=H.Packages.PurchaseRequirements(package,s)
            if not cost or cost.Category~="Honey"or cost.Amount~=p.cost
                or H.Packages.CanPurchase(package,s)~=true or H.Packages.CanGive(package,s)~=true
                or requirements and H.Reqs.Check(s,requirements)~=true then
                H.release();return true,"Waiting for a verified whole-hive Treat purchase quote"
            end
            H.near(floor);H.checkStop();H.assertAtlasPaused()
            assert(report.Actions<H.Config.MaxActions,"Action limit reached")
            report.Phase="hive-leveling";report.Activity="Buying the whole-hive level 15 Treat deficit"
            local before={Kind="hive-level-purchase",Treats=p.owned,Amount=p.missing,Honey=s.Honey,Cost=p.cost,Target=15}
            local accepted=H.invokeLevelPurchase(before,package)
            local receipt=assert(env.FullHiveUncertain,"Treat purchase receipt missing")
            local fresh=H.refresh()
            assert(accepted==true and fresh.Eggs.Treat==before.Treats+before.Amount,"Full-hive Treat purchase unconfirmed; receipt retained")
            receipt.Kind="hive-level-purchase";receipt.Item="Treat";finish(receipt,fresh);H.release();return true
        end
        H.move(H.hiveFloor());s=H.refresh();p=fullHiveLevelPlan(s)
        if not p.active or p.complete or p.error or p.owned<p.treats then H.release();return true end
        local c=p.bees[1];H.near(H.hiveFloor());H.checkStop();H.assertAtlasPaused()
        report.Phase="hive-leveling";report.Activity="Feeding "..c.bee.Type.." to level 15 ("..#p.bees.." bees remaining)"
        assert(report.Actions<H.Config.MaxActions,"Action limit reached")
        local before=H.LevelPolicy.capture(s,H.scan(s),c,c.treats,BeeStats.LvlToTotalBond(15))
        local remaining,accepted,comb=H.invokeFeed(before,c.x,c.y,"Treat",c.treats,false)
        local receipt=assert(env.FullHiveUncertain,"Full-hive feed receipt missing")
        local fresh=H.refresh()
        assert(H.LevelPolicy.validate(before,remaining,accepted,comb,fresh),"Level 15 feed unconfirmed; receipt retained without retry")
        receipt.Kind="hive-level-feed";receipt.Item="Treat";finish(receipt,fresh)
        report.LastHiveLevel15={X=c.x,Y=c.y,Type=c.bee.Type,Treats=c.treats,Level=15}
        H.release();return true
    end
    local function viciousTarget(s)
        local quests=s.Quests
        local complete=type(quests)=="table" and Q.motherComplete(quests.Completed)
        return Q.viciousTarget(complete,H.scan(s),(s.Eggs or {}).Treat or 0,BeeStats.LvlToTotalBond(12),treatMultiplier(s))
    end
    function R.vicious(s)
        if pending() or env.FullHiveStop or report.PauseRequested or H.Config.DryRun or not H.Config.AutoQuestAssist then return false end
        local target,saving=viciousTarget(s)
        state.Vicious=target and (target.ready and "Vicious level 12 ready" or "Feeding Vicious to level 12 in one feed")
            or saving and ("Saving Treats/honey for Vicious level 12 ("..saving.held.." / "..saving.required.." Treats)")
            or "Waiting for Mother Bear completion, Vicious or owned Treats"
        if not target then
            if not saving or not H.Config.AutoPurchase then return false end
            local identity=clone(saving)
            local function quote(fresh)
                local current,short=viciousTarget(fresh)
                if current or not short or short.x~=identity.x or short.y~=identity.y
                    or short.bee.Birth~=identity.bee.Birth then return nil end
                local missing=short.required-short.held
                if missing<=0 then return nil end
                local ok,package=pcall(H.customShopPackage,"Treat",missing,"TreatShop")
                if not ok then return nil end
                local cost=H.Packages.GetCost(package,fresh)
                if not cost or cost.Category~="Honey"or type(cost.Amount)~="number"or cost.Amount<=0
                    or cost.Amount==math.huge or cost.Amount%1~=0
                    or H.Packages.CanPurchase(package,fresh)~=true or H.Packages.CanGive(package,fresh)~=true then return nil end
                local requirements=H.Packages.PurchaseRequirements(package,fresh)
                if requirements and H.Reqs.Check(fresh,requirements)~=true then return nil end
                local star=H.Config.AutoAmulets and A.starTarget(#(fresh.DiscGiftTypes or{}),(fresh.Amulets or{}).Star)
                local reserve=H.honeyReserve(fresh)+(star and star.price or 0)
                if type(fresh.Honey)~="number"or fresh.Honey<cost.Amount+reserve then return nil end
                return package,cost,short
            end
            if not quote(s)then return false end
            local floor=H.shopFloor("TreatShop");H.move(floor);s=H.refresh()
            local package,cost,short=quote(s)
            if pending()or not package then H.release();return false end
            H.near(floor);H.checkStop();H.assertAtlasPaused()
            assert(report.Actions<H.Config.MaxActions,"Action limit reached")
            local before={Kind="vicious-treat-purchase",Treats=short.held,Amount=package.Amount,Honey=s.Honey,Cost=cost.Amount,
                X=short.x,Y=short.y,Birth=short.bee.Birth,Required=short.required,Cells=clone(H.scan(s))}
            report.Phase="background";report.Activity="Buying "..package.Amount.." missing Treats for Vicious level 12"
            local accepted=H.invokeLevelPurchase(before,package)
            local receipt=assert(env.FullHiveUncertain,"Vicious Treat purchase receipt missing")
            local fresh=H.refresh()
            assert(accepted==true and fresh.Eggs.Treat==before.Treats+before.Amount,
                "Vicious Treat purchase unconfirmed; receipt retained without retry")
            local bee=(fresh.Honeycomb["x"..before.X]or{})["y"..before.Y]
            assert(bee and bee.Type=="Vicious"and bee.Birth==before.Birth,
                "Vicious changed during Treat purchase; receipt retained")
            receipt.Kind="vicious-treat-purchase";receipt.Item="Treat";finish(receipt,fresh);H.release();return true
        end
        target=clone(target) -- identity must survive refresh/travel cache updates
        -- Every action uses a fresh server snapshot, including after travel.
        H.checkStop();s=H.refresh();local current=viciousTarget(s)
        if not current or current.x~=target.x or current.y~=target.y or current.bee.Birth~=target.bee.Birth then return false end
        if current.ready then
            H.checkStop()
            if H.enabled and not H.enabled("coconutcrab") then
                state.CoconutCrab="Disabled by Feather"
                return false
            end
            local ok,why,enabled=H.crabSwitch("Auto Kill Coconut Crab",true,true)
            state.CoconutCrab=enabled==true and "Enabled" or (why or "Unavailable")
            if ok then state.Vicious="Vicious level 12 reached; Atlas Coconut Crab enabled" end
            return false
        end
        local floor=H.hiveFloor();H.move(floor);s=H.refresh();current=viciousTarget(s)
        if not current or current.ready or current.x~=target.x or current.y~=target.y
            or current.bee.Birth~=target.bee.Birth then H.release();return false end
        local before={Kind="vicious-feed",Treats=s.Eggs.Treat,Cells=clone(H.scan(s)),
            X=current.x,Y=current.y,Amount=current.amount}
        local oldBee=clone(current.bee)
        H.near(floor);H.assertAtlasPaused();H.checkStop()
        report.Phase="background";report.Activity="Feeding Vicious Bee to level 12 in one feed"
        local remaining,ok=H.invokeFeed(before,current.x,current.y,"Treat",current.amount,false)
        local receipt=env.FullHiveUncertain;local fresh=H.refresh()
        assert(ok and remaining==before.Treats-before.Amount and type(fresh.Eggs.Treat)=="number"and fresh.Eggs.Treat>=remaining,
            "Vicious feeding uncertain; receipt retained; no retry")
        for _,c in ipairs(before.Cells) do
            local b=(fresh.Honeycomb["x"..c.x] or {})["y"..c.y]
            assert(b and b.Birth==c.bee.Birth and b.Type==c.bee.Type and key(b.Traits or {})==key(c.bee.Traits or {}),
                "Hive changed during Vicious feeding; receipt retained; no retry")
        end
        local after=(fresh.Honeycomb["x"..current.x] or {})["y"..current.y]
        assert(after and type(after.Bond)=="number" and after.Bond>oldBee.Bond and type(after.Lvl)=="number" and after.Lvl>=12,
            "Vicious level 12 unconfirmed; receipt retained; no retry")
        receipt.Kind="vicious-feed";finish(receipt,fresh);H.release();return true
    end
    function R.level(s,allowBuy)
        if pending() or H.Config.DryRun or not H.Config.AutoQuestAssist then return false end
        local goal,bee=levelTarget(s)
        if not bee then return false end
        local function recheck(fresh)
            local current,c=levelTarget(fresh)
            if current and current.quest==goal.quest and current.questKey==goal.questKey and current.index==goal.index
                and c.x==bee.x and c.y==bee.y and c.bee.Birth==bee.bee.Birth and c.bee.Type==bee.bee.Type then return c end
        end
        local owned=s.Eggs.Treat or 0
        state.Quest=goal.quest.." | Level "..goal.level.." | "..bee.treats.." Treats"
        if owned<bee.treats then
            if not allowBuy or not H.Config.AutoPurchase then return false end
            local function quote(fresh,c)
                local missing=c.treats-(fresh.Eggs.Treat or 0)
                if missing<=0 or not H.levelHoneyAllowed(fresh) then return nil end
                local package=H.customShopPackage("Treat",missing,"TreatShop")
                local cost=H.Packages.GetCost(package,fresh)
                if not cost or cost.Category~="Honey" or type(cost.Amount)~="number" or cost.Amount<=0
                    or not H.Packages.CanPurchase(package,fresh) or not H.Packages.CanGive(package,fresh) then return nil end
                local requirements=H.Packages.PurchaseRequirements(package,fresh)
                if requirements and not H.Reqs.Check(fresh,requirements) then return nil end
                local star=H.Config.AutoAmulets and A.starTarget(#(fresh.DiscGiftTypes or {}),(fresh.Amulets or {}).Star)
                local reserve=H.honeyReserve(fresh)+(star and star.price or 0)
                if fresh.Honey<cost.Amount+reserve then return nil end
                return package
            end
            if not quote(s,bee) then return false end
            local floor=H.shopFloor("TreatShop")
            H.move(floor);s=H.refresh()
            local c=recheck(s)
            local package=c and quote(s,c)
            if not package then H.release();return false end
            owned=s.Eggs.Treat or 0
            H.near(floor);H.assertAtlasPaused()
            local ok=H.invoke(H.Events.ItemPackageEvent,"Purchase",package)
            local receipt=env.FullHiveUncertain
            s=H.refresh()
            assert(ok and s.Eggs.Treat==owned+package.Amount,"Quest Treat purchase uncertain; no retry")
            receipt.Kind,receipt.Quest="quest-buy-treats",goal.quest
            finish(receipt,s);H.release();return true
        end
        local floor=H.hiveFloor()
        H.move(floor);s=H.refresh()
        local c=recheck(s)
        owned=s.Eggs.Treat or 0
        if not c or owned<c.treats then H.release();return false end
        H.near(floor);H.assertAtlasPaused()
        local remaining,ok=H.invoke(H.Events.ConstructHiveCellFromEgg,c.x,c.y,"Treat",c.treats,false)
        local receipt=env.FullHiveUncertain
        local fresh=H.refresh()
        local after=(fresh.Honeycomb["x"..c.x] or {})["y"..c.y]
        assert(ok and remaining==owned-c.treats and fresh.Eggs.Treat==remaining and after and after.Birth==c.bee.Birth
            and after.Type==c.bee.Type and after.Lvl>=goal.level,"Quest level feeding uncertain; no retry")
        receipt.Kind,receipt.Quest="quest-level-bee",goal.quest
        finish(receipt,fresh);H.release();return true
    end
    function R.step(s)
        if pending()then return false end
        local target,quests,res=R.inspect(s)
        local gearMoonReserve=H.moonCharmGearReserve and H.moonCharmGearReserve(s)or 0
        state.MoonCharmGearReserve=gearMoonReserve
        if gearMoonReserve>0 then state.MoonAmulet="Reserved for "..tostring((report.Progression or{}).Gear or "current gear")end
        if H.Config.DryRun then return false end
        -- Item uses need no honey or movement. Saving must not starve an
        -- active objective while Atlas is already farming in a valid field.
        if R.consumables(s)then return true end
        if H.Config.AutoQuestAssist then
            for _,a in ipairs(quests)do if a.mother and assistQuest(a,s)then return true end end
        end
        if H.Config.AutoAmulets then
            if target then
                state.Amulet="Saving for "..target.name
                if target.minimumPollenTotal>0 then
                    state.Amulet..=string.format(" (%.0f%% / %.0f%% pollen)",state.StarPollenTotal*100,target.minimumPollenTotal*100)
                end
                if canSpendHoney(s,target.price) then
                    deferredStar=nil
                    if generate(target.name,s,{category="Honey",amount=target.price})then return true end
                end
            else
                -- Reserve active Hive Minded Bias food before Moon generation.
                for _,a in ipairs(quests)do if not a.mother and a.mode=="feed"and H.Config.AutoQuestAssist and assistQuest(a,s)then return true end end
            end
            if gearMoonReserve<=0 and not A.moonGood(A.read((s.Amulets or{}).Moon))and(s.Eggs.MoonCharm or 0)>=100+(res.MoonCharm or 0)then
                if generate("Moon Amulet Generator",s,{category="Eggs",amount=100})then return true end
            end
            if target then
                -- A passive savings check must not release the rolling worker's
                -- lease. Its completion/funding wait/stop paths own that release.
                if not env.FullHiveRollTask and not env.FullHiveBasicLock then H.release() end
                return false
            end
        end
        if H.Config.AutoQuestAssist then
            -- Basic Egg acquisition is deliberately the final quest action:
            -- gear/amulet priorities above retain their Honey before it buys.
            for _,a in ipairs(quests)do
                if not a.mother and(a.mode~="own"or a.item=="Basic")and assistQuest(a,s)then return true end
            end
        end
        return false
    end
    return R
end
