return function(runtime)
    local source=assert(runtime:match("(local function atlasAccess%(callback,%.%.%.%).-)\nlocal function uiParent"))
    local make=assert(loadstring("return function(getthreadidentity,setthreadidentity,getidentity,setidentity) "..source.." return atlasAccess end"))()
    local n=0
    local function check(v,m)assert(v,m);n+=1 end
    local identity=2;local setterCalls={}
    local access=make(function()return identity end,function(id)identity=id;setterCalls[#setterCalls+1]=id end)
    local a,b,c=access(function(value)
        check(identity==8,"Protected Atlas Instance lookup runs with executor UI identity")
        identity=5 -- model a called closure changing the thread context
        return value,nil,"callback"
    end,"button")
    check(a=="button"and b==nil and c=="callback","Preserves callback return tuple including nils")
    check(identity==2 and setterCalls[1]==8 and setterCalls[2]==2,"Restores original identity after callback drift")
    local token={};local ok,err=pcall(access,function()identity=5;error(token,0)end)
    check(not ok and err==token and identity==2,"Restores identity on errors and preserves recovery tokens")
    local mutations=0
    local blocked=make(function()return 2 end,function()error("unavailable")end)
    ok=pcall(blocked,function()mutations+=1 end)
    check(not ok and mutations==0,"Unavailable UI capability cannot execute a callback")
    local unavailable=make(function()error("unavailable")end,function()mutations+=1 end)
    check(not pcall(unavailable,function()mutations+=1 end) and mutations==0,"Unknown original identity fails closed")
    local compatible=make(nil,nil,nil,nil)
    check(compatible(function()return "legacy"end)=="legacy","Executors without identity API retain existing behavior")
    local alias=make(nil,nil,function()return identity end,function(id)identity=id end)
    check(alias(function()return identity end)==8 and identity==2,"Supports alternate executor identity API names")
    access(function()
        check(identity==8,"Outer scope enters executor identity")
        access(function()identity=5 end)
        check(identity==8,"Nested callback restores outer executor identity")
    end)
    check(identity==2,"Nested protected calls restore the original caller")
    local toggleSource=assert(runtime:match("(local function atlasToggle%(%)%s.-)\nlocal atlasState"))
    local toggle=assert(loadstring("return function(atlasAccess,atlasToggleRaw) "..toggleSource.." return atlasToggle end"))()
    local button={};local cell={Cell={true},Key=1};local cb=function()end
    local call=toggle(access,function()
        if identity~=8 then error("The current thread cannot access 'Instance' (lacking capability Plugin)")end
        return button,cell,cb
    end)
    a,b,c=call()
    check(a==button and b==cell and c==cb and identity==2,"Actual Atlas lookup wrapper resolves low-identity Plugin capability failure")
    local namedSource=assert(runtime:match("(local function atlasNamedToggleRaw%(labelText,key%).-)\nlocal function exposeDiamondTokens"))
    local namedFactory=assert(loadstring("return function(atlasAccess,getconnections,uiParent,atlasTabs,descendants,atlasValues,task,os) "..namedSource.." return atlasNamedToggleRaw,setAtlasNamedToggle end"))()
    local config={tokens=true};local clickCount=0;local signal={};local label={Text="Hide Tokens"};local toggleButton={MouseButton1Click=signal}
    function toggleButton:IsA(class)return class=="TextButton"end
    label.Parent=toggleButton
    local binding={Text="Hide Tokens",Value1=config,Value2="tokens",TextButton=toggleButton}
    local callback=function()clickCount+=1;config.tokens=not config.tokens end
    local root={}
    local getToggle,setToggle=namedFactory(function(fn,...)return fn(...)end,function()return{{Function=callback}}end,function()return root end,function()return{}end,function(r,class)if r==root and class=="TextLabel"then return{label}end;return{}end,function(fn)return{binding}end,{wait=function()end},{clock=function()return 1 end})
    local named=getToggle("Hide Tokens","tokens")
    check(named.Cell==config and named.Key=="tokens"and named.Callback==callback,"Finds Atlas v3818 switch binding through its Value1/Value2 callback closure")
    local legacyFactory=assert(loadstring("return function(atlasAccess,getconnections,uiParent,atlasTabs,descendants,atlasValues,task,os) "..namedSource.." return atlasNamedToggleRaw,setAtlasNamedToggle end"))()
    local legacyConfig={tokens=true};local legacyClicks=0;local legacyCallback=function()legacyClicks+=1;legacyConfig.tokens=not legacyConfig.tokens end
    local legacyBinding,legacySet=legacyFactory(function(fn,...)return fn(...)end,function()return{{Function=legacyCallback}}end,function()return root end,function()return{}end,function(r,class)if r==root and class=="TextLabel"then return{label}end;return{}end,function(fn)return{legacyConfig,"tokens"}end,{wait=function()end},{clock=function()return 1 end})
    named=legacyBinding("Hide Tokens","tokens")
    check(named.Cell==legacyConfig and named.Key=="tokens","Finds Atlas VM-wrapped callback config/key pair scoped by the exact switch label")
    local legacyBefore,legacyAfter=legacySet("Hide Tokens","tokens",false)
    check(legacyBefore==true and legacyAfter==false and legacyClicks==1,"Switches the captured Atlas config through its own UI callback")
    legacyBefore,legacyAfter=legacySet("Hide Tokens","tokens",true)
    check(legacyBefore==false and legacyAfter==true and legacyClicks==2,"Restores VM-wrapped Atlas preference through its own callback")
    local beforeState,afterState=setToggle("Hide Tokens","tokens",false)
    check(beforeState==true and afterState==false and config.tokens==false and clickCount==1,"Calls Atlas UI callback once to disable token hiding")
    beforeState,afterState=setToggle("Hide Tokens","tokens",true)
    check(beforeState==false and afterState==true and config.tokens==true and clickCount==2,"Restores the user's Atlas token visibility setting via callback")
    local second={Text="Hide Tokens"};local secondButton={MouseButton1Click={}}
    function secondButton:IsA(class)return class=="TextButton"end
    second.Parent=secondButton
    local secondConfig={tokens=false};local secondCallback=function()end
    local ambiguousFactory=assert(loadstring("return function(atlasAccess,getconnections,uiParent,atlasTabs,descendants,atlasValues,task,os) "..namedSource.." return atlasNamedToggleRaw end"))()
    local ambiguous=ambiguousFactory(function(fn,...)return fn(...)end,function(sig)if sig==secondButton.MouseButton1Click then return{{Function=secondCallback}}end;return{{Function=callback}}end,function()return root end,function()return{}end,function(r,class)if r==root and class=="TextLabel"then return{label,second}end;return{}end,function(fn)if fn==callback then return{binding}end;return{{Text="Hide Tokens",Value1=secondConfig,Value2="tokens",TextButton=secondButton}}end,{wait=function()end},{clock=function()return 1 end})
    check(not pcall(ambiguous,"Hide Tokens","tokens"),"Ambiguous Atlas Hide Tokens controls fail closed")
    local visibilitySource=assert(runtime:match("(local function exposeDiamondTokens%([^%)]*%).-)\nlocal function assertAtlasPaused"))
    local visibilityFactory=assert(loadstring("return function(env,Report,atlasAccess,atlasNamedToggleRaw,setAtlasNamedToggle,requestDiamondTokenRejoin,finishDiamondTokenWorkflow) "..visibilitySource.." return exposeDiamondTokens,restoreDiamondTokenVisibility end"))()
    local visEnv={};local visReport={};local visCell={tokens=true};local visCallbackCalls=0
    local function setVis(label,key,value)visCallbackCalls+=1;visCell[key]=value;return not value,value end
    local rejoinCalls=0;local function requestRejoin(phase,before,after)rejoinCalls+=1;return true end
    local function finishToken(_,reason,after)
        visCell.tokens=true;visEnv.FullHiveDiamondTokenHideRestore=nil
        visReport.DiamondTokenVisibility="Atlas Hide Tokens restored"
        visReport.DiamondTokenRejoin="Diamond Egg and Treasure receipt verified; no second rejoin"
        return true
    end
    local expose,restore=visibilityFactory(visEnv,visReport,function(fn,...)return fn(...)end,function()return{Cell=visCell,Key="tokens"}end,setVis,requestRejoin,finishToken)
    check(expose()and visEnv.FullHiveDiamondTokenHideRestore==true and visCell.tokens==false and visReport.DiamondTokenVisibility=="Atlas Hide Tokens temporarily disabled","Temporarily disables Atlas token hiding and records restoration state")
    check(expose()and visReport.DiamondTokenVisibility=="Atlas Hide Tokens temporarily disabled"and visCallbackCalls==1,"Repeated hidden-token scans retain temporary status without retoggling")
    check(restore(4,5)and visCell.tokens==true and visEnv.FullHiveDiamondTokenHideRestore==nil and visReport.DiamondTokenVisibility=="Atlas Hide Tokens restored"and rejoinCalls==0,"Verified pickup restores the captured Atlas preference without a second rejoin")
    local alreadyOffEnv={};local alreadyOffReport={};local offExpose=visibilityFactory(alreadyOffEnv,alreadyOffReport,function(fn,...)return fn(...)end,function()return{Cell={tokens=false},Key="tokens"}end,setVis,requestRejoin,finishToken)
    check(offExpose()and alreadyOffReport.DiamondTokenVisibility=="Atlas Hide Tokens already off"and alreadyOffEnv.FullHiveDiamondTokenHideRestore==nil,"Already-off preference stays off after collection")
    local reconcileSource=assert(runtime:match("(local function reconcileCollectedDiamondToken%([^%)]*%).-)\nlocal function diamondTokenRestorePending"))
    local reconcileFactory=assert(loadstring("return function(env,Report,finishDiamondTokenWorkflow) "..reconcileSource.." return reconcileCollectedDiamondToken end"))()
    local staleEnv={FullHiveDiamondTokenRejoinRequest={Phase="load-requested"},FullHiveDiamondTokenRejoinPending=true,
        FullHiveDiamondTokenTeleportAfterCleanup={Phase="load-requested"},FullHiveDiamondTokenHideRestore=true,
        FullHiveDiamondTokenRejoinState={Phase="load-requested",RestoreHideTokens=true}}
    local staleReport={};local finishCalls=0
    local reconcile=reconcileFactory(staleEnv,staleReport,function(_,reason,after)finishCalls+=1;return true end)
    check(reconcile({Treasures={"DiamondDust"},Eggs={Diamond=0}},7,1537690962,"same-job")
        and staleEnv.FullHiveDiamondTokenRejoinRequest==nil and staleEnv.FullHiveDiamondTokenRejoinPending==nil
        and staleEnv.FullHiveDiamondTokenTeleportAfterCleanup==nil and finishCalls==1,
        "A fresh DiamondDust receipt cancels stale token reload state before it can rejoin")
    local pendingEnv={FullHiveDiamondTokenRejoinRequest={Phase="load-requested"},FullHivePending={Kind="RoyalJelly"},
        FullHiveDiamondTokenHideRestore=true};local pendingFinishes=0
    local pendingReport={};local reconcilePending=reconcileFactory(pendingEnv,pendingReport,function()pendingFinishes+=1 end)
    check(reconcilePending({Treasures={"DiamondDust"},Eggs={Diamond=0}},7,1537690962,"same-job")
        and pendingEnv.FullHiveDiamondTokenRejoinRequest==nil and pendingEnv.FullHivePending~=nil
        and pendingFinishes==0,"Collected treasure suppresses rejoin while preserving unrelated unresolved spend state")
    local completeEnv={FullHiveDiamondTokenRejoinState={Owner=7,Place=1537690962,Job="same-job",Phase="complete",RestoreHideTokens=true}}
    local completeReport={};local repeatedFinishes=0
    local reconcileComplete=reconcileFactory(completeEnv,completeReport,function()repeatedFinishes+=1 end)
    check(reconcileComplete({Treasures={"DiamondDust"},Eggs={Diamond=0}},7,1537690962,"same-job")and repeatedFinishes==0,
        "A completed token workflow does not repeat restoration or overwrite its restored status")
    local tokenRestoreSource=assert(runtime:match("(local function diamondTokenRestorePending%([^%)]*%).-)\nlocal function exposeDiamondTokens"))
    local tokenRestore=assert(loadstring("return function() "..tokenRestoreSource.." return diamondTokenRestorePending end"))()
    check(tokenRestore()( {Owner=7,Place=1537690962,Job="same-job",RestoreHideTokens=true,Phase="complete"},nil,7,1537690962,"same-job")==false,
        "A completed same-session token workflow no longer traps the main loop in restore")
    check(tokenRestore()({Owner=7,Place=1537690962,Job="same-job",RestoreHideTokens=true,Phase="token-loaded"},nil,7,1537690962,"same-job"),
        "An unfinished same-session restore still completes after the treasure receipt")
    check(not tokenRestore()({Owner=7,Place=1537690962,Job="other-job",RestoreHideTokens=true,Phase="token-loaded"},nil,7,1537690962,"same-job"),
        "A token restore state from a different job cannot gate this session")
    check(tokenRestore()(nil,true,7,1537690962,"same-job"),"The explicit in-memory restore flag survives lost teleport settings")
    local runStart=assert(runtime:find("local function run()",1,true))
    local reconcileAt=runtime:find("reconcileCollectedDiamondToken(s,player.UserId,game.PlaceId,game.JobId)",runStart,true)
    local rejoinAt=runtime:find("processDiamondTokenRejoinRequest()",runStart,true)
    check(reconcileAt and rejoinAt and reconcileAt<rejoinAt,"Fresh token receipt reconciliation runs before any queued rejoin")
    local statsStatusAt=runtime:find('Report.Phase="reading-stats"',runStart,true)
    local initialStatsReadAt=runtime:find("local s=refresh()",runStart,true)
    local inspectedAt=runtime:find('Report.Phase="inspecting"',initialStatsReadAt,true)
    check(statsStatusAt and initialStatsReadAt and inspectedAt and statsStatusAt<initialStatsReadAt and initialStatsReadAt<inspectedAt,
        "Initial server stats refresh has a truthful loading status until the fresh snapshot returns")
    local slotGuardSource=assert(runtime:match("(local function hiveSlotFundingNeeded%(s%).-)\nlocal function jellyBatchReady"))
    local makeSlotGuard=assert(loadstring("return function(progression,Report) "..slotGuardSource.." return hiveSlotFundingNeeded end"))()
    local slotReport={Slots=46,NextHiveSlotPrice=111775127496}
    local slotGuard=makeSlotGuard({needsHiveSlot=function(stats)return stats.UnlockedCells<48 end},slotReport)
    check(slotGuard({UnlockedCells=46})and slotReport.SavingHiveSlotHoney==true
        and slotReport.SlotFundingTarget==47 and slotReport.SlotFundingPrice==111775127496,
        "Capacity conflict exposes the next-slot savings target and live quote")
    check(not slotGuard({UnlockedCells=48})and slotReport.SavingHiveSlotHoney==nil
        and slotReport.SlotFundingTarget==nil,"Slot funding state clears when the required capacity is unlocked")
    local buyStart=assert(runtime:find("local function buy(item,amount,shop,inventoryCeiling,validatePurchase)",1,true))
    local refillStart=assert(runtime:find("local function refill()",1,true))
    local jellyPurchase=assert(runtime:find('local accepted=invoke(Events.ItemPackageEvent,"Purchase",fixedPackage)',buyStart,true))
    check(runtime:find("hiveSlotFundingNeeded(s)",buyStart,true)<jellyPurchase
        and runtime:find("hiveSlotFundingNeeded(s)",refillStart,true)<runtime:find('buy("RoyalJelly",missing,"JellyDispenser",target)',refillStart,true),
        "Hive-slot priority blocks Royal Jelly refills before both the purchase loop and last-moment remote")
    local tokenMatchSource=assert(runtime:match("(local function isDiamondEggTokenCandidate%(icon,texture,transparency,dx,dy,dz%).-)\nlocal function atlasControl"))
    local tokenMatch=assert(loadstring("return function() "..tokenMatchSource.." return isDiamondEggTokenCandidate end"))()()
    local eggIcon="rbxassetid://1471850677"
    check(tokenMatch(eggIcon,eggIcon,0,52.55,-80.53,-5.91),"Visible Onett Diamond Egg decal is collectible without a Sparkles child")
    check(not tokenMatch(eggIcon,"rbxassetid://1",0,52,-80,-5),"Other token icons are rejected")
    check(not tokenMatch(eggIcon,eggIcon,0.6,52,-80,-5),"Faded token decal is rejected")
    check(not tokenMatch(eggIcon,eggIcon,0,90,-80,0),"Token beyond the verified horizontal area is rejected")
    check(runtime:find('isDiamondEggTokenCandidate(icon,front.Texture,front.Transparency,delta.X,delta.Y,delta.Z)',1,true)~=nil,
        "Live Diamond Egg scanner uses the signature matcher without requiring Sparkles")
    assert(reconcileAt<rejoinAt,"Fresh server treasure reconciliation must precede queued token rejoin dispatch")
    local phaseSource=assert(runtime:match("(local function classifyDiamondTokenRejoin%(setting,owner,placeId,jobId%).-)\nlocal function storeDiamondTokenTeleportSetting"))
    local classify=assert(loadstring("return function() "..phaseSource.." return classifyDiamondTokenRejoin end"))()()
    local rejoin={Owner=7,Place=1537690962,Job="same-job",Phase="load-requested"}
    check(classify(rejoin,7,1537690962,"same-job")=="resume-load","An unissued token reload is queued after a safe runtime handoff")
    rejoin.TeleportIssued=true
    check(classify(rejoin,7,1537690962,"same-job")=="loaded","Issued first rejoin must return to the recorded same account/place/job")
    rejoin.Phase="restore-requested";rejoin.TeleportIssued=nil
    check(classify(rejoin,7,1537690962,"same-job")=="restored","Legacy post-pickup marker completes locally without another rejoin")
    rejoin.TeleportIssued=true
    check(classify(rejoin,7,1537690962,"same-job")=="restored","Post-pickup rejoin preserves same-server destination")
    rejoin.Phase="load-requested";rejoin.TeleportIssued=true
    check(classify(rejoin,8,1537690962,"same-job")=="mismatch"and classify(rejoin,7,1537690963,"same-job")=="mismatch"
        and classify(rejoin,7,1537690962,"other-job")=="mismatch","Different account, place, or job fails closed without server substitution")
    rejoin.Phase="failed";rejoin.TeleportIssued=nil;rejoin.Error="Stop, pause, pending work, or failed cleanup blocked rejoin"
    check(classify(rejoin,7,1537690962,"same-job")=="resume-load","Safe pre-teleport stop can resume after fresh cleanup")
    rejoin.DiamondAfter=5
    check(classify(rejoin,7,1537690962,"same-job")=="restored","Post-pickup cleanup marker completes locally without another rejoin")
    rejoin.TeleportIssued=true
    check(classify(rejoin,7,1537690962,"same-job")=="failed","An issued failed rejoin is never retried blindly")
    rejoin.TeleportIssued=true;rejoin.DiamondAfter=nil;rejoin.RestoreHideTokens=true;rejoin.Error="The previous teleport is in processing"
    check(classify(rejoin,7,1537690962,"same-job")=="loaded","Delta same-job processing notification means the current return is loaded without retry")
    rejoin.DiamondAfter=5
    check(classify(rejoin,7,1537690962,"same-job")=="restored","Processing notification during post-pickup return does not trigger a rejoin loop")
    local restoreSource=assert(runtime:match("(local function shouldRestoreDiamondTokenHide%(setting,action%).-)\nlocal function storeDiamondTokenTeleportSetting"))
    local shouldRestore=assert(loadstring("return function() "..restoreSource.." return shouldRestoreDiamondTokenHide end"))()()
    check(shouldRestore({RestoreHideTokens=true,DiamondAfter=nil},"loaded")
        and shouldRestore({RestoreHideTokens=true,DiamondAfter=nil},"failed")
        and not shouldRestore({RestoreHideTokens=true,DiamondAfter=5},"failed"),
        "Hide Tokens restore preference survives a pre-pickup rejoin error but not an already-restored second hop")
    rejoin.TeleportIssued=nil;rejoin.Error="Teleport denied";rejoin.DiamondAfter=nil
    check(classify(rejoin,7,1537690962,"same-job")=="failed","Unknown rejoin failures require attention")
    check(runtime:find('TeleportService:TeleportToPlaceInstance(diamondTokenTeleport.Place,diamondTokenTeleport.Job,player)',1,true)~=nil
        and runtime:find('FullHiveDiamondTokenRejoinPending',1,true)~=nil,"Rejoin targets the verified current job and blocks spends until completion")
    check(runtime:find('description.Text=="Rejoins your current server"',1,true)~=nil
        and runtime:find('pcall(firesignal,button.MouseButton1Click)',1,true)~=nil
        and runtime:find('RejoinVia="DeltaUI"',1,true)~=nil,"Generic Delta control rejoin uses its exact current-server button when present")
    assert(runtime:find('requestDiamondTokenRejoin("restore-requested"',1,true)==nil,"After pickup the single-hop flow does not request another rejoin")
    local queuedSource=assert(runtime:match('local resumeCode=%[%=%=%=%=%[(.-)%]%=%=%=%=%]'))
    assert(loadstring(queuedSource))
    local joinClockAt=queuedSource:find("pending.ResumeStartedAt=",1,true)
    local deadlineAt=queuedSource:find("pending.ResumeReadyAt=",1,true)
    local atlasLoadAt=queuedSource:find("if not atlasPresent() then",1,true)
    local resumeLoopAt=queuedSource:find("while true do",1,true)
    local deadlineWaitAt=queuedSource:find("os.time()<pending.ResumeReadyAt",1,true)
    local completedAt=queuedSource:find("pending.ResumeDelayComplete=true",1,true)
    check(queuedSource:find("Owner=__OWNER__",1,true)~=nil
        and queuedSource:find("RestoreHideTokens=__RESTORE__",1,true)~=nil
        and runtime:find('resumeCode=resumeCode:gsub("__OWNER__"',1,true)~=nil,
        "Queued resume carries the verified owner/place/job and Hide Tokens preference if teleport settings are lost")
    check(queuedSource:find("readfile(handoffFile)",1,true)~=nil
        and queuedSource:find("value.TeleportIssued==true",1,true)~=nil
        and queuedSource:find("writefile(handoffFile",1,true)~=nil,
        "Queued bootstrap uses the persistent same-account handoff when Delta drops teleport settings")
    check(joinClockAt and deadlineAt and atlasLoadAt and resumeLoopAt and deadlineWaitAt and completedAt
        and joinClockAt<atlasLoadAt and deadlineAt<atlasLoadAt and resumeLoopAt<deadlineWaitAt
        and deadlineWaitAt<completedAt and queuedSource:find("pending.ResumeStartedAt+60",1,true)~=nil
        and queuedSource:find("task.wait(60)",1,true)==nil,
        "The 60-second timer starts on first post-join execution and runs while Atlas claims the hive")
    local resumeGateSource=assert(runtime:match("(local function waitForDiamondTokenResume%(%).-)\nlocal function initializeModules"))
    check(resumeGateSource:find("state.ResumeStartedAt",1,true)~=nil
        and resumeGateSource:find("state.ResumeReadyAt",1,true)~=nil
        and resumeGateSource:find("hive()~=nil",1,true)~=nil
        and resumeGateSource:find("atlasWindow(uiParent())~=nil",1,true)~=nil,
        "The main loader also gates direct/autoexec starts on the shared deadline and Atlas hive claim")
    local startupCall=runtime:find("    waitForDiamondTokenResume()",1,true)
    local moduleCall=runtime:find("    initializeModules()",startupCall,true)
    local uiCall=runtime:find("    makeUI()",1,true)
    check(uiCall and startupCall and moduleCall and uiCall<startupCall and startupCall<moduleCall,
        "Rejoin gate runs before module initialization and gameplay setup")
    local finishSource=assert(runtime:match("(local function finishDiamondTokenWorkflow%([^%)]*%).-)\nlocal function reconcileCollectedDiamondToken"))
    local settingRead=finishSource:find("readDiamondTokenTeleportSetting()",1,true)
    local restoreDecision=finishSource:find("local restore=",1,true)
    check(settingRead and restoreDecision and settingRead<restoreDecision,
        "Saved Hide Tokens preference is loaded before collection restoration is decided")
    local persistentRead=assert(runtime:match("(local function readDiamondTokenTeleportSetting%(%).-)\nlocal function resolveDiamondTokenTeleportSetting"))
    check(persistentRead:find("TeleportService:GetTeleportSetting",1,true)~=nil
        and persistentRead:find("readfile(DIAMOND_TOKEN_HANDOFF_FILE)",1,true)~=nil
        and persistentRead:find('fileSetting.TeleportIssued==true',1,true)~=nil,
        "Direct startup can recover the same-server handoff if executor autoload races the queued script")
    local hiveGate=queuedSource:find("local function atlasClaimedHive()",1,true)
    local hiveWait=queuedSource:find("while true do",1,true)
    local delay=queuedSource:find("pending.ResumeStartedAt+60",1,true)
    local atlasReady=queuedSource:find("not atlasPresent()or not atlasClaimedHive()",1,true)
    local waitDeadline=queuedSource:find("os.time()<pending.ResumeReadyAt",1,true)
    local recheck=queuedSource:find("game.JobId~=pending.Job or player.UserId~=pending.Owner",1,true)
    local featherStart=queuedSource:find("local source=game:HttpGet",1,true)
    check(queuedSource:find('pending.Job~=game.JobId',1,true)~=nil
        and queuedSource:find('start.luau',1,true)~=nil
        and queuedSource:find('Chris12089/atlasbss/main/script.lua',1,true)~=nil
        and hiveGate and hiveWait and delay and atlasReady and waitDeadline and recheck and featherStart
        and delay<atlasReady and hiveGate<hiveWait and hiveWait<atlasReady and atlasReady<waitDeadline
        and waitDeadline<featherStart and recheck<featherStart
        and queuedSource:find("pending.ResumeDelayComplete=true",1,true)~=nil,
        "Queued resume starts its 60-second deadline at first join and waits for both Atlas hive claim and deadline")
    local resumeGate=runtime:match("(local function waitForDiamondTokenResume%(%).-)\nlocal function initializeModules")
    check(resumeGate and resumeGate:find("state.ResumeReadyAt",1,true)~=nil
        and resumeGate:find("atlasWindow(uiParent())",1,true)~=nil
        and resumeGate:find("hive()~=nil",1,true)~=nil
        and runtime:find("waitForDiamondTokenResume()",1,true)~=nil,
        "Direct executor startup uses the same first-join deadline and Atlas claim gate")
    local setSource=assert(runtime:match("(local function setAtlas%(value%)%s.-)\nlocal function acquire"))
    local set=assert(loadstring("return function(atlasAccess,setAtlasRaw) "..setSource.." return setAtlas end"))()
    local flags={pending={},uncertain={},task={},batch={}}
    local before={pending=flags.pending,uncertain=flags.uncertain,task=flags.task,batch=flags.batch}
    local value
    set(access,function(on)check(identity==8,"Atlas toggle state checks run with protected UI access");value=on end)(false)
    check(value==false and identity==2,"Cleanup resumes Atlas with scoped access and restores caller")
    for k,v in pairs(before)do check(flags[k]==v,"Context helper never clears request task or batch state")end
    check(runtime:find('pcall(atlasAccess,callback)',1,true)~=nil,"Stop Everything callback restores its execution context")
    -- Exercise the actual response-protection loop independently of remotes.
    local guardSource=assert(runtime:match("(    for _,old in ipairs%(cells%) do\n        local temporaryHatch.-)\n    if Report.LastResult.Gifted"))
    local guard=assert(loadstring("return function(Policy,cells,comb,p,current,releasedFuzzy,EggTypes,item) "..guardSource.." return true end"))()
    local P={key=function(c)return c.x..","..c.y end,gifted=function(c)return table.find(c.bee.Traits or {},"Gifted")~=nil end}
    local target={x=1,y=10,bee={Type="Fuzzy",Traits={}}}
    local other={x=3,y=1,bee={Type="Fuzzy",Traits={}}}
    local event={x=3,y=2,bee={Type="Tabby",Traits={"Gifted"}}}
    local cells={target,other,event}
    local plan={temporary={},protected={["1,10"]=true,["3,1"]=true,["3,2"]=true}}
    local result={x1={y10={Type="Bumble",Traits={"Gifted"}}},x3={y1={Type="Fuzzy",Traits={}},y2={Type="Tabby",Traits={"Gifted"}}}}
    local eggs={Get=function()return {TrueEgg=false}end}
    check(guard(P,cells,result,plan,target,true,eggs,"RoyalJelly"),"Authorized surplus Fuzzy result passes response validation")
    check(not pcall(guard,P,cells,result,plan,target,false,eggs,"RoyalJelly"),"No target exception without fresh authorization")
    result.x3.y1.Type="Hasty"
    check(not pcall(guard,P,cells,result,plan,target,true,eggs,"RoyalJelly"),"Other retained Fuzzy remains protected")
    result.x3.y1.Type="Fuzzy";result.x3.y2.Traits={}
    check(not pcall(guard,P,cells,result,plan,target,true,eggs,"RoyalJelly"),"Gifted Event protection remains enforced")
    check(runtime:find('request.RollBefore=receiptBefore',1,true)~=nil and runtime:find('Cells={},ReleasedFuzzy=',1,true)~=nil,"New roll receipts attach a copied pre-request hive baseline")
    check(runtime:find('env.FullHiveUncertain.RollResult={Accepted=true',1,true)~=nil,"Accepted response proof survives later protection failures")
    return {passed=n}
end
