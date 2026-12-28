-- Exercise the actual travel lease and shop worker with no Auto Jelly UI present.
return function(runtime,createWorker,Funds,policy,bundle)
    local passed=0
    local function check(value,message)assert(value,message);passed+=1 end
    local take=assert(runtime:match("(local function acquire%(%)%s*.-)\nlocal featherWalk"))
    local release=assert(runtime:match("(local function finishSettingsCleanup%(desired%).-)\nlocal function releaseIdle"))
    local jelly=assert(runtime:match("(local function jellyAvailable%(%).-)%s*local function mode"))
    local make=assert(loadstring([[
        return function(env,Report,initial)
        local leased,previousAtlas,previousSettings,cleanupMove=false,nil,nil,nil
        local paused=initial
        local function setAtlas(on)paused=on;env.FullHiveAtlasOwned=on end
        local function readAtlasState()return paused end
        local function atlasControl()return {},{} end
        local function pauseCheckpoint()end
        local function checkStop()end
        local Enum={Material={Air="air"}}
        local root={FindFirstChild=function()end}
        local player={Character={FindFirstChildOfClass=function()return {Health=100,FloorMaterial="ground"}end,
            FindFirstChild=function(_,name)if name=="HumanoidRootPart"then return root end end}}
    ]]..take.."\n"..release.."\n"..jelly..[[
        return acquire,release,jellyAvailable,function()return paused end end
    ]]))()
    for _,initial in ipairs({true,false})do
        local env,report={},{Actions=0}
        local acquire,release,available,paused=make(env,report,initial)
        local floor,arrived,requests={},false,0
        local stats={Honey=118795502,Eggs={SoftWax=9,Gumdrops=617,JellyBeans=13,MagicBean=15}}
        local pkg={Category="Eggs",Type="CandyPlanter",Amount=1}
        local catalog={gear={["Candy Planter"]={part=floor,package=pkg,shopName="DapperPlanterShop",
            honey=5000000,items={SoftWax=5,Gumdrops=30,JellyBeans=3,MagicBean=5}}}}
        local facts={capacity=33,occupied=33,honey=stats.Honey,inventory=stats.Eggs,inventoryKnown=true,
            ownedGearKnown=true,ownedGear={},conditions={},codesKnown=true,redeemedCodes={},craft=false}
        for _,name in ipairs(policy.codes)do facts.redeemedCodes[name]=true end
        for _,name in ipairs(policy.stages[1].gear)do facts.ownedGear[name]=true end
        facts.ownedGear["Basic Sprinkler"]=true
        local worker=createWorker({env=env,Report=report,Policy=policy,Funds=Funds,
            Config={AutoPurchase=true,AutoProgression=true,HoneyReserve=0,MaxActions=5},
            checkStop=function()end,buildFacts=function()return facts,catalog end,
            collectDiamond=function()error("Optional pickup preempted the shop")end,
            collectTreasures=function()error("Gummy Lair preempted the shop")end,
            move=function(part)acquire();arrived=part==floor end,
            near=function(part)assert(arrived and part==floor)end,
            assertAtlasPaused=function()assert(paused())end,release=release,
            jellyBatchSpent=function()end,Events={ItemPackageEvent={}},
            fixedShopPackage=function(name,n,shop)
                assert(name=="CandyPlanter"and n==1 and shop=="DapperPlanterShop");return pkg
            end,
            Packages={CanPurchase=function()return true end,CanGive=function()return true end,
                PurchaseRequirements=function()end,GetCost=function()return {
                    {Category="Honey",Amount=5000000},{Category="Eggs",Type="SoftWax",Amount=5},
                    {Category="Eggs",Type="Gumdrops",Amount=30},{Category="Eggs",Type="JellyBeans",Amount=3},
                    {Category="Eggs",Type="MagicBean",Amount=5}} end},
            invoke=function(_,action,item)
                assert(action=="Purchase"and item==pkg and arrived and paused())
                requests+=1;env.FullHiveUncertain={};return true
            end,
            refresh=function()
                if requests==1 then return {Honey=stats.Honey-5000000,Eggs={CandyPlanter=1}}end
                return stats
            end})
        check(not available() and report.JellyBlocked,"Missing UI must block jelly")
        check(worker.step(stats) and requests==1,"A funded shop trip needs no roll controls")
        check(report.LastProgressionAction.Item=="CandyPlanter" and not env.FullHiveUncertain,"Stock change proves the purchase")
        check(paused()==initial and not env.FullHiveAtlasOwned,"Return Atlas to its original state")
    end
    check(bundle:find('Text="'..utf8.char(9733)..'"',1,true),"Gifted star is valid UTF-8")
    check(bundle:find('%d bees / %d slots '..utf8.char(8226)..' %d gifted',1,true),"Hive separator is valid UTF-8")
    return {passed=passed}
end
