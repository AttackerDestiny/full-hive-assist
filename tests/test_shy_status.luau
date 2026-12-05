return function(runtime,P,adapter)
    local passed=0;local function check(v,m)assert(v,m);passed+=1 end
    local fn=assert(adapter:match("(function UI.describeJelly%(goal%).-)\nfunction UI.visibility"))
    local describe=assert(loadstring("local UI={};local jellyObjectives={};"..fn.." return UI.describeJelly"))()
    local quota=assert(runtime:match("ShyQuota=([^\n]+)")):gsub(",%s*$","")
    local gifted=assert(runtime:match("ShyGiftedQuota=([^\n]+)")):gsub(",%s*$","")
    local fields=assert(loadstring("return function(Policy,Config,slots,p)return "..quota..","..gifted.." end"))()
    for _,slots in ipairs({44,45,46,50})do
        local count,g=fields(P,{Layout50=true},slots,{questRetired={}})
        local text=describe({Stage="late",HasTarget=true,Reason="fixed-targets",Mode="gifted",MissingFailsafes={"Bumble"},ForceQuotasReady=false,ShyQuota=count,ShyGiftedQuota=g})
        if slots>=45 then check(text:find("1 gifted Shy",1,true)and not text:find("3 Shy",1,true),"45+ UI shows one gifted Shy including Late Star preparation")
        else check(text:find("3 Shy",1,true),"Below45 retains three Shy")end
    end
    local count,g=fields(P,{Layout50=false},48,{questRetired={Shy=true}})
    local text=describe({MissingFailsafes={"Bumble"},ForceQuotasReady=false,ShyQuota=count,ShyGiftedQuota=g})
    check(count==0 and not text:find("Shy",1,true),"Legacy verified retirement does not invent a Shy quota")
    return {passed=passed}
end
