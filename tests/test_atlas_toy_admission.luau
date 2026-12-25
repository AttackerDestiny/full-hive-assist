return function(create)
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local text,color,route,exists="Use the toy",nil,true,true
    local planned,reads=0,0
    local a=create({toy=function()return exists and{}or nil end,
        text=function()reads+=1;return text,color end,
        route=function()planned+=1;return route end})
    for _,name in ipairs({"Blue Field Booster","Red Field Booster","Field Booster","Wealth Clock",
        "Mythic Meteor Shower","Free Ant Pass Dispenser","Mega Memory Match","Extreme Memory Match","Glue Dispenser"})do
        color="Red";text="Native requirement or cooldown (59:59)"
        check(not a.inspect(name,true),name.." rejects native cooldown/requirement before route selection")
        check(planned==0,"Blocked native toys never plan travel")
    end
    color=nil;text="Use the toy"
    check(a.inspect("Field Booster",true),"Native readiness admits an accessible toy")
    color="Red";text="Use the Field Booster (59:59)"
    check(not a.inspect("Field Booster",false),"Cooldown becoming active during travel blocks activation")
    color=nil;route=false
    check(not a.inspect("Mythic Meteor Shower",true),"A missing route rejects the optional task before movement")
    check(a.State["Mythic Meteor Shower"].State=="no-route","No route is distinguished from a fabricated cooldown")
    check(a.inspect("Mythic Meteor Shower",false),"Read-only availability does not dispatch or require a route")
    exists=false;check(not a.inspect("missing",true),"Absent toy cannot be selected")
    exists=true;text=nil;check(not a.inspect("unknown",true),"Unknown native availability fails closed")
    check(reads>0,"Every admission reads current native availability")
    return {passed=passed}
end
