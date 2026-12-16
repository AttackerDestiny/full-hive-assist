return function(source)
    local n=0
    local function check(v,why)assert(v,why);n+=1 end
    local priority=assert(loadstring('return '..assert(source:match('(function tokenPriority%b().-\nend)')):gsub('function tokenPriority','function')))()
    local icons={TropicalDrink='drink',Ticket='ticket',Coconut='coconut'}
    check(priority('drink',icons,500)==1,'Tropical Drinks remain eligible at full Coconut storage')
    check(priority('ticket',icons,500)==2,'Tickets are second priority even at full Coconut storage')
    check(priority('coconut',icons,499)==3,'Coconuts are third priority below cap')
    check(priority('coconut',icons,500)==nil,'No Coconut target at storage cap')
    check(priority('jelly',icons,0)==nil,'Other tokens are ignored')
    local choose=assert(loadstring('return '..assert(source:match('(function chooseToken%b().-)\nlocal function tokenPositionKey')):gsub('function chooseToken','function')))()
    local a={Key='a',Priority=3,Distance=10,Valid=true}
    local b={Key='b',Priority=3,Distance=1,Valid=true}
    check(choose({a,b},a)==a,'Crowded nearest Coconut changes do not reverse the active route')
    local ticket={Key='ticket',Priority=2,Distance=40,Valid=true}
    check(choose({a,ticket},a)==ticket,'Tickets preempt an active Coconut')
    local drink={Key='drink',Priority=1,Distance=50,Valid=true}
    check(choose({ticket,drink},ticket)==drink,'Drinks keep highest priority')
    a.ExpiresAt=110;b.ExpiresAt=101
    check(choose({a,b},nil)==b,'Within a priority, earliest actual expiry wins over nearest distance')
    check(choose({a,b},a)==b,'Meaningfully earlier expiry can interrupt the same priority')
    b.ExpiresAt=109.8
    check(choose({a,b},a)==a,'Small expiry differences cannot cause target oscillation')
    b.ExpiresAt=101;a.Distance=1.5
    check(choose({a,b},a)==a,'Finish a pickup already in reach before changing same-priority target')
    a.Distance=10;b.Valid=false
    check(choose({a,b},nil)==a,'Expired or unreachable rows are excluded')
    a.ExpiresAt=nil;b.Valid=true;b.ExpiresAt=nil
    check(choose({a,b},nil)==b,'Unknown lifetimes use nearest distance without invented expiry')
    local key=assert(loadstring('return '..assert(source:match('(function tokenPositionKey%b().-)\nlocal function observeTokenSpawn')):gsub('function tokenPositionKey','function')))()
    check(key('icon',{X=1,Y=0,Z=2})==key('icon',{X=1,Y=3,Z=2}),'Visual bob height does not duplicate the same hidden token position')
    local expiryBody=assert(source:match('(local function tokenExpiry%b().-)\nlocal function tokenLive'))
    local expiryMake=assert(loadstring('return function(timingByBody,timingByKey)'..expiryBody..';return tokenExpiry end'))()
    local body={};local expiry=expiryMake({[body]={ExpiresAt=30,Inactive=true}},{});local at,inactive=expiry({Item=body,Key='a'},20)
    check(at==30 and inactive,'Native Collect event invalidates a still-animating visible token')
    expiry=expiryMake({},{a={{ExpiresAt=40},{ExpiresAt=25},{ExpiresAt=22,Inactive=true}}})
    at,inactive=expiry({Item={},Key='a'},20);check(at==25 and not inactive,'Use earliest still-live native SpawnTime plus Dur at the position')
    at,inactive=expiry({Item={},Key='a'},50);check(at==nil and inactive,'Known expired hidden data is excluded')
    at,inactive=expiry({Item={},Key='unknown'},20);check(at==nil and not inactive,'Missing native timing stays explicitly unknown')
    local crowd={a};local stable=true
    for i=1,500 do crowd[#crowd+1]={Key='c'..i,Priority=3,Distance=i/100,Valid=true}end
    for i=1,100 do crowd[2].Distance=(i%5)/10;if choose(crowd,a)~=a then stable=false end end
    check(stable,'500-token crowd does not oscillate as the nearest Coconut changes')
    local identityBody=assert(source:match('(identity=function%b().-)\nlocal function values'))
    local identityMake=assert(loadstring('return function(getthreadidentity,setthreadidentity)local identity;'..identityBody..';return identity end'))()
    local level=2
    local scoped=identityMake(function()return level end,function(v)level=v end)
    local statusBody=assert(source:match('(local function status%b().-)\nidentity=function'))
    local statusMake=assert(loadstring('return function(identity,A,statusLabel)'..statusBody..';return status end'))()
    local text='';local label=setmetatable({},{__index=function()assert(level==8);return text end,__newindex=function(_,_,v)assert(level==8);text=v end})
    statusMake(scoped,{},label)('Collecting Ticket')
    check(text=='Collecting Ticket'and level==2,'Status updates use scoped UI identity and restore the native caller identity')
    local collectBody=assert(source:match('(local function collectToken%b().-)\nlocal function sprout'))
    local collectMake=assert(loadstring('return function(os,root,Vector3,A,ignored,attempts)'..
        'local collectionTarget={};local nextTokenScan=9;'..collectBody..';return collectToken,function()return collectionTarget,nextTokenScan end end'))()
    local now=0;local record={};local ignored={};local attempts={};local report={Collection={Reached=0,Blocked=0}}
    local mover={Calls=0,MoveTo=function(self)self.Calls+=1 end}
    local f,state=collectMake({clock=function()return now end},function()return {Position={Y=0}}end,{new=function()return{}end},report,ignored,attempts)
    local target={Distance=2,Item=record,Aliases={{Item=record}}}
    local result=f(target,mover)
    check(result=='reached'and ignored[record]==math.huge and report.Collection.Reached==1 and mover.Calls==0,'Close pickup hands off without a stop or dwell')
    local active,scan=state();check(active==nil and scan==0.1,'Reached target releases lock while retaining the usable candidate cache')
    now=2;record={};target={Distance=20,BestDistance=20,ProgressAt=0,Deadline=5,Aliases={{Item=record}}}
    f(target,mover);check(ignored[record]==5 and report.Collection.Blocked==1,'Blocked target gets a bounded cooldown rather than endless MoveTo')
    now=3;target={Distance=20,BestDistance=20,ProgressAt=3,Deadline=9,Position={X=1,Z=1}}
    local before=mover.Calls;f(target,mover);now=3.1;f(target,mover)
    check(mover.Calls==before+1,'MoveTo is not restarted on every collection tick')
    local body=assert(source:match('(local function craft%(s%).-)\nlocal function acquire'))
    local make=assert(loadstring('return function(move,blenderPart,refresh,near,check,readyOrder,modules,count,A,player,game,Events,status,request)'..body..';return craft end'))()
    local function fixture(options)
        options=options or{}
        local s={Eggs={Coconut=options.coconut or 500,Oil=options.oil or 100,Enzymes=options.enzymes or 100,TropicalDrink=0},BlenderState=options.order}
        local A={};local calls={};local atMachine=false
        local function count(v,k)return v.Eggs[k]or 0 end
        local f=make(function()atMachine=true;if options.lost then s.Eggs.Coconut=400 end end,function()return 'Blender' end,
            function()return s end,function()assert(atMachine,'Remote attempted away from machine')end,function()end,
            function()return options.ready==true end,
            {Recipes={Get=function()return {Requirements={},Ingredients={{Type='Coconut',Category='Eggs',Amount=10},{Type='Oil',Category='Eggs',Amount=2},{Type='Enzymes',Category='Eggs',Amount=2}}}end},Reqs={Check=function()return true end}},
            count,A,{UserId=1},{JobId='same-job'},{BlenderCommand='BlenderCommand'},function()end,
            function(_,command,args)
                assert(atMachine,'Command requires physical Blender arrival')
                calls[#calls+1]={Command=command,Args=args}
                if options.uncertain then return nil end
                if command=='StopOrder'then local item=s.BlenderState.Recipe;s.Eggs[item]=(s.Eggs[item]or 0)+s.BlenderState.Count;s.BlenderState=nil;return true end
                assert(command=='PlaceOrder'and args.Recipe=='TropicalDrink'and args.Count==50)
                s.BlenderState={Recipe='TropicalDrink',Count=50,StartTime=123}
                s.Eggs.Coconut-=500;s.Eggs.Oil-=100;s.Eggs.Enzymes-=100
                return s.BlenderState
            end)
        local ok,why=pcall(f,s)
        return ok,why,A,calls,s,atMachine
    end
    local ok,_,a,c,s,arrived=fixture()
    check(ok and arrived and #c==1 and c[1].Args.Count==50 and s.Eggs.Coconut==0 and not a.Receipt,'Exact 50-drink craft at Blender, with verified receipt')
    ok,_,a,c=fixture({oil=99});check(ok and #c==0,'Insufficient Oil never starts a partial craft')
    ok,_,a,c=fixture({enzymes=99});check(ok and #c==0,'Insufficient Enzymes never starts a partial craft')
    ok,_,a,c=fixture({coconut=499});check(ok and #c==0,'Wait for actual 500 Coconuts')
    ok,_,a,c=fixture({lost=true});check(ok and #c==0,'Revalidate ingredients after travel')
    ok,_,a,c=fixture({order={Recipe='Oil',Count=1}});check(ok and #c==0,'Leave another Blender order untouched')
    ok,_,a,c=fixture({order={Recipe='TropicalDrink',Count=50},ready=false});check(ok and #c==0,'Do not cancel unfinished Tropical Drinks')
    ok,_,a,c=fixture({order={Recipe='TropicalDrink',Count=50,StartTime=0},ready=true})
    check(ok and #c==2 and c[1].Command=='StopOrder'and c[2].Command=='PlaceOrder'and not a.Receipt,'Collect completed batch before a new 50-drink batch')
    ok,_,a,c=fixture({order={Recipe='RedExtract',Count=232,StartTime=0},ready=true})
    check(ok and #c==2 and c[1].Command=='StopOrder'and c[2].Args.Recipe=='TropicalDrink'and not a.Receipt,'Collect a finished other recipe to free Blender before crafting 50 drinks')
    ok,_,a,c=fixture({uncertain=true});check(not ok and #c==1 and a.Receipt~=nil,'Uncertain craft preserves receipt without retry')
    local plantBody=assert(source:match('(local function plant%(s%).-)\nlocal function blenderPart'))
    local plantMake=assert(loadstring('return function(A,game,status,count)'..plantBody..';return plant end'))()
    local planting=plantMake({Plant=false},{Lighting={ClockTime=12}},function()end,function()return 1 end)
    check(planting({})==false,'Planting OFF does not spend a bean or require a cooldown callback')
    planting=plantMake({Plant=true},{Lighting={ClockTime=0}},function()end,function()return 1 end)
    check(planting({})==false,'No nighttime bean dispatch')
    local releaseBody=assert(source:match('(local function release%(%).-)%s*local function worker'))
    local releaseMake=assert(loadstring('return function(A,env,report,calls)local collectorConnection={Disconnect=function()calls.disconnected=true end};local movementCleanup=function()calls.movement=true end;local restoreSpeed=function()calls.speed=true end;local atlasPrevious=false;local featherPause={Report=report,Previous=false};local setAtlas=function(v)calls.atlas=v;calls.released=true end;'..releaseBody..';return release end'))()
    local report={PauseRequested=true};local calls={}
    releaseMake({Receipt={}},{FullHiveReport=report},report,calls)()
    check(calls.movement and calls.speed and not calls.released and report.PauseRequested,'Uncertain request restores physical state but retains automation pause')
    report={PauseRequested=true};calls={}
    releaseMake({},{FullHiveReport=report},report,calls)()
    check(calls.disconnected and calls.released and calls.atlas==false and report.PauseRequested==false,'Clean stop disconnects collection before restoring Atlas and the owned Feather pause')
    local pulse=assert(loadstring('return '..assert(source:match('(function makeCollectionPulse%b().-)\nlocal function sprout')):gsub('function makeCollectionPulse','function')))()
    local moves,selected,reads,enabled,failed=0,0,0,true,nil
    local step=pulse({enabled=function()return enabled end,inventory=function()reads+=1;return{}end,
        select=function()selected+=1;return{},3 end,target=function()end,empty=function()end,
        collect=function()moves+=1;return 'reached' end,failed=function(e)failed=e end})
    step();check(moves==4 and selected==4 and reads==1 and not failed,'Chain close pickups immediately with a finite four-target frame budget')
    enabled=false;step();check(moves==4,'Travel/Blender suspension prevents field collector movement')
    local empty=0
    step=pulse({enabled=function()return true end,inventory=function()return{}end,
        select=function()return nil end,target=function()error('unexpected')end,empty=function()empty+=1 end,
        collect=function()error('unexpected')end,failed=function(e)failed=e end})
    step();check(empty==1 and not failed,'Empty collection frame yields without a polling wait')
    step=pulse({enabled=function()return true end,inventory=function()error('character changed',0)end,failed=function(e)failed=e end})
    step();check(failed=='character changed','Collector errors reach the serialized worker cleanup')
    return n
end
