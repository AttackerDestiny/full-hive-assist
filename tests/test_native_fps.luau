return function(N)
 local calls=0;local settings={};local state={Owner=1,Job="j"};local h={state=state,owner=1,job="j",blocked=function()return false end,apply=function(k,v)calls+=1;settings[k]=v end}
 local r=N.step(h,true,settings);assert(calls==4 and settings.HideOtherBees and settings.HideGlitchFX and settings.PollenPopUps==false and settings.PollenTextLarge==false)
 N.step(h,true,settings);assert(calls==4,"Already configured settings never dispatch again")
 settings.HideOtherBees=false;N.step(h,true,settings);assert(calls==4,"Existing attempt never replays a settings event")
 h.state={Owner=1,Job="j"};h.blocked=function()return true end;N.step(h,true,{});assert(calls==4,"Pending work blocks settings")
 h.blocked=function()return false end;h.apply=function()calls+=1;error("unconfirmed")end;r=N.step(h,true,{});local before=calls;N.step(h,true,{});assert(calls==before and next(r.Errors),"Uncertain settings sends are retained without retry")
 N.step(h,false,{});assert(calls==before,"Disabled feature sends nothing")
 assert(N.values.MusicMuted==nil and N.values.TradeRequests==nil,"Audio/trading not modified")
 return{passed=7}
end
