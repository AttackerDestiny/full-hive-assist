return function(P)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function facts(n,level)
        local f={bees=n,jumpPower=74,discovered=0,legendary=0,mythic=0,levels={},vicious=0,completed={},active={},brownClaims=0}
        for i=1,25 do f.levels[i]=i<=level and n or 0 end;return f
    end
    local function rows(f)local r={};for _,v in ipairs(P.plan(f))do r[v.key]=v.value end;return r end
    local f=facts(9,6);local r=rows(f)
    check(not r.killvicious and not r.cannon and not r.jumpshortcuts,"Below native thresholds stays off")
    f.jumpPower=75;f.discovered=25;f.legendary=8;f.mythic=3;r=rows(f)
    check(r.jumpshortcuts and r.cannon and r.wealthclock and r.sproutsummoner and r.meteor,"Discovery and jump thresholds enable exact features")
    for _,n in ipairs({10,12,15,29,30,31,32,34,35,41,42})do
        f=facts(n,9);r=rows(f)
        check(r.killvicious==(n>=10)and r.killkingbeetle==(n>=12)and r.killtunnelbear==(n>=15),"Combat counts use occupied hive")
        check(r.mega==(n>=30)and r.night==false and r.extreme==(n>=35)and r.polarbear==(n>=30),"Memory and Polar boundaries")
        check(r.enabled==(n>=32)and r.highlvlpriority==(n>=32)and r.maintain==false,"Puff boundaries")
        check(r.killwindy==(n>=30)and r.killmondochick==(n>=15),"Windy and Mondo boundaries")
        check(n<35 and r.lootmondo==nil or n>=35 and r.lootmondo==false,"Mondo loot only forced off at35")
    end
    for level=7,11 do f=facts(10,level);r=rows(f);check(r.viciousmax==level+1 and r.windymax==level+1,"Ten leveled bees set max")end
    local times={[8]=8,[9]=11,[10]=12,[11]=13,[12]=15}
    for level,time in pairs(times)do f=facts(30,8);f.vicious=level;r=rows(f)
        check(r.mondochicktime==time,"Vicious adjusts Mondo duration")
        if level>=9 then check(r.viciousmax==math.min(12,level+1),"Vicious overrides general combat max")end
    end
    f=facts(35,8);f.completed["Quest Of Legends"]=true;f.completed["Royal Rumble"]=true;f.completed["Sway Away"]=true
    f.active["The Power Of Information"]=true;f.brownClaims=75;r=rows(f)
    check(r.blackbear==false and r.pandabear==false and r.spiritbear==false and r.sciencebear==false and r.brownbear==false,"Claimed quest stops and active Science stop")
    f.brownClaims=74;check(rows(f).brownbear==nil,"Brown not stopped at74")
    check(not P.moonReady({Accessories={"Diamond Mask","Petal Belt"}}),"Stronger gear cannot fabricate guards")
    check(P.moonReady({Accessories={"Cobalt Guard","Crimson Guard","Diamond Mask","Petal Belt"}}),"All four purchased gears permit Moon without equipment")
    local s={DiscoveredBees={"Basic","Baby","Baby","Tadpole"},Honeycomb={x1={y1={Type="Vicious",Lvl=9},y2={Type="Baby",Lvl=6}}},Quests={Completed={"Royal Rumble"},Active={{Name="The Power Of Information"}}}}
    local d=P.facts(s,{Basic={Rarity="Common"},Baby={Rarity="Legendary"},Tadpole={Rarity="Mythic"}},75)
    check(d.discovered==3 and d.legendary==1 and d.mythic==1 and d.bees==2 and d.levels[9]==1 and d.vicious==9,"Unique discoveries and actual leveled cells")
    f=facts(45,10);f.legendary=8;f.owned={diamondMask=true,petalBelt=true,pesticide=false};r=rows(f)
    check(not r.killwindy and not r.sproutsummoner and not r.mega and not r.night and not r.extreme,"Purchased gear stops obsolete Atlas jobs without requiring equipment")
    check(not r.maintain,"Diamond Mask alone does not enable blessing maintenance")
    f.owned.pesticide=true;f.bees=35;r=rows(f)
    check(r.maintain,"Purchased Diamond Mask and Pesticide replace the old 42-bee gate")
    s.Accessories={['Diamond Mask']=true,['Petal Belt']=true};s.Totals={Purchases={Eggs={PesticidePlanter=1}}};s.Eggs={PesticidePlanter=0}
    d=P.facts(s,{Basic={Rarity="Common"},Baby={Rarity="Legendary"},Tadpole={Rarity="Mythic"}},75)
    check(d.owned.diamondMask and d.owned.petalBelt and d.owned.pesticide,"Ownership maps and durable planter purchases survive active planting")
    return {passed=passed}
end

