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
    return{passed=n}
end
