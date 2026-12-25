-- Native availability is authoritative; never infer a completed use or cooldown.
return function(H)
    local state={}
    local function inspect(name,travel)
        local toy=H.toy(name)
        if not toy then state[name]={State="missing"};return false end
        local ok,text,color=pcall(H.text,toy)
        if not ok or type(text)~="string"or text==""then
            state[name]={State="unavailable"};return false
        end
        if color=="Red"then state[name]={State="blocked",Reason=text};return false end
        if travel and H.route then
            local routed,yes,reason=pcall(H.route,name,toy)
            if not routed or yes~=true then
                state[name]={State="no-route",Reason=type(reason)=="string"and reason or"No accessible walking approach"};return false
            end
        end
        state[name]={State="ready"};return true
    end
    return {State=state,inspect=inspect}
end
