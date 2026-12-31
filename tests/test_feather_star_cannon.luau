return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local function trial(mode)
        local t,fires,inputs,moves=0,0,0,0
        local pos=Vector3.zero
        local open,ground=false,true
        local character={}
        local h={MoveTo=function()moves+=1;if ground and inputs>=2 and (mode=="overshoot"or mode=="roof-landing")then pos=Vector3.new(20,0,0)end end}
        local function input()inputs+=1;if mode~="open-failed"then open=not open end end
        local handler=create({cannonAvailable=function()return mode~="missing"end,
            character=function()return character end,root=function()return{Position=pos}end,
            humanoid=function()return h end,clock=function()return t end,check=function()end,
            fireCannon=function()fires+=1 end,airborne=function()return not ground end,
            gliding=function()return open end,
            glideInput=input,openCannonGlider=input,
            clear=function()return mode~="blocked-landing"and mode~="blocked-early"end,gate=function()end,
            wait=function()
                t+=.1
                if mode~="no-launch"and t>=1 and pos.X==0 then ground=false;pos=Vector3.new(9,20,0)end
                if t>1.1 and t<1.7 and mode~="no-launch"then assert(moves>0,"MoveTo heading begins during native cannon ascent")end
                if open then pos=pos+Vector3.new(2,0,0)end
                if open and inputs==1 and(mode=="early-landing"or mode=="blocked-early"or mode=="roof-landing")then ground=true;pos=Vector3.new(mode=="roof-landing"and -15 or 10,0,0)end
                if inputs>=2 and mode~="close-failed"then open=false;ground=true;pos=Vector3.new((mode=="overshoot"or mode=="blocked-landing")and 30 or 20,0,0)end
                if mode=="close-failed"and inputs>=2 then open=true end
            end})
        local ok,why=pcall(handler,Vector3.new(20,0,0))
        return ok,fires,inputs,moves,why
    end
    local ok,fires,inputs,moves=trial("good")
    check(ok and fires==1 and inputs==2 and moves>0,"Single launch, native MoveTo flight and observed closed grounded landing")
    local bad,n=trial("missing");check(not bad and n==0,"Missing Glider/readiness prevents dispatch")
    bad,n,inputs=trial("no-launch");check(not bad and n==1 and inputs==0,"Unobserved launch is never replayed")
    bad,n,inputs=trial("open-failed");check(not bad and inputs==1,"Failed opening is not hidden by repeated toggles")
    bad,n,inputs=trial("close-failed");check(not bad and inputs==2,"A sent close is not accepted as closure")
    check(trial("overshoot"),"Native landing drift is completed by one clear grounded MoveTo")
    check(not trial("blocked-landing"),"Blocked landing connection fails closed")
    check(trial("early-landing"),"A clear grounded early landing continues with native walking")
    check(not trial("blocked-early"),"An early landing across an obstacle is rejected")
    check(trial("roof-landing"),"Supported 35-stud roof landing continues as a grounded walk")
    return{passed=passed}
end
