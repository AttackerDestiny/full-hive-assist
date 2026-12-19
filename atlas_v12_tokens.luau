-- Atlas1.2 ingests collectible data before invoking the renderer. Mirror its verified live map.
return function(H)
    local cached,anchor,view,byID,visited
    local function source()
        local current=H.anchor()
        if not current then return nil end
        if current~=anchor then cached=nil;view=nil;byID={};visited={};anchor=current end
        if cached then return cached end
        for _,t in ipairs(H.tables())do
            if type(rawget(t,"field"))=="table"and type(rawget(t,"tokensmap"))=="table"and t.field["Coconut Field"]then
                assert(not cached or cached==t,"Ambiguous Atlas1.2 token state");cached=t
            end
        end
        return assert(cached,"Atlas1.2 native token map unavailable")
    end
    local function position(state,data,id)
        local bucket=state.field[data[1]]
        local value=bucket and data[2]and bucket[data[2]]and bucket[data[2]][id]
        if value==nil and data[4]then value=state[data[4]]and state[data[4]][id]end
        if type(value)=="table"and not H.vector(value)then value=value.Position end
        return value
    end
    local function refresh()
        local state=assert(source(),"Atlas1.2 token owner changed")
        local alive={}
        for id,data in pairs(state.tokensmap)do
            if type(data)=="table"and type(data[5])=="number"and data[5]>H.clock()and data[6]~=nil then
                local p=position(state,data,id)
                if H.vector(p)then
                    alive[id]=true
                    local old=byID[id]
                    if old and view.tokens[old]==nil and view.tokenlink[old]==nil then visited[id]=true end
                    if not visited[id]then
                        local row=old or{Name=true,ID=id}
                        row.Position=p;row.Icon="rbxassetid://"..tostring(data[6]);byID[id]=row
                        local list=data[2]=="tokenlink"and view.tokenlink or view.tokens
                        list[row]=true
                    end
                end
            end
        end
        for id,row in pairs(byID)do
            if not alive[id]then view.tokens[row]=nil;view.tokenlink[row]=nil;byID[id]=nil;visited[id]=nil end
        end
    end
    return function()
        local state=source();if not state then return nil,nil,false end
        if not view then view={tokens={},tokenlink={},dupedtokens={},Refresh=function()
            if H.access then return H.access(refresh)end
            return refresh()
        end}end
        refresh()
        local filter={TokenSpawn=function(data)
            -- Reaching Animator.Spawn proves Atlas's event handler already ran. Never feed it twice.
            local entry=type(data)=="table"and data.ID~=nil and state.tokensmap[data.ID]
            assert(type(entry)=="table"and H.vector(position(state,entry,data.ID)),"Atlas1.2 has not tracked this spawn; render normally")
            view.Refresh()
        end}
        return filter,view,true
    end
end
