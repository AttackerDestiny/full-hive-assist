return function(runtime)
    local source=assert(runtime:match("local function atlasScalarPause%(.-\nend\nlocal atlasPauseControl"))
    source=source:gsub("\nlocal atlasPauseControl$","")
    local make=assert(loadstring("return function(atlasValues) "..source.." return atlasScalarPause end"))()
    local passed=0
    local function check(v,m)assert(v,m);passed+=1 end
    local button={Parent={},Text=""};local callback=function()button.Text=button.Text==""and utf8.char(10003)or""end
    local values={button,false,true}
    local bind=make(function(f)assert(f==callback);return values end)
    local state=bind(callback,button,values,true)
    check(state and state.Read()==false,"Multiple internal flags use actual native checkbox")
    callback();check(state.Read()==true,"Native callback change is confirmed from checkbox")
    check(bind(callback,button,values,false)==nil,"Ambiguous callback connections cannot authorize visual binding")
    values={button};state=bind(callback,button,values,true)
    check(state.Read()==true,"VM-internal boolean can be absent when exact unique callback captures the button")
    button.Text="loading";check(not pcall(state.Read),"Unknown checkbox glyph fails closed")
    button.Text="";button.Parent=nil;check(not pcall(state.Read),"Detached checkbox fails closed")
    button.Parent={};values={button,true};state=bind(callback,button,values,true)
    check(not pcall(state.Read),"Known scalar and UI disagreement still fails closed")
    values={button,false};state=bind(callback,button,values,false)
    check(state.Read()==false,"Original exact scalar state remains supported")
    values={false};check(bind(callback,button,values,true)==nil,"Unbound callback is rejected")
    local waiting=assert(runtime:match('waitFor%("Waiting for Atlas Stop Everything switch"(.-)continue'))
    check(not waiting:find("refresh()",1,true)and waiting:find("Cache:Get()",1,true),"Atlas readiness wait cannot flood stats reads")
    return {passed=passed}
end
