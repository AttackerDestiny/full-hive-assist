-- Exact native SystemMenu visual preferences; no item actions, farming or audio/trade changes.
local N={values={HideOtherBees=true,PollenPopUps=false,PollenTextLarge=false,HideGlitchFX=true}}
function N.step(H,enabled,settings)
 if not enabled then return{Enabled=false}end
 if H.blocked()then return{Enabled=true,State="waiting for current work"}end
 if type(settings)~="table"then return{Enabled=true,State="native settings unavailable"}end
 local state=H.state
 if state.Owner~=H.owner or state.Job~=H.job then return{Enabled=true,State="foreign settings attempt retained"}end
 state.Attempts=state.Attempts or{}
 local result={Enabled=true,State="native visual preferences",Values={},Errors={}}
 for _,key in ipairs({"HideOtherBees","PollenPopUps","PollenTextLarge","HideGlitchFX"})do
  local value=N.values[key]
  if settings[key]~=value and not state.Attempts[key]then
   state.Attempts[key]={Before=settings[key],Value=value,State="sent"}
   local ok,why=pcall(H.apply,key,value)
   if not ok then state.Attempts[key].State="uncertain; no replay";state.Attempts[key].Error=tostring(why)end
  end
  result.Values[key]=settings[key]
  local entry=state.Attempts[key]
  if entry and entry.Error then result.Errors[key]=entry.Error end
 end
 return result
end
return N
