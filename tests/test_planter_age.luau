return function(make,P)
    local passed=0;local function check(v,m)assert(v,m);passed+=1 end
    local now=100;local disk;local writes=0;local state={}
    local function host(job,s)
        return {job=job,session=job,state=s,clock=function()return now end,load=function()return disk end,
            save=function(v)disk=v;writes+=1 end}
    end
    local function row(actor,growth,field)
        return {actor=actor or 1,type="Red Clay",field=field or"Pepper Patch",position={X=1,Y=2,Z=3},growth=growth or 0.2}
    end
    local observe=make(host("first",state));local rows={row()};observe(rows)
    check(rows[1].age==0,"Inherited planter starts at known observed minimum, not fabricated age")
    now=130;observe(rows);check(rows[1].age==30,"Growing planter accumulates active observed time")
    check(writes==1,"Repeated facts do not write a checkpoint every scan")
    now=160;observe(rows);check(writes==2 and rows[1].age==60,"Observed minute checkpoints without a retry loop")
    local saved=disk;now=10000;state={};observe=make(host("second",state));rows={row(80,0.21)};observe(rows)
    check(rows[1].age==60 and rows[1].ageSource=="restored-checkpoint","New job and native actor ID retain matching planter age")
    check(rows[1].age<7200,"Offline/rejoin gap never counts as two-hour growth")
    do
        local sameJob=host("first",{});sameJob.session="new-load-time";local save=disk;disk=saved
        local restore=make(sameJob);local r={row(300,0.21)};restore(r)
        check(r[1].age==60,"Same JobId rejoin with a new native load timestamp restores age despite changed actor IDs")
        disk=save
    end
    now=10030;observe(rows);check(rows[1].age==90,"Restored planter continues accumulating")
    local before=rows[1].age;observe=make(host("second",state));observe(rows)
    check(rows[1].age==before,"Maintenance execution preserves the same observation clock")
    rows={row(81,0.22)};observe(rows);check(rows[1].age==0,"Changed actor in same job is a replacement, even if growth is higher")
    disk=saved;observe=make(host("third",{}));rows={row(99,0.01)};observe(rows)
    check(rows[1].age==0,"Growth reset rejects a previous planter checkpoint")
    disk=saved;observe=make(host("third",{}));rows={row(99,0.3,"Strawberry Field")};observe(rows)
    check(rows[1].age==0,"Field mismatch cannot inherit age")
    disk=saved;observe=make(host("third",{}));rows={row(99,0.3)};rows[1].position.X=2;observe(rows)
    check(rows[1].age==0,"Different native position cannot inherit age")
    observe=make(host("third",{}));rows={row(7)};observe(rows,{[7]={Job="third",At=now-7199}})
    check(rows[1].age==7199 and rows[1].ageSource=="verified-placement","Same-job verified placement seeds exact known age")
    now+=1;observe(rows);check(rows[1].age==7200,"Two-hour boundary is reached without rounding up")
    local f={owned={["Red Clay Planter"]=true,["Blue Clay Planter"]=true,TackyPlanter=true,["Pesticide Planter"]=true},inventory={},catalog={gear={}},
        active=rows,available={},allowed={["Pepper Patch"]=true},nectar={Invigorating=0},types={},colors={},lastFields={},degradation={}}
    check(P.plan(f).nectarHarvest==true,"Restored age feeds existing two-hour harvest policy")
    f.owned["Pesticide Planter"]=false
    check(P.plan(f).kind~="harvest","Age recovery does not bypass 100-percent material reward phase")
    rows={row(7),row(8)};observe(rows)
    check(rows[1].age==nil and rows[2].age==nil,"Ambiguous native position fails closed")
    rows={row(7)};rows[1].position.X=0/0;observe(rows)
    check(rows[1].age==nil,"Invalid native coordinates cannot restore an age")
    rows={row(7)};rows[1].position.Z=nil;observe(rows)
    check(rows[1].age==nil,"Missing native coordinate fails closed without throwing")
    local h=host("unknown",{});h.session=nil;local unknown=make(h);local rr={row()};unknown(rr)
    check(rr[1].age==nil and rr[1].ageSource=="unverified-session","Missing player-load identity cannot accumulate age")
    observe({});check(next(disk)==nil,"Harvested/missing actors prune checkpoint entries")
    disk={};for k,v in pairs(saved)do disk[k]={Age=math.huge,Growth=v.Growth,Actor=v.Actor,Job=v.Job}end
    observe=make(host("last",{}));rows={row()};observe(rows)
    check(rows[1].age==0,"Corrupt persisted ages never authorize a harvest")
    return {passed=passed}
end
