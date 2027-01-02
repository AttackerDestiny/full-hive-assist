-- Bundled by build_full_hive.ps1 after Policy and StarEggSource.
local SCRIPT_VERSION = "1.8.407"
local ATLAS_FEATURE_MANAGEMENT=false -- Temporary human override; preferences remain saved.
local env = (type(getgenv) == "function" and getgenv()) or _G
local compile = loadstring or load
if not table.pack then
    function table.pack(...) return {n = select("#", ...), ...} end
end
if not table.unpack then
    if unpack then
        table.unpack = unpack
    else
        local function unpackCompat(t, first, last)
            first, last = first or 1, last or #t
            if first > last then return end
            return t[first], unpackCompat(t, first + 1, last)
        end
        table.unpack = unpackCompat
    end
end
local function descendants(root, className)
    local ok, result = pcall(function() return root:QueryDescendants(className) end)
    if ok and type(result) == "table" then return result end
    local out, queue = {}, {root}
    while #queue > 0 do
        local node = table.remove(queue, 1)
        for _, child in ipairs(node:GetChildren()) do
            if not className or child:IsA(className) then out[#out + 1] = child end
            queue[#queue + 1] = child
        end
    end
    return out
end
local function atlasValues(callback)
    local reader=(type(debug)=="table" and debug.getupvalues) or getupvalues
    return atlasCallbackValues(reader,callback)
end
local function atlasWindow(root)
    for _,window in ipairs(descendants(root,"Frame")) do
        if window.Name=="Window" and window:FindFirstChild("TabButtons") then return window end
    end
end
local atlasTabRegistryCache
local function atlasTabs(root)
    local window=atlasWindow(root)
    local tabs=window and window:FindFirstChild("TabButtons")
    local buttons=tabs and tabs:FindFirstChild("ScrollingFrame")
    local roots,seen={},{}
    for _,button in ipairs(buttons and buttons:GetChildren() or {}) do
        if button:IsA("TextButton") then
            for _,connection in ipairs(getconnections(button.MouseButton1Click)) do
                if type(connection.Function)=="function" then
                    for _,value in pairs(atlasValues(connection.Function)) do
                        if typeof(value)=="Instance" and value:IsA("ScrollingFrame") and not seen[value] then
                            seen[value]=true;roots[#roots+1]=value
                        end
                    end
                end
            end
        end
    end
    -- Atlas detaches inactive tab canvases. Its native uiParts registry owns
    -- those exact canvases even while Home is selected; no tab clicks are needed.
    if window and type(filtergc)=="function"then
        local parts=atlasTabRegistryCache
        local function belongs(t)
            if type(t)~="table"then return false end
            for _,v in pairs(t)do
                if typeof(v)=="Instance"and v:IsA("ScrollingFrame")and v.Name=="Tab"and v.Parent==window then return true end
            end
            return false
        end
        if not belongs(parts)then
            parts=nil
            for _,t in ipairs(filtergc("table",{Keys={"Home","Combat","Config","slider"}},false))do
                if belongs(t)then assert(not parts or parts==t,"Ambiguous native Atlas tab registry");parts=t end
            end
            atlasTabRegistryCache=parts
        end
        for _,v in pairs(parts or{})do
            if typeof(v)=="Instance"and v:IsA("ScrollingFrame")and v.Name=="Tab"and not seen[v]then
                seen[v]=true;roots[#roots+1]=v
            end
        end
    end
    return roots
end
local function findText(root, text)
    local ok, result = pcall(function()
        return root:QueryDescendants('TextLabel[Text = "' .. text .. '"]')
    end)
    if ok and type(result) == "table" and #result>0 then return result end
    local out = {}
    for _, label in ipairs(descendants(root, "TextLabel")) do
        if label.Text == text then out[#out + 1] = label end
    end
    if #out==0 and text=="Stop Everything" and type(getconnections)=="function" then
        for _,tab in ipairs(atlasTabs(root)) do
            for _,label in ipairs(descendants(tab,"TextLabel")) do
                if label.Text==text then out[#out+1]=label end
            end
        end
    end
    return out
end
-- Atlas callbacks/executor resumes may run with a lower thread identity.
-- Scope protected UI access and restore the caller even if a callback changes it.
local function atlasAccess(callback,...)
    local getIdentity=getthreadidentity or getidentity
    local setIdentity=setthreadidentity or setidentity
    if type(getIdentity)~="function" or type(setIdentity)~="function" then return callback(...) end
    local got,previous=pcall(getIdentity)
    assert(got and type(previous)=="number","Cannot read Atlas UI thread identity")
    local elevated,why=pcall(setIdentity,8)
    assert(elevated,"Cannot access Atlas UI: "..tostring(why))
    local results=table.pack(pcall(callback,...))
    local restored,restoreError=pcall(setIdentity,previous)
    assert(restored,"Cannot restore Atlas UI thread identity: "..tostring(restoreError))
    if not results[1] then error(results[2],0) end
    return table.unpack(results,2,results.n)
end
local function uiParent()
    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok and result then return result end
    end
    return game:GetService("CoreGui")
end
local atlasV12=createAtlasV12Control({attached=function(part)
    for _,tab in ipairs(atlasTabs(uiParent()))do if part:IsDescendantOf(tab)then return true end end
    return false
end,root=uiParent,clock=os.clock,wait=task.wait,values=atlasValues,
    call=function(callback)return atlasAccess(callback)end,
    connections=function(signal)return getconnections(signal)end,
    tables=function()return type(filtergc)=="function"and filtergc("table",{Keys={"home","farming","toys","uicolor"}},false)or{}end,
    instance=function(v,class)return typeof(v)=="Instance"and v:IsA(class)end})
local atlasV12Tokens=createAtlasV12Tokens({
    access=function(callback)return atlasAccess(callback)end,
    anchor=function()local row=atlasV12.named("Stop Everything");return row and row.Button end,
    tables=function()return filtergc("table",{Keys={"field","tokensmap","dupedtokens"}},false)end,
    vector=function(v)return typeof(v)=="Vector3"end,clock=os.clock})
local function activateRaw(button, callback)
    -- Native GuiButton activation is the reliable path on Arceus Android.
    -- Executor signal APIs may return success without dispatching the UI event.
    local nativeOk = pcall(function() button:Activate() end)
    if nativeOk then return true end
    if callback then
        local ok = pcall(callback)
        if ok then return true end
        if type(firesignal) == "function" then
            local okSignal = pcall(firesignal, button.MouseButton1Click)
            if okSignal then return true end
        end
    end
    if type(firesignal) == "function" then
        local signalOk = pcall(firesignal, button.MouseButton1Click)
        if signalOk then return true end
    end
    return false
end
local function activate(button,callback)
    return atlasAccess(activateRaw,button,callback)
end
local function loadModule(module)
    assert(module, "Game module did not load before require")
    local ok, value = pcall(require, module)
    if ok then return value end
    local setIdentity = setthreadidentity or setidentity
    local getIdentity = getthreadidentity or getidentity
    if type(setIdentity) == "function" and type(getIdentity) == "function" then
        local got, original = pcall(getIdentity)
        if got and pcall(setIdentity, 2) then
            ok, value = pcall(require, module)
            pcall(setIdentity, original)
            if ok then return value end
        end
    end
    error("Cannot load game module " .. module.Name .. ": " .. tostring(value), 0)
end
local Config = {DryRun=false, PollSeconds=3, NearDistance=16,MovementMode="Walk",
    MaxActions=math.huge, MaxRoyalJellies=math.huge, AutoPurchase=true,
    HoneyReserve=0, RollDelay=0.3, StarEggHoney=100000000000,
    AtlasInitiallyStopped=false, PreserveUniqueGifted=false, AutoProgression=true,
    UltraFPS=true,Layout50=true, UseBlenderTickets=false, AutoAmulets=true, AutoQuestAssist=true, SuperMaterialFarm=true,HideTokens=true,AutoPlanters=false,AssistEnabled=true,AtlasFeatures={},AtlasFeaturesRevision=3}
local settingsPlayer=game:GetService("Players").LocalPlayer
local settingsHttp=game:GetService("HttpService")
local settingsStore=FeatherSettings.new({userId=settingsPlayer.UserId,read=readfile,write=writefile,exists=isfile,
    encode=function(value) return settingsHttp:JSONEncode(value) end,
    decode=function(value) return settingsHttp:JSONDecode(value) end})
local savedPreferences=settingsStore.load()
env.FullHiveRebuildMilestone=env.FullHiveRebuildMilestone or settingsStore.loadRebuild()
local hideTokensVisuals
local fpsVisuals
for k,v in pairs(savedPreferences) do if k~="AssistEnabled"and k~="AutoPlanters"then Config[k]=v end end
for k,v in pairs(env.FullHiveConfig or {}) do
    if k~="StartupDelaySeconds"and k~="Speed"and k~="AutoPlanters"then
        assert(Config[k] ~= nil, "Unknown config: "..k)
        Config[k]=v
    end
end
-- Retain the old option for config compatibility; ordinary keeps must still
-- follow the user's failsafe/force lists even if an old override was true.
Config.PreserveUniqueGifted=false
Config.MovementMode="Walk" -- Legacy saved movement preferences cannot enable removed motion.
Config.StarEggHoney=math.max(100000000000,tonumber(Config.StarEggHoney)or 100000000000) -- Human entry minimum cannot be lowered by session overrides.
local atlasFeatureState=AtlasConditionPolicy.preferences(savedPreferences.AtlasFeatures,
    env.FullHiveConfig and env.FullHiveConfig.AtlasFeatures,env.FullHiveConfig and env.FullHiveConfig.AtlasFeaturesRevision)
Config.AtlasFeatures=atlasFeatureState
Config.AtlasFeaturesRevision=3
local function atlasFeatureEnabled(key)return atlasFeatureState[key]~=false end
if AmuletReconcile and env.FullHiveUncertain and env.FullHiveUncertain.Kind=="keep-amulet"then
    local events=game.ReplicatedStorage:FindFirstChild("Events")
    local amulets=loadModule(game.ReplicatedStorage:FindFirstChild("Amulets"))
    AmuletReconcile.try({env=env,owner=settingsPlayer.UserId,job=game.JobId,wait=task.wait,getGroup=amulets.GetGroup,
        refresh=function()
            assert(not env.FullHivePending,"Pending request before amulet reconciliation")
            local read={Name="RetrievePlayerStats",Kind="amulet-proof-read",Owner=settingsPlayer.UserId,Job=game.JobId}
            env.FullHivePending=read
            local ok,s=pcall(function()return events.RetrievePlayerStats:InvokeServer()end)
            if env.FullHivePending==read then env.FullHivePending=nil end
            assert(ok,s);return s
        end,
        dismiss=function(offer)
            local screen=settingsPlayer.PlayerGui:FindFirstChild("ScreenGui")
            local frame=screen and screen:FindFirstChild("RewardsPopUp")
            local body=frame and frame:FindFirstChild("AmuletFrame")
            local title=body and body:FindFirstChild("Title")
            local text=body and body:FindFirstChild("InfoNew")
            if frame and frame.Visible and body and body.Visible and title and text
                and title.Text==offer.Type and text.Text==amulets.ModsDescription(offer)then frame.Visible=false end
        end})
end
-- Confirm an already dispatched Vicious feed without sending another mutation.
do
    local r=env.FullHiveUncertain
    local function clean()
        return not env.FullHiveRunning and not env.FullHivePending and not env.AutoHivePendingRequest
            and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning
    end
    if clean()and r and r.FeedBefore and r.FeedBefore.Kind=="vicious-feed"
        and r.Owner==settingsPlayer.UserId and r.Job==game.JobId then
        local function read()
            local pending={Name="RetrievePlayerStats",Kind="vicious-proof-read",Owner=r.Owner,Job=r.Job}
            env.FullHivePending=pending
            local ok,s=pcall(function()return game.ReplicatedStorage.Events.RetrievePlayerStats:InvokeServer()end)
            if env.FullHivePending==pending then env.FullHivePending=nil end
            assert(ok,s);return s
        end
        local ok,a,b=pcall(function()local a=read();task.wait(0.3);return a,read()end)
        if ok and clean()and env.FullHiveUncertain==r
            and QuestAssistPolicy.viciousFeedProven(r,a,r.Owner,r.Job)
            and QuestAssistPolicy.viciousFeedProven(r,b,r.Owner,r.Job)then
            env.FullHiveViciousReconciliations=env.FullHiveViciousReconciliations or{}
            local id=tostring(r.Owner)..":"..r.Job..":"..tostring(r.Started)
            if not env.FullHiveViciousReconciliations[id]then
                env.FullHiveViciousReconciliations[id]={Original=r,At=os.time(),NoReplay=true,
                    Outcome="same-vicious-level12-confirmed",FirstTreats=a.Eggs.Treat,SecondTreats=b.Eggs.Treat}
                env.FullHiveUncertain=nil
            end
        end
    end
end
local restartToken=FeatherRestart.prepare(env,os.clock,task.wait)
assert(not env.AutoGiftedStarRunning, "Stop the other hive assist before starting Full Hive")
assert(not env.AutoHivePendingRequest and not env.FullHivePending, "A previous server request is pending")
assert(not env.FullHiveUncertain, "An earlier hive mutation needs reconciliation; do not retry")
env.FullHiveRunning, env.FullHiveStop = true, false
FeatherRestart.finish(env,restartToken)
env.FullHiveVersion = SCRIPT_VERSION
env.FullHivePreviousReport = env.FullHiveReport
local Report = {Version=SCRIPT_VERSION, Phase="starting", Actions=0, RoyalJellyUsed=0, DryRun=Config.DryRun,StartedAt=os.time()}
Report.ConsoleSession=game.JobId..":"..game:GetService("HttpService"):GenerateGUID(false)
local consoleAtStart=nil
local dashboardConsoleBoundary={Log=consoleAtStart,Entry=consoleAtStart and consoleAtStart[#consoleAtStart]}
Report.MovementMode=Config.MovementMode
Report.PauseRequested=savedPreferences.AssistEnabled==false
if env.FullHiveStartPaused~=nil then Report.PauseRequested=env.FullHiveStartPaused==true end
local infoUpdates
local function saveSettings()
    settingsStore.save(Config,not Report.PauseRequested)
    Report.SettingsError=settingsStore.error
    Report.SettingsFile=settingsStore.path
    if infoUpdates then infoUpdates.settings()end
end
saveSettings()
env.FullHiveStartPaused=nil -- One-time handoff for maintenance of a paused/stopped session.
env.FullHiveReport = Report
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local player, Events, Cache, Types, EggTypes
local progression,atlasFarmOnly
local background,shopFloor,atlasConditions
do
    local previousRevision=-1
    local function publishHive(s)
        if not Types then return end
        local capacityKnown,capacity=pcall(Policy.hiveCapacity,s)
        if not capacityKnown or type(capacity)~="number"or type(s.Honeycomb)~="table"then return end
        local counts={Baby=0,Music=0,Shy=0,Bubble=0,Frosty=0,Tadpole=0,Buoyant=0,
            NormalBasic=0,GiftedTadpole=0,GiftedBuoyant=0}
        local n=0
        for _,col in pairs(s.Honeycomb)do
            if type(col)=="table"then
                for _,bee in pairs(col)do
                    if type(bee)=="table"then
                        local name=bee.Type
                        n+=1
                        if counts[name]then counts[name]+=1 end
                        if name=="Basic"or name=="Tadpole"or name=="Buoyant"then
                            local gifted=type(bee.Traits)=="table"and table.find(bee.Traits,"Gifted")~=nil
                            if name=="Basic"then
                                if not gifted then counts.NormalBasic+=1 end
                            elseif gifted then counts["Gifted"..name]+=1 end
                        end
                    end
                end
            end
        end
        if n>capacity then return end
        Report.Slots,Report.Bees,Report.Counts=capacity,n,counts
        Report.DiscoveredGiftedTypes=FeatherWindUI.giftedDiscoveryCount(s,Types)
    end
    infoUpdates=createFeatherInfo({report=Report,defer=task.defer,delay=task.delay,cancel=task.cancel,
        cache=function()return Cache:Get()end,publishHive=publishHive,
        conditions=function(revision)
            if previousRevision==revision or not atlasConditions or Report.PauseRequested
                or env.FullHiveStop or not env.FullHiveRunning or env.FullHiveAtlasOwned then return end
            local ok,accepted=pcall(atlasConditions,Cache:Get(),revision)
            if not ok then Report.AtlasConditionError=tostring(accepted);previousRevision=revision
            elseif accepted then previousRevision=revision;Report.AtlasConditionError=nil end
        end})
end
local fixedShopPackage
local customShopPackage
local Packages, Recipes, Reqs, Accessories, CellTools, OsTime
local leased, previousAtlas, previousSettings, cleanupMove = false, nil, nil, nil
local fundingResumeHandled=false
local fullHiveLevelLeaseChecked=false
local hiveArrivalHold
local legendaryChoice = math.random()
local basicLock = env.FullHiveBasicLock
local rollTask = env.FullHiveRollTask
local discoveryLease = env.FullHiveDiscoveryLease
-- Drop an old, unowned continuation batch when upgrading from use-all mode.
if env.FullHiveJellyBatch and not env.FullHiveJellyBatch.Recovery and not rollTask and not basicLock then
    env.FullHiveJellyBatch=nil
end
local nextFlexible
local materialFarm
local materialFarmThread,materialFarmBusy
local stoppedByUser = false
local PAUSE_REQUESTED = {}
local function checkStop()
    if env.FullHiveStop then stoppedByUser=true; error("Stopped by user",0) end
end
local function pauseCheckpoint()
    checkStop()
    -- Embedded Star Egg work must finish its own receipt reconciliation.
    if Report.PauseRequested and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning then
        while materialFarmBusy do task.wait(0.05) end
        if materialFarm then materialFarm.restore() end
        error(PAUSE_REQUESTED,0)
    end
end
local function waitForChild(parent,name)
    local deadline=os.clock()+30
    repeat
        checkStop()
        local child=parent:FindFirstChild(name)
        if child then return child end
        task.wait(0.25)
    until os.clock()>=deadline
    error("Game object did not load within 30 seconds: "..name,0)
end
local function initializePlayer()
    Report.Phase="waiting-for-player"; Report.Activity="Waiting for the game and player to load"
    while not Players.LocalPlayer do checkStop(); task.wait(0.25) end
    player=Players.LocalPlayer
    local playerGui=player:FindFirstChild("PlayerGui")
    local legacy=playerGui and playerGui:FindFirstChild("AutoHiveStatus")
    if legacy then legacy:Destroy()end
end
local function initializeModules()
    Report.Phase="loading-modules"; Report.Activity="Loading hive data"
    Events=waitForChild(RS,"Events")
    Cache=loadModule(waitForChild(RS,"ClientStatCache"))
    Types=loadModule(waitForChild(RS,"BeeTypes")):GetTypes()
    EggTypes=loadModule(waitForChild(RS,"EggTypes"))
    -- Resolve the game's settings panel lazily. Travel and purchases remain
    -- independent of the availability of native jelly controls.
    env.FullHiveAutoJelly=nil
    if ProgressionPolicy and createProgressionFacts and createProgression then
        Packages=loadModule(waitForChild(RS,"ItemPackages"))
        Packages=packageReadCompat(Packages,getthreadidentity or getidentity,setthreadidentity or setidentity)
        Recipes=loadModule(waitForChild(RS,"BlenderRecipes"))
        Reqs=loadModule(waitForChild(RS,"StatReqs"))
        Reqs=packageReadCompat(Reqs,getthreadidentity or getidentity,setthreadidentity or setidentity)
        Accessories=loadModule(waitForChild(RS,"Accessories"))
        CellTools=loadModule(waitForChild(RS,"CellTools"))
        OsTime=loadModule(waitForChild(RS,"OsTime"))
    end
end
local STATS_READ_TIMEOUT = {}
local lastTimedStatsRead,recoveredStatsRead,lastServerStatsAt
local dispatchLocationCheck
local function invokeRequest(remote, receiptBefore, ...)
    checkStop()
    assert(not env.FullHivePending and not env.AutoHivePendingRequest, "Server request already pending")
    local args = table.pack(...)
    local request = {Name=remote.Name, Started=os.clock(),Owner=player and player.UserId,Job=game.JobId}
    local mutation=remote.Name~="RetrievePlayerStats"
    if not mutation then Report.StatsReadRequests=(Report.StatsReadRequests or 0)+1 end
    if mutation and dispatchLocationCheck then dispatchLocationCheck(remote.Name,args)end
    if mutation then
        assert(not env.FullHiveUncertain,"An earlier mutation needs reconciliation")
        if remote.Name=="ConstructHiveCellFromEgg" then
            request.X,request.Y,request.Item,request.Amount=args[1],args[2],args[3],args[4]
            if receiptBefore and receiptBefore.Kind=="roll" then request.RollBefore=receiptBefore
            elseif receiptBefore and (receiptBefore.Kind=="ssa-feed" or receiptBefore.Kind=="vicious-feed" or receiptBefore.Kind=="hive-level-feed"or receiptBefore.Kind=="quest-feed") then request.FeedBefore=receiptBefore
            else request.HatchBefore=receiptBefore end -- Copied before the request can yield.
        elseif remote.Name=="ItemPackageEvent" and type(args[2])=="table" then
            request.Item,request.Amount=args[2].Type,args[2].Amount
            request.Operation=args[1]
            request.Category=args[2].Category
            if request.Category=="Eggs"then
                local before=Cache:Get()
                request.PurchaseBefore={Inventory=(before.Eggs or {})[request.Item]or 0,Honey=before.Honey,
                    Purchased=(((((before.Totals or {}).Purchases or {}).Eggs)or {})[request.Item])or 0}
            end
            if receiptBefore and receiptBefore.Kind=="hive-level-purchase"then request.TreatPurchaseBefore=receiptBefore end
            if request.Category=="HiveSlot" then
                local before=Cache:Get()
                request.HiveSlotBefore={Capacity=before.UnlockedCells,Honey=before.Honey,
                    Purchased=((before.Totals or {}).Purchases or {}).HiveSlots or 0}
            end
            if request.Category=="Eggs"and request.Item=="Ticket"then
                local before=Cache:Get()
                request.TicketBefore={Honey=before.Honey,Inventory=before.Eggs.Ticket or 0,
                    Purchased=((((before.Totals or{}).Purchases or{}).Eggs or{}).Ticket or 0)}
            end
        elseif remote.Name=="BlenderCommand" then
            request.Kind=args[1]
            local order=type(args[2])=="table" and args[2] or (Cache:Get().BlenderState or {})
            request.Item,request.Amount=order.Recipe,order.Count
            request.BlenderBefore=receiptBefore
        end
        env.FullHiveUncertain=request -- Retain until operation-specific validation.
    end
    env.FullHivePending = request
    if mutation then Report.ServerRequestPending={Started=request.Started,Name=request.Name,Item=request.Item,Amount=request.Amount}end
    if not mutation then
        Report.StatsReadPending={Started=request.Started,Reason=env.FullHiveUncertain and "Confirming item receipt"or "Fresh server validation"}
    end
    local done, ok, values, signal = false, false, nil, nil
    task.spawn(function()
        ok, values = pcall(function() return table.pack(remote:InvokeServer(table.unpack(args,1,args.n))) end)
        request.Completed=true;request.Ok=ok;request.CompletedAt=os.clock()
        if mutation then request.Accepted=ok and values and values[1]==true;Report.ServerRequestPending=nil end
        if not mutation then
            request.Completed=true;request.Ok=ok;request.CompletedAt=os.clock()
            request.Stats=ok and values and values[1]or nil
            Report.StatsReadLatency=os.clock()-request.Started
            Report.StatsReadPending=nil
        end
        done=true
        if env.FullHivePending == request then env.FullHivePending=nil end
        if signal then signal("completed")end
    end)
    if not done then
        -- Only the original response may resume this continuation. A slow
        -- server response is not a rejected purchase and cannot cause replay.
        infoUpdates.park(nil,function(resume)signal=resume end)
        signal=nil
    end
    if not done and not mutation then
        lastTimedStatsRead=request
        Report.StatsReadFailure={Name=request.Name,Started=request.Started,At=os.time()}
        error(STATS_READ_TIMEOUT,0) -- The original read retains its pending flag.
    end
    assert(done,"Uncertain server response; no retry: "..remote.Name)
    assert(ok,"Server request failed; no retry: "..tostring(values))
    return table.unpack(values,1,values.n)
end
local function invoke(remote, ...)
    return invokeRequest(remote,nil,...)
end
local function refresh()
    local recovered=recoveredStatsRead;recoveredStatsRead=nil
    local s
    if recovered and recovered.Owner==player.UserId and recovered.Job==game.JobId
        and recovered.Completed and recovered.Ok and os.clock()-recovered.CompletedAt<=5 then
        s=recovered.Stats
        Report.LateStatsReadsUsed=(Report.LateStatsReadsUsed or 0)+1
    else s=invoke(Events.RetrievePlayerStats)end
    assert(type(s)=="table" and type(s.Eggs)=="table", "Stats unavailable")
    lastServerStatsAt=os.clock()
    Report.StatsReadSuccesses=(Report.StatsReadSuccesses or 0)+1
    -- Progression can yield for gear before the hive planner runs.
    local capacityKnown,capacity=pcall(Policy.hiveCapacity,s)
    Report.Slots=capacityKnown and capacity or nil
    Report.RoyalJelly=s.Eggs.RoyalJelly or 0
    for _,k in ipairs({"Honey","Eggs","Totals","Honeycomb","Settings","Quests","UnlockedCells","Accessories","Collectors","Sprinklers","Parachutes","EquippedAccessories","EquippedCollector","EquippedSprinkler","EquippedParachute","Codes","PlaytimeAtLoad","LoadTime","OfflineProgressTime","MiscInfo","ItemTimes","Treasures","MonsterTimes","Amulets","IncomingAmulets","DiscGiftTypes","ToyTimes","ToyPlaytimes","PlayerActiveTimes"}) do
        if s[k]~=nil then Cache:Set(k,s[k]) end
    end
    Cache:Set("BlenderState",s.BlenderState or nil)
    Cache:Set("IncomingAmulets",s.IncomingAmulets or nil)
    infoUpdates.sample(s)
    return s
end
local function monitorStats()
    if lastServerStatsAt and os.clock()-lastServerStatsAt<30
        and not env.FullHivePending and not env.AutoHivePendingRequest
        and not env.FullHiveUncertain and not env.AutoHiveUncertain
        and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning then
        local current=Cache:Get()
        if type(current)=="table"and type(current.Eggs)=="table"and type(current.Honeycomb)=="table"then
            Report.MonitorCacheReads=(Report.MonitorCacheReads or 0)+1
            return current
        end
    end
    return refresh()
end
local function royalJellyPurchases(s)
    local totals=s.Totals or {}
    local purchases=totals.Purchases or {}
    local eggs=purchases.Eggs or {}
    return eggs.RoyalJelly or 0
end
local function starEggUses(s)
    local usage=StarState.usage(s)
    -- Unknown counters cannot unlock later stages, but must not prevent a
    -- brand-new hive from acquiring its first bees through unrelated actions.
    return usage.used
end
local function hive()
    local ref=player:FindFirstChild("Honeycomb")
    local refHive=ref and ref.Value
    local refOwner=refHive and refHive:FindFirstChild("Owner")
    if refOwner and refOwner.Value==player then return refHive end
    local hives=workspace:FindFirstChild("Honeycombs")
    if not hives then return nil end
    for _,h in ipairs(hives:GetChildren()) do
        if h:FindFirstChild("Owner") and h.Owner.Value==player then return h end
    end
end
local function hiveFloor()
    local h=assert(hive(),"Atlas has not claimed a hive yet")
    local p=h:FindFirstChild("Platform")
    if p and p:IsA("ObjectValue") then p=p.Value end
    if p and p:IsA("BasePart") then return p end
    return (assert(p and p:FindFirstChild("Platform"),"Hive platform unavailable"))
end
-- A private error token distinguishes a lost character from an uncertain spend.
local CHARACTER_UNAVAILABLE = {}
local MOVEMENT_TIMEOUT = {}
local ATLAS_UNAVAILABLE = {}
local function movementPlace(destination,shop)
    if shop then return shop end
    if destination:match("^Workspace%.HivePlatforms%.")or destination:match("^Workspace%.Honeycombs%.")then return "Own hive"end
    return destination:match("^Workspace%.Toys%.(.-)%.Platform$")
        or destination:match("%.([^.]+)%.Platform$")or destination:match("%.([^.]+)%.Terrain$")
        or destination:match("[^.]+$")or destination
end
local function routeCoordinates(failure,from,target)
    if not failure:find("No accessible Atlas walking route",1,true)then return end
    return string.format("(%d,%d,%d) â†’ (%d,%d,%d)",math.round(from.X),math.round(from.Y),math.round(from.Z),
        math.round(target.X),math.round(target.Y),math.round(target.Z))
end
local function characterRoot()
    local c=player.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local r=c and c:FindFirstChild("HumanoidRootPart")
    if h and h.Health>0 and r and r.Parent then return r end
end
local function root()
    local r=characterRoot()
    if not r then error(CHARACTER_UNAVAILABLE,0) end
    return r
end
local function distance(part)
    local p=root().Position
    local localPos=part.CFrame:PointToObjectSpace(p)
    local half=part.Size/2
    local closest=Vector3.new(math.clamp(localPos.X,-half.X,half.X),math.clamp(localPos.Y,-half.Y,half.Y),math.clamp(localPos.Z,-half.Z,half.Z))
    return (localPos-closest).Magnitude
end
local lastInteractionPart
local function gummyStandingPoint(part)
    local circle=part.Parent and part.Parent:FindFirstChild("Circle")
    if not circle or not circle:IsA("BasePart")or not circle.CanCollide or not part.CanTouch then return end
    local params=RaycastParams.new()
    params.RespectCanCollide=true
    params.FilterType=Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances={workspace.Map,workspace.Decorations,workspace.Toys,workspace.Terrain}
    -- Cast from below the floating statue, never from above its wings.
    local hit=workspace:Raycast(part.Position-Vector3.new(0,part.Size.Y/2+.1,0),Vector3.new(0,-30,0),params)
    if not hit or hit.Instance~=circle or hit.Normal.Y<.65 then return end
    local stand=hit.Position+Vector3.new(0,3,0)
    local overhead=workspace:Raycast(stand,part.Position-stand,params)
    if not overhead or overhead.Instance~=part then return end
    return stand
end
local function near(part)
    local gap=distance(part)
    local inside=gap<=math.min(Config.NearDistance,6)
    if part.Name=="GummyModel"and part:GetFullName()=="Workspace.Toys.Gummy Bee Claimer.GummyModel" then
        local pad=gummyStandingPoint(part)
        local delta=pad and root().Position-pad
        inside=delta and Vector3.new(delta.X,0,delta.Z).Magnitude<=3 and delta.Y>=-1.5 and delta.Y<=8
    end
    if inside and part.Name=="Part"and part:GetFullName()==ProgressionPolicy.shopPaths.DiamondMaskShop then
        local p=root().Position
        local localPos=part.CFrame:PointToObjectSpace(p)
        local params=RaycastParams.new()
        params.RespectCanCollide=true
        params.FilterDescendantsInstances={player.Character}
        local floor=workspace:Raycast(p,Vector3.new(0,-6,0),params)
        inside=math.abs(localPos.X)<=part.Size.X/2 and math.abs(localPos.Z)<=part.Size.Z/2
            and floor and floor.Instance==part and player.Character:FindFirstChildOfClass("Humanoid").FloorMaterial~=Enum.Material.Air
        if inside and Report.Movement then Report.Movement.ShopFloorConfirmed=true end
    end
    if inside then lastInteractionPart=part;return end
    local movement=Report.Movement or {}
    movement.Destination=part:GetFullName();movement.Arrived=false
    movement.Distance=gap;movement.Failure="Lost proximity before action"
    Report.Movement=movement;Report.LastMovementArrival=nil
    error(MOVEMENT_TIMEOUT,0)
end
-- Editable Atlas captures its native switch boolean directly, rather than in a VM cell.
-- Read that exact callback capture; changes still go through its native click callback.
local function atlasScalarPause(callback,button,values,uniqueCallback)
    local index,bound,count=nil,false,0
    for key,value in pairs(values)do
        if value==button then bound=true end
        if type(value)=="boolean"then count+=1;index=key end
    end
    if not bound then return nil end
    if count~=1 and not uniqueCallback then return nil end
    return {Read=function()
        local fresh=atlasValues(callback)
        local stillBound=false
        for _,value in pairs(fresh)do if value==button then stillBound=true end end
        assert(stillBound and button.Parent,"Atlas native pause capture changed")
        local text=button.Text
        assert(text==""or text==utf8.char(10003),"Atlas native pause checkbox is unreadable")
        local observed=text==utf8.char(10003)
        if count==1 then
            local value=fresh[index]
            assert(type(value)=="boolean"and value==observed,"Atlas native pause checkbox disagrees")
        end
        -- The exact native signal callback and its captured button establish
        -- the binding. Multiple internal flags cannot identify one state cell;
        -- reread the real checkbox instead of inventing one or clicking a tab.
        return observed
    end}
end
local atlasPauseControl
local function atlasToggleRaw()
    local visible=env and env.WallahiVisibleControls
    local direct=visible and visible.Rows and visible.Rows["Stop Everything:stopeverything"]
    if direct and direct.Button and direct.Button.Parent and type(direct.Read)=="function" and type(direct.Set)=="function" then
        local toggle=function()
            local wanted=not direct.Read()
            direct.Set(wanted)
            return wanted
        end
        return direct.Button,direct,toggle
    end
    if atlasV12 then
        local native,why,detected=atlasV12.named("Stop Everything")
        if detected then assert(native,why);return native.Button,{Cell=native.Cell,Key=native.Key},native.Callback end
    end
    local coreGui = uiParent()
    local cached=atlasPauseControl
    if cached and cached.Button.Parent and cached.Label.Parent==cached.Button
        and cached.Label.Text=="Stop Everything" and cached.Button:IsDescendantOf(coreGui)
        and (type(cached.State.Read)=="function"or type(rawget(cached.State.Cell,cached.State.Key))=="boolean") then
        return cached.Button,cached.State,cached.Callback
    end
    atlasPauseControl=nil
    local upvalueReader = atlasValues
    local fallbackButton
    local callbacksPending=false
    for _,label in ipairs(findText(coreGui, "Stop Everything")) do
        local b=label.Parent
        if b and b:IsA("TextButton") then
            fallbackButton=fallbackButton or b
            if type(getconnections) == "function" and type(upvalueReader) == "function" then
                local ok, connections = pcall(getconnections, b.MouseButton1Click)
                if ok and type(connections)=="table" then
                    local callable,callableCount,seenCallbacks=false,0,{}
                    for _,connection in ipairs(connections) do
                        if type(connection.Function)=="function"and not seenCallbacks[connection.Function]then
                            seenCallbacks[connection.Function]=true;callable=true;callableCount+=1
                        end
                    end
                    if not callable then callbacksPending=true end
                    for _,c in ipairs(connections) do
                    if type(c.Function)=="function" then
                        local okUp, u=pcall(upvalueReader, c.Function)
                        if okUp and type(u) == "table" then
                            local state=atlasScalarPause(c.Function,b,u,callableCount==1)
                            local bound=false
                            for _,value in pairs(u) do if value==b then bound=true;break end end
                            if not state then for _,value in pairs(u) do
                                if type(value)=="table" then
                                    local key=type(rawget(value,1))=="boolean" and 1
                                        or bound and type(rawget(value,4))=="boolean" and 4
                                    if key then
                                        if state and (state.Cell~=value or state.Key~=key) then
                                            error("Ambiguous Atlas Stop Everything state",0)
                                        end
                                        state={Cell=value,Key=key}
                                    end
                                end
                            end end
                            if state then
                                atlasPauseControl={Button=b,Label=label,State=state,Callback=c.Function}
                                return b,state,c.Function
                            end
                        end
                    end
                end end
            end
        end
    end
    -- Arceus X builds commonly expose the button but omit signal hooks.
    -- The caller must provide the initial switch state in that case.
    if fallbackButton then return fallbackButton,nil,nil end
    error("Atlas Stop Everything control unavailable",0)
end
local function atlasToggle()
    return atlasAccess(atlasToggleRaw)
end
local atlasState
local function readAtlasState(cell)
    if cell then
        if cell.Read then return cell.Read()end
        local value=rawget(cell.Cell,cell.Key)
        if type(value)=="boolean" then return value end
    end
end
local function atlasControl(timeout)
    local deadline=os.clock()+(timeout or 30)
    local lastError
    repeat
        local ok,b,cell,callback=pcall(atlasToggle)
        if ok and b and (cell or type(getconnections)~="function") then return b,cell,callback end
        lastError=ok and "Switch callback state is unreadable" or b
        task.wait(0.25)
    until os.clock()>=deadline
    error("Atlas Stop Everything was not ready: "..tostring(lastError),0)
end
local function atlasNamedToggleRaw(labelText,key)
    local crab=key=="coconutcrab"
    if crab then key="killcrab" end
    local visible=env and env.WallahiVisibleControls
    local direct=visible and visible.Rows and visible.Rows[labelText..":"..key]
    if direct and direct.Button and direct.Button.Parent then return direct end
    if atlasV12 then
        local native,why,detected=atlasV12.named(labelText,crab and "crab" or key)
        if detected then return (assert(native,why))end
    end
    assert(type(getconnections)=="function","Atlas UI callbacks unavailable")
    local roots={uiParent()};for _,tab in ipairs(atlasTabs(roots[1]))do roots[#roots+1]=tab end
    local matches,seen={},{}
    for _,root in ipairs(roots)do
        for _,label in ipairs(descendants(root,"TextLabel"))do
            if label.Text==labelText then
                local button=label.Parent
                if button and button:IsA("TextButton")then
                    for _,connection in ipairs(getconnections(button.MouseButton1Click))do
                        if type(connection.Function)=="function"then
                            local values=atlasValues(connection.Function)
                            local stateCell
                            for _,binding in pairs(values or{})do
                                if type(binding)=="table" and rawget(binding,"Text")==labelText
                                    and rawget(binding,"Value2")==key and type(rawget(binding,"Value1"))=="table"
                                    and type(rawget(binding.Value1,key))=="boolean" and rawget(binding,"TextButton")==button then
                                    stateCell=binding.Value1
                                    break
                                end
                            end
                            -- Atlas's VM-wrapped callbacks expose the captured config table and key.
                            -- The exact UI label/button scopes that pair to the intended setting.
                            if not stateCell then
                                local keyCaptured=false
                                for _,value in pairs(values or{})do if value==key then keyCaptured=true;break end end
                                if keyCaptured then
                                    for _,value in pairs(values or{})do
                                        if type(value)=="table"and type(rawget(value,key))=="boolean"then
                                            if stateCell and stateCell~=value then error("Ambiguous Atlas toggle state: "..labelText,0)end
                                            stateCell=value
                                        end
                                    end
                                end
                            end
                            if stateCell then
                                local signature=tostring(button)..":"..key
                                if not seen[signature]then
                                    seen[signature]=true
                                    matches[#matches+1]={Button=button,Label=label,Cell=stateCell,Key=key,Callback=connection.Function}
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if #matches==0 then
        -- Visible native Atlas also supports a plain closure state. The exact
        -- unique labelled checkbox is authoritative; invoke its real callback
        -- once and verify the resulting checkbox, without selecting any tab.
        local buttons={};local scanned={}
        for _,root in ipairs(roots)do for _,label in ipairs(descendants(root,"TextLabel"))do
            local button=label.Parent
            if label.Text==labelText and button and button:IsA("TextButton")and not scanned[button]then
                scanned[button]=true
                local callbacks={}
                for _,connection in ipairs(getconnections(button.MouseButton1Click))do
                    if type(connection.Function)=="function"then callbacks[#callbacks+1]=connection.Function end
                end
                if #callbacks==1 then buttons[#buttons+1]={button=button,callback=callbacks[1]}end
            end
        end end
        if #buttons==1 then
            local button,callback=buttons[1].button,buttons[1].callback
            local function read()
                assert(button.Parent,"Native checkbox was removed")
                assert(button.Text==""or button.Text==utf8.char(10003),"Native checkbox state is unknown")
                return button.Text~=""
            end
            return{Button=button,Key=key,Callback=callback,NativeDirect=true,Read=read,Set=function(value)
                if read()~=value then callback()end
                assert(read()==value,"Native checkbox rejected desired setting")
            end}
        end
    end
    assert(#matches==1,"Atlas toggle unavailable or ambiguous: "..labelText)
    return matches[1]
end
local function setAtlasNamedToggle(labelText,key,value)
    return atlasAccess(function()
        local row=atlasNamedToggleRaw(labelText,key)
        if row.NativeDirect then
            local before=row.Read()
            if before~=value then row.Set(value)end
            local after=row.Read()
            assert(after==value,"Atlas toggle did not synchronize: "..labelText)
            return before,after
        end
        local current=rawget(row.Cell,row.Key)
        if current~=value then
            -- Invoke Atlas's own click callback; it updates the UI, live config and saved preference.
            local ok,why=pcall(row.Callback)
            assert(ok,"Could not activate Atlas "..labelText..": "..tostring(why))
            local deadline=os.clock()+2
            repeat task.wait(0.05) until rawget(row.Cell,row.Key)==value or os.clock()>=deadline
        end
        local observed=rawget(row.Cell,row.Key)
        assert(observed==value,"Atlas toggle did not synchronize: "..labelText)
        return current,observed
    end)
end
local function atlasScopedTokenBridge(callback,visible)
    if visible and type(visible.TokenBridge)=="function"then
        local filter,tracked=visible.TokenBridge()
        assert(type(filter)=="table"and type(filter.TokenSpawn)=="function"
            and type(tracked)=="table"and type(tracked.tokens)=="table"and type(tracked.tokenlink)=="table",
            "Visible Atlas token tracker unavailable")
        return filter,tracked
    end
    local filter,tracked
    local seen={}
    local function inspect(fn,depth)
        if type(fn)~="function"or seen[fn]then return end;seen[fn]=true
        for _,value in pairs(atlasValues(fn))do
            if type(value)=="table"then
                if type(rawget(value,"TokenSpawn"))=="function"and type(rawget(value,"DupedTokenSpawn"))=="function"and type(rawget(value,"list"))=="table"then
                    assert(not filter or filter==value,"Ambiguous live token spawn tracker");filter=value
                end
                if type(rawget(value,"tokens"))=="table"and type(rawget(value,"tokenlink"))=="table"and type(rawget(value,"dupedtokens"))=="table"then
                    assert(not tracked or tracked==value,"Ambiguous live token farming data");tracked=value
                end
            elseif type(value)=="function"and depth>0 then inspect(value,depth-1)end
        end
    end
    inspect(callback,1)
    if filter and tracked then
        local bound=false
        for _,value in pairs(atlasValues(filter.TokenSpawn))do if value==tracked then bound=true end end
        assert(bound,"Live token filter does not reference its farming tracker")
        return filter,tracked
    end
end
local function syncHideTokens()
    local ok,why=pcall(function()
        if not hideTokensVisuals then
            local keepIcons={}
            local eggs=require(game.ReplicatedStorage.EggTypes)
            for _,name in ipairs({"Diamond","Gold","StarJelly"})do
                local icon=assert(eggs.Get(name).Icon,"Treasure icon unavailable")
                keepIcons[assert(tostring(icon):match("%d+"))]=true
            end
            hideTokensVisuals=FeatherTokenVisibility.new({world=workspace,keepIcons=keepIcons,
                hook=function(target,handler)
                    local get=getthreadidentity or getidentity
                    local set=setthreadidentity or setidentity
                    local before=type(get)=="function"and get()or nil
                    if before and type(set)=="function"then set(8)end
                    local ok,previous=pcall(hookfunction,target,handler)
                    if before and type(set)=="function"then set(before)end
                    assert(ok,previous);return previous
                end,
                animator=function()return require(assert(game.ReplicatedStorage:FindFirstChild("CollectiblesAnimator"),"CollectiblesAnimator unavailable"))end,
                bridge=function()
                    local nativeFilter,nativeTracked,detected=atlasAccess(atlasV12Tokens)
                    if detected then return nativeFilter,nativeTracked end
                    local found,row=pcall(atlasAccess,atlasNamedToggleRaw,"Hide Tokens","tokens")
                    if found then
                        local scopedFilter,scopedTracked=atlasScopedTokenBridge(row.Callback,env.WallahiVisibleControls)
                        if scopedFilter then return scopedFilter,scopedTracked end
                    end
                    assert(type(filtergc)=="function","Token tracker discovery unavailable")
                    local filter,tracked
                    for _,v in ipairs(filtergc("table",{Keys={"TokenSpawn","DupedTokenSpawn","list"}},false))do
                        if type(rawget(v,"TokenSpawn"))=="function"and type(rawget(v,"list"))=="table"then
                            assert(not filter or filter==v,"Ambiguous token spawn tracker");filter=v
                        end
                    end
                    for _,v in ipairs(filtergc("table",{Keys={"tokens","tokenlink","dupedtokens"}},false))do
                        if type(rawget(v,"tokens"))=="table"and type(rawget(v,"tokenlink"))=="table"then
                            assert(not tracked or tracked==v,"Ambiguous token farming data");tracked=v
                        end
                    end
                    return filter,tracked
                end,
                getHookState=function()return env.FullHiveTokenVisualHook end,
                setHookState=function(state)env.FullHiveTokenVisualHook=state end})
        end
        hideTokensVisuals.set(Config.HideTokens and not Config.DryRun)
        local status=hideTokensVisuals.snapshot()
        status.Requested=Config.HideTokens
        status.Status=Config.DryRun and "Dry run; token visuals unchanged"or status.Enabled and
            "Hidden by Feather"or "Off; removed visuals may require a rejoin"
        Report.HideTokens=status
    end)
    if not ok then Report.HideTokens={Requested=Config.HideTokens,Status="Token renderer unavailable",Error=tostring(why)}end
end
local function assertAtlasPaused()
    local _,cell=atlasControl(2)
    local current=readAtlasState(cell)
    if current ~= nil then atlasState=current end
    assert(atlasState == true,"Atlas state unavailable or Atlas is not paused; wait for Atlas UI callbacks")
end
local function setAtlasRaw(value)
    local b,cell,callback=atlasControl()
    local current=readAtlasState(cell)
    if current==nil then current=atlasState end
    if current==nil then current=Config.AtlasInitiallyStopped end
    if current~=value then
        local ok
        if callback then ok=pcall(atlasAccess,callback) else ok=activate(b,callback) end
        assert(ok,"Could not activate Atlas Stop Everything on this executor")
        atlasState=value
    end
    local untilTime=os.clock()+4
    if type(cell) == "table" then
        while readAtlasState(cell)~=value and os.clock()<untilTime do task.wait(0.05) end
        assert(readAtlasState(cell)==value,"Atlas toggle did not synchronize")
    end
    atlasState=value
    env.FullHiveAtlasOwned=value
    Report.AtlasPaused=value
end
local function setAtlas(value)
    return atlasAccess(setAtlasRaw,value)
end
local function awaitWalkingSupport()
    while true do
        pauseCheckpoint()
        local c=player.Character;local h=c and c:FindFirstChildOfClass("Humanoid")
        local r=c and c:FindFirstChild("HumanoidRootPart")
        if not h or not r or h.Health<=0 then error(CHARACTER_UNAVAILABLE,0)end
        if h.FloorMaterial and h.FloorMaterial~=Enum.Material.Air and not hasNativeGlider(c)and not r:FindFirstChild("SteeringVelocity")then return h,r end
        Report.Activity="Waiting for native flight or fall to land"
        game:GetService("RunService").Heartbeat:Wait()
    end
end
local function acquire()
    checkStop()
    fundingResumeHandled=false
    local function verifySpenders()
        if not atlasFarmOnly or not Config.AutoProgression then return end
        local ok,safe,why,rows=pcall(atlasAccess,atlasFarmOnly,true)
        Report.AtlasSpenderControls=ok and rows or nil
        if ok and safe then return end
        Report.AtlasControlError=tostring(ok and why or safe)
        assert(not env.FullHivePending and not env.AutoHivePendingRequest
            and not env.FullHiveUncertain and not env.AutoHiveUncertain
            and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
            "Atlas spending controls unavailable with unresolved work; state preserved")
        error(ATLAS_UNAVAILABLE,0)
    end
    if leased then
        assertAtlasPaused()
        verifySpenders()
        return
    end
    local available,button,cell=pcall(atlasControl)
    if not available then
        Report.AtlasControlError=tostring(button)
        error(ATLAS_UNAVAILABLE,0)
    end
    -- Let Atlas finish its current native flight before taking the controller.
    -- A route must start from real support, not a paused mid-air character.
    awaitWalkingSupport()
    previousAtlas=readAtlasState(cell)
    assert(type(previousAtlas)=="boolean","Native Atlas pause state must be verified before assist travel")
    -- A shop, quest or Blender trip does not own or change any jelly settings.
    previousSettings=nil
    -- Own the lease before toggling so failures also restore it.
    leased=true
    setAtlas(true)
    verifySpenders()
end
local featherWalk,featherPlan,failedTravelTarget,interactionGoalPart
local function walkGate(from,to,label)
    local gates=workspace:FindFirstChild("Gates")
    for _,gate in ipairs(gates and gates:GetChildren()or{})do
        local requirements=gate:FindFirstChild("Requirements")
        if requirements then
            local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include
            params.FilterDescendantsInstances={gate}
            if workspace:Raycast(from,to-from,params)then
                local ok,allowed=pcall(function()return Reqs.Check(Cache:Get(),loadModule(requirements))end)
                assert(ok and allowed==true,"Walking access blocked: "..gate.Name)
            end
        end
    end
end
local starTravel={gummyPath="Workspace.Toys.Gummy Bee Claimer.GummyModel"}
local function assistAreaAllowed(part)
    local path=part:GetFullName();local names={}
    local shop=ProgressionPolicy.shopByPath[path]
    if shop then names=ProgressionPolicy.shopGates[shop]or{}
    elseif path==starTravel.gummyPath then
        local badges=Cache:Get().Badges
        if not badges or type(badges.Goo)~="number"or badges.Goo<2 then return false,"Goo badge rank 2"end
        names={"15 Bee Gate"}
    elseif path:find("CoconutCave",1,true)then names={"35 Bee Gate","Coconut Gate"}
    elseif path=="Workspace.FlowerZones.Coconut Field"or path:find("PetalShopFloor",1,true)or path:find("Nectar Condenser",1,true)then names={"35 Bee Gate"}
    elseif path:find("Diamond Mask Hall",1,true)or path:find("Lava Shop",1,true)then names={"30 Bee Gate"}
    elseif path:find("FloorMRoom",1,true)then names={"Badge Build Gate","Master Room Gate"}end
    for _,name in ipairs(names)do
        local gate=ProgressionPolicy.shopGate(workspace.Gates,name,loadModule)
        local requirements=gate and gate:FindFirstChild("Requirements")
        local ok,allowed=pcall(function()return requirements and Reqs.Check(Cache:Get(),loadModule(requirements))end)
        local door=gate and gate:FindFirstChild("Door")
        if not ok or allowed~=true or shop and (not door or not door:IsA("BasePart") or door.CanCollide)then return false,name end
    end
    return true
end
function starTravel.available()
    local stats=Cache:Get()
    if stats.EquippedParachute~="Glider"or Packages.PlayerHasEquipped({Category="Parachute",Type="Glider",Amount=1},stats)~=true then return false end
    local gate=ProgressionPolicy.shopGate(workspace.Gates,"25 Bee Gate",loadModule)
    local req=gate and gate:FindFirstChild("Requirements")
    local door=gate and gate:FindFirstChild("Door")
    return req~=nil and door~=nil and door:IsA("BasePart")and not door.CanCollide and Reqs.Check(stats,loadModule(req))==true
end
function starTravel.prepare()
    if not featherWalk then
        local corridor=createWalkCorridor(workspace)
        featherWalk,featherPlan=createFeatherWalk({clear=corridor,
            flightClear=function(from,to)return corridor(from,to,true)end,
            capabilities=function()local stats=Cache:Get();local h=player.Character:FindFirstChildOfClass("Humanoid");return{glider=Packages.PlayerHasEquipped({Category="Parachute",Type="Glider",Amount=1},stats)==true,jumpHeight=h.UseJumpPower==false and h.JumpHeight or h.JumpPower*h.JumpPower/(2*workspace.Gravity),walkSpeed=h.WalkSpeed,maxSlope=h.MaxSlopeAngle,gravity=workspace.Gravity}end,
            data=createFeatherWalkData,goalPart=function()return interactionGoalPart end,
            shortcuts=function()local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid");return h and h.JumpPower>=75 end,
            starAvailable=starTravel.available,
            cannonAvailable=function()
                if not starTravel.available()then return false end
                local toy=workspace.Toys:FindFirstChild("Red Cannon")
                if not toy or not toy:FindFirstChild("Platform")then return false end
                local api=loadModule(game.ReplicatedStorage.Activatables.Toys)
                local ok,text=pcall(atlasAccess,api.ButtonText,player,toy)
                return ok and text=="Fire the Red Cannon"
            end,
            fireCannon=function()
                pauseCheckpoint()
                assert(not env.FullHivePending and not env.FullHiveUncertain
                    and not env.AutoHivePendingRequest and not env.AutoHiveUncertain,"Unresolved action blocks cannon")
                assert(starTravel.available(),"Star Hall Glider/access requirements changed")
                local toy=assert(workspace.Toys:FindFirstChild("Red Cannon"),"Red Cannon unavailable")
                assert((root().Position-toy.Platform.Position).Magnitude<12,"Outside native Red Cannon interaction range")
                local api=loadModule(game.ReplicatedStorage.Activatables.Toys)
                assert(atlasAccess(api.ButtonText,player,toy)=="Fire the Red Cannon","Native Red Cannon is not ready")
                atlasAccess(api.ButtonEffect,player,toy)
            end,
            airborne=function()return player.Character:FindFirstChildOfClass("Humanoid").FloorMaterial==Enum.Material.Air end,
            glideStats=function()
                local native=loadModule(RS.Parachutes)
                return {Speed=native.GetStat("Glider","Speed"),Float=native.GetStat("Glider","Float")}
            end,
            gliding=function()return hasNativeGlider(player.Character)or root():FindFirstChild("SteeringVelocity")~=nil end,
            openCannonGlider=function()
                local controls=player.PlayerScripts:FindFirstChild("Controls")
                local press=controls and type(getsenv)=="function"and getsenv(controls).onJumpRequest
                assert(type(press)=="function","Native cannon glider input unavailable")
                local function state()
                    local u=atlasValues(press)
                    assert(u[1]==player.Character and u[2]==player.Character:FindFirstChildOfClass("Humanoid")
                        and type(u[3])=="number"and type(u[4])=="number"and type(u[5])=="boolean",
                        "Native cannon jump state is ambiguous")
                    return u
                end
                local deadline=os.clock()+3
                local u=state()
                while not u[5]or tick()-u[4]<.15 do
                    pauseCheckpoint();assert(os.clock()<deadline,"Native cannon freefall input is not ready")
                    game:GetService("RunService").Heartbeat:Wait();u=state()
                end
                assert(not hasNativeGlider(player.Character),"Cannon glider is already open")
                -- The game's counter resets on landing. A cannon launch sends
                -- no jump input, so prime that counter once before Open.
                if u[3]<1 then
                    atlasAccess(press)
                    local nextState=state()
                    assert(nextState[3]==u[3]+1 and not hasNativeGlider(player.Character),"Native jump priming was not confirmed")
                end
                atlasAccess(press)
            end,
            diamondAvailable=function()
                local shop=workspace.Shops:FindFirstChild("DiamondMaskShop")
                local floor=shop and shop:FindFirstChild("Floor")
                local part=floor and floor:IsA("ObjectValue")and floor.Value
                local s=Cache:Get()
                return part and part:GetFullName()==ProgressionPolicy.shopPaths.DiamondMaskShop
                    and assistAreaAllowed(part)==true and s.EquippedParachute=="Glider"
                    and Packages.PlayerHasEquipped({Category="Parachute",Type="Glider",Amount=1},s)==true
            end,
            glideInput=function()
                local controls=player.PlayerScripts:FindFirstChild("Controls")
                local press=controls and type(getsenv)=="function"and getsenv(controls).onJumpRequest
                assert(type(press)=="function","Native glider input unavailable")
                atlasAccess(press)
            end,
            jump=function()
                local controls=player.PlayerScripts:FindFirstChild("Controls")
                assert(controls and type(getsenv)=="function","Native jump input unavailable")
                local press=getsenv(controls).onJumpRequest
                assert(type(press)=="function","Native jump controller unavailable")
                local h=player.Character:FindFirstChildOfClass("Humanoid")
                assert(h and h.FloorMaterial~=Enum.Material.Air,"Ordinary jump requires actual ground")
                atlasAccess(press)
                -- Controls owns parachute input; Roblox's normal Humanoid
                -- jump flag supplies takeoff, as in the supplied Atlas source.
                h.Jump=true
            end,
            drop=function(target)
                local h=player.Character:FindFirstChildOfClass("Humanoid")
                h:MoveTo(target)
                local deadline=os.clock()+8
                while (root().Position-target).Magnitude>10 or math.abs(root().Position.Y-target.Y)>3 or h.FloorMaterial==Enum.Material.Air do
                    pauseCheckpoint();assert(os.clock()<deadline,"Native descent landing not confirmed")
                    game:GetService("RunService").Heartbeat:Wait()
                end
            end,
            alive=function(cfg)return (atlasWindow(uiParent())~=nil)and type(cfg.vars)=="table"end,
            root=root,character=function()return player.Character end,
            humanoid=function()return player.Character:FindFirstChildOfClass("Humanoid")end,
            check=pauseCheckpoint,clock=os.clock,wait=function()game:GetService("RunService").Heartbeat:Wait()end,
            gate=walkGate,closedGates=function()
                local blocked={};local stats=Cache:Get()
                for _,gate in ipairs(workspace.Gates:GetChildren())do
                    local req=gate:FindFirstChild("Requirements")
                    if req then
                        local ok,allowed=pcall(function()return Reqs.Check(stats,loadModule(req))end)
                        if not ok or allowed~=true then blocked[#blocked+1]=gate end
                    end
                end
                return blocked
            end,call=function(f,p)return atlasAccess(f,p)end},createFeatherAtlasPath,createAtlasWalkFollow,createFeatherShopGlide,createFeatherStarCannon)
    end
end
function starTravel.padHeight(part)
    local cf,size=part.CFrame,part.Size
    return math.abs(cf.RightVector.Y)*size.X/2+math.abs(cf.UpVector.Y)*size.Y/2
        +math.abs(cf.LookVector.Y)*size.Z/2
end
function starTravel.reachable(part)
    local character=player.Character
    local r=characterRoot()
    local h=character and character:FindFirstChildOfClass("Humanoid")
    local function grounded()
        return r and h and characterRoot()==r and h.FloorMaterial and h.FloorMaterial~=Enum.Material.Air
            and not hasNativeGlider(character)and not r:FindFirstChild("SteeringVelocity")
    end
    if not grounded()then return false end
    local from=r.Position
    local hall=from.X>=50 and from.X<=270 and from.Y>=62 and from.Y<=88 and from.Z>=250 and from.Z<=450
    if not hall and not starTravel.available()then return false end
    local target=part.Position+Vector3.new(0,starTravel.padHeight(part)+3,0)
    local last=starTravel.blocked
    if last and last.root==r and last.part==part and last.hall==hall and (last.target-target).Magnitude<.1
        and last.power==h.JumpPower and last.speed==h.WalkSpeed and (last.from-from).Magnitude<32 then return false end
    starTravel.prepare()
    local path=featherPlan(target,{Destination=part:GetFullName()})
    -- Equipment is only an eligibility check. Require a real route, and
    -- don't repeat a failed search until the approach or capability changes.
    if type(path)~="table"or #path==0 then
        starTravel.blocked={root=r,part=part,hall=hall,target=target,from=from,power=h.JumpPower,speed=h.WalkSpeed}
        return false
    end
    starTravel.blocked=nil
    return grounded()and (r.Position-from).Magnitude<32 and (hall or starTravel.available())
end
local function move(part,pickup)
    -- Only a literal boolean opts into token pickup; ignore leaked helper varargs.
    pickup=pickup==true
    checkStop()
    if typeof(part)=="Vector3" then error("Full Hive movement requires a verified destination part") end
    assert(part and part:IsA("BasePart"),"Invalid movement destination")
    local destination=part:GetFullName()
    local allowed,requirement=assistAreaAllowed(part)
    local gummy=destination==starTravel.gummyPath
    local gummyPad=gummy and gummyStandingPoint(part)
    if allowed and gummy and not gummyPad then allowed,requirement=false,"Gummy Bee standing pad"end
    if not allowed then
        failedTravelTarget=nil
        Report.Movement={Destination=destination,EntryBlocked=true,Requirement=requirement,Arrived=false}
        error(MOVEMENT_TIMEOUT,0)
    end
    acquire()
    if cleanupMove then cleanupMove();cleanupMove=nil end
    -- Stop the previous native destination after verified pause, before graph
    -- search can yield. A reused lease also needs a fresh landing observation.
    local walkingHumanoid,walkingRoot=awaitWalkingSupport()
    walkingHumanoid:MoveTo(walkingRoot.Position)
    game:GetService("RunService").Heartbeat:Wait()
    walkingHumanoid,walkingRoot=awaitWalkingSupport()
    walkingHumanoid:MoveTo(walkingRoot.Position)
    if destination=="Workspace.Toys.Blender.Platform"then
        local gates=workspace:FindFirstChild("Gates")
        local gate=gates and gates:FindFirstChild("15 Bee Gate")
        local req=gate and gate:FindFirstChild("Requirements")
        local ok,allowed=pcall(function()return req and Reqs.Check(Cache:Get(),loadModule(req))end)
        if not ok or allowed~=true then
            Report.Movement={Destination=destination,EntryBlocked=true,Requirement="15 Bee Gate"}
            error(MOVEMENT_TIMEOUT,0)
        end
    end
    local shop=ProgressionPolicy.shopByPath[destination]
    Report.Activity=pickup and "Moving to a treasure token"
        or destination:match("^Workspace%.HivePlatforms%.") and "Moving to your hive"
        or gummy and "Walking to the Gummy Lair entrance"
        or shop and ("Walking to "..FeatherWindUI.shopLabel(shop))
        or "Moving to "..movementPlace(destination)
    local hivePad=destination:match("^Workspace%.HivePlatforms%.")~=nil
    if hivePad and lastInteractionPart==part and hiveFloor()==part and distance(part)<=math.min(Config.NearDistance,6)then
        local h=player.Character:FindFirstChildOfClass("Humanoid")
        if h and h.FloorMaterial and h.FloorMaterial~=Enum.Material.Air
            and not hasNativeGlider(player.Character)and not root():FindFirstChild("SteeringVelocity")then
            near(part)
            return
        end
    end
    -- Gear shops use a walkable point inside the actual shop floor. Dispensers
    -- are rotated pads and keep their own center target.
    interactionGoalPart=not pickup and shop and shop~="DiamondMaskShop"
        and not destination:find(".round peace",1,true) and part or nil
    local blender=destination=="Workspace.Toys.Blender.Platform"
    local r=root()
    -- Hive and Blender pads are rotated: local Size.Y is not their world height.
    local height=starTravel.padHeight(part)
    local target=gummyPad or pickup and part.Position or part.Position+Vector3.new(0,height+3,0)
    -- Native shop Terrain parts describe the entire interaction volume, not a roof to stand on.
    if not pickup and part.Name=="Terrain"
        and part.Parent and part.Parent.Parent==workspace:FindFirstChild("Shops")then
        local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.RespectCanCollide=true
        params.FilterDescendantsInstances={workspace.Map,workspace.Decorations,workspace.Terrain}
        local floor=workspace:Raycast(part.Position,Vector3.new(0,-math.max(30,height*2+10),0),params)
        assert(floor and floor.Normal.Y>.5,"Shop floor support unavailable")
        target=floor.Position+Vector3.new(0,3,0)
    end
    Report.Movement={Destination=part:GetFullName(),Shop=shop and FeatherWindUI.shopLabel(shop),Target=tostring(target),StartedAt=os.time(),
        Distance=(target-r.Position).Magnitude,Arrived=false,
        PreciseGoal=not pickup and (shop~=nil or hivePad or blender or gummy)}
    do
        starTravel.prepare()
        local from=root().Position
        local ok,why=pcall(featherWalk,target,Report.Movement)
        local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if h then h:MoveTo(root().Position)end
        if not ok then
            if why==PAUSE_REQUESTED or env.FullHiveStop then error(why,0)end
            failedTravelTarget=target
            Report.Movement.Failure=tostring(why);Report.Movement.FailurePosition=tostring(root().Position)
            Report.Movement.RouteCoordinates=routeCoordinates(Report.Movement.Failure,from,target)
            error(MOVEMENT_TIMEOUT,0)
        end
        Report.Movement.Arrived=true;Report.LastMovementArrival=destination
        Report.Movement.Distance=(root().Position-target).Magnitude
        return
    end
end

local function jellyAvailable()
    local jelly=env.FullHiveAutoJelly
    local ok,snapshot=false,nil
    if not jelly and createAutoJellyNative and Cache then
        ok,jelly=pcall(createAutoJellyNative.create,RS,Cache,loadModule,getconnections,createAutoJellyController)
        if ok then env.FullHiveAutoJelly=jelly else snapshot=jelly;jelly=nil end
    end
    if type(jelly)=="table" and type(jelly.snapshot)=="function" and type(jelly.read)=="function"
        and type(jelly.begin)=="function" and type(jelly.endStage)=="function" and type(jelly.restore)=="function" then
        ok,snapshot=pcall(jelly.snapshot)
    end
    if ok and type(snapshot)=="table" and type(snapshot.enabled)=="boolean"
        and type(snapshot.requireGiftedOnly)=="boolean" and type(snapshot.selected)=="table" then
        Report.JellyBlocked=nil
        return snapshot
    end
    Report.JellyBlocked=type(snapshot)=="string"and ("Rolling paused â€¢ "..snapshot:sub(1,120))
        or "Auto Jelly controls unavailable. Rolls and roll refills paused."
    return nil
end
local function mode(name,p,item)
    acquire()
    previousSettings=previousSettings or assert(jellyAvailable(),Report.JellyBlocked)
    Report.DiscoveryGiftedRoll=nil
    if item=="StarJelly"then
        env.FullHiveAutoJelly.endStage()
        local state=env.FullHiveAutoJelly.read()
        assert(state.enabled==false and state.requireGiftedOnly==false and state.untilMythic~=true
            and type(state.selected)=="table"and next(state.selected)==nil,
            "Native Auto Jelly OFF was not confirmed for Star Jelly")
        Report.AnyMythicRoll=nil;Report.GiftedOnlyRoll=nil;Report.RecoveryAutoJelly=nil
        Report.RequireGiftedRoll=false;Report.RollTargets={};Report.RollMode="off"
        return
    end
    local recovery=p and (p.collectorFallback or Policy.isRecoveryTask(rollTask))
        and not p.basicCleanup and not p.starter and not(p.target and p.target.bee.Type=="Basic")
    local giftedOnly=p and p.legendaryHunt==true
    local anyMythic=p and not p.basicCleanup and not(p.target and p.target.bee.Type=="Basic")
        and (p.discoveryPrerequisites or p.blueQuotaActive and not p.ssaStatsReady and not recovery
        or p.discoveryLease and p.discoveryLease.Phase=="acquire"
        and (p.discoveryMythic or rollTask and rollTask.DiscoveryMythic))
    Report.AnyMythicRoll=nil
    if anyMythic then
        Report.RequireGiftedRoll=true;Report.GiftedOnlyRoll=nil;Report.DiscoveryGiftedRoll=true;Report.RecoveryAutoJelly=nil
        local configured=env.FullHiveAutoJelly.beginGiftedOrMythic(p.stage.."/discovery-gifted-or-mythic")
        Report.RollTargets=createAutoJellyController.listSet(configured.selected);Report.RollMode="gifted";return
    end
    Report.GiftedOnlyRoll=giftedOnly or nil
    Report.RecoveryAutoJelly=recovery or nil
    if recovery then name="recovery" end
    if name=="off" then
        env.FullHiveAutoJelly.endStage()
        Report.RollTargets={}
    else
        local targets=giftedOnly and {} or recovery and {"Bubble","Frosty"}or Policy.jellyTargets(p,rollTask,Types)
        assert(#targets>0 or giftedOnly,"No verified Auto Jelly objective")
        local normalBlue=p.blueQuotaActive==true and not recovery and not p.discoveryLease
            and not p.discoveryMythic and not(rollTask and rollTask.DiscoveryMythic)and #targets>0
        for _,target in ipairs(targets)do
            if target~="Tadpole"and target~="Buoyant"then normalBlue=false end
        end
        local requireGifted=not normalBlue and (not recovery or p.recoveryGifted==true)
        Report.RequireGiftedRoll=requireGifted
        env.FullHiveAutoJelly.begin(targets,p.stage.."/"..tostring(p.reason),{giftedOnly=giftedOnly,gifted=requireGifted})
        Report.RollTargets=targets
    end
    Report.RollMode=name
end
local function finishSettingsCleanup(desired)
    if not desired then return end
    assert(env.FullHiveAutoJelly,"Native Auto Jelly UI unavailable during cleanup")
    local ok,why=pcall(function()env.FullHiveAutoJelly.restore(desired)end)
    if not ok then error(why,0)end
end
local function release()
    Report.RollLeaseHeld=false
    if cleanupMove then cleanupMove(); cleanupMove=nil end
    local shouldRestore=leased or env.FullHiveAtlasOwned==true
    if not shouldRestore then return end
    local errors={}
    local hadLease=leased
    local stop=env.FullHiveStop; env.FullHiveStop=false
    -- Finish owned settings cleanup before handing movement back to Atlas.
    if hadLease and previousSettings and not env.FullHivePending and not env.AutoHivePendingRequest
        and not env.FullHiveUncertain and not env.AutoHiveUncertain then
        local settingsOk,settingsErr=pcall(finishSettingsCleanup,previousSettings)
        if not settingsOk then errors[#errors+1]=settingsErr==STATS_READ_TIMEOUT
            and "Player stats read timed out during settings cleanup; pending read retained"or tostring(settingsErr)end
    end
    if #errors>0 then
        env.FullHiveStop=stop
        Report.CleanupError=table.concat(errors,"; ")
        Report.AtlasHoldReason="Rolling settings cleanup unconfirmed; Atlas remains paused"
        return
    end
    local ok,err=pcall(setAtlas,previousAtlas==true)
    if not ok then errors[#errors+1]=tostring(err)else env.FullHiveAtlasOwned=false end
    env.FullHiveStop=stop
    leased=false
    previousSettings=nil
    if #errors>0 then Report.CleanupError=table.concat(errors,"; "); warn("[Full Hive] Cleanup: "..Report.CleanupError) end
end
local function releaseIdle()
    if leased and (rollTask or basicLock) and not env.FullHiveStop and not Report.PauseRequested
        and not env.FullHivePending and not env.AutoHivePendingRequest
        and not env.FullHiveUncertain and not env.AutoHiveUncertain
        and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning and not Report.CleanupError then
        Report.RollLeaseHeld=true
        return
    end
    release()
end
local function scan(s)
    return Policy.snapshot(s,Types)
end
local function progressionToyPart(name)
    local toys=workspace:FindFirstChild("Toys")
    local toy=toys and toys:FindFirstChild(name)
    local part=toy and toy:FindFirstChild("Platform")
    return part and part:IsA("BasePart") and part or nil
end

dispatchLocationCheck=function(name,args)
    local part
    if name=="BlenderCommand"then part=assert(progressionToyPart("Blender"),"Blender platform unavailable")
    elseif name=="ToyEvent"then part=assert(progressionToyPart(args[1]),"Toy platform unavailable")
    elseif name=="NectarCondenser"then part=assert(progressionToyPart("Nectar Condenser"),"Nectar Condenser platform unavailable")
    elseif name=="ConstructHiveCellFromEgg"then part=hiveFloor()
    elseif name=="ItemPackageEvent"then part=assert(lastInteractionPart,"Shop arrival has not been verified")
    end
    if part then near(part)end
end

local function blueQuotaActive(s)
    local m=env.FullHiveRebuildMilestone
    return Policy.blueQuotaReady(s)or m and m.Owner==player.UserId and m.State=="complete"
        and StarState.read(s).ready==true or false
end
local function postStarRebuildPlan(s)
    if not Config.Layout50 or not Types or not StarState or type(StarState.read)~="function"or not StarState.read(s).ready then return nil end
    local cells,slots=scan(s)
    if slots<44 then return nil end
    return Policy.plan(cells,Types,{slots=slots,starUsed=starEggUses(s),layout50=true,rebuildPriority=true,
        blueQuotaActive=blueQuotaActive(s),
        eggs=s.Eggs,jelly=s.Eggs.RoyalJelly or 0,honey=s.Honey or 0,activeRollTask=rollTask,activeDiscoveryLease=discoveryLease})
end
local function postStarRebuild(s)
    local p=postStarRebuildPlan(s)
    return p~=nil and p.blueQuotaActive~=true and not p.honeyRebuildComplete and not p.complete and (p.target~=nil or p.growth.Empty>0 or p.capacityStatus.Capacity<50)
end
local function eventStarHoney(s)
    local pg=Report.Progression or{}
    Report.EventStarTreatFunding=nil
    if not Config.AutoPurchase or not pg.DiscoveryPreparation or not Types
        or FeatherWindUI.giftedDiscoveryCount(s,Types)>=40 or (s.Eggs.StarTreat or 0)>0 then return 0 end
    local nextEvent=Policy.eventGiftTarget(scan(s))
    local target=nextEvent and nextEvent.bee.Type
    if not target then return 0 end
    local tickets=math.max(0,(s.Eggs.Ticket or 0)-((pg.ReservedItems or{}).Ticket or 0))
    if tickets<500 or tickets>=1000 then return 0 end
    local ok,quote=pcall(function()return Packages.GetCost(fixedShopPackage("Ticket",500,"TicketDispenser"),s)end)
    if not ok or not quote or quote.Category~="Honey"or type(quote.Amount)~="number"or quote.Amount<=0 or quote.Amount==math.huge then return 0 end
    Report.EventStarTreatFunding={Target=target,Tickets=tickets,Pack=500,Honey=quote.Amount}
    return quote.Amount
end
local function hiveHoneyReserve(s,excludeEvent)
    local reserve=Config.HoneyReserve
    if postStarRebuild(s)then return reserve end
    if Report.SavingStarEggHoney and not env.FullHiveStarRunning then
        reserve=math.max(reserve,Config.StarEggHoney)
    end
    if progression then
        local decision=progression.inspect(s)
        reserve=math.max(reserve,decision.reserveHoney or 0)
    end
    return reserve+(not excludeEvent and eventStarHoney and eventStarHoney(s)or 0)
end
local function jellyHoneyReserve(s)
    local reserve=hiveHoneyReserve(s)
    local target=Config.AutoAmulets and AmuletPolicy.starTarget(
        type(s.DiscGiftTypes)=="table"and #s.DiscGiftTypes or nil,(s.Amulets or{}).Star)
    local amulet=target and target.price or 0
    Report.JellyAmuletReserve=amulet>0 and amulet or nil
    -- Keep the generator's own affordability check independent: reserving its
    -- price here protects jelly purchases without charging the amulet twice.
    return reserve+amulet
end
local function classifyJellyBatch(batch,s)
    if batch and batch.Recovery==nil then
        local _,slots=scan(s)
        batch.Recovery=type(batch.Amount)=="number"and batch.Amount>0 and batch.Amount<=100 and Policy.refill(slots)>100
        batch.LegacyRecoveryClassified=true
    end
    return batch
end
local function retireRecoveryBatch(batch,s)
    assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
        and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
        "Unresolved action blocks recovery budget closure")
    batch.ClosedRecovery=true;batch.Remaining=s.Eggs.RoyalJelly or 0
    batch.CloseReason="collector-recovery-complete"
    env.FullHiveLastRecoveryBatch=batch
    env.FullHiveJellyBatch=nil;Report.JellyBatch=nil
    Report.RecoveryBatchClosed={Remaining=batch.Remaining,Amount=batch.Amount}
end
local function activeJellyBatch(s)
    local batch=env.FullHiveJellyBatch
    local h=hive()
    if batch and batch.Version==1 and batch.Owner==player.UserId
        and batch.Job==game.JobId and batch.Hive==(h and h.Name)
        and not batch.ClosedRecovery and (s.Eggs.RoyalJelly or 0)>0 then return classifyJellyBatch(batch,s) end
end
local function context(s,slots)
    local stage=Policy.stage({slots=slots,starUsed=starEggUses(s)})
    local jelly=s.Eggs.RoyalJelly or 0
    local bought=s.Totals and s.Totals.Purchases and s.Totals.Purchases.Eggs or {}
    local usable=math.max(0,(s.Honey or 0)-jellyHoneyReserve(s))
    local used=starEggUses(s)
    local legendaryRoute
    if StarState then legendaryRoute=Policy.legendaryRoute(StarState.read(s),s.Eggs.Star or 0) end
    local retirements=background and background.hiveRetirements(s)or{}
    local quotaRolling=Policy.quotaRolling(Policy.snapshot(s,Types),{slots=slots,starUsed=used,questRetired=retirements,layout50=Config.Layout50==true})
    local pack={Category="Accessory",Type="Porcelain Port-O-Hive"}
    local hasOK,owned=pcall(Packages and Packages.PlayerHas,pack,s)
    local equipOK,equipped=pcall(Packages and Packages.PlayerHasEquipped,pack,s)
    local quotaRefillAllowed=Policy.quotaRefillAllowed(slots,hasOK and owned,equipOK and equipped)
    local normalRefill=quotaRolling and 50 or Policy.refill(slots)
    local collectorFallback=Policy.collectorRecovery(slots,1,usable,
        bought.RoyalJelly or 0,env.FullHiveCollectorFallback==true,jelly,normalRefill)
    local batch=activeJellyBatch(s)
    local bubbleMaskOwned=Packages and Packages.PlayerHas({Category="Accessory",Type="Bubble Mask"},s)==true
    -- Honey for the NEXT refill must not downgrade a batch already admitted.
    -- A full normal amount or affordable remaining top-up precedes recovery.
    -- Recheck the missing amount after each pack, not the cost of a new batch.
    if (batch and not batch.Recovery)
        or (bubbleMaskOwned and (s.Eggs.StarJelly or 0)>0 and #Policy.starJellyMissing(Policy.snapshot(s,Types))>0 and Policy.starJellyUpgradeTask(rollTask))
        or (env.FullHiveCollectorFallback~=true and jelly>=normalRefill) then
        collectorFallback=false
    end
    return {postStarReady=StarState and StarState.read(s).ready==true,blueQuotaActive=blueQuotaActive(s),rebuildPriority=postStarRebuild(s),quotaRefillAllowed=quotaRefillAllowed,layout50=Config.Layout50==true,activeRollTask=rollTask,slots=slots,starUsed=used,jelly=jelly,honey=s.Honey or 0,legendaryChoice=legendaryChoice,legendaryRoute=legendaryRoute,nextFlexible=nextFlexible,
        activeDiscoveryLease=discoveryLease,questRetired=retirements,bubbleMaskOwned=bubbleMaskOwned,
        ssaStatsReady=Policy.blueQuotaReady(s)and AmuletPolicy.starGood(AmuletPolicy.read((s.Amulets or{}).Star))==true,
        discoveryPrerequisites=StarState.read(s).ready==true and not MythicDiscovery.completion(s,Types),
        discoveryIgnoreDemon=player.UserId==3552886716 and StarState.read(s).ready==true,
        discoverySeen=slots>=46 and MythicDiscovery.discovered(s,Types)or nil,
        collectorFallback=collectorFallback,enforceGrowth=true,eggs=s.Eggs,
        canRefill30k=Config.AutoPurchase and usable>=Policy.jellyCost(bought.RoyalJelly or 0,30000)}
end
local function plan(s,publishGoal)
    local cells,slots=scan(s)
    local ctx=context(s,slots)
    local p=Policy.plan(cells,Types,ctx)
    Report.Layout50=p.layout
    Report.BlueQuotaActive=p.blueQuotaActive
    Report.PostStarHoneyRebuild=p.layout50 and p.blueQuotaActive==false and not p.honeyRebuildComplete or false
    Report.PostStarHoneyRebuildComplete=p.honeyRebuildComplete==true
    Report.StarEggRoute=ctx.legendaryRoute
    -- The exception activates only when the actual Star handoff is funded,
    -- has a verified egg budget and still has a missing gifted Mythic outcome.
    local starEligible=p.starCollectorsHeld
        and(s.Honey or 0)>=(Config.StarEggHoney or 100000000000)
    local starCoverage=starEligible and StarState.coverage(cells,Types)
    if starEligible and StarState.budget(s,2)>0 and #starCoverage.missingMythics>0
        and Policy.count(cells,"Basic",true)>0 then
        ctx.starPrepare=true
        p=Policy.plan(cells,Types,ctx)
        local safe={};for _,c in ipairs(p.candidates)do safe[Policy.key(c)]=true end
        local space=StarState.slotPressure(cells,Types,safe,#starCoverage.missing+1)
        ctx.starReleased=space.shortfall==0 and space.released or{}
        p=Policy.plan(cells,Types,ctx)
        Report.StarSlotPressure={Needed=space.needed,Shortfall=space.shortfall,Released=space.released}
    else Report.StarSlotPressure=nil end
    if ctx.collectorFallback and #p.fallbackCandidates==0 then
        ctx.collectorFallback=false
        p=Policy.plan(cells,Types,ctx)
    end
    local h=hive()
    local validLease=discoveryLease and discoveryLease.Owner==player.UserId and discoveryLease.Job==game.JobId
        and discoveryLease.Hive==(h and h.Name)
    if discoveryLease and not validLease then
        p.target=nil;p.rollBlocked=true;p.complete=false
    elseif validLease then
        MythicDiscovery.applyLease(p,cells,discoveryLease,MythicDiscovery.discovered(s,Types))
        ctx.collectorFallback=false
    end
    if not Config.DryRun then env.FullHiveCollectorFallback=p.collectorFallback or nil end
    if rollTask then
        local current
        for _,c in ipairs(cells) do if c.x==rollTask.x and c.y==rollTask.y then current=c; break end end
        local h=hive()
        local invalid=rollTask.Version~=2 or rollTask.Owner~=player.UserId or rollTask.Hive~=(h and h.Name)
            or rollTask.Job~=game.JobId
        local done,why,safe
        if not invalid and p.collectorFallback and current and Policy.isUsableCollector(current,cells,p)
            and not Policy.isRecoveryTask(rollTask) then
            done,why=true,"collector-held-during-recovery"
        elseif not invalid and not rollTask.BasicCleanup and p.collectorFallback and current and not Policy.isUsableCollector(current,cells,p)
            and Policy.rollTaskSafe(rollTask,current,cells,Types,p) then
            -- The existing coordinate stays leased, but an older gifted task
            -- must adopt recovery mode before its next request.
            if p.collectorQuotaPriority then rollTask.Mode,rollTask.Reason="off","collector-fallback"
            else rollTask.Mode,rollTask.Reason=Policy.recoveryMode(ctx.honey)end
        end
        if not invalid and not done then done,why,safe=Policy.reconcileRollTask(rollTask,current,cells,Types,p) end
        if invalid or done then
            if why=="normal-basic-priority"or why=="normal-basic-replaced"or why=="target-now-reserved" or why=="star-legendary-coverage" or why=="post-star-rebuild-complete"or p.layout50 and why=="layout-force-held" then
                assert(not env.FullHivePending and not env.AutoHivePendingRequest
                    and not env.FullHiveUncertain and not env.AutoHiveUncertain
                    and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                    "Reserved target has unresolved work; lease preserved")
                env.FullHiveJellyBatch=nil; Report.JellyBatch=nil
            end
            Report.LastCompletedTarget={X=rollTask.x,Y=rollTask.y,Reason=invalid and "hive-or-stage-changed" or why}
            if rollTask.LegendaryHunt then legendaryChoice=math.random()end
            if invalid or not Policy.isRecoveryTask(rollTask) then
                env.FullHiveJellyBatch=nil; Report.JellyBatch=nil
            end
            rollTask=nil; env.FullHiveRollTask=nil; Report.ActiveTarget=nil
        else
            if not safe then
                -- Preserve the unfinished coordinate and admission. A later
                -- fresh snapshot may make it usable; never spend or switch now.
                p.target=nil;p.reason="waiting-safe-roll-target";p.rollBlocked=true
                Report.RollTargetBlocked={X=rollTask.x,Y=rollTask.y,Reason="Target is currently unsafe"}
            else
                Report.RollTargetBlocked=nil
                p.target=current
                p.reason=rollTask.Reason
                p.mode=rollTask.Mode
                p.legendaryHunt=rollTask.LegendaryHunt==true
                if rollTask.DiscoveryMythic then p.complete=false end
                if Policy.isRecoveryTask(rollTask) and Policy.refill(slots)>100 then
                    p.collectorFallback=true; env.FullHiveCollectorFallback=true
                end
            end
            Report.ActiveTarget={X=rollTask.x,Y=rollTask.y,Reason=rollTask.Reason,StartedType=rollTask.StartedType}
        end
    end
    local admitted=activeJellyBatch(s)
    if admitted and admitted.Recovery and not p.collectorFallback and not rollTask and not Config.DryRun
        and not env.FullHivePending and not env.AutoHivePendingRequest
        and not env.FullHiveUncertain and not env.AutoHiveUncertain
        and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning then
        -- Close only after task reconciliation. Unsafe unfinished leases and
        -- unresolved receipts retain their exact admission until resolved.
        retireRecoveryBatch(admitted,s)
    end
    if not rollTask then Report.RollTargetBlocked=nil end
    if p.quotaRolling then
        p.mode="off"
        if rollTask then rollTask.Mode="off"end
    end
    Report.CollectorFallback=p.collectorFallback
    Report.CollectorQuotaPriority=p.collectorQuotaPriority==true
    Report.CollectorRecoveryDeferred=nil
    if not p.collectorQuotaPriority and #p.fallbackCandidates>0 then
        if Policy.count(cells,"Baby")<4 or Policy.count(cells,"Music")<4 or Policy.count(cells,"Shy")<3 then
            Report.CollectorRecoveryDeferred="Recovery quota: Baby "..Policy.count(cells,"Baby").."/4 â€¢ Music "..Policy.count(cells,"Music").."/4 â€¢ Shy "..Policy.count(cells,"Shy").."/3"
        elseif p.discoveryLease then Report.CollectorRecoveryDeferred="SSA task owns the borrowed slot; recovery cannot replace it"
        elseif p.layout50 then Report.CollectorRecoveryDeferred="Post-Star hive planner is active"end
    end
    Report.SafeNonCollector=#p.fallbackCandidates
    Report.NormalRefillAmount=p.quotaRolling and 50 or Policy.refill(slots)
    Report.RefillAmount=Policy.refillFor(slots,p.collectorFallback,p.quotaRolling,p.discoveryLease and p.discoveryLease.Phase)
    Report.RefillMode=p.quotaRolling and "force-quota-50" or p.collectorFallback and "fallback-100" or (slots==43 and "normal-2000" or "stage-refill")
    if p.discoveryLease and(p.discoveryLease.Phase=="acquire"or p.discoveryLease.Phase=="restore")then
        Report.NormalRefillAmount=10000;Report.RefillAmount=10000;Report.RefillMode="ssa-mythic-10000"
    end
    Report.OwnedJellyMinimum=Policy.ownedJellyMinimum(#cells)
    p.quotaInventoryOnly=Report.OwnedJellyMinimum~=nil
    Report.QuotaRefillBlocked=p.quotaRolling and not ctx.quotaRefillAllowed and not p.quotaInventoryOnly
    Report.QuotaInventoryOnly=p.quotaInventoryOnly
    if p.quotaInventoryOnly then
        Report.NormalRefillAmount=1;Report.RefillAmount=1;Report.RefillMode="force-owned-only"
    end
    Report.StarJelly=s.Eggs.StarJelly or 0
    Report.StarJellyMissing=Policy.starJellyMissing(cells,p)
    Report.StarJellyUpgrade=false -- Only the eight missing gifted Rare/Epic failsafes admit Star Jelly.
    if Policy.singleJelly(cells) then
        p.mode="off"
        Report.RefillAmount=1;Report.RefillMode="single-jelly"
    end
    p.mode=Policy.autoJellyObjective(p,Report.RefillAmount,rollTask)
    if p.discoveryLease and (p.quotaRolling or Policy.singleJelly(cells))then p.mode="off"end
    if rollTask then rollTask.Mode=p.mode end
    Report.BasicCleanup=p.basicCleanup and p.target~=nil or nil
    if publishGoal then Report.JellyGoal={BabyGoal=p.layout50 and p.babyGoal,GiftedTadpole=p.layout50 and Policy.count(cells,"Tadpole",true),TargetType=(rollTask and p.target and rollTask.x==p.target.x and rollTask.y==p.target.y and rollTask.StartedType)or p.target and p.target.bee.Type,DiamondNeeded=p.layout and Policy.count(cells,"Diamond",true)<p.layout.Diamond,Stage=p.stage,Reason=p.reason,Mode=p.mode,HasTarget=p.target~=nil,
        ShyQuota=Config.Layout50 and Policy.layoutShyReduced(slots)and 1 or Policy.shyRetired(p.questRetired,slots)and 0 or 3,
        ShyGiftedQuota=Config.Layout50 and Policy.layoutShyReduced(slots),
        WaitingOwned=p.quotaInventoryOnly and (s.Eggs.RoyalJelly or 0)<(Report.OwnedJellyMinimum or math.huge) and not env.FullHiveOwnedJellyBatch,
        OwnedJellyMinimum=Report.OwnedJellyMinimum,
        QuotaInventoryOnly=p.quotaInventoryOnly,
        Item=p.target and Policy.rollItem(cells,s.Eggs,p,rollTask),
        MissingFailsafes=Report.StarJellyMissing,FailsafeGoalsActive=p.failsafeGoalsActive,ForceQuotasReady=p.forceQuotasReady,LegendaryHunt=p.legendaryHunt} end
    p._cells=cells
    return p,cells,slots
end
local function hiveSlotFundingNeeded(s)
    local rebuild=postStarRebuildPlan(s)
    if rebuild and rebuild.blueQuotaActive~=true and not rebuild.complete and rebuild.target then Report.SavingHiveSlotHoney=nil;return false end
    local needed=progression and type(progression.needsHiveSlot)=="function"and progression.needsHiveSlot(s)==true or false
    Report.SavingHiveSlotHoney=needed and true or nil
    Report.SlotFundingTarget=needed and ((s and s.UnlockedCells or Report.Slots or 0)+1) or nil
    Report.SlotFundingPrice=needed and Report.NextHiveSlotPrice or nil
    return needed
end
local function discoveryOwnedJelly(s)
    if not discoveryLease or discoveryLease.StarTreatFunded~=true or discoveryLease.Owner~=player.UserId
        or discoveryLease.Job~=game.JobId then return false end
    if discoveryLease.Phase~="acquire"and discoveryLease.Phase~="restore"then return false end
    local h=hive()
    if not h or discoveryLease.Hive~=h.Name then return false end
    local report=Report.Progression or{}
    local reserved=report.ReservedItems or{}
    if(reserved.RoyalJelly or 0)>0 then return false end
    if discoveryLease.Phase~="restore"and not MythicDiscovery.fundedSSA(s,scan(s),Types,
        {discoveryPreparation=report.DiscoveryPreparation,reservedItems=reserved,
            layoutEvents=Policy.eventKeeps})then return false end
    return (s.Eggs.RoyalJelly or 0)>(reserved.RoyalJelly or 0)
end
local function jellyBatchReady(s)
    local inventory=s.Eggs.RoyalJelly or 0
    local function ownedReady(available,minimum)
        local h=hive()
        local batch=env.FullHiveOwnedJellyBatch
        if batch and (batch.Owner~=player.UserId or batch.Job~=game.JobId or batch.Hive~=(h and h.Name))then batch=nil end
        if available<=0 then env.FullHiveOwnedJellyBatch=nil;return false end
        minimum=minimum or Policy.ownedJellyMinimum(#scan(s))
        if not batch and Policy.ownedJellyReady(available,minimum,false)then
            batch={Owner=player.UserId,Job=game.JobId,Hive=h and h.Name,StartedWith=available}
            env.FullHiveOwnedJellyBatch=batch
        end
        return Policy.ownedJellyReady(available,minimum,batch~=nil)
    end
    local refill=env.FullHivePurchasedJellyBatch
    local ownedHive=hive()
    if refill and refill.Owner==player.UserId and refill.Job==game.JobId
        and refill.Hive==(ownedHive and ownedHive.Name)and not refill.ClosedRecovery then
        classifyJellyBatch(refill,s)
        if refill.Recovery and Report.CollectorFallback~=true then
            if Policy.isRecoveryTask(rollTask)then return false end
            retireRecoveryBatch(refill,s)
        end
        if not refill.ClosedRecovery and inventory>0 then
            refill.Remaining=inventory
            env.FullHiveJellyBatch=refill
            Report.JellyBatch={Amount=refill.Amount,Remaining=inventory,StartedAt=refill.StartedAt}
            if not refill.Recovery then Report.RecoveryBatchClosed=nil end
            return true
        end
        if not refill.ClosedRecovery then env.FullHivePurchasedJellyBatch=nil end
    end
    Report.DiscoveryOwnedJelly=discoveryOwnedJelly and discoveryOwnedJelly(s)==true or false
    if Report.DiscoveryOwnedJelly then return ownedReady(inventory,10) end
    if type(s.Honeycomb)=="table" and Policy.singleJelly(scan(s)) then
        env.FullHiveJellyBatch=nil;Report.JellyBatch=nil
        return ownedReady(inventory)
    end
    if Report.QuotaInventoryOnly then
        local freshPlan=plan(s)
        if freshPlan.quotaInventoryOnly then
            return ownedReady(inventory-(((Report.Progression or {}).ReservedItems or {}).RoyalJelly or 0))
        end
    end
    local target=Report.RefillAmount
    if Report.RefillMode=="single-jelly" then
        plan(s);target=Report.RefillAmount
        if target==1 then return false end
    end
    local recovery=Report.CollectorFallback==true
    local h=hive()
    local batch=env.FullHiveJellyBatch
    local valid=activeJellyBatch(s)~=nil
    if not valid then
        batch=nil; env.FullHiveJellyBatch=nil
        -- Only a full refill amount or more can open a new batch. An incidental
        -- +1 gift after an exhausted batch cannot restart an exhausted Auto Jelly batch.
        if inventory>=target and inventory>0 then
            batch={Version=1,Owner=player.UserId,Job=game.JobId,Hive=h and h.Name,
                Amount=target,Remaining=inventory,Recovery=recovery,
                StartedAt=os.time()}
            env.FullHiveJellyBatch=batch
            if not recovery then Report.RecoveryBatchClosed=nil end
        end
    end
    if batch then batch.Remaining=inventory end
    Report.JellyBatch=batch and {Amount=batch.Amount,Remaining=inventory,StartedAt=batch.StartedAt} or nil
    return batch~=nil
end
local function jellyBatchSpent(remaining)
    if remaining==0 then env.FullHiveOwnedJellyBatch=nil end
    local batch=env.FullHiveJellyBatch
    if batch then batch.Remaining=remaining end
    if remaining==0 then env.FullHiveJellyBatch=nil; Report.JellyBatch=nil end
end
local function initializeProgression()
    if not ProgressionPolicy or not createProgressionFacts or not createProgression then return end
    local reader=atlasValues
    assert(type(reader)=="function" and type(getconnections)=="function","Atlas spending controls cannot be verified on this executor")
    atlasFarmOnly=createAtlasProgressionControl({core=uiParent(),
        nativeRows=function(disabled)return atlasV12.rows(disabled)end,
        nativeSet=function(row,value)return atlasV12.set(row,value)end,
        findLabels=function(text) return findText(uiParent(),text) end,
        window=function() return atlasWindow(uiParent()) end,
        upvalues=reader,connections=getconnections,activate=activate})
    local lastGateRefresh
    local function gateOpen(gateName,s)
        local gates=workspace:FindFirstChild("Gates")
        local gate=ProgressionPolicy.shopGate(gates,gateName,loadModule)
        local requirements=gate and gate:FindFirstChild("Requirements")
        local door=gate and gate:FindFirstChild("Door")
        if not requirements or not door or not door:IsA("BasePart")
            or Reqs.Check(s,loadModule(requirements))~=true then return false end
        if door.CanCollide and (lastGateRefresh==nil or os.clock()-lastGateRefresh>=10)
            and not Config.DryRun then
            lastGateRefresh=os.clock()
            local manager=RS:FindFirstChild("GateManager")
            if manager then
                -- The game's own refresh checks the current stats for every gate.
                -- Newly discovered bees need not trigger that refresh immediately.
                loadModule(manager).UpdateGateColors()
            end
        end
        return not door.CanCollide
    end
    local function shopAccess(shop,s)
        local gates=ProgressionPolicy.shopGates[shop]
        for _,gateName in ipairs(gates or{})do if not gateOpen(gateName,s)then return false end end
        return true
    end
    env.FullHiveMaterialFarm=env.FullHiveMaterialFarm or {}
    local function fieldAccess(callback,...)
        local getIdentity=getthreadidentity or getidentity
        local setIdentity=setthreadidentity or setidentity
        local previous=type(getIdentity)=="function" and getIdentity() or nil
        if type(setIdentity)=="function" then pcall(setIdentity,8) end
        local ok,result=pcall(callback,...)
        if previous and type(setIdentity)=="function" then pcall(setIdentity,previous) end
        Report.MaterialFarmError=not ok and tostring(result) or nil
        return ok and result or nil
    end
    local cachedFieldControl
    local function fieldControl()
        if cachedFieldControl and cachedFieldControl.Parent and MaterialFarm.isMainField(cachedFieldControl)then
            return cachedFieldControl
        end
        local roots={uiParent()}
        for _,tab in ipairs(atlasTabs(roots[1]))do roots[#roots+1]=tab end
        cachedFieldControl=MaterialFarm.mainFieldControl(roots)
        return cachedFieldControl
    end
    materialFarm=MaterialFarm.new({state=env.FullHiveMaterialFarm,
        occupied=function() return #scan(Cache:Get()) end,
        get=function()
            return fieldAccess(function()
            if atlasV12 then
                local field,why,detected=atlasV12.field()
                if detected then assert(field,why);return field end
            end
            local control=fieldControl()
            return control and control.Text:match("^%s*Field:%s*(.-)%s*$")
            end)
        end,
        set=function(field)
            return fieldAccess(function()
            if atlasV12 then
                local observed,why,detected=atlasV12.field(field)
                if detected then assert(observed,why);return observed==field end
            end
            local control=fieldControl()
            if not control or type(getconnections)~="function" then return false end
            if control.Text:match("^%s*Field:%s*(.-)%s*$")==field then return true end
            local objects=MaterialFarm.fieldOptions(control)
            if not objects then return false end
            for _,button in ipairs(objects:GetChildren()) do
                if button:IsA("TextButton") and button.Text:match("^%s*(.-)%s*$")==field then
                    local connections=getconnections(button.MouseButton1Click)
                    if #connections~=1 then return false end
                    connections[1]:Fire()
                    local deadline=os.clock()+1
                    repeat
                        task.wait(0.05)
                    until control.Text:match("^%s*Field:%s*(.-)%s*$")==field or os.clock()>=deadline
                    return control.Text:match("^%s*Field:%s*(.-)%s*$")==field
                end
            end
            return false
            end)
        end,
        allowed=function(route)
            if route.item=="Coconut"then
                -- Coconut has a serialized sprout job; never change Atlas's main field for it.
                return false
            end
            if not route.gate then return true end
            local gates=workspace:FindFirstChild("Gates")
            local gate=gates and gates:FindFirstChild(route.gate)
            local requirements=gate and gate:FindFirstChild("Requirements")
            return requirements and Reqs.Check(Cache:Get(),loadModule(requirements))==true
        end,
    })
    local makeFacts=createProgressionFacts({
        Policy=ProgressionPolicy,Packages=Packages,Recipes=Recipes,Reqs=Reqs,
        Accessories=Accessories,CellTools=CellTools,OsTime=OsTime,Shops=workspace:FindFirstChild("Shops"),
        Hive=hive,HoneyReserve=Config.HoneyReserve,UseBlenderTickets=function() return Config.UseBlenderTickets end,
        Uncertain=function() return env.FullHiveUncertain end,
        Layout50=function()return Config.Layout50==true end,
        HiveRetirements=function(s) return background and background.hiveRetirements(s)or{}end,
        BlenderGoal=function()
            local goal=env.FullHiveBlenderGoal
            if type(goal)=="table"and goal.Owner==player.UserId and goal.Job==game.JobId then return goal end
        end,
        ShopAccess=shopAccess,
        PreviewModel=function(package)
            local definition
            if package.Category=="Accessory" then definition=Accessories.Get(package.Type)
            elseif package.Category=="Collector" then
                local folder=RS:FindFirstChild("CollectorModels")
                return folder and folder:FindFirstChild(package.Type)
            elseif package.Category=="Sprinkler" then
                local module=RS:FindFirstChild("Sprinklers")
                if module then definition=loadModule(module).Get(package.Type) end
            end
            return definition and definition.Model
        end,
    })
    local buffTiles=loadModule(waitForChild(waitForChild(waitForChild(RS,"Gui"),"TileDisplay"),"BuffTile"))
    local function nectarSeconds(name)
        local tile=buffTiles.GetBuffTile(name.." Nectar")
        if not tile then return 0 end
        if type(tile.TimerStart)~="number" or type(tile.TimerDur)~="number" then return nil end
        return math.max(0,tile.TimerStart+tile.TimerDur-OsTime())
    end
    local function buildFacts(s,includeRoute)
        local facts,catalog=makeFacts(s,includeRoute)
        facts.featherPlanters=false
        facts.disablePlanters=false
        local cells,capacity=scan(s)
        local history=StarState.read(s)
        facts.discoveryPreparation=MythicDiscovery.unlocked(history,s,cells,capacity,env.AutoGiftedStarReport,Config.Layout50==true and capacity>=46 and starEggUses(s)>=2,MythicDiscovery.discovered(s,Types),false,player.UserId==3552886716 and history.ready==true)
        if background and (s.Eggs.Gold or 0)>0 then
            facts.questGoldReserve=background.goldEggReserve(s)
        end
        catalog.blenderSpeedUp={perTicket=1}
        for _,nectar in ipairs({"Comforting","Refreshing"}) do
            local item=nectar.."Vial"
            local seconds=nectarSeconds(nectar)
            local key="nectar:"..nectar
            if seconds then
                facts.conditions[key]=(facts.occupied or 0)>=35 and seconds>=43200 and (s.Eggs[item] or 0)<10
                    and OsTime()-(env.FullHiveLastNectarCondenserAt or 0)>=5
            end
            catalog.sources[item]={kind="nectar-vial",id=nectar,nectar=nectar,
                readyCondition=key,part=progressionToyPart("Nectar Condenser")}
        end
        local blenderGate=workspace:FindFirstChild("Gates")
        blenderGate=blenderGate and blenderGate:FindFirstChild("15 Bee Gate")
        local blenderReq=blenderGate and blenderGate:FindFirstChild("Requirements")
        local blenderChecked,blenderAllowed=pcall(function()return blenderReq and Reqs.Check(s,loadModule(blenderReq))end)
        if not blenderChecked or blenderAllowed~=true then
            for item in pairs(catalog.recipes)do
                catalog.recipes[item]=false
                catalog.recipeBlockers[item]="Blender access requires the 15 Bee Gate"
            end
        end
        if facts.discoveryPreparation or history.ready then
            -- Price the combined material queue before granting any priority.
            -- A provisional quote does not change the normal composition gate.
            local quote=table.clone(facts)
            quote.discoveryPreparation=true
            local funding=ProgressionPolicy.plan(quote,catalog)
            funding.layoutEvents=Policy.eventKeeps
            local currentHive=discoveryLease and hive()
            if currentHive and discoveryLease.Owner==player.UserId and discoveryLease.Job==game.JobId
                and discoveryLease.Hive==currentHive.Name then funding.discoveryLease=discoveryLease end
            facts.discoveryFundedException=not facts.pending and not facts.uncertain
                and (not discoveryLease or funding.discoveryLease~=nil)
                and not env.FullHivePending and not env.AutoHivePendingRequest
                and not env.FullHiveUncertain and not env.AutoHiveUncertain
                and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning
                and MythicDiscovery.fundedPostStar(history,s,cells,capacity,env.AutoGiftedStarReport,Types,funding)
            facts.discoveryPreparation=facts.discoveryPreparation or facts.discoveryFundedException==true
            facts.ssaFundedPriority=facts.discoveryPreparation and MythicDiscovery.fundedSSA(s,cells,Types,funding)
        end
        if discoveryLease and discoveryLease.StarTreatFunded==true and discoveryLease.Phase=="restore"
            and discoveryLease.Owner==player.UserId and discoveryLease.Job==game.JobId
            and hive()and discoveryLease.Hive==hive().Name then
            facts.ssaRestorePriority=true;facts.ssaFundedPriority=true
        end
        return facts,catalog
    end
    local diamondPickup=DiamondPickup.new({env=env,report=Report,owner=player.UserId,job=game.JobId,
        disabled=function()return Config.DryRun or not Config.AutoProgression or env.FullHiveStop or Report.PauseRequested end,
        pending=function()
            return env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain
                or env.AutoHiveUncertain or env.FullHiveStarRunning or env.AutoGiftedStarRunning
        end,
        allowed=function(s)
            local gates=workspace:FindFirstChild("Gates")
            local gate=gates and gates:FindFirstChild("30 Bee Gate")
            local req=gate and gate:FindFirstChild("Requirements")
            if not req then return false end
            local ok,result=pcall(function()return Reqs.Check(s,loadModule(req))end)
            return ok and result==true
        end,
        find=function()
            local folder=workspace:FindFirstChild("Collectibles")
            local icon=tostring(EggTypes.Get("Diamond").Icon):match("%d+")
            local found
            for _,decal in ipairs(folder and folder:QueryDescendants("Decal")or {})do
                local part=decal.Parent
                if part:IsA("BasePart")and part.Transparency<0.5
                    and tostring(decal.Texture):match("%d+")==icon then
                    if found and found~=part then return nil end
                    found=part
                end
            end
            return found
        end,
        move=move,refresh=refresh,wait=task.wait,release=releaseIdle})
    local coconutTracker
    local function coconutSpec(s,d,f,c)
        if not f then f,c=buildFacts(s);d=ProgressionPolicy.plan(f,c)end
        local queued=false
        for _,gear in ipairs(d.gearQueues and d.gearQueues.B or{})do
            if gear.id=="Coconut Canister"then queued=true;break end
        end
        local quote=c.gear and c.gear["Coconut Canister"]
        return {eligible=queued and quote~=nil and ProgressionPolicy.gearPrerequisite(f,"Coconut Canister")==true
                and type(f.capacity)=="number"and f.capacity>=46 and not f.ownedGear["Coconut Canister"],
            TropicalDrink=quote and quote.items and quote.items.TropicalDrink,
            excessTropicalOrder=d.action and d.action.kind=="cancel-craft"and d.action.item=="TropicalDrink"
                and d.reason=="blender-order-exceeds-tropical-deficit"or false,
            Coconut=quote and quote.items and quote.items.Coconut,recipe=c.recipes and c.recipes.TropicalDrink}
    end
    local function coconutAllowed(s)
        local ok,clear=pcall(function()
            local gate=workspace.Gates:FindFirstChild("35 Bee Gate")
            local req=gate and gate:FindFirstChild("Requirements")
            if not req or Reqs.Check(s,loadModule(req))~=true then return false end
            for _,monster in ipairs(workspace.Monsters:GetChildren())do
                if monster.Name:find("Coconut Crab",1,true)then
                    local humanoid=monster:FindFirstChildOfClass("Humanoid")
                    local finished=monster:FindFirstChild("Finished")
                    local hunter=monster:FindFirstChild("Hunter")
                    local owner=hunter and hunter:IsA("NumberValue")and hunter.Value
                    local known=type(owner)=="number"and game.Players:GetPlayerByUserId(owner)~=nil
                    if CoconutSupply.crabBlocks(player.UserId,humanoid and humanoid.Health,
                        finished and finished.Value,owner,known)then return false end
                end
            end
            return loadModule(RS.ClientMonsterTools).CheckSpawnerCooldown("CoconutCrab")==true
        end)
        Report.CoconutCrabFarmClear=ok and clear==true
        return ok and clear==true
    end
    local function coconutDisabled()
        return Config.DryRun or not Config.SuperMaterialFarm or not Config.AutoProgression
            or env.FullHiveStop or Report.PauseRequested or postStarRebuild(Cache:Get())
    end
    local function coconutPending()
        return basicLock or discoveryLease or env.FullHivePending or env.AutoHivePendingRequest
            or env.FullHiveUncertain or env.AutoHiveUncertain or env.FullHiveStarRunning or env.AutoGiftedStarRunning
    end
    local coconutWorker=createCoconutSupply({module=CoconutSupply,env=env,report=Report,player=player,
        clock=os.clock,wait=task.wait,check=checkStop,load=loadModule,root=root,eggTypes=EggTypes,
        characterLost=function()error(CHARACTER_UNAVAILABLE,0)end,
        disabled=coconutDisabled,pending=coconutPending,refresh=refresh,cached=function()return Cache:Get()end,
        spec=coconutSpec,allowed=coconutAllowed,acquire=acquire,release=release,move=move,
        land=function()if cleanupMove then cleanupMove();cleanupMove=nil end end,
        tracker=function()
            local hook=env.FullHiveTokenVisualHook
            local owner=hook and hook.Owner
            if owner and owner.Enabled and owner.Tracked then return owner.Tracked end
            local _,nativeTracked,detected=atlasAccess(atlasV12Tokens)
            if detected then return nativeTracked end
            if coconutTracker then return coconutTracker end
            local found
            for _,value in ipairs(filtergc("table",{Keys={"tokens","tokenlink","dupedtokens"}},false))do
                if type(rawget(value,"tokens"))=="table"and type(rawget(value,"tokenlink"))=="table"then
                    assert(not found or found==value,"Ambiguous Atlas token data");found=value
                end
            end
            coconutTracker=assert(found,"Atlas token data unavailable");return coconutTracker
        end,
        collect=function(callback)
            local get=getthreadidentity or getidentity;local set=setthreadidentity or setidentity
            local identity=type(get)=="function"and get()or nil
            if identity and type(set)=="function"then set(5)end
            local ok,why=pcall(callback)
            if identity and type(set)=="function"then set(identity)end
            assert(ok,why)
        end,
        canPlant=function()
            local field=workspace.FlowerZones:FindFirstChild("Coconut Field")
            if not field then return false end
            local p=field.CFrame:PointToObjectSpace(root().Position)
            if math.abs(p.X)>field.Size.X/2 or math.abs(p.Z)>field.Size.Z/2 or math.abs(p.Y)>12 then return false end
            local active=loadModule(RS.PlayerActives).Get("Magic Bean")
            return active and active.Cost and active.Cost.Type=="MagicBean"and active.Cost.Category=="Eggs"
                and active.Cost.Amount==1 and active:CanActivate()==true
        end,
        plant=function()checkStop();assertAtlasPaused();Events.PlayerActivesCommand:FireServer({Name="Magic Bean"})end,
    })
    progression=createProgression({
        collectDiamond=function(s,gear)return diamondPickup.step(s,gear)end,
        collectCoconut=function(s,d,f,c)
            if coconutDisabled()or coconutPending()then return false end
            local inventory={}
            for _,name in ipairs({"TropicalDrink","Coconut","Oil","Enzymes","MagicBean"})do inventory[name]=(s.Eggs or{})[name]or 0 end
            local need,why=CoconutSupply.evaluate(inventory,coconutSpec(s,d,f,c))
            if not need or not need.ready then
                Report.CoconutSupply={phase="waiting",reason=why,need=need};return false
            end
            return coconutWorker.step()
        end,
        rebuildPriority=postStarRebuild,
        rebuildTarget=function(s)local p=postStarRebuildPlan(s);return p and p.target~=nil end,
        Policy=ProgressionPolicy,Funds=ProgressionFunds,HatchReceipt=ProgressionHatchReceipt,
        BlenderReceipt=ProgressionBlenderReceipt,
        env=env,Report=Report,Config=Config,Events=Events,
        Packages=Packages,Recipes=Recipes,Reqs=Reqs,buildFacts=buildFacts,honeyReserve=hiveHoneyReserve,nectarSeconds=nectarSeconds,OsTime=OsTime,
        checkStop=checkStop,refresh=refresh,invoke=invoke,move=move,near=near,release=releaseIdle,
        invokeHatch=function(before,x,y,item)
            return invokeRequest(Events.ConstructHiveCellFromEgg,before,x,y,item,1,false)
        end,
        invokeSpeedup=function(before)
            return invokeRequest(Events.BlenderCommand,before,"SpeedUpOrder")
        end,
        invokeCancel=function(before)
            return invokeRequest(Events.BlenderCommand,before,"StopOrder")
        end,
        rememberBlenderGoal=function(action,order)
            env.FullHiveBlenderGoal={Owner=player.UserId,Job=game.JobId,Gear=action.gear,
                Recipe=order.Recipe,Count=order.Count,StartTime=order.StartTime}
        end,
        fixedShopPackage=function(...) return fixedShopPackage(...) end,
        customShopPackage=function(...) return customShopPackage(...) end,
        assertAtlasPaused=assertAtlasPaused,
        scan=scan,hiveFloor=hiveFloor,toyPart=progressionToyPart,jellyBatchSpent=jellyBatchSpent,
        Types=Types,
        materialFarm=function(s,decision)
            local missing=decision.farmMissing or decision.missingItems or {}
            materialFarm.update(Config.SuperMaterialFarm and not Config.DryRun,missing)
            local status=materialFarm.snapshot(Config.SuperMaterialFarm and not Config.DryRun,missing)
            status.held=status.item and ((s.Eggs or {})[status.item]or 0)or nil
            status.gear=decision.materialFarmGear or decision.gear
            status.demands=MaterialFarm.demands(decision.farmCrafts,status.item,s.Eggs)
            Report.SuperMaterialFarm=status
            Report.MaterialFarm=env.FullHiveMaterialFarm.item
        end,
    })
    if createBackground then
        local legacyCrabSwitch=createAtlasSwitchControl({
            anchor=function()return select(1,atlasToggle())end,
            cacheHit=function()Report.AtlasCrabSwitchCacheHits=(Report.AtlasCrabSwitchCacheHits or 0)+1 end,
            tables=function()
                Report.AtlasCrabSwitchDiscoveries=(Report.AtlasCrabSwitchDiscoveries or 0)+1
                assert(type(filtergc)=="function","Atlas switch API discovery unavailable")
                return filtergc("table",{Keys={"Auto Coconut Crab","Stop Everything"}},false)
            end,
            values=atlasValues,clock=os.clock,wait=task.wait,
            connections=getconnections,
            buttons=function(name)
                local roots={uiParent()};for _,tab in ipairs(atlasTabs(uiParent())) do roots[#roots+1]=tab end
                local buttons,seen={},{}
                for _,root in ipairs(roots) do
                    for _,label in ipairs(root:QueryDescendants('TextLabel[Text = "Auto Kill Coconut Crab"]')) do
                        local b=label.Parent
                        if b and b:IsA("TextButton") and not seen[b] then seen[b]=true;buttons[#buttons+1]=b end
                    end
                end
                return buttons
            end,
            isButton=function(v,name)
                if typeof(v)~="Instance" or not v:IsA("TextButton") or not v.Parent then return false end
                local title=v:FindFirstChild("Title")
                return title and title:IsA("TextLabel") and title.Text==name or false
            end,
            checked=function(button) return button.Text==utf8.char(10003) end,
        })
        local function crabSwitch(name,desired,apply)
            if not ATLAS_FEATURE_MANAGEMENT then return false,"Atlas feature management temporarily disabled"end
            return atlasAccess(function()
            if desired and not atlasFeatureEnabled("coconutcrab") then return false,"Disabled by Feather" end
            local visible=env.WallahiVisibleControls
            local direct=visible and visible.Rows and visible.Rows["Auto Kill Coconut Crab:killcrab"]
            if direct and direct.Button and direct.Button.Parent then
                if apply and direct.Read()~=desired then direct.Set(desired)end
                local observed=direct.Read()
                return observed==desired,nil,observed
            end
            local row,why,detected=atlasV12.named("Auto Kill Coconut Crab","crab")
            if detected then
                if not row then return false,why end
                if apply then atlasV12.set(row,desired)end
                local enabled=rawget(row.Cell,row.Key)
                return enabled==desired,enabled~=desired and "Atlas 1.2 Coconut Crab state differs"or nil,enabled
            end
            return legacyCrabSwitch(name,desired,apply)
            end)
        end
        background=createBackground({AmuletPolicy=AmuletPolicy,Popup=AmuletPopup,values=atlasValues,QuestPolicy=QuestAssistPolicy,QuestFeed=createQuestFeed,LevelPolicy=HiveLevelPolicy,
            starReachable=starTravel.reachable,
            env=env,Report=Report,Config=Config,RS=RS,player=player,load=loadModule,
            enabled=function(key)return ATLAS_FEATURE_MANAGEMENT and atlasFeatureEnabled(key)end,
            Events=Events,Reqs=Reqs,Packages=Packages,Funds=ProgressionFunds,
            checkStop=checkStop,refresh=refresh,invoke=invoke,move=move,near=near,release=releaseIdle,
            assertAtlasPaused=assertAtlasPaused,scan=scan,hiveFloor=hiveFloor,
            honeyReserve=hiveHoneyReserve,crabSwitch=crabSwitch,
            questFoodAvailable=function(s,item)
                local d=progression and progression.inspect(s)
                return math.max(0,(s.Eggs[item]or 0)-(d and(d.reservedItems or{})[item]or 0))
            end,
            setAtlasFireflies=function(enabled)
                return setAtlasNamedToggle("Farm Fireflies","farmfireflies",enabled)
            end,
            moonGearReady=AtlasConditionPolicy.moonReady,
            moonCharmGearReserve=function(s)
                if not progression then return 0 end
                local decision=progression.inspect(s)
                return math.max(0,((decision.missingItems or{}).MoonCharm or 0))
            end,
            invokeFeed=function(before,...) return invokeRequest(Events.ConstructHiveCellFromEgg,before,...) end,
            invokeLevelPurchase=function(before,package)return invokeRequest(Events.ItemPackageEvent,before,"Purchase",package)end,
            shopFloor=function(name)return shopFloor(name)end,
            fixedShopPackage=function(...)return fixedShopPackage(...)end,
            customShopPackage=function(...)return customShopPackage(...)end,
            jellyBatchSpent=jellyBatchSpent})
    end
end
local function find(cells,cell)
    for _,c in ipairs(cells) do if c.x==cell.x and c.y==cell.y then return c end end
end
local function ensureRollTask(p)
    if rollTask or not p.target then return end
    local h=assert(hive(),"Hive unavailable before roll task")
    rollTask=Policy.startRollTask(p.target,p._cells,p)
    rollTask.Owner=player.UserId
    rollTask.Hive=h.Name
    rollTask.Job=game.JobId
    env.FullHiveRollTask=rollTask
    Report.ActiveTarget={X=rollTask.x,Y=rollTask.y,Reason=rollTask.Reason,StartedType=rollTask.StartedType}
end
local function initializeAtlasConditions()
    if not ATLAS_FEATURE_MANAGEMENT then
        atlasConditions=nil
        Report.AtlasConditions={Enabled=false,Status="Temporarily disabled; Atlas settings are untouched"}
        return
    end
    atlasConditions=createAtlasConditions({policy=AtlasConditionPolicy,types=Types,clock=os.clock,time=os.time,
        access=atlasAccess,named=atlasNamedToggleRaw,values=atlasValues,connections=getconnections,
        anchor=function()return atlasToggleRaw()end,
        wait=function()task.wait()end,
        report=function(r)Report.AtlasConditions=r end,
        enabled=atlasFeatureEnabled,
        jumpPower=function()local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid");return h and h.JumpPower end,
        blocked=function()return Config.DryRun or Report.PauseRequested or env.FullHiveStop or env.FullHiveAtlasOwned or env.FullHiveReport~=Report
            or env.FullHivePending~=nil and env.FullHivePending.Name~="RetrievePlayerStats"or env.AutoHivePendingRequest~=nil or env.FullHiveUncertain~=nil
            or env.AutoHiveUncertain~=nil or env.FullHiveStarRunning or env.AutoGiftedStarRunning end,
        number=function(name,key)
            local visible=env and env.WallahiVisibleControls
            local direct=visible and visible.Rows and visible.Rows[name..":"..key]
            if direct and direct.Button and direct.Button.Parent then return direct,nil,true end
            return atlasV12.number(name,key)
        end,
        roots=function()local roots={uiParent()};for _,tab in ipairs(atlasTabs(roots[1]))do roots[#roots+1]=tab end;return roots end,
        })
end
local function spend(cell,item,validate,expectedTask,eventBee)
    checkStop()
    -- Avoid acquiring/moving for an action already blocked by current priorities.
    local preview=(progression or background)and Cache:Get()
    if progression and not(eventBee and progression.eventCurrency(preview,"Ticket")~=nil
        or not eventBee and progression.allowsHive(preview,item))then
        Report.LastUnsentSpend={Item=item,Reason="progression-priority"};return false
    end
    if not eventBee and background and not postStarRebuild(preview)and not background.allowsHive(preview,true)then
        Report.LastUnsentSpend={Item=item,Reason="amulet-priority"};return false
    end
    acquire(); move(hiveFloor()); near(hiveFloor())
    local s=refresh()
    if progression and not (eventBee and progression.eventCurrency(s,"Ticket")~=nil
        or not eventBee and progression.allowsHive(s,item)) then release();return false end
    if not eventBee and background and not postStarRebuild(s)and not background.allowsHive(s,true) then release();return false end
    local p,cells=plan(s)
    local current=find(cells,cell)
    if discoveryLease and discoveryLease.StarTreatFunded and discoveryLease.Phase=="acquire"then
        local fresh=progression and progression.inspect(s)
        if not fresh or not fresh.ssaFundedPriority or MythicDiscovery.completion(s,Types)then
            release();return false
        end
    end
    if not current or not validate(current,cells,p,s) then
        if expectedTask or eventBee then release();return false end -- Unsent; replan safely.
        error("Target disappeared or became protected",0)
    end
    assert(Report.Actions<Config.MaxActions,"Action limit reached")
    if item=="StarJelly" then
        -- Inventory, failsafes and the selected upgrade can change during movement.
        if Policy.rollItem(cells,s.Eggs,p,rollTask)~="StarJelly" then return false end
        assert(env.FullHiveAutoJelly,"Native Auto Jelly UI unavailable before Star Jelly spending")
        local jellyState=env.FullHiveAutoJelly.read()
        assert(not jellyState.enabled and not jellyState.requireGiftedOnly and next(jellyState.selected)==nil,
            "Auto Jelly must be cleared before Star Jelly spending")
    end
    local before=s.Eggs[item] or 0
    assert(before>0,"No "..item)
    if item=="RoyalJelly" then
        if not jellyBatchReady(s) then return false end -- No request sent; refill/replan.
        assert(Report.RoyalJellyUsed<Config.MaxRoyalJellies,"Royal Jelly limit reached")
        assert(env.FullHiveAutoJelly,"Native Auto Jelly UI unavailable before Royal Jelly spending")
        local jellyState=env.FullHiveAutoJelly.read()
        local shouldBeOn=Report.RollMode~="off"
        assert(jellyState.enabled==shouldBeOn and type(jellyState.requireGiftedOnly)=="boolean"
            and (not shouldBeOn or jellyState.requireGiftedOnly==(Report.RequireGiftedRoll~=false)),
            "Auto Jelly state changed before Royal Jelly spending")
        if shouldBeOn then
            if Report.DiscoveryGiftedRoll then
                assert(jellyState.requireGiftedOnly and not jellyState.untilMythic and jellyState.higher and jellyState.stopRarity=="Mythic"
                    and next(jellyState.selected),"SSA gifted/Mythic settings changed before spending")
            end
            if Report.AnyMythicRoll then
                assert(jellyState.untilMythic and not jellyState.requireGiftedOnly and not next(jellyState.selected),"Any Mythic settings changed before spending")
            else
            local targets=Report.DiscoveryGiftedRoll and Report.RollTargets or Report.GiftedOnlyRoll and {} or Report.RecoveryAutoJelly and {"Bubble","Frosty"}or Policy.jellyTargets(p,rollTask,Types)
            assert((#targets>0 or Report.GiftedOnlyRoll) and (Report.GiftedOnlyRoll or not jellyState.canStopHigher or jellyState.higher and jellyState.stopRarity=="Mythic")
                and createAutoJellyController.sameSet(jellyState.selected,createAutoJellyController.copySet(targets)),
                "Auto Jelly targets changed before spending")
            end
            assert(before<=Config.MaxRoyalJellies-Report.RoyalJellyUsed,"Auto Jelly may exceed the available budget")
        elseif jellyState.requireGiftedOnly or next(jellyState.selected)~=nil then
            mode("off");return false
        end
        local reserved=((Report.Progression or{}).ReservedItems or{}).RoyalJelly or 0
        if before<=reserved or shouldBeOn and reserved>0 then
            Report.LastUnsentSpend={Item="RoyalJelly",Reason="crafting-reservation"};release();return false
        end
        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
            and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
            "An earlier item or Star Egg action remains unresolved")
    end
    near(hiveFloor())
    -- A newly rolled surplus normal Fuzzy may sort before the retained copy.
    -- The existing task guard explicitly permits repairing this exact slot;
    -- its response check must honor the same exception, keeping every other
    -- protected coordinate and the last/sole gifted Fuzzy protected.
    local releasedFuzzy=expectedTask and rollTask==expectedTask
        and Policy.fuzzyRollRelease(expectedTask,current,cells,Types,p)==true
    local rollBefore={Kind="roll",Inventory=before,Item=item,X=current.x,Y=current.y,Cells={},ReleasedFuzzy=releasedFuzzy==true}
    for _,c in ipairs(cells) do
        rollBefore.Cells[#rollBefore.Cells+1]={x=c.x,y=c.y,Type=c.bee.Type,Birth=c.bee.Birth,Gifted=Policy.gifted(c),Protected=p.protected[Policy.key(c)]==true}
    end
    local requestStarted=os.clock()
    local remaining,accepted,comb,discovered,eggUses=invokeRequest(Events.ConstructHiveCellFromEgg,rollBefore,current.x,current.y,item,1,false)
    assert(accepted and type(remaining)=="number" and type(comb)=="table","Item response rejected or uncertain; no retry")
    Cache:Set({"Eggs",item},remaining); Cache:Set("Honeycomb",comb)
    if discovered then Cache:Set("DiscoveredBees",discovered) end
    if eggUses then Cache:Set({"Totals","EggUses"},eggUses) end
    local consumed=before-remaining
    assert(consumed>=1 and consumed<=before,"Unknown item consumption")
    if item~="RoyalJelly" or Report.RollMode=="off" or not Report.RecoveryAutoJelly and (Policy.singleJelly(cells) or p.quotaRolling) then assert(consumed==1,"Unexpected item consumption") end
    Report.Actions=Report.Actions+1
    if item=="RoyalJelly" then
        Report.RoyalJellyUsed=Report.RoyalJellyUsed+consumed
        jellyBatchSpent(remaining)
    end
    local b=assert(comb["x"..cell.x] and comb["x"..cell.x]["y"..cell.y],"Result bee missing")
    if eventBee then assert(eventBee=="Mythic"and Types[b.Type].Rarity=="Mythic"or b.Type==eventBee,"Egg placement uncertain; no retry") end
    Report.LastResult={X=cell.x,Y=cell.y,Type=b.Type,Gifted=table.find(b.Traits or {},"Gifted")~=nil,Item=item,Consumed=consumed}
    if p.basicCleanup and item=="RoyalJelly" then
        assert(current.bee.Type=="Basic" and not Policy.gifted(current) and Report.RollMode=="off","Basic replacement target changed")
        Report.LastBasicResult=Report.LastResult
    end
    if env.FullHiveUncertain then
        env.FullHiveUncertain.RollResult={Accepted=true,Remaining=remaining,Consumed=consumed,Type=b.Type,Gifted=Report.LastResult.Gifted}
    end
    if expectedTask and rollTask==expectedTask then
        rollTask.Rolled=true
        env.FullHiveRollTask=rollTask
    end
    -- Every protected Event/Mythic is checked after every request. A Star Treat may add Gifted.
    for _,old in ipairs(cells) do
        local temporaryHatch=Policy.key(old)==Policy.key(current) and p.temporary[Policy.key(old)] and EggTypes.Get(item).TrueEgg
        local authorizedFuzzy=Policy.key(old)==Policy.key(current) and releasedFuzzy
        if p.protected[Policy.key(old)] and not temporaryHatch and not authorizedFuzzy then
            local after=comb["x"..old.x] and comb["x"..old.x]["y"..old.y]
            assert(after and after.Type==old.bee.Type and (not Policy.gifted(old) or table.find(after.Traits or {},"Gifted")),"Protected bee changed")
        end
    end
    if Report.LastResult.Gifted and (b.Type=="Bubble" or b.Type=="Frosty") then nextFlexible=b.Type end
    if env then env.FullHiveUncertain=nil end -- Response/delta/hive protection verified.
    if discoveryLease and cell.x==discoveryLease.x and cell.y==discoveryLease.y then discoveryLease.Rolled=true end
    if item=="RoyalJelly" then
        local remainingDelay=Policy.rollWait(requestStarted,os.clock(),Config.RollDelay)
        Report.RollTiming={Elapsed=os.clock()-requestStarted,ExtraWait=remainingDelay,MinimumInterval=math.max(0.3,Config.RollDelay)}
        if remainingDelay>0 then task.wait(remainingDelay) else task.wait() end
    else task.wait(Config.RollDelay) end
    return b
end
shopFloor=function(name)
    local shops=assert(workspace:FindFirstChild("Shops"),"Shops not loaded")
    local shop=assert(shops:FindFirstChild(name),"Shop not loaded: "..name)
    local floor=shop:FindFirstChild("Floor")
    if floor and floor:IsA("ObjectValue") then floor=floor.Value end
    return assert(floor,"Shop floor missing: "..name)
end
fixedShopPackage=function(item,amount,shopName)
    assert(type(amount)=="number" and amount>0 and amount%1==0,"Invalid fixed pack amount")
    local shops=workspace:FindFirstChild("Shops")
    local shop=shops and shops:FindFirstChild(shopName)
    local options=shop and shop:FindFirstChild("Items")
    for _,option in ipairs(options and options:GetChildren() or {}) do
        local category=option:FindFirstChild("ItemCategory")
        local kind=option:FindFirstChild("ItemType")
        local count=option:FindFirstChild("ItemAmount")
        if category and category.Value=="Eggs" and kind and kind.Value==item
            and (count and count.Value or 1)==amount then
            return {Category=category.Value,Type=kind.Value,Amount=amount}
        end
    end
    error("No verified fixed shop option: "..item.." x"..amount,0)
end
customShopPackage=function(item,amount,shopName)
    assert((item=="RoyalJelly" and shopName=="JellyDispenser") or (item=="Treat" and shopName=="TreatShop"),"Unsupported custom quantity item")
    assert(type(amount)=="number" and amount>0 and amount%1==0 and amount<=999999999999999,"Invalid custom quantity")
    local pkg=fixedShopPackage(item,1,shopName)
    pkg.Amount=amount
    return pkg
end
local function buy(item,amount,shop,inventoryCeiling,validatePurchase)
    assert(Config.AutoPurchase,"Purchasing disabled")
    acquire(); move(shopFloor(shop)); near(shopFloor(shop))
    local s=refresh()
    if validatePurchase then
        -- Event purchases revalidate their own ticket and gear priority rules.
        if not validatePurchase(s) then release();return false end
    elseif (progression and not progression.allowsHive(s)) or (background and not postStarRebuild(s)and not background.allowsHive(s)) then
        release();return false
    end
    local before=s.Eggs[item] or 0
    if inventoryCeiling then
        if before>=inventoryCeiling then return false end
        amount=inventoryCeiling-before
    end
    local usable=math.max(0,(s.Honey or 0)-(item=="RoyalJelly"and jellyHoneyReserve(s)or hiveHoneyReserve(s)))
    if item=="RoyalJelly" then
        local batch=env.FullHivePurchasedJellyBatch
        local ownedHive=hive()
        if before>0 and batch and batch.Owner==player.UserId and batch.Job==game.JobId
            and batch.Hive==(ownedHive and ownedHive.Name)and not batch.ClosedRecovery then return false end
        local _,cells=plan(s)
        if hiveSlotFundingNeeded(s) then release();return false end
        if not Policy.canBuyRollJelly(cells) then release();return false end
        if Report.QuotaInventoryOnly or Report.QuotaRefillBlocked or inventoryCeiling~=Report.RefillAmount or usable<Policy.jellyCost(royalJellyPurchases(s),inventoryCeiling-before) then return false end
    elseif item=="Basic" then
        assert(amount==1,"Basic purchases must remain separate")
        if usable<10000000 then return false end
    elseif item~="Gumdrops" and item~="Ticket" then
        local cost=EggTypes.Get(item).TicketCost
        if type(cost)~="number" or (s.Eggs.Ticket or 0)<cost*amount then return false end
    end
    assert(Report.Actions<Config.MaxActions,"Action limit reached")
    local fixedPackage=item=="RoyalJelly" and customShopPackage(item,amount,shop) or fixedShopPackage(item,amount,shop)
    if item=="Ticket" then
        assert(shop=="TicketDispenser" and amount==500 and validatePurchase,"Unverified Star Treat ticket purchase")
    end
    if item=="RoyalJelly" then
        local quote=Packages.GetCost(fixedPackage,s)
        local requirements=Packages.PurchaseRequirements(fixedPackage,s)
        if not quote or quote.Category~="Honey" or quote.Amount~=Policy.jellyCost(royalJellyPurchases(s),amount)
            or not Packages.CanPurchase(fixedPackage,s) or not Packages.CanGive(fixedPackage,s)
            or (requirements and not Reqs.Check(s,requirements)) then release();return false end
    end
    local ticketBefore=s.Eggs.Ticket or 0
    if item=="Gumdrops" then
        local cost=Packages.GetCost(fixedPackage,s)
        if type(cost)~="table" or cost.Category~="Eggs" or cost.Type~="Ticket"
            or cost.Amount~=amount/3 or (s.Eggs.Ticket or 0)<cost.Amount then release();return false end
    end
    local recoveryPurchase=item=="RoyalJelly"and Report.CollectorFallback==true
    local accepted=invoke(Events.ItemPackageEvent,"Purchase",fixedPackage)
    assert(accepted,"Purchase rejected; no retry")
    s=refresh()
    assert((s.Eggs[item] or 0)-before==amount,"Purchase inventory uncertain; no retry")
    if item=="Gumdrops" then
        assert(ticketBefore-(s.Eggs.Ticket or 0)==amount/3,"Gumdrop ticket debit uncertain; no retry")
    elseif item=="Ticket" then
        local receipt=assert(env.FullHiveUncertain and env.FullHiveUncertain.TicketBefore,"Ticket purchase baseline missing")
        local bought=((((s.Totals or {}).Purchases or {}).Eggs or {}).Ticket or 0)
        assert(bought==receipt.Purchased+amount,"Ticket purchase counter uncertain; no retry")
    end
    env.FullHiveUncertain=nil
    Report.Actions=Report.Actions+1; Report.LastPurchase={Item=item,Amount=amount}
    if item=="RoyalJelly"then
        local ownedHive=hive()
        env.FullHivePurchasedJellyBatch={Version=1,Owner=player.UserId,Job=game.JobId,
            Hive=ownedHive and ownedHive.Name,Amount=s.Eggs.RoyalJelly,Remaining=s.Eggs.RoyalJelly,Recovery=recoveryPurchase,StartedAt=os.time()}
    end
    return s
end
local function refill()
    Report.RefillHoneyRequired=nil
    local s=monitorStats() -- Admission only; dispatch below refreshes before spending.
    if progression and not progression.allowsHive(s) then return false end
    local _,cells=plan(s)
    if jellyBatchReady(s) then return true end
    if hiveSlotFundingNeeded(s) then return false end
    if Report.QuotaInventoryOnly or Report.QuotaRefillBlocked or not Policy.canBuyRollJelly(cells) then return false end
    local target=Report.RefillAmount
    local inventory=s.Eggs.RoyalJelly or 0
    local missing=target-inventory
    if not Config.AutoPurchase then return false end
    local required=jellyHoneyReserve(s)+Policy.jellyCost(royalJellyPurchases(s),missing)
    if (s.Honey or 0)<required then Report.RefillHoneyRequired=required;return false end
    local fallback=Report.CollectorFallback==true
    Report.Activity="Refilling Royal Jelly to "..target.." before starting a batch"
    while true do
        pauseCheckpoint(); s=refresh()
        local _,freshCells=plan(s)
        if hiveSlotFundingNeeded(s) then return false end
        if not Policy.canBuyRollJelly(freshCells) then return false end
        if Report.RefillAmount~=target or (Report.CollectorFallback==true)~=fallback then return false end
        inventory=s.Eggs.RoyalJelly or 0
        if inventory>=target then break end
        missing=target-inventory
        local cost=Policy.jellyCost(royalJellyPurchases(s),missing)
        if s.Honey-jellyHoneyReserve(s)<cost then return false end
        if buy("RoyalJelly",missing,"JellyDispenser",target)==false then return false end
    end
    local ready=jellyBatchReady(s)
    if ready then move(hiveFloor()) end
    return ready
end
local function eventAction(s,cells,p,mythicOnly)
    local function safe(c,plan)
        local key=Policy.key(c)
        return not plan.keep[key] and not plan.protected[key]
            and not (rollTask and Policy.key(rollTask)==key) and not (basicLock and Policy.key(basicLock)==key)
    end
    local target
    local canPlace=not rollTask and not basicLock
    for _,c in ipairs(p.candidates) do if safe(c,p) then target=c; break end end
    if canPlace and(s.Eggs.Mythic or 0)>0 then
        local hatched,_,empty
        if progression then hatched,_,empty=progression.hatchEvent(s,"Mythic",nil)end
        if hatched then return true end
        if target and not empty and(not progression or progression.eventCurrency(s,"Ticket")~=nil)then
            if spend(target,"Mythic",function(c,_,fresh,stats)return(stats.Eggs.Mythic or 0)>0 and safe(c,fresh)end,nil,"Mythic")~=false then return true end
        end
    end
    if mythicOnly then return false end
    local normalEvent=Policy.eventGiftTarget(cells)
    local fundedSSA=false
    if progression and Report.Progression and Report.Progression.DiscoveryPreparation then
        local d=progression.inspect(s)
        fundedSSA=MythicDiscovery.fundedSSA(s,cells,Types,{discoveryPreparation=true,reservedItems=d.reservedItems or{},layoutEvents=Policy.layoutEvents})==true
    end
    local eventCanWork=canPlace or not basicLock and Report and Report.Progression and Report.Progression.DiscoveryPreparation
        and not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
        and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning
        and normalEvent and(not rollTask or Policy.key(normalEvent)~=Policy.key(rollTask))
    if eventCanWork and normalEvent and (s.Eggs.StarTreat or 0)>0
        and((not progression or progression.allowsHive(s,"StarTreat")) or fundedSSA)then
        if spend(normalEvent,"StarTreat",function(c,freshCells,fresh)
            local first=Policy.eventGiftTarget(freshCells)
            return first and Policy.key(first)==Policy.key(c)and Types[c.bee.Type].Rarity=="Event" and Policy.eventGiftAllowed(c.bee.Type)and (c.bee.Type=="Puppy"or not(fresh or{}).layout50 or fresh.keep[Policy.key(c)])and not Policy.gifted(c)
        end)~=false then
            return true
        end
    end
    local order={"Tabby","Gummy","Festive","Cobalt","Vicious","Puppy"}
    for _,name in ipairs(order) do
        if not Policy.eventAcquisitionAllowed(name,#cells)then continue end
        local egg=name.."Bee"
        if Policy.count(cells,name)==0 then
            if (s.Eggs[egg] or 0)>0 then
                local hatched,_,empty
                if progression then hatched,_,empty=progression.hatchEvent(s,egg,name,
                    function(fresh)return Policy.eventAcquisitionAllowed(name,#scan(fresh))end) end
                if hatched then return true end
                if target and not empty and (not progression or progression.eventCurrency(s,"Ticket")~=nil) then
                    if spend(target,egg,function(c,freshCells,fresh,freshStats)
                        return Policy.eventAcquisitionAllowed(name,#freshCells)and (freshStats.Eggs[egg] or 0)>0 and Policy.count(freshCells,name)==0 and safe(c,fresh)
                    end,nil,name)~=false then return true end
                end
            end
            -- Jelly ownership indicates a previously acquired unique bee; do not rebuy it.
            local owned=(s.Eggs[egg] or 0)>0 or (s.Eggs[egg.."Jelly"] or 0)>0
            if not owned and Config.AutoPurchase then
                local function canBuy(fresh,currency,cost)
                    return Policy.eventAcquisitionAllowed(name,#scan(fresh))and (fresh.Eggs[currency] or 0)>=cost and (fresh.Eggs[egg] or 0)==0
                        and (fresh.Eggs[egg.."Jelly"] or 0)==0 and Policy.count(scan(fresh),name)==0
                        and (not progression or progression.allowsEventPurchase(fresh,currency,cost))
                end
                if name=="Vicious" or name=="Gummy" then
                    local currency=name=="Gummy" and "Gumdrops" or "Stinger"
                    local cost=name=="Gummy" and 2500 or 250
                    if canBuy(s,currency,cost) then
                        local toys=assert(workspace:FindFirstChild("Toys"),"Toys not loaded")
                        local toy=assert(toys:FindFirstChild(name.." Bee Claimer"),"Event Bee claimer not loaded")
                        move(toy.Platform); near(toy.Platform)
                        s=refresh()
                        if not canBuy(s,currency,cost) then release();return false end
                        assert(Report.Actions<Config.MaxActions,"Action limit reached")
                        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain,
                            "Unresolved request before the Event Bee claim")
                        local balance=s.Eggs[currency] or 0
                        near(toy.Platform)
                        local receipt={Name="ToyEvent",Kind="claim-event-bee",Item=egg,Amount=1,Started=os.clock()}
                        env.FullHiveUncertain=receipt
                        Events.ToyEvent:FireServer(toy.Name)
                        local deadline=os.clock()+8
                        repeat task.wait(0.25); s=refresh() until (s.Eggs[egg] or 0)>0 or os.clock()>deadline
                        assert((s.Eggs[egg] or 0)==1 and balance-(s.Eggs[currency] or 0)==cost,"Event Bee purchase uncertain; no retry")
                        env.FullHiveUncertain=nil
                        Report.LastPurchase={Item=egg,Amount=1}
                        Report.Actions=Report.Actions+1; return true
                    end
                    if name=="Gummy" then
                        local function pack(fresh)
                            local gumdrops=fresh.Eggs.Gumdrops or 0
                            local tickets=fresh.Eggs.Ticket or 0
                            if progression then
                                gumdrops=progression.eventCurrency(fresh,"Gumdrops")
                                tickets=progression.eventCurrency(fresh,"Ticket")
                                if gumdrops==nil or tickets==nil then return nil end
                            end
                            if (fresh.Eggs[egg] or 0)>0 or (fresh.Eggs[egg.."Jelly"] or 0)>0
                                or Policy.count(scan(fresh),name)>0 then return nil end
                            return Policy.eventGumdropPack(gumdrops,tickets)
                        end
                        local amount=pack(s)
                        if amount and buy("Gumdrops",amount,"GumdropDispenser",nil,
                            function(fresh) return pack(fresh)==amount end)~=false then return true end
                    end
                else
                    local cost=assert(EggTypes.Get(egg).TicketCost,"Unknown ticket cost")
                    if canBuy(s,"Ticket",cost) then
                        return buy(egg,1,"TicketShop",nil,function(fresh) return canBuy(fresh,"Ticket",cost) end)~=false
                    end
                    -- Save tickets for the next ticket-only bee.
                    return false
                end
            end
        end
    end
    if normalEvent then
        if not Config.AutoPurchase or not eventCanWork or (s.Eggs.StarTreat or 0)>0 then return false end
        local name=normalEvent.bee.Type
        local function available(fresh)
            if (fresh.Eggs.StarTreat or 0)>0 then return nil end
            local cells=scan(fresh)
            if Policy.count(cells,name)==0 or Policy.count(cells,name,true)>0 then return nil end
            if progression then return progression.eventCurrency(fresh,"Ticket") end
            return fresh.Eggs.Ticket or 0
        end
        local tickets=available(s)
        if not tickets then return false end
        if progression and not fundedSSA then
            local d=progression.inspect(s)
            if d.saveCraftingJelly or d.savingGearHoney or d.requiredTickets then return false end
        end
        if tickets>=1000 then
            return buy("StarTreat",1,"TicketShop",nil,function(fresh) return (available(fresh) or 0)>=1000 end)~=false
        end
        local function fund(fresh,spendable)
            if not spendable or spendable<500 or spendable>=1000 then return false end
            if progression then
                local d=progression.inspect(fresh)
                if d.saveCraftingJelly or d.savingGearHoney or d.requiredTickets then return false end
            end
            local pkg=fixedShopPackage("Ticket",500,"TicketDispenser")
            local quote=Packages.GetCost(pkg,fresh)
            local req=Packages.PurchaseRequirements(pkg,fresh)
            local star=Config.AutoAmulets and AmuletPolicy and AmuletPolicy.starTarget(#(fresh.DiscGiftTypes or {}),(fresh.Amulets or {}).Star)
            local honey=(fresh.Honey or 0)-hiveHoneyReserve(fresh,true)-(star and star.price or 0)
            return quote and quote.Category=="Honey" and type(quote.Amount)=="number" and quote.Amount>0
                and honey>=quote.Amount and Packages.CanPurchase(pkg,fresh) and Packages.CanGive(pkg,fresh)
                and (not req or Reqs.Check(fresh,req))
        end
        if fund(s,tickets) then
            return buy("Ticket",500,"TicketDispenser",nil,function(fresh) return fund(fresh,available(fresh)) end)~=false
        end
    end
    return false
end
local function giftedBasic(s,cells,p)
    if basicLock then
        local h=hive()
        assert(basicLock.Owner==player.UserId and basicLock.Job==game.JobId
            and basicLock.Hive==(h and h.Name),
            "Basic continuation identity needs reconciliation; purchases and lock preserved")
    end
    if Policy.count(cells,"Basic",true)>0 then
        if basicLock then env.FullHiveJellyBatch=nil; Report.JellyBatch=nil end
        basicLock=nil; env.FullHiveBasicLock=nil; return false
    end
    local _,slots=scan(s)
    if slots<40 or (not basicLock and (s.Honey or 0)<3000000000) then return false end
    if not jellyAvailable() then return false end
    if not basicLock then
        local c=p.candidates[1]
        if not c then return false end
        local h=assert(hive(),"Hive unavailable for Basic continuation")
        basicLock={x=c.x,y=c.y,Owner=player.UserId,Hive=h.Name,Job=game.JobId,
            BasicBatchTarget=10,BasicBatchPurchased=0}
        env.FullHiveBasicLock=basicLock
    end
    basicLock.BasicBatchTarget=basicLock.BasicBatchTarget or 10
    basicLock.BasicBatchPurchased=basicLock.BasicBatchPurchased or 0
    local current=assert(find(cells,basicLock),"Gifted Basic locked slot missing")
    if not Policy.basicSlotSafe(basicLock,current,p) then
        assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
            and not env.AutoHiveUncertain,"Gifted Basic slot changed with an unresolved request")
        local replacement=Policy.basicReplacement(p)
        if not replacement then return false end
        basicLock.x,basicLock.y=replacement.x,replacement.y
        basicLock.NeedsJelly=false
        env.FullHiveJellyBatch=nil; Report.JellyBatch=nil
        current=replacement
    end
    local rarity=Types[current.bee.Type].Rarity
    -- This permanent rule overrides the lock when a Basic Egg yields a Mythic/Event.
    if (rarity=="Event" or rarity=="Mythic")and not p.layout50 then error("Gifted Basic lock now contains a protected bee; stopped") end
    local eggs=s.Eggs.Basic or 0
    local jelly=s.Eggs.RoyalJelly or 0
    if not basicLock.NeedsJelly then
        if eggs==0 and basicLock.BasicBatchPurchased>=basicLock.BasicBatchTarget then
            -- The previous ten-egg batch has been consumed. Start a fresh
            -- batch and keep its purchase count across interruptions.
            basicLock.BasicBatchPurchased=0
        end
        if basicLock.BasicBatchPurchased < basicLock.BasicBatchTarget then
            if not Config.AutoPurchase then return false end
            while basicLock.BasicBatchPurchased < basicLock.BasicBatchTarget do
                pauseCheckpoint()
                local current=refresh()
                if (current.Honey or 0)-hiveHoneyReserve(current) < 10000000 then return false end
                -- Each request is exactly one Basic Egg. buy() verifies the
                -- inventory delta before this count advances, and we remain
                -- at the shop until all ten verified purchases finish.
                if buy("Basic",1,"EggDispenser")==false then return false end
                basicLock.BasicBatchPurchased=basicLock.BasicBatchPurchased+1
                env.FullHiveBasicLock=basicLock
            end
            move(hiveFloor())
            return true
        end
    end
    if not (jellyBatchReady(s) or refill()) then return false end
    mode("off")
    local function locked(c,_,freshPlan)
        local r=Types[c.bee.Type].Rarity
        return (freshPlan.layout50 or r~="Event"and r~="Mythic")and Policy.basicSlotSafe(basicLock,c,freshPlan)
    end
    if not basicLock.NeedsJelly then
        if spend(basicLock,"Basic",locked)==false then return false end
        basicLock.NeedsJelly=true
    else
        if spend(basicLock,"RoyalJelly",locked)==false then return false end
        basicLock.NeedsJelly=false
    end
    return true
end
local function supremeStarFundingStopped(s)
    local saved=env.FullHiveSSAFundingStop
    if saved and saved.Owner==player.UserId then return true end
    local current=AmuletPolicy.read((s.Amulets or {}).Star)
    local toy=workspace.Toys:FindFirstChild("Supreme Star Amulet Generator")
    local requirements=toy and toy:FindFirstChild("Requirements")
    local ok,ready=pcall(function()
        return requirements~=nil and Reqs.Check(s,loadModule(requirements))==true
    end)
    if current and current.rank==5 or ok and ready==true then
        env.FullHiveSSAFundingStop={Owner=player.UserId,At=os.time(),Reason="Supreme Star Amulet available"}
        return true
    end
    return false
end
local function discoverySnapshot(s)
    local cells=scan(s)
    local decision=progression and progression.inspect(s) or {}
    decision.discoveryLease=discoveryLease
    decision.ssaAvailable=supremeStarFundingStopped(s)
    decision.layoutEvents=Policy.eventKeeps
    return MythicDiscovery.plan(s,cells,Types,decision),cells,decision
end
local function mythicDiscoveryStep(s,p)
    if discoveryLease then
        local h=hive()
        if discoveryLease.Owner~=player.UserId or discoveryLease.Job~=game.JobId or discoveryLease.Hive~=(h and h.Name)then
            return true,"Temporary Mythic slot belongs to another hive/session; reconciliation required"
        end
        if p.discoveryBlocked then return true,p.discoveryBlocked end
        local seen=MythicDiscovery.discovered(s,Types)
        if discoveryLease.Phase=="acquire"and not seen and supremeStarFundingStopped(s)then
            return true,"Waiting for gifted discovery history before restoration"
        end
        if discoveryLease.Phase=="acquire"and seen and (seen[discoveryLease.Mythic]or MythicDiscovery.completion(s,Types)or supremeStarFundingStopped(s))then
            local c=find(scan(s),discoveryLease)
            if c and Policy.gifted(c)and c.bee.Type==discoveryLease.Mythic and not seen[discoveryLease.Mythic]then
                return true,"Waiting for gifted discovery history before restoration"
            end
            assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
                and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                "Unresolved request before Mythic restoration")
            local changed,why=MythicDiscovery.beginRestore(discoveryLease,rollTask,
                env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain or env.AutoHiveUncertain
                    or env.FullHiveStarRunning or env.AutoGiftedStarRunning)
            if not changed then return true,why end
            if rollTask then
                rollTask.Mode=Policy.autoJellyObjective({mode=rollTask.Mode,discoveryLease=discoveryLease,
                    discoveryMythic=discoveryLease.Original},Report.RefillAmount,rollTask)
                Report.ActiveTarget={X=rollTask.x,Y=rollTask.y,Reason=rollTask.Reason,StartedType=rollTask.StartedType}
            end
            return true
        end
        if discoveryLease.Phase=="acquire"and discoveryLease.StarTreatFunded then
            local c=find(scan(s),discoveryLease)
            if c and c.bee.Type==discoveryLease.Mythic and Policy.gifted(c)then
                return true,"Waiting for gifted discovery history before restoration"
            end
            if not Report.Progression or not Report.Progression.SSAFundedPriority then
                return true,"Waiting for verified Star Treat funding on the borrowed slot"
            end
        end
        if discoveryLease.Phase=="restore"then
            local cells=scan(s)
            local c=find(cells,discoveryLease)
            if c and c.bee.Type==discoveryLease.Original and not rollTask then
                assert(not env.FullHivePending and not env.FullHiveUncertain and not env.AutoHivePendingRequest and not env.AutoHiveUncertain,"Unresolved request before Mythic restoration completion")
                Report.LastMythicRestoration={X=c.x,Y=c.y,Type=c.bee.Type,Mythic=discoveryLease.Mythic,At=os.time()}
                discoveryLease=nil;env.FullHiveDiscoveryLease=nil
                return true
            end
            Report.MythicDiscovery={Action="restore",Type=discoveryLease.Original,X=discoveryLease.x,Y=discoveryLease.y}
            if not rollTask and p.target then ensureRollTask(p)end
            return false
        end
    end
    local completed=MythicDiscovery.completion(s,Types,supremeStarFundingStopped(s))
    if completed then
        Report.MythicDiscovery={Action="complete",Reason=completed}
        return false
    end
    if not p.fundedPostStar and not discoveryLease and not rollTask and p.layout50 and p.target and p.target.bee.Type=="Baby"
        and Policy.count(scan(s),"Baby")>(p.babyGoal or 4)then return false end
    if not Report.Progression or not Report.Progression.DiscoveryPreparation then return false end
    local action,cells,decision=discoverySnapshot(s)
    Report.MythicDiscovery={Action=action.kind,Reason=action.reason,Type=action.name,Item=action.item,StarTreatFunded=action.starTreatFunded,
        Amount=action.amount,MaterialsReady=decision.queueMaterialsReady}
    if rollTask and not rollTask.DiscoveryMythic or basicLock then return false end
    if action.kind=="wait" then
        if rollTask and rollTask.DiscoveryMythic then return true,action.reason end
        return false
    end
    if action.kind=="complete" then return false end
    if action.kind=="acquire" then
        if not p.discoveryFirst and not discoveryLease and p.target and not Policy.gifted(p.target)
            and p.target.bee.Type~="Tadpole"and p.target.bee.Type~="Buoyant"then
            return false -- Finish existing ordinary cleanup before borrowing a second cell.
        end
        if not discoveryLease and supremeStarFundingStopped(s)then
            Report.MythicDiscovery={Action="wait",Reason="SSA available; retaining the blue hive target"}
            return false
        end
        if rollTask then return false end
        local target=discoveryLease and find(cells,discoveryLease)or MythicDiscovery.borrow(cells,nil,p.discoveryFirst==true)
        if target and not discoveryLease then
            assert(not env.FullHivePending and not env.FullHiveUncertain and not env.AutoHivePendingRequest and not env.AutoHiveUncertain
                and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,"Unresolved request before borrowing Mythic cell")
            local h=assert(hive(),"Hive unavailable")
            discoveryLease={Owner=player.UserId,Job=game.JobId,Hive=h.Name,x=target.x,y=target.y,
                Original=target.bee.Type,Birth=target.bee.Birth,Mythic=action.name,Phase="acquire",Rolled=false,StarTreatFunded=action.starTreatFunded==true}
            env.FullHiveDiscoveryLease=discoveryLease
            return true
        end
        if not target then return false end
        -- Ordinary admission, spending and keep rules own these single rolls.
        p.target=target;p.reason="ssa-mythic-acquire";p.mode="off";p.complete=false
        p.discoveryMythic=action.name
        p.mode=Policy.autoJellyObjective(p,Report.RefillAmount,rollTask)
        if p.quotaRolling or p.starter then p.mode="off"end
        ensureRollTask(p)
        return false
    end
    if rollTask then return false end
    if action.kind=="fund-star-treat" then
        if supremeStarFundingStopped(s)then
            Report.MythicDiscovery.Action="wait"
            Report.MythicDiscovery.Reason="Supreme Star Amulet available; discovery Star Treat funding stopped"
            return false
        end
        if not Config.AutoPurchase then return true,"Star Treat purchasing is disabled" end
        local function eligible(fresh)
            if supremeStarFundingStopped(fresh)then return nil end
            local a,_,d=discoverySnapshot(fresh)
            if a.kind~="fund-star-treat" or a.name~=action.name or d.saveCraftingJelly or d.savingGearHoney then return nil end
            local free=math.max(0,(fresh.Eggs.Ticket or 0)-((d.reservedItems or{}).Ticket or 0))
            if not progression then return free end
            local available=progression.eventCurrency(fresh,"Ticket")
            if available~=nil then return math.min(available,free)end
        end
        local tickets=eligible(s)
        if tickets==nil then return false end
        if tickets>=1000 then
            return buy("StarTreat",1,"TicketShop",nil,function(fresh)return (eligible(fresh) or -1)>=1000 end)~=false
        end
        local function funded(fresh)
            local available=eligible(fresh)
            if available==nil or available>=1000 then return false end
            local package=fixedShopPackage("Ticket",500,"TicketDispenser")
            local quote=Packages.GetCost(package,fresh)
            local req=Packages.PurchaseRequirements(package,fresh)
            local star=Config.AutoAmulets and AmuletPolicy.starTarget(#(fresh.DiscGiftTypes or {}),(fresh.Amulets or {}).Star)
            return quote and quote.Category=="Honey" and type(quote.Amount)=="number" and quote.Amount>0
                and (fresh.Honey or 0)-hiveHoneyReserve(fresh)-(star and star.price or 0)>=quote.Amount
                and Packages.CanPurchase(package,fresh) and Packages.CanGive(package,fresh)
                and (not req or Reqs.Check(fresh,req))
        end
        if funded(s) then return buy("Ticket",500,"TicketDispenser",nil,funded)~=false end
        if supremeStarFundingStopped(s)then return false end
        return true,"Saving honey for the next 500-ticket Star Treat pack"
    end
    if action.kind~="feed" then return false end
    acquire();move(hiveFloor());near(hiveFloor())
    s=refresh()
    local freshAction,freshCells=discoverySnapshot(s)
    if freshAction.kind~="feed" or freshAction.name~=action.name or freshAction.item~=action.item
        or freshAction.amount~=action.amount or freshAction.x~=action.x or freshAction.y~=action.y then release();return false end
    assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain,
        "Unresolved request before Mythic feeding")
    assert(Report.Actions<Config.MaxActions,"Action limit reached")
    local baseline=MythicDiscovery.feedBaseline(s,freshCells,freshAction)
    near(hiveFloor());assertAtlasPaused()
    if supremeStarFundingStopped(Cache:Get())then
        Report.MythicDiscovery={Action="complete",Reason="Supreme Star Amulet available; discovery feeding stopped"}
        release();return false
    end
    Report.Phase="mythic-discovery";Report.Activity="Feeding "..action.amount.." "..action.item.." to "..action.name
    local remaining,accepted,comb=invokeRequest(Events.ConstructHiveCellFromEgg,baseline,action.x,action.y,action.item,action.amount,false)
    local receipt=assert(env.FullHiveUncertain,"Feeding receipt missing")
    local after=refresh()
    local valid,consumed,gifted=MythicDiscovery.validateFeed(baseline,remaining,accepted,comb,after)
    assert(valid,"Mythic feeding uncertain; no retry: "..tostring(consumed))
    assert(env.FullHiveUncertain==receipt,"Feeding receipt changed")
    env.FullHiveUncertain=nil;Report.Actions+=1
    Report.LastMythicFeed={Type=action.name,Item=action.item,Consumed=consumed,Gifted=gifted,At=os.time()}
    release();return true
end
local function starReady(s,cells,ignoreHoney)
    Report.StarEggDeferred=nil
    Report.StarEggMissing=nil;Report.StarEggBudget=nil
    local history=StarState.read(s)
    if Policy.legendaryRoute(history,s.Eggs.Star or 0)~="eggs" then return false end
    local _,slots=scan(s)
    if slots<44 or (s.Eggs.Star or 0)==0 then return false end
    local coverage=StarState.coverage(cells,Types)
    Report.StarEggPrerequisitesMissing=coverage.missing
    Report.StarEggMythicsMissing=coverage.missingMythics
    if #coverage.missingMythics==0 then
        Report.StarEggDeferred="all-gifted-mythics-present"
        return false
    end
    if Config.MaxActions < math.huge or Config.MaxRoyalJellies < math.huge then
        Report.StarEggDeferred="Existing Star Egg workflow requires an unlimited progression run"
        return false
    end
    local budget,budgetReason=StarState.budget(s,2)
    if budget==0 then Report.StarEggDeferred=budgetReason;return false end
    local used=starEggUses(s)
    if used>=2 and (s.Eggs.Star or 0)~=1 then return false end
    local missing=Policy.missingStarLegendaries(cells)
    Report.StarEggMissing=missing
    if #missing>0 then
        Report.StarEggDeferred="Missing gifted Legendary bees: "..table.concat(missing,", ")
        return false
    end
    -- This is entry to preparation. The embedded workflow independently
    -- verifies the complete fresh gifted list immediately before each egg.
    Report.StarEggBudget=budget
    return ignoreHoney==true or s.Honey>=Config.StarEggHoney
end
local function useStarScript(s)
    if not jellyAvailable() then return false end
    acquire(); move(hiveFloor())
    s=refresh()
    if progression and (not progression.allowsHive(s)
        or hiveHoneyReserve(s)>Config.HoneyReserve) then release();return false end
    local cells=scan(s)
    if not starReady(s,cells) then release();return false end
    if table.find(Report.StarEggPrerequisitesMissing,"Basic")then release();return false end
    previousSettings=previousSettings or jellyAvailable()
    if not previousSettings then release();return false end
    local used=starEggUses(s)
    -- Shared Star Egg workflow is embedded with reviewed host integration hooks.
    local budget=StarState.budget(s,Config.MaxActions-Report.Actions)
    assert(budget>0,"No qualified Star Egg budget")
    env.FullHiveStarBudget=budget
    env.FullHiveMove=function(part) move(part or hiveFloor()) end
    env.FullHiveRefill=refill
    env.FullHiveJellyReady=function(stats)
        if progression and not progression.allowsHive(stats) then return false end
        plan(stats); return jellyBatchReady(stats)
    end
    env.FullHiveJellySpent=jellyBatchSpent
    env.FullHiveNear=function()
        near(hiveFloor())
        assert(not progression or progression.allowsHive(refresh()),"Gear progression now has priority; Star workflow paused")
    end
    env.FullHiveStarRunning=true
    local before=s.Eggs.Star or 0
    local ok,err=pcall(function()
        assert(type(compile)=="function","Arceus X does not expose loadstring/load; Star Egg handoff unavailable")
        local chunk,loadError=compile(StarEggSource)
        assert(chunk,loadError)
        chunk()
    end)
    env.FullHiveStarRunning=false
    env.FullHiveStarBudget,env.FullHiveMove,env.FullHiveRefill,env.FullHiveNear=nil,nil,nil,nil
    env.FullHiveJellyReady,env.FullHiveJellySpent=nil,nil
    assert(ok,err); assert(not env.AutoGiftedStarError,env.AutoGiftedStarError)
    s=refresh()
    assert(StarState.usage(s).known,"Star Egg result counter unavailable for reconciliation")
    local afterUses=starEggUses(s)
    local child=env.AutoGiftedStarReport or {}
    local delta=afterUses-used
    assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain,
        "Star Egg handoff left an unresolved request")
    if delta==0 then
        local freshCells=scan(s)
        assert(child.DeferredReason=="all-gifted-mythics-present"
            and child.StarEggsUsed==0 and (s.Eggs.Star or 0)==before
            and #StarState.coverage(freshCells,Types).missingMythics==0,
            "Star Egg workflow made no verified progress")
    else
        assert(delta>0 and delta<=budget and delta==child.StarEggsUsed
            and before-(s.Eggs.Star or 0)==delta,
            "Star Egg recorded usage disagrees with workflow result")
        Report.Actions=Report.Actions+delta
    end
    Report.StarEggDeferred=child.DeferredReason
    Report.StarEggFunding=nil;Report.SavingStarEggHoney=nil
    env.FullHiveJellyBatch=nil; Report.JellyBatch=nil
    release()
    return delta>0
end
-- Reserve the entire entry fund before optional hive growth or background spending.
-- The embedded Star workflow owns spending once its normal entry gate is funded.
local function starFundingStep(s)
    Report.SavingStarEggHoney=nil;Report.StarEggFunding=nil;Report.StarEggDeferred=nil
    if basicLock or discoveryLease or env.FullHivePending or env.FullHiveUncertain
        or env.AutoHivePendingRequest or env.AutoHiveUncertain
        or env.FullHiveStarRunning or env.AutoGiftedStarRunning then return false end
    if rollTask and (type(rollTask)~="table"or rollTask.Reason~="convert-flexible")then return false end
    local cells,slots=scan(s)
    if not starReady(s,cells,true)then return false end
    if rollTask then
        -- Reconcile the exact leased coordinate through the normal task path.
        -- An unfinished noncollector result must still finish its repair.
        plan(s)
        if rollTask then return false end
    end
    -- Existing gear reservations retain their established priority.
    if progression and(not progression.allowsHive(s)or hiveHoneyReserve(s)>Config.HoneyReserve)then return false end
    local p=plan(s)
    Report.Stage=p.stage;Report.Slots=slots;Report.Bees=#cells;Report.Needs=p.needs
    Report.Honey=Report.Honey or s.Honey;Report.RoyalJelly=s.Eggs.RoyalJelly or 0
    local target=Config.StarEggHoney
    Report.StarEggFunding={Honey=s.Honey,Target=target,Missing=math.max(0,target-s.Honey),ReservedHoney=target,
        EggBudget=Report.StarEggBudget,PrerequisitesMissing=Report.StarEggPrerequisitesMissing}
    if s.Honey<target then
        Report.SavingStarEggHoney=true
        return true,string.format("Saving honey for Star Eggs: %.2fB / %.0fB (%.2fB remaining)",s.Honey/1e9,target/1e9,(target-s.Honey)/1e9)
    end
    if Config.DryRun then return true,"Star Egg entry funded (dry run)"end
    if table.find(Report.StarEggPrerequisitesMissing or {},"Basic")then
        if giftedBasic(s,cells,p)then return true end
        return true,Report.JellyBlocked or "Star Egg preparation requires a gifted Basic Bee"
    end
    Report.Phase="star-eggs";Report.Activity="Checking gifted prerequisites for Star Eggs"
    if useStarScript(s)then return true end
    if Report.JellyBlocked then return true,Report.JellyBlocked end
    return true,"Rechecking Star Egg entry after travel"
end
local function waitFor(reason,seconds)
    Report.Phase="waiting"; Report.Activity=reason
    release()
    local funding=type(reason)=="string"and(reason:match("^Saving honey for ")or reason:match("^Saving for ")
        or reason:match("^Waiting for at least ")or reason:match("^SSA discovery first; saving for ")
        or reason:match("^Collector recovery complete; waiting for "))
    if not funding then fundingResumeHandled=false
    elseif not fundingResumeHandled and not Config.DryRun and not env.FullHiveStop and not Report.PauseRequested
        and not leased and not env.FullHivePending and not env.AutoHivePendingRequest
        and not env.FullHiveUncertain and not env.AutoHiveUncertain and not Report.CleanupError
        and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning then
        -- A funding wait needs Atlas farming even when this session inherited
        -- a checked Stop Everything. One native handoff per wait, not a toggle
        -- loop: later manual pauses during the same wait remain untouched.
        fundingResumeHandled=true
        setAtlas(false)
        Report.AtlasFundingResumed=true
        Report.AtlasHoldReason=nil
    end
    infoUpdates.wait(seconds or Config.PollSeconds)
end
-- Optional no-spend diagnostic, serviced only by the serialized main loop.
local function travelCheck()
    local request=env.FullHiveTravelCheck
    if type(request)~="table"or request.State~="requested"or request.Owner~=player.UserId or request.Job~=game.JobId then return false end
    if Config.DryRun or env.FullHiveStop or Report.PauseRequested or env.FullHivePending or env.FullHiveUncertain
        or env.AutoHivePendingRequest or env.AutoHiveUncertain or env.FullHiveStarRunning or env.AutoGiftedStarRunning then return false end
    request.State="running";request.Results={};request.BeforeActions=Report.Actions
    local previous=Config.MovementMode;Config.MovementMode="Walk"
    for _,part in ipairs(request.Parts or{})do
        if env.FullHiveStop or Report.PauseRequested then break end
        if part=="Hive"then part=hiveFloor()end
        local result={Destination=typeof(part)=="Instance"and part:GetFullName()or"invalid"}
        local ok,why=pcall(function()
            assert(typeof(part)=="Instance"and part:IsA("BasePart"),"Audit destination unavailable")
            -- The statue's parent checks a 2,500 Gumdrop bee purchase. Walking
            -- to the lair instead uses the same badge and gate as move().
            local portal=request.GummyContact and result.Destination==starTravel.gummyPath
            local starRoute=request.StarRoute==true and result.Destination=="Workspace.Toys.Bronze Star Amulet Generator.Platform"
            if starRoute then
                assert(starTravel.available(),"Audit area requirements not met: equipped Glider and 25 Bee Gate")
            end
            if portal then assert(assistAreaAllowed(part),"Audit area requirements not met")end
            local ancestor=part
            while ancestor and ancestor~=workspace do
                local requirements=ancestor:FindFirstChild("Requirements")
                if requirements and requirements:IsA("ModuleScript")and not((portal or starRoute)and ancestor==part.Parent)then
                    assert(Reqs.Check(Cache:Get(),loadModule(requirements))==true,"Audit area requirements not met")
                end
                ancestor=ancestor.Parent
            end
            move(part);near(part)
            local character=player.Character;local h=character and character:FindFirstChildOfClass("Humanoid")
            assert(h and h.FloorMaterial and h.FloorMaterial~=Enum.Material.Air and not hasNativeGlider(character)
                and not root():FindFirstChild("SteeringVelocity"),"Audit grounded arrival not confirmed")
            result.Grounded=true

        end)
        local released,releaseError=pcall(release)
        result.OK=ok and released and not env.FullHiveAtlasOwned
        result.Skipped=not ok and (Report.Movement and Report.Movement.EntryBlocked==true or tostring(why):find("Audit area requirements not met",1,true)~=nil)
        result.Error=not ok and tostring(Report.Movement and (Report.Movement.EntryBlocked and ("Requires "..tostring(Report.Movement.Requirement))or Report.Movement.Failure)or why)or not released and tostring(releaseError)or nil
        result.AtlasReleased=not env.FullHiveAtlasOwned
        result.Distance=typeof(part)=="Instance"and distance(part)or nil
        result.Movement=Report.Movement;request.Results[#request.Results+1]=result
        if not released or Report.CleanupError then break end
    end
    Config.MovementMode=previous;release();request.AfterActions=Report.Actions
    request.State="complete";request.FinishedAt=os.time();return true
end
local function hiveLandingCheck()
    local request=env.FullHiveLandingCheck
    if type(request)~="table"or request.State~="requested"or request.Owner~=player.UserId or request.Job~=game.JobId then return false end
    if Config.DryRun or env.FullHiveStop or Report.PauseRequested then return false end
    if env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain or env.AutoHiveUncertain
        or env.FullHiveStarRunning or env.AutoGiftedStarRunning then return false end
    request.State="running";request.StartedAt=os.time()
    local actions=Report.Actions;local jelly=Report.RoyalJellyUsed
    local ok,why=pcall(function()
        local destination=request.Destination or"Hive"
        assert(destination=="Hive"or destination=="Jelly"or destination=="Blender"or destination=="TicketShop","Unsupported no-spend travel check")
        local part=destination=="TicketShop"and shopFloor("TicketShop")or destination=="Jelly"and shopFloor("JellyDispenser")
            or destination=="Blender"and progressionToyPart("Blender")or hiveFloor()
        move(part);near(part)
        local character=player.Character
        local h=character and character:FindFirstChildOfClass("Humanoid")
        assert(h and h.FloorMaterial and h.FloorMaterial~=Enum.Material.Air and not hasNativeGlider(character)
            and not root():FindFirstChild("SteeringVelocity"),"Native grounded arrival was not confirmed")
        request.Target=tostring(root().Position);request.HeldY=root().Position.Y
        request.Arrived=true
        release()
        assert(not env.FullHiveAtlasOwned and not Report.CleanupError,"Assist did not release Atlas after its trip")
        request.AtlasReleased=true
    end)
    local released,releaseError=pcall(release)
    request.CompletedAt=os.time();request.Actions=Report.Actions-actions;request.RoyalJellyUsed=Report.RoyalJellyUsed-jelly
    request.State=ok and released and "passed"or"failed"
    request.Error=not ok and tostring(why)or not released and tostring(releaseError)or nil
    Report.HiveLandingCheck=request
    if not released then error(releaseError,0)end
    if not ok then error(why,0)end
    return true
end
-- Yield only between planning stages; last-moment action/receipt checks stay serialized.
local function planningCheckpoint(started)
    local elapsed=os.clock()-started
    local perf=Report.Performance or {PlanningYields=0,MaxPlanningSegmentMs=0}
    Report.Performance=perf
    perf.MaxPlanningSegmentMs=math.max(perf.MaxPlanningSegmentMs,elapsed*1000)
    if elapsed>=0.006 then perf.PlanningYields+=1;task.wait() end
    return os.clock()
end
local function run()
    pauseCheckpoint()
    Report.Phase="reading-stats"
    Report.Activity="Retrieving fresh hive and inventory data"
    local s=refresh()
    Report.Phase="inspecting"
    Report.Activity="Planning from fresh server data"
    while not env.FullHiveStop do
        pauseCheckpoint()
        s=Cache:Get()
        infoUpdates.sample(s)
        if Report.Actions>=Config.MaxActions or Report.RoyalJellyUsed>=Config.MaxRoyalJellies then break end
        local planningStarted=os.clock()
        local rebuildFirst=postStarRebuild(s)
        local priorityCells,prioritySlots=scan(s)
        local fundedPostStar=false
        if progression and StarState.read(s).ready then
            fundedPostStar=progression.inspect(s).discoveryFundedException==true
        end
        local discoveryFirst=discoveryLease~=nil or((fundedPostStar or rebuildFirst and Policy.ssaRebuildReady(priorityCells,Types,prioritySlots))
            and not supremeStarFundingStopped(s))
        Report.PostStarRebuildPriority=rebuildFirst
        Report.SSADiscoveryPriority=discoveryFirst and 1 or nil
        Report.CollectorUpgradePriority=discoveryFirst and 2 or nil
        if background and Config.AutoAmulets and background.offers(s) then s=refresh();continue end
        if not Config.DryRun then
            local available,button,state=pcall(atlasToggle)
            if not available or not button or (not state and type(getconnections)=="function") then
                Report.AtlasControlError=not available and tostring(button) or "Switch callback state is not readable"
                waitFor("Waiting for Atlas Stop Everything switch",math.min(Config.PollSeconds,0.5))
                s=Cache:Get() -- UI readiness cannot justify another stats request.
                continue
            end
            Report.AtlasControlError=nil
        end
        if not hive() then waitFor("Waiting for Atlas to claim a hive"); s=refresh(); continue end
        if travelCheck()then s=refresh();continue end
        if hiveLandingCheck()then s=refresh();continue end
        if progression and progression.equipBest(s)then s=refresh();continue end
        if not rebuildFirst then
            local starFundingDid,starFundingWhy=starFundingStep(s)
            if starFundingDid then
                if Config.DryRun then Report.Phase="dry-run";return end
                if starFundingWhy then waitFor(starFundingWhy)end
                s=refresh();continue
            end
        end
        if background then
            local leveling,why=background.fullHiveLevel(s)
            if leveling then
                if Config.DryRun then Report.Phase="dry-run";return end
                if not fullHiveLevelLeaseChecked and not env.FullHivePending and not env.AutoHivePendingRequest
                    and not env.FullHiveUncertain and not env.AutoHiveUncertain then
                    acquire();fullHiveLevelLeaseChecked=true
                end
                release() -- Preserve roll tasks/admission, but let Atlas farm while funding.
                if why then waitFor(why)end
                s=refresh();continue
            end
            fullHiveLevelLeaseChecked=false
        end
        -- Read-only status/quotes remain fresh while optional spending yields.
        if rebuildFirst and progression then
            local status=Report.Progression and Report.Progression.Status
            if status and not discoveryFirst then status.label="Paused while rebuilding hive; crafting resumes afterward" end
        end
        if not rebuildFirst then
        planningStarted=planningCheckpoint(planningStarted)
        if background and background.consumables(s)then s=refresh();continue end
        if progression then
            local did,why=progression.step(s)
            if did then
                if Config.DryRun then Report.Phase="dry-run";return end
                if why then
                    if background and background.vicious(s) then s=refresh();continue end
                    local eventPlan,eventCells=plan(s)
                    if eventAction(s,eventCells,eventPlan) then s=refresh();continue end
                    if background and background.questGold(s) then s=refresh();continue end
                    waitFor(why)
                end
                s=refresh(); continue
            end
        end
        planningStarted=planningCheckpoint(planningStarted)
        if background then
            if background.vicious(s) then s=refresh();continue end
            if background.questGold(s) then s=refresh();continue end
            local did,why=background.step(s)
            if did then if why then waitFor(why)end;s=refresh();continue end
        end
        end -- Other progression yields until the post-Star hive is rebuilt.
        planningStarted=planningCheckpoint(planningStarted)
        local p,cells,slots=plan(s,true)
        p.discoveryFirst=discoveryFirst
        p.fundedPostStar=fundedPostStar
        planningStarted=planningCheckpoint(planningStarted)
        Report.Stage,Report.Slots,Report.Bees,Report.Needs=p.stage,slots,#cells,p.needs
        Report.Growth=p.growth
        Report.CapacityStatus=p.capacityStatus
        hiveSlotFundingNeeded(s)
        infoUpdates.mark()
        Report.StarEggsUsed=starEggUses(s)
        if not Config.DryRun and Config.Layout50 and StarState.read(s).ready and Policy.rebuiltHive(cells,Types,slots)
            and not env.FullHiveRebuildMilestone and not rollTask and not basicLock
            and not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
            and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning then
            local proof={Schema=1,Owner=player.UserId,State="complete",Uses=starEggUses(s),Slots=slots,At=os.time(),Job=game.JobId}
            env.FullHiveRebuildMilestone=proof
            Report.RebuildMilestone=proof
            Report.RebuildMilestoneSaved=settingsStore.saveRebuild(proof)
            Report.RebuildMilestoneError=settingsStore.rebuildError
            releaseIdle();s=refresh();continue
        end
        Report.StarEggUsesKnown=StarState.usage(s).known
        Report.SafeSlots=#p.candidates
        Report.NextTarget=p.target and {X=p.target.x,Y=p.target.y,Type=p.target.bee.Type} or nil
        if Config.DryRun then Report.Phase="dry-run"; return end
        if discoveryFirst then
            local did,why=mythicDiscoveryStep(s,p)
            if did then if why then waitFor(why)end;s=refresh();continue end
        end
        if eventAction(s,cells,p,rebuildFirst) then s=refresh();continue end
        if Report.Growth.Empty>0 then
            if progression and progression.grow(s,math.min(50,math.max(25,slots))) then s=refresh();continue end
            if not Report.Growth.CanReroll then
                waitFor("Waiting for an affordable Basic Egg to hatch the first bee")
                s=refresh();continue
            end
        end
        if progression and Config.AutoPurchase and Report.Growth.Empty==0 and slots<50
            and not((rebuildFirst or p.lateCleanup) and p.target)
            and progression.grow(s,slots+1) then s=refresh();continue end
        local discoveryDid,discoveryWhy
        if not discoveryFirst and(discoveryLease or not rebuildFirst)then discoveryDid,discoveryWhy=mythicDiscoveryStep(s,p)end
        if discoveryDid then if discoveryWhy then waitFor(discoveryWhy) end;s=refresh();continue end
        if p.complete then
            if background and background.level(s,true) then s=refresh();continue end
            if background and(Config.AutoAmulets or Config.AutoQuestAssist)then
                waitFor("Hive complete; monitoring amulets and active quests");s=monitorStats();continue
            end
            Report.Phase="endgame-complete"; Report.Activity="Final hive requirements reached"; return
        end
        local item=Policy.rollItem(cells,s.Eggs,p,rollTask)
        local savingCraftingJelly=not rebuildFirst and Report.Progression and Report.Progression.SavingCraftingJelly
        if savingCraftingJelly and (item~="StarJelly" or not p.target) then
            waitFor("Saving Royal Jelly for "..tostring(Report.Progression.Gear))
            s=refresh();continue
        end
        env.FullHiveStarted=true
        if basicLock and not p.starter and not savingCraftingJelly then
            if giftedBasic(s,cells,p) then continue end
            if basicLock then waitFor(Report.JellyBlocked or "Waiting for honey or jelly for the locked Basic slot"); s=refresh(); continue end
        end
        -- A current slot finishes before another hive task claims a slot.
        if not rollTask and not p.starter and not p.basicCleanup and not savingCraftingJelly then
            if giftedBasic(s,cells,p) then continue end
            if starReady(s,cells) then
                Report.Phase="star-eggs"
                if not useStarScript(s) and Report.JellyBlocked then waitFor(Report.JellyBlocked) end
                s=refresh();continue
            end
        end
        if not p.target then
            if not rebuildFirst and background and background.level(s,true) then s=refresh();continue end
            local reason=p.rollBlocked and "Waiting for a safe roll target; protected bees are held"
                or p.stage=="final" and p.growth.Empty>0
                and ("Checking funds to fill "..p.growth.Empty.." empty hive cells; current bees are held")
                or p.capacityStatus.Conflict and ("Kept bees and current targets require at least "
                    ..p.capacityStatus.Minimum.." cells; capacity is "..slots)
                or "Targets held; waiting for Atlas, inventory, or Star Egg prerequisites"
            waitFor(reason); s=refresh(); continue
        end
        if not jellyAvailable() then
            waitFor(Report.JellyBlocked)
            s=refresh();continue
        end
        if item=="RoyalJelly" and p.mode~="off" and #Policy.jellyTargets(p,rollTask,Types)==0 then
            Report.JellyBlocked="Waiting for a verified Auto Jelly target"
            waitFor(Report.JellyBlocked);s=refresh();continue
        end
        if item=="RoyalJelly" then
            local reserved=((Report.Progression or{}).ReservedItems or{}).RoyalJelly or 0
            if reserved>0 and (p.mode~="off" or (s.Eggs.RoyalJelly or 0)<=reserved)then
                waitFor("Saving Royal Jelly for crafting");s=monitorStats();continue
            end
        end
        if item=="RoyalJelly" and not (jellyBatchReady(s) or refill()) then
            if not rebuildFirst and background and background.level(s,false) then s=refresh();continue end
            local gear=Report.Progression
            waitFor(gear and gear.SSAFundedPriority
                and ("SSA discovery first; saving for "..tostring(Report.RefillAmount).." Royal Jelly refill")
                or gear and gear.AllMaterialDeferred and next(gear.CraftingBlocked or {})
                and "Crafting blocked; see Progression for recipe requirements"
                or gear and gear.SavingGearHoney and ("Saving honey for "..gear.Gear)
                or Report.SavingHiveSlotHoney and ("Saving honey for hive slot "..tostring(Report.SlotFundingTarget))
                or Report.Background and type(Report.Background.Amulet)=="string"
                    and Report.Background.Amulet:match("^Saving for ")and Report.Background.Amulet
                or Report.QuotaRefillBlocked and "Quota refill requires purchased and equipped Porcelain Port-O-Hive"
                or (Report.QuotaInventoryOnly or not Policy.canBuyRollJelly(cells))and ("Waiting for at least "..tostring(Report.OwnedJellyMinimum or "verified").." owned Royal Jelly to start rolling")
                or Report.RecoveryBatchClosed and not Report.CollectorFallback
                    and ("Collector recovery complete; waiting for a full "..Report.RefillAmount.."-jelly hunt batch")
                or ("Waiting for at least "..Report.RefillAmount.." Royal Jelly to start a batch"))
            s=monitorStats(); continue
        end
        Report.Phase="rolling"; Report.Activity=p.reason=="fixed-targets"and "Rolling for hive targets"or p.reason
        ensureRollTask(p)
        mode(item=="StarJelly" and "off" or p.mode,p,item)
        local taskCell=rollTask and {x=rollTask.x,y=rollTask.y} or p.target
        local expected=Policy.key(taskCell)
        local activeTask=rollTask
        local spent=spend(taskCell,item,function(c,freshCells,fresh)
            return activeTask and rollTask==activeTask and Policy.key(c)==expected
                and Policy.rollTaskSafe(activeTask,c,freshCells,Types,fresh)
        end,activeTask)
        if spent==false then continue end
    end
    Report.Phase=env.FullHiveStop and "stopped" or "limit-reached"
end
local function runWithCharacterRecovery()
    local statsRecoveryUsed=false
    local statsRecoveryGeneration=-1
    while true do
        local ok,err=pcall(run)
        if ok then return end
        if err==ATLAS_UNAVAILABLE then
            assert(not env.FullHivePending and not env.AutoHivePendingRequest and not env.FullHiveUncertain
                and not env.AutoHiveUncertain and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                "Atlas controls unavailable with unresolved work")
            release()
            assert(not leased and not env.FullHiveAtlasOwned and not Report.CleanupError,
                "Atlas controls unavailable with failed cleanup")
            waitFor("Waiting for Atlas controls; amulet offers remain active")
            continue
        end
        if err==PAUSE_REQUESTED then
            release()
            local function assertSafe()
                assert(not env.FullHivePending and not env.AutoHivePendingRequest
                    and not env.FullHiveUncertain and not env.AutoHiveUncertain
                    and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning
                    and not env.FullHiveAtlasOwned and not Report.CleanupError,
                    "Pause/resume blocked by unresolved work or cleanup failure")
            end
            assertSafe()
            Report.Phase="paused"; Report.Activity="Assist paused. Use Controls to resume."
            while Report.PauseRequested do
                checkStop()
                task.wait(0.25)
            end
            checkStop()
            assertSafe()
            Report.Phase="resuming"; Report.Activity="Refreshing player stats before continuing"
            continue
        end
        if err==STATS_READ_TIMEOUT then
            local request=env.FullHivePending
            local completedRead=lastTimedStatsRead
            local readPending=request==nil or(type(request)=="table"and request.Name=="RetrievePlayerStats")
            assert(not completedRead or not request or completedRead==request,"Stats read identity changed; pending state preserved")
            local successes=Report.StatsReadSuccesses or 0
            if successes>statsRecoveryGeneration then statsRecoveryUsed=false end
            assert(not statsRecoveryUsed,"Player stats read timed out again; stopped without replaying any spend")
            assert(readPending and not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
                and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                "Player stats read timed out with an unresolved workflow; pending state preserved")
            release()
            assert(not env.FullHiveAtlasOwned and not Report.CleanupError,"Atlas release failed during stats recovery")
            statsRecoveryUsed=true
            statsRecoveryGeneration=successes
            Report.StatsReadRecoveries=(Report.StatsReadRecoveries or 0)+1
            Report.Phase="waiting-stats-read";Report.Activity="Waiting for the previous stats read to finish"
            -- Never overlap the original request or clear its flag. Only its
            -- completion callback may release it. Keep waiting rather than
            -- converting a slow server into a permanent stopped error.
            while env.FullHivePending do
                checkStop()
                assert(not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
                    and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                    "Workflow changed during stats recovery; pending state preserved")
                if not env.FullHivePending then break end
                assert(env.FullHivePending==request,"Pending request changed during stats recovery")
                task.wait(0.25)
            end
            checkStop()
            assert(not env.AutoHivePendingRequest and not env.FullHiveUncertain and not env.AutoHiveUncertain
                and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                "Workflow changed after stats recovery; pending state preserved")
            if completedRead then
                assert(completedRead.Name=="RetrievePlayerStats"and completedRead.Owner==player.UserId
                    and completedRead.Job==game.JobId and completedRead.Completed and completedRead.Ok
                    and type(completedRead.Stats)=="table"and type(completedRead.Stats.Eggs)=="table",
                    "Completed stats read could not be verified; no cached substitute")
                recoveredStatsRead=completedRead
                lastTimedStatsRead=nil
            end
            Report.Phase="stats-recovered";Report.Activity="Refreshing player stats before continuing"
            continue
        end
        -- Never replay an uncertain request or an embedded Star Egg workflow.
        local movementTimeout=err==MOVEMENT_TIMEOUT
        local message=movementTimeout and "Movement timed out; no action sent from the failed movement" or err
        if (err~=CHARACTER_UNAVAILABLE and not movementTimeout) or env.FullHivePending or env.AutoHivePendingRequest
            or env.FullHiveUncertain or env.AutoHiveUncertain
            or env.FullHiveStarRunning or env.AutoGiftedStarRunning then error(message,0) end
        release()
        assert(not env.FullHiveAtlasOwned,"Atlas release failed during character recovery")
        if movementTimeout then
            assert(not Report.CleanupError,"Movement cleanup failed")
            Report.LastMovementArrival=nil
            local movement=Report.Movement or{}
            local destination=movement.Destination or"destination"
            Report.MovementRecoveries=(Report.MovementRecoveries or 0)+1
            Report.LastMovementFailure=movement
            Report.Phase="waiting-movement"
            local place=movementPlace(destination,movement.Shop)
            local why=movement.Requirement and ("requires "..movement.Requirement)
                or tostring(movement.Failure or "no route"):gsub("^.-:%d+:%s*","")
            local point=movement.Waypoint and (" at step "..movement.Waypoint.."/"..tostring(movement.Waypoints)) or ""
            Report.Activity=place.." Â· "..why..point..". Atlas resumed."
            if movement.RouteCoordinates then Report.Activity..="\n"..movement.RouteCoordinates end
            -- The failed trip is over. Atlas owns normal farming again. A new
            -- approach must actually be observed; elapsed time never retries it.
            local originalRoot=characterRoot()
            local origin=originalRoot and originalRoot.Position
            repeat
                checkStop()
                if Report.PauseRequested then break end
                assert(not env.FullHivePending and not env.AutoHivePendingRequest
                    and not env.FullHiveUncertain and not env.AutoHiveUncertain
                    and not env.FullHiveStarRunning and not env.AutoGiftedStarRunning,
                    "Workflow changed after travel failure; pending state preserved")
                task.wait(.25)
                local current=characterRoot()
                local changed=not current or current~=originalRoot or not origin or(current.Position-origin).Magnitude>=32
                if changed and current and failedTravelTarget and featherPlan then
                    -- Farming distance alone is not evidence that the failed
                    -- route is now possible. Observe a valid native walk plan
                    -- without pausing Atlas or sending movement inputs.
                    origin=current.Position;originalRoot=current
                    local planned,path=pcall(featherPlan,failedTravelTarget,movement)
                    changed=planned and type(path)=="table"and #path>0
                    if changed and movement.WaypointTarget then
                        for _,waypoint in ipairs(path)do
                            if tostring(waypoint.Position)==movement.WaypointTarget then changed=false;break end
                        end
                    end
                end
            until changed
        else
            Report.RespawnRecoveries=(Report.RespawnRecoveries or 0)+1
            Report.Phase="waiting-character"; Report.Activity="Waiting for the character to respawn"
            repeat checkStop(); task.wait(0.25) until characterRoot()
        end
        checkStop()
        -- run() refreshes server stats and revalidates the existing coordinate
        -- lease before another action. Counters and verified purchases survive.
        Report.Phase=movementTimeout and "movement-recovered" or "character-recovered"
        Report.Activity="Refreshing hive data before continuing"
    end
end
local makeUI=(function()
local function makeStatusGui()
    local pg=waitForChild(player,"PlayerGui")
    local old=pg:FindFirstChild("FullHiveStatus"); if old then old:Destroy() end
    local parent=uiParent()
    old=parent:FindFirstChild("FullHiveStatus"); if old then old:Destroy() end
    local gui=Instance.new("ScreenGui"); gui.Name="FullHiveStatus"; gui.ResetOnSpawn=false; gui.DisplayOrder=10000; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=parent
    return gui,parent
end
local function readUIStatus()
    local c=Report.Counts or {}
    local progress=Report.Stage=="early" and string.format("Baby %d/4 | Music %d/4 | Shy %d/3",c.Baby or 0,c.Music or 0,c.Shy or 0)
        or string.format("Actions %d | Jelly used %d",Report.Actions,Report.RoyalJellyUsed)
    local active=Report.ActiveTarget
    if active then
        local slot=string.format("Slot (%d,%d)",active.X,active.Y)
        if Report.Stage=="early"then
            progress=slot.." | "..progress
        else
            local label=Report.CollectorFallback and (active.Reason=="gifted-collector-fallback" and "100-jelly gifted recovery" or "100-jelly collector recovery")
                or active.Reason=="fixed-targets"and "Hive targets"or active.Reason
            progress=slot..(label and " | "..label or "")
        end
    end
    if Report.Stage=="early" and c.Bubble then
        progress..=string.format("\nBubble %d/4 | Frosty %d/4 | Normal Basic %d",c.Bubble,c.Frosty,c.NormalBasic)
    end
    local pg=Report.Progression or {}
    local giftedTypes=Report.DiscoveredGiftedTypes
    local uiStats={}
    if Cache then
        local ok,stats=pcall(function()return Cache:Get()end)
        if ok and type(stats)=="table"then uiStats=stats;if Types and giftedTypes==nil then giftedTypes=FeatherWindUI.giftedDiscoveryCount(stats,Types)end end
    end
    if Report.Honey and uiStats.Honey~=Report.Honey then
        uiStats=table.clone(uiStats);uiStats.Honey=Report.Honey
    end
    local gearTarget,gearRequirements=FeatherWindUI.describeGear(pg,false,uiStats)
    local status=pg.Status or {}
    local title=pg.Gear and ("Target: "..pg.Gear) or pg.AllMaterialDeferred and "Waiting for material drops or unlocks"
        or pg.DeferredRequirementGear and next(pg.DeferredRequirementGear)and "Waiting for gear unlocks"
        or pg.Reason=="ordered-gear-complete"and "Gear route complete"or "Inspecting gear"
    local lines={title}
    if pg.ShopName then lines[#lines+1]="Shop Â· "..FeatherWindUI.shopLabel(pg.ShopName)end
    lines[#lines+1]=Report.Error and ("Stopped: "..tostring(Report.Error))
        or Report.CleanupError and ("Cleanup failed: "..tostring(Report.CleanupError))
        or Report.PauseRequested and "Assist paused"
        or Report.Phase=="waiting-movement" and Report.Activity
        or status.label or pg.Reason or pg.Action or "Inspecting gear"
    if pg.Gear then
        local requirements=(gearRequirements or FeatherWindUI.describeGear(pg,true,uiStats)):match("^[^\n]*\n(.*)$")
        if requirements then lines[#lines+1]=requirements end
    end
    if pg.FundsRequired and(pg.MissingRJ or pg.RequiredTickets)then
        local function money(n)
            if n>=1000000000 then return string.format("%.2fB",n/1000000000) end
            if n>=1000000 then return string.format("%.1fM",n/1000000) end
            return tostring(math.floor(n))
        end
        local missing=pg.RequiredTickets and(pg.RequiredTickets.." tickets")or(pg.MissingRJ.." jelly")
        lines[#lines+1]="Need "..missing.." | Honey "..money(uiStats.Honey or pg.Honey or 0).."/"..money(pg.FundsRequired)
    end
    local blender=Report.Blender
    if blender and blender.Recipe then
        lines[#lines+1]="Blender: "..blender.Recipe.." x"..tostring(blender.Count).." | "
            ..(blender.Complete and "ready to collect" or math.ceil(blender.RemainingSeconds or 0).."s left")
    end
    local bg=Report.Background or {}
    local refill=(Report.QuotaInventoryOnly or Report.RefillAmount==1)
        and "Owned jelly only"or tostring(Report.RefillAmount or "-").." / refill"
    local slots,jelly,metrics=FeatherWindUI.inventorySummary(uiStats,Report,refill)
    return {
        giftedTypes=giftedTypes,
        mythicDiscovery=MythicDiscovery.status(uiStats,Types or{},Report.MythicDiscovery,pg,discoveryLease,
            {history=StarState.read(uiStats),capacity=Report.Slots,
                layout50=Config.Layout50==true and (Report.Slots or 0)>=46 and starEggUses(uiStats)>=2,
                ignoreDemon=player.UserId==3552886716 and StarState.read(uiStats).ready==true,
                rebuild=Report.PostStarHoneyRebuild,needs=Report.Needs,
                pending=env.FullHiveUncertain and env.FullHiveUncertain.Name or env.FullHivePending and env.FullHivePending.Name}),
        phase=string.upper((Report.Stage or "inspect").."  |  "..(Report.Phase or "starting")),
        activity=tostring(Report.UnloadStatus or Report.RestartError or Report.Error or Report.CleanupError
            or (Report.ServerRequestPending and ("Waiting for original server response ("..math.floor(os.clock()-Report.ServerRequestPending.Started).."s): "
                ..tostring(Report.ServerRequestPending.Item or Report.ServerRequestPending.Name).." â€¢ no repeat purchase"))
            or (Report.StatsReadPending and os.clock()-Report.StatsReadPending.Started>=2
                and ("Waiting for server stats ("..math.floor(os.clock()-Report.StatsReadPending.Started).."s) â€¢ "..Report.StatsReadPending.Reason))
            or (env.FullHiveStarRunning and env.AutoGiftedStarReport and
                (env.AutoGiftedStarReport.Error or env.AutoGiftedStarReport.Activity or env.AutoGiftedStarReport.Phase))
            or (Report.PauseRequested and Report.Phase~="paused" and env.FullHiveRunning and "Pausing after the current action...")
            or Report.Activity or Report.Phase),
        progress=progress,gear=table.concat(lines,"\n"),
        gearTarget=gearTarget,
        gearQueues=FeatherWindUI.describeQueues(pg),
        materialFarm=FeatherWindUI.describeMaterialFarm(Report.SuperMaterialFarm,
            Config.SuperMaterialFarm and not Config.DryRun,Report.PauseRequested or not env.FullHiveRunning,Report.CoconutSupply),
        hideTokensEnabled=Config.HideTokens,
        hideTokensStatus=Report.HideTokens and (Report.HideTokens.Error or Report.HideTokens.Status)or "Starting Feather token renderer...",
        jellyGoal=(Report.StarEggDeferred and Report.StarEggDeferred.."\n" or "")
            ..(Report.CollectorRecoveryDeferred and Report.CollectorRecoveryDeferred.."\n"or "")
            ..(Report.CollectorQuotaPriority and "Collector recovery first: safe slots â†’ Bubble/Frosty; gifted failsafes wait\n"or "")
            ..(discoveryLease and ("SSA "..(discoveryLease.Phase=="restore"and "slot restoration: "..tostring(discoveryLease.Original)or "Mythic hunt: "..tostring(discoveryLease.Mythic)).." â€¢ 10,000 / refill\n")or "")
            ..(not Report.StarEggFunding and Report.JellyBlocked and Report.JellyBlocked.."\n" or "")
            ..FeatherWindUI.describeJelly(Report.JellyGoal,Report.StarEggFunding)
            ..(Report.LastBasicResult and ("\nLast Basic â†’ "..Report.LastBasicResult.Type.." â€¢ "..Report.LastBasicResult.Consumed.." jelly")or ""),
        nextSlot=FeatherWindUI.describeSlot(Report.Slots,Report.NextHiveSlotPrice),
        background="Amulets: "..tostring(bg.Amulet or "Inspecting")
            .."\nFireflies: "..tostring(bg.Fireflies or "Inspecting Sparkles quests")
            .."\nQuest assist: "..tostring(bg.Quest or "Inspecting")
            .."\nVicious: "..tostring(bg.Vicious or "Waiting for Mother Bear completion")
            .."\nAtlas Coconut Crab: "..tostring(bg.CoconutCrab or "Waiting for Vicious level 12"),
        slots=slots,jelly=jelly,refill=refill,metrics=metrics,
        featureError=Report.SettingsError or Report.AtlasFeatureError,
        features=(function()
            local out={}
            for _,feature in ipairs(AtlasConditionPolicy.featureList or{})do
                out[#out+1]={group=feature.group,label=feature.label,key=feature.key,enabled=atlasFeatureEnabled(feature.key)}
            end
            return out
        end)(),
        finished=not env.FullHiveRunning,
        enabled=not Report.PauseRequested and env.FullHiveRunning,
    }
end
local function watchUI(gui,render,isVisible)
    -- Direct status writers include nested quest status. Compare only displayed
    -- scalar fields here, never scan the hive, native controls or UI tree.
    local fields={"Activity","Phase","Stage","Error","CleanupError","PauseRequested","UnloadStatus","HoneyRevision","InventoryRevision",
        "RestartError","SettingsError","AtlasFeatureError","RoyalJelly","Slots","Actions","RoyalJellyUsed"}
    local bgFields={"Amulet","Fireflies","Quest","Vicious","CoconutCrab"}
    local last,dirty={},false
    local function track(key,value)
        if last[key]~=value then last[key]=value;dirty=true end
    end
    local function changed()
        dirty=false
        for _,key in ipairs(fields)do track(key,Report[key])end
        local bg=Report.Background
        for _,key in ipairs(bgFields)do track(key,bg and bg[key])end
        local star=env.FullHiveStarRunning and env.AutoGiftedStarReport
        track("Star",star and (star.Error or star.Activity or star.Phase))
        track("HideTokens",Config.HideTokens)
        track("TokenStatus",Report.HideTokens and (Report.HideTokens.Error or Report.HideTokens.Status))
        track("SuperMaterialFarm",Config.SuperMaterialFarm)
        local farm=Report.SuperMaterialFarm
        track("FarmField",farm and farm.currentField)
        track("FarmItem",farm and farm.item)
        track("FarmInventory",farm and farm.held)
        track("FarmError",farm and farm.error)
        track("FeatureSettings",Config.AtlasFeatures)
        track("FeatureRevision",Config.AtlasFeaturesRevision)
        return dirty
    end
    local tickUI,close=FeatherWindUI.watchStatus({
        subscribe=infoUpdates.subscribe,clock=os.clock,defer=task.defer,delay=task.delay,
        alive=function()return gui.Parent~=nil end,visible=isVisible or function()return true end,
        changed=changed,finished=function()return not env.FullHiveRunning end,
        draw=function()
            changed()
            local state=readUIStatus()
            if gui.Parent then render(state)end
            return state.finished
        end,
    })
    gui.Destroying:Connect(close)
    task.spawn(function()
        while tickUI()do task.wait(0.2)end
    end)
end
local function setAssistEnabled(enabled)
    if env.FullHiveRunning and not env.FullHiveStop then
        Report.PauseRequested=not enabled
        saveSettings()
    end
end
local function setBlenderTickets(enabled)
    Config.UseBlenderTickets=enabled
    env.FullHiveConfig=env.FullHiveConfig or {}
    env.FullHiveConfig.UseBlenderTickets=enabled
    saveSettings()
end
local function setSuperMaterialFarm(enabled)
    Config.SuperMaterialFarm=enabled==true
    env.FullHiveConfig=env.FullHiveConfig or {}
    env.FullHiveConfig.SuperMaterialFarm=Config.SuperMaterialFarm
    saveSettings()
    if not enabled and materialFarm and not materialFarmBusy then materialFarm.restore() end
end
local function setAtlasFeature(key,enabled)
    assert(type(key)=="string" and atlasFeatureState[key]~=nil,"Unknown Atlas feature: "..tostring(key))
    local desired=enabled==true and key~="night"
    atlasFeatureState[key]=desired
    Config.AtlasFeatures=atlasFeatureState
    env.FullHiveConfig=env.FullHiveConfig or{};env.FullHiveConfig.AtlasFeatures=atlasFeatureState
    env.FullHiveConfig.AtlasFeaturesRevision=Config.AtlasFeaturesRevision
    saveSettings()
    Report.AtlasFeatureError=nil
    if not ATLAS_FEATURE_MANAGEMENT then return Report.SettingsError==nil end
    if not desired and key~="viciousmax" and key~="windymax" and key~="mondochicktime" then
        for _,feature in ipairs(AtlasConditionPolicy.featureList)do
            if feature.key==key then
                local ok,why=pcall(setAtlasNamedToggle,feature.nativeLabel or feature.label,key,false)
                if not ok then Report.AtlasFeatureError=tostring(why);return false end
                break
            end
        end
    end
    return Report.SettingsError==nil
end
local function hiveSnapshot()
    if not Cache or not Types then return nil end
    return Cache:Get(),Types,Report.ActiveTarget
end
local function makeUI()
    local gui,parent=makeStatusGui()
    local openHive,openRoute
    local function routeSnapshot()
        if not progression or not Cache then return nil end
        local route=progression.route(Cache:Get());route.hiveStage=Report.Stage
        return route
    end
    local wind,windError=FeatherWindUI.mount(parent,gui,SCRIPT_VERSION,{
        unload=function()
            if Report.UnloadRequested then return end
            Report.UnloadRequested=true
            Report.UnloadStatus="Unloading safely; waiting for current work and cleanup"
            env.FullHiveStop=true
            task.spawn(function()
                while env.FullHiveRunning do task.wait(0.1) end
                if env.FullHivePending or env.AutoHivePendingRequest or env.FullHiveUncertain or env.AutoHiveUncertain
                    or env.FullHiveStarRunning or env.AutoGiftedStarRunning or env.FullHiveAtlasOwned or Report.CleanupError then
                    Report.UnloadStatus="Unload blocked by unresolved work or cleanup; UI retained for review"
                    Report.UnloadRequested=false
                    return
                end
                gui:Destroy()
            end)
        end,
        routeSnapshot=routeSnapshot,
        viewRoute=function()if openRoute then openRoute()end end,
        reexecute=function()
            task.spawn(function()
                local ok,why=pcall(function()
                    assert(not env.FullHiveReloadBusy,"A restart is already in progress")
                    local source=game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/start.luau?reload="..tostring(os.time()),true)
                    assert(compile(source))()
                end)
                if not ok then Report.RestartError=tostring(why);warn("[Feather restart] "..tostring(why)) end
            end)
        end,
        viewHive=function() if openHive then openHive() end end,
        assistEnabled=function() return not Report.PauseRequested end,
        setAssistEnabled=setAssistEnabled,
        ticketsEnabled=function() return Config.UseBlenderTickets end,
        setTickets=setBlenderTickets,
        materialFarmEnabled=function() return Config.SuperMaterialFarm end,
        setMaterialFarm=setSuperMaterialFarm,
        hideTokensEnabled=function()return Config.HideTokens end,
        setHideTokens=function(value)
            Config.HideTokens=value==true
            env.FullHiveConfig=env.FullHiveConfig or{};env.FullHiveConfig.HideTokens=Config.HideTokens
            saveSettings();syncHideTokens()
        end,
        atlasFeatures=function()return readUIStatus().features end,
        setAtlasFeature=setAtlasFeature,
    })
    if wind then
        gui:SetAttribute("FeatherRenderer","WindUI")
        openHive=createHiveView(gui,wind.showWindow,nil,hiveSnapshot)
        openRoute=createRouteDashboard.mount(gui,wind.showWindow,routeSnapshot,FeatherWindUI.describeRouteGear,wind.openRouteList)
        FeatherWindUI.mountToggle(parent,gui,wind.syncVisibility)
        watchUI(gui,wind.render,wind.isVisible)
    else
        Report.UIWarning=windError
        gui:SetAttribute("FeatherRenderer","Unavailable")
        warn("[Full Hive] WindUI unavailable: "..windError)
        FeatherWindUI.mountToggle(parent,gui)
    end
    gui:SetAttribute("FeatherVersion",SCRIPT_VERSION)
end
return makeUI
end)()
local function startMaterialFarmBackground()
    materialFarmThread=task.spawn(function()
        local setIdentity=setthreadidentity or setidentity
        if type(setIdentity)=="function" then pcall(setIdentity,8) end
        while env.FullHiveRunning and not env.FullHiveStop do
            syncHideTokens()
            if not fpsVisuals then
                local rendering;pcall(function()rendering=settings().Rendering end)
                fpsVisuals=createFeatherFPS({world=workspace,lighting=game:GetService("Lighting"),rendering=rendering,wait=task.wait,lowQuality=Enum.QualityLevel.Level01})
            end
            env.FeatherNativeFPSState=env.FeatherNativeFPSState or{Owner=player.UserId,Job=game.JobId}
            Report.NativeFPS=NativeFeatherFPS.step({state=env.FeatherNativeFPSState,owner=player.UserId,job=game.JobId,
                blocked=function()return env.FullHivePending~=nil or env.FullHiveUncertain~=nil or env.AutoHivePendingRequest~=nil
                    or env.AutoHiveUncertain~=nil or env.FullHiveStarRunning==true or env.AutoGiftedStarRunning==true end,
                apply=function(key,value)
                    local s=Cache:Get();assert(type(s.Settings)=="table","Native settings unavailable")
                    s.Settings[key]=value
                    loadModule(game.ReplicatedStorage.Events).ClientCall("PlayerSettingsEvent",key,value)
                    if key=="HideOtherBees"and value then loadModule(game.ReplicatedStorage.LocalBees).HideOtherPlayersBees()end
                end},Config.UltraFPS and not Config.DryRun,Cache:Get().Settings)
            fpsVisuals.set(Config.UltraFPS and not Config.DryRun)
            Report.FPS=Config.UltraFPS and not Config.DryRun and fpsVisuals.step()or{Enabled=false}
            if atlasConditions then
                local configured,why=pcall(atlasConditions,Cache:Get(),Report.InfoUpdates.Revision)
                if not configured then Report.AtlasConditionError=tostring(why)else Report.AtlasConditionError=nil end
            end
            Report.MaterialFarmBackgroundAt=os.time()
            if not Report.PauseRequested and not Report.CoconutSupplyRunning and progression and not postStarRebuild(Cache:Get())
                and (Config.SuperMaterialFarm or env.FullHiveMaterialFarm.previous) then
                materialFarmBusy=true
                local worked,why=pcall(function() progression.materials(Cache:Get()) end)
                materialFarmBusy=false
                Report.MaterialFarmWorkerError=not worked and tostring(why) or nil
            end
            task.wait(Config.PollSeconds)
        end
    end)
end
local dashboardPublisher,dashboardThread
local function startDashboardPublisher()
    local requestFn=request or http_request or (type(syn)=="table"and syn.request)
    local http=game:GetService("HttpService")
    if env.FullHiveDashboard==nil and type(readfile)=="function"then
        local ok,cfg=pcall(function()return http:JSONDecode(readfile("Feather-dashboard-"..player.UserId..".json"))end)
        if ok and type(cfg)=="table"then env.FullHiveDashboard=cfg end
    end
    dashboardPublisher=FeatherDashboard.publisher({now=os.clock,wallTime=os.time,spawn=task.spawn,request=requestFn,
        encode=function(v)return FeatherDashboard.encode(function(x)return http:JSONEncode(x)end,v)end,config=function()return env.FullHiveDashboard end,
        snapshot=function()
            local core=player:FindFirstChild("CoreStats");local pollen=core and core:FindFirstChild("Pollen")
            local native=nil
            local state=native and native.State
            local elapsed=state and type(state.start)=="number"and os.clock()-state.start
            local rate=elapsed and elapsed>0 and type(state.honeyatstart)=="number"and (Cache:Get().Honey-state.honeyatstart)*3600/elapsed or nil
            return FeatherDashboard.snapshot({stats=Cache:Get(),types=Types,report=Report,name=player.Name,userId=player.UserId,
                console=nil,consoleBoundary=dashboardConsoleBoundary,paused=Report.PauseRequested==true or env.FullHiveStop==true,pollen=pollen and pollen.Value,honeyPerHour=rate,
                features={assist=Config.AssistEnabled~=false,material_farm=Config.SuperMaterialFarm,planters=false,hide_tokens=Config.HideTokens,movement="Walk"}})
        end})
    Report.Dashboard=dashboardPublisher
    env.FullHiveDashboardExport=function()
        local s=Cache:Get()
        return FeatherDashboard.snapshot({stats=s,types=Types,report=Report,name=player.Name,userId=player.UserId,
            console=nil,consoleBoundary=dashboardConsoleBoundary})
    end
    dashboardThread=task.spawn(function()
        while env.FullHiveRunning and not env.FullHiveStop do dashboardPublisher.step();task.wait(5)end
    end)
end
local ok,err=xpcall(function()
    initializePlayer()
    makeUI()
    initializeModules()
    initializeProgression()
    initializeAtlasConditions()
    infoUpdates.attach(player,Events,game:GetService("RunService").Heartbeat)
    startMaterialFarmBackground()
    startDashboardPublisher()
    runWithCharacterRecovery()
end,function(e) return tostring(e) end)
infoUpdates.destroy()
if dashboardPublisher then dashboardPublisher.stop()end
if dashboardThread then pcall(task.cancel,dashboardThread)end
release()
if hideTokensVisuals and (ok or stoppedByUser or Report.UnloadRequested)then
    pcall(hideTokensVisuals.destroy)
    Report.HideTokens=hideTokensVisuals.snapshot()
    Report.HideTokens.Requested=Config.HideTokens
    Report.HideTokens.Status="Off; assist stopped"
end
if fpsVisuals then pcall(fpsVisuals.destroy)end
if materialFarmThread then pcall(task.cancel,materialFarmThread);materialFarmBusy=false end
if materialFarm then pcall(materialFarm.restore) end
if not ok then
    Report.Phase=stoppedByUser and "stopped" or "error"
    if not stoppedByUser then Report.Error=err; warn("[Full Hive] "..err) end
end
env.FullHiveRunning=false









