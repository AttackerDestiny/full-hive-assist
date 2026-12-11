return function(M,A,source)
    local passed=0
    local function check(v,msg)assert(v,msg);passed+=1 end
    local function node(t)t.FindFirstChild=function(self,k)return self[k]end;return t end
    local function package(rate)return {Category="Amulet",Type="King Beetle Amulet",Mods={{Type="BaseProductionRate",Op="Mul",Value=1+rate}}}end
    local function desc(p)return tostring(p.Mods[1].Value)end
    local function group()return "King Beetle"end
    local old,new=package(.77),package(.41)
    local body=node({Visible=true,Title={Text=new.Type},InfoNew={Text=desc(new)}})
    local frame=node({Visible=true,AmuletFrame=body})
    check(M.read(frame,{new},desc,group)==new,"Native captured offer is matched to exact visible type/description")
    check(not A.choose("King Beetle",old,new),"Screenshot77% to41% chooses Keep Old")
    check(A.choose("King Beetle",old,package(.9)),"Better conversion chooses Replace")
    check(not M.read(frame,{new,package(.41)},desc,group),"Ambiguous captured packages fail closed")
    check(M.read(frame,{new,new},desc,group)==new,"Same captured object is deduplicated")
    frame.Visible=false;check(not M.read(frame,{new},desc,group),"Hidden stale package never acts")
    frame.Visible=true;body.InfoNew.Text="changed"
    check(not M.read(frame,{new},desc,group),"Changed displayed offer cannot match stale package")
    body.InfoNew.Text=desc(new)
    check(not M.read(frame,{{Type=new.Type,Mods=new.Mods}},desc,group),"Only actual Amulet category may be used")
    check(not M.read(frame,{new},function()error("unavailable")end,group),"Description failure stays closed")
    -- Run the actual serialized offers/event/receipt implementation in isolation.
    local prefix=assert(source:match("^(.-)    local function questFacts"))
    local factorySource=prefix.."    R.inspectOffers=offers;return R\nend"
    local function fixture(options)
        options=options or{}
        local offer=package(options.better and .9 or .41)
        local gui=node({Visible=true,AmuletFrame=node({Visible=true,Title={Text=offer.Type},InfoNew={Text=desc(offer)}})})
        local screen=node({RewardsPopUp=gui})
        local env={};local report={Actions=0};local calls={accept=0,reject=0,close=0}
        local current={Eggs={},Amulets={["King Beetle"]=package(.77)}}
        local clock=0
        local globals=getfenv()
        local scope=setmetatable({game={JobId="job"},task={wait=function(n)clock+=n or.1 end},
            os={clock=function()return clock end,time=function()return 1 end}},{__index=globals})
        local factory=assert(loadstring(factorySource));setfenv(factory,scope)
        local rewards={Show=function()end,Close=function()calls.close+=1;if options.closeError then error("stale native frame")end;if not options.closeNoop then gui.Visible=false end end}
        local modules={Amulets={GetGroup=group,ModsDescription=desc},RewardsPopUp=rewards}
        local RS={Activatables={WaitForChild=function(_,n)return n end},Gui={WaitForChild=function(_,n)return n end},WaitForChild=function(_,n)return n end}
        if options.serverOffer then current.IncomingAmulets={{offer}}end
        local reads=0
        local H={Popup=M,values=function()reads+=1;if options.readerError or options.firstReaderError and reads==1 then error("unsupported")end;return {offer}end,
            AmuletPolicy=A,QuestPolicy={},env=env,Report=report,RS=RS,player={UserId=1,PlayerGui=node({ScreenGui=screen})},
            load=function(name)return modules[name]or{}end,Config={DryRun=options.dry,MaxActions=100},checkStop=function()end,
            jellyBatchSpent=function()end,refresh=function()return current end,
            Events={ClientAcceptAmulet={Name="ClientAcceptAmulet",FireServer=function()calls.accept+=1;if not options.unconfirmed then current.Amulets["King Beetle"]=offer end;if options.nextPopup then gui.AmuletFrame.Title.Text="Other reward"end end},
                ClientRejectAmulet={Name="ClientRejectAmulet",FireServer=function()calls.reject+=1;if not options.serverStillPending then current.IncomingAmulets=nil end end}}}
        if options.pending then env.FullHivePending={}end
        return factory()(H),current,calls,env,report,gui
    end
    local r,s,c,e,report,gui=fixture()
    check(#r.inspectOffers(s)==1,"Visible native offer discovered even when IncomingAmulets is absent")
    check(r.offers(s)and c.reject==1 and c.accept==0,"Shared handler sends exactly one Keep Old decision")
    check(not gui.Visible and c.close>=1 and report.Actions==1 and not e.FullHiveUncertain,"Popup closes and unchanged server amulet verifies reject receipt")
    check(not r.offers(s)and c.reject==1,"Closed popup cannot send a second decision")
    for _,options in ipairs({{serverOffer=true,firstReaderError=true},{closeError=true},{closeNoop=true}})do
        r,s,c,e,report,gui=fixture(options)
        check(r.offers(s)and c.reject==1 and report.Actions==1 and not e.FullHiveUncertain,"Server-confirmed Keep Old is not blocked by a stale UI package/native close")
        check(not gui.Visible and not r.offers(s)and c.reject==1,"Dismiss exact confirmed popup once without resending rejection")
    end
    r,s,c,e,report,gui=fixture({serverOffer=true,serverStillPending=true})
    check(not pcall(r.offers,s)and gui.Visible and e.FullHiveUncertain~=nil and c.reject==1,"Server-pending offer retains receipt and popup, no blind cleanup")
    r,s,c,e,report,gui=fixture({better=true})
    check(r.offers(s)and c.accept==1 and c.reject==0,"Shared handler accepts better native popup")
    check(not gui.Visible and not e.FullHiveUncertain and report.Actions==1,"Changed server amulet confirms accepted popup")
    r,s,c,e,report,gui=fixture({better=true,nextPopup=true})
    check(r.offers(s)and gui.Visible and c.close==0 and report.Actions==1,"A newly replaced popup is not closed by an older decision")
    for _,options in ipairs({{pending=true},{dry=true},{readerError=true}})do
        r,s,c=fixture(options)
        check(not r.offers(s)and c.accept==0 and c.reject==0 and c.close==0,"Pending/dry/unsupported reader never acts")
    end
    r,s,c,e,report=fixture({better=true,unconfirmed=true})
    check(not pcall(r.offers,s)and e.FullHiveUncertain~=nil and report.Actions==0,"Unconfirmed server replacement retains receipt")
    check(not r.offers(s)and c.accept==1,"Uncertain accepted request never replays")
    return {passed=passed}
end
