return function(runtime,A)
    local body=assert(runtime:match('(local function jellyHoneyReserve%(s%).-)\nlocal function classifyJellyBatch'))
    local factory=assert(loadstring([[return function(A)
        local Config={AutoAmulets=true};local Report={};local AmuletPolicy=A
        local base=0;local function hiveHoneyReserve()return base end
    ]]..body..[[
        return jellyHoneyReserve,Report,Config,function(n)base=n end
    end]]))()
    local reserve,report,config,setBase=factory(A)
    local stats={DiscGiftTypes=table.create(40,1),Amulets={Star={Type="Diamond Star Amulet",Mods={}}}}
    assert(reserve(stats)==1e10 and report.JellyAmuletReserve==1e10,"Reserve SSA price from jelly")
    local refillCost=1e10
    assert(9.9e9-reserve(stats)<refillCost,"Below SSA price cannot refill")
    assert(1e10-reserve(stats)<refillCost,"Exactly SSA price cannot refill")
    assert(19.9e9-reserve(stats)<refillCost,"Partial refill funding cannot consume SSA reserve")
    assert(2e10-reserve(stats)>=refillCost,"Fully funded SSA plus refill permits purchase")
    setBase(3e9)
    assert(reserve(stats)==13e9,"Preserve other honey reservations too")
    stats.Amulets.Star={Type="Supreme Star Amulet",Mods={
        {Type="ContainerSpaceMultiplier",Value=2},
        {Type="PollenBonus",Value=.4,Params={Color="Blue"}},
        {Type="PlayerAbility",Value=1,Params={Ability="Pop Star"}}
    }}
    assert(reserve(stats)==3e9 and report.JellyAmuletReserve==nil,"Acceptable equipped SSA releases jelly reserve")
    stats.Amulets.Star.Mods={}
    assert(reserve(stats)==13e9,"Unacceptable SSA retains reroll reserve")
    config.AutoAmulets=false
    assert(reserve(stats)==3e9,"Disabled amulet worker cannot reserve honey")
    assert(runtime:find('local required=jellyHoneyReserve(s)+Policy.jellyCost',1,true))
    assert(runtime:find('s.Honey-jellyHoneyReserve(s)<cost',1,true))
    assert(runtime:find('item=="RoyalJelly"and jellyHoneyReserve(s)',1,true))
    return {passed=12}
end
