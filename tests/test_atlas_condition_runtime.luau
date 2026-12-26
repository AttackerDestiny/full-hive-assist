return function(create)
    local n=0
    local function check(v,m)assert(v,m);n+=1 end
    local now,lookups,opened,changes=0,0,0,0
    local anchor={};local cell={enabled=false};local button={Parent={}}
    local report
    local step=create({clock=function()return now end,time=function()return now end,
        blocked=function()return false end,anchor=function()return anchor end,
        jumpPower=function()return 75 end,types={},access=function(f)return f()end,
        wait=function()end,report=function(r)report=r end,
        policy={facts=function()return{bees=45,discovered=43,legendary=8,mythic=5}end,
            plan=function()return{{tab='Combat',key='windymax',label='Max Level',kind='slider',value=12},
                {tab='Combat',key='enabled',label='Enabled',value=true}}end},
        number=function()lookups+=1;return nil,'Native slider unavailable',true end,
        open=function()opened+=1 end,
        named=function()return{Cell=cell,Key='enabled',Button=button,Callback=function()changes+=1;cell.enabled=true;button.Text=utf8.char(10003)end}end})
    step({})
    check(opened==0,'Unavailable slider must never select Combat')
    check(lookups==1 and report.Controls.windymax.Error~=nil,'Missing native binding is reported')
    check(cell.enabled and changes==1,'A failed slider does not prevent independent native toggles')
    for i=1,20 do now=i*11;step({})end
    check(lookups==1 and opened==0,'The same failed binding is not searched or reopened each poll')
    check(changes==1 and report.Controls.enabled.Observed==true,'Confirmed unchanged controls are idempotent')
    anchor={};now+=11;step({})
    check(lookups==2 and opened==0,'A genuinely replaced native UI invalidates its old binding diagnostic')
    do
        local labels,callbacks,captures={},{},{}
        local native={viciousmax=12,windymax=12,mondochicktime=15}
        for _,d in ipairs({{'viciousmax',12,'Max Level'},{'windymax',25,'Max Level'},{'mondochicktime',15,'Time To Kill Mondo Chick At (minutes)'}})do
            local f={AbsoluteSize={X=200},AbsolutePosition={X=0,Y=0}}
            local b={Parent=f,MouseButton1Down={}};function b:IsA(c)return c=='TextButton'end
            local v={Text=tostring(native[d[1]])};local indicator={}
            function f:FindFirstChild(k)return k=='Button'and b or k=='Value'and v or k=='Indicator'and indicator end
            local down=function()end;local drag=function()error('Already-confirmed native value must not be rewritten')end
            local capsule={[1]=f,[2]=1,[3]=d[2],[5]=indicator,[8]=v,[9]=native,[10]=d[1]}
            labels[#labels+1]={Text='   '..d[3],Parent=f}
            callbacks[b.MouseButton1Down]={{Function=down}};captures[down]={drag};captures[drag]={capsule}
        end
        local root={};function root:QueryDescendants()return labels end
        local result
        local nativeStep=create({clock=function()return 0 end,time=function()return 0 end,
            blocked=function()return false end,jumpPower=function()return 75 end,types={},
            roots=function()return{root}end,connections=function(sig)return callbacks[sig]end,
            values=function(fn)return captures[fn]end,access=function(f)return f()end,wait=function()end,
            report=function(v)result=v end,policy={facts=function()return{}end,plan=function()return{
                {tab='Combat',key='viciousmax',label='Max Level',kind='slider',value=12},
                {tab='Combat',key='windymax',label='Max Level',kind='slider',value=12},
                {tab='Combat',key='mondochicktime',label='Time To Kill Mondo Chick At (minutes)',kind='slider',value=15}}
            end}})
        nativeStep({})
        for _,key in ipairs({'viciousmax','windymax','mondochicktime'})do
            check(result.Controls[key].Observed==native[key]and not result.Controls[key].Error,
                'Official Atlas VM slider binds exact config key and owned widgets: '..key)
        end
    end
    do
        local value=true;local calls=0;local observed
        local controller=create({clock=function()return 0 end,time=function()return 0 end,blocked=function()return false end,
            jumpPower=function()return 75 end,types={},access=function(f)return f()end,wait=function()end,
            policy={facts=function()return{}end,plan=function()return{{tab="Toys",label="Auto Night Memory Match",key="night",value=false}}end},
            report=function(v)observed=v end,named=function()return{Button={Parent=true},NativeDirect=true,
                Read=function()return value end,Set=function(v)value=v;calls+=1 end}end})
        controller({});check(value==false and calls==1 and observed.Controls.night.Observed==false,"Visible native setters verify false without fabricated config cells")
    end
    return{passed=n}
end
