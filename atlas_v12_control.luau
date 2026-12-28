-- Bind Atlas 1.2's grouped native UI metadata. Changes go through its click callbacks.
return function(H)
    local N={};local cached,nextSearch,pauseRow=nil,0,nil
    local function switch(meta)
        if type(meta)~="table"or type(rawget(meta,"Text"))~="string"or type(rawget(meta,"Toggled"))~="boolean"then return false end
        local b,t,i=meta.TextButton,meta.Title,meta.Instance
        return H.instance(b,"TextButton")and H.instance(t,"TextLabel")and H.instance(i,"GuiObject")
            and t.Parent==b and b.Parent==i and i.Parent~=nil and t.Text==meta.Text
    end
    local function state(meta)
        assert(switch(meta),"Atlas 1.2 switch was replaced")
        local enabled=meta.Toggled
        assert(meta.TextButton.Text==(enabled and utf8.char(10003)or""),"Atlas 1.2 checkbox disagrees: "..meta.Text)
        if meta.Value1~=nil or meta.Value2~=nil then
            assert(type(meta.Value1)=="table"and meta.Value2~=nil and rawget(meta.Value1,meta.Value2)==enabled,
                "Atlas 1.2 configuration disagrees: "..meta.Text)
        end
        return enabled
    end
    local function attached(meta)
        return meta.Instance:IsDescendantOf(H.root())or(H.attached and H.attached(meta.Instance)==true)
    end
    local function registry()
        if cached then
            local p=cached.home and cached.home.stop_everything
            if switch(p)and attached(p)then return cached end
            cached=nil;nextSearch=0
        end
        if H.clock()<nextSearch then return nil end
        nextSearch=H.clock()+5
        local found
        for _,r in ipairs(H.tables())do
            local home=rawget(r,"home");local p=type(home)=="table"and rawget(home,"stop_everything")
            if switch(p)and p.Text=="Stop Everything"and attached(p)then
                assert(not found or found==r,"Multiple live Atlas 1.2 registries")
                found=r
            end
        end
        cached=found
        return found
    end
    local function row(meta)
        state(meta)
        local callback
        for _,c in ipairs(H.connections(meta.TextButton.MouseButton1Click))do
            if type(c.Function)=="function"then
                local bound=false
                for _,v in pairs(H.values(c.Function))do if v==meta then bound=true end end
                if bound then assert(not callback or callback==c.Function,"Ambiguous Atlas 1.2 click callback");callback=c.Function end
            end
        end
        assert(callback,"Atlas 1.2 click binding unavailable: "..meta.Text)
        return {Name=meta.Text,Label=meta.Title,Button=meta.TextButton,Cell=meta,Key="Toggled",Callback=callback,Native=true}
    end
    local function all(r)
        local result,seen={},{ }
        for _,group in pairs(r)do
            if type(group)=="table"then
                for _,v in pairs(group)do
                    if switch(v)and not seen[v]then result[#result+1]=v;seen[v]=true end
                end
            end
        end
        return result
    end
    function N.named(name,key)
        local headless=H.headless and H.headless()
        if headless then return headless.named(name,key)end
        local r=registry();if not r then return nil,nil,false end
        if name=="Stop Everything"and key==nil then
            local meta=r.home.stop_everything
            if not pauseRow or pauseRow.Cell~=meta then pauseRow=row(meta)else state(meta)end
            return pauseRow,nil,true
        end
        local found
        for _,v in ipairs(all(r))do
            if v.Text==name and(key==nil or v.Value2==key)then
                assert(not found or found==v,"Ambiguous Atlas 1.2 control: "..name);found=v
            end
        end
        if not found then return nil,"Atlas 1.2 control unavailable: "..name,true end
        return row(found),nil,true
    end
    function N.rows(disabled)
        local headless=H.headless and H.headless()
        if headless then return headless.rows(disabled)end
        local r=registry();if not r then return nil,nil,false end
        local rows,progression={},0
        for _,v in ipairs(all(r))do
            if disabled[v.Text]then
                rows[#rows+1]=row(v)
                if v.Text=="Auto Progression"then progression+=1 end
            end
        end
        assert(progression==1,"Atlas 1.2 progression control unavailable or ambiguous")
        table.sort(rows,function(a,b)return a.Name<b.Name end)
        return rows,nil,true
    end
    function N.all()
        local headless=H.headless and H.headless()
        -- Auto Jelly is a visible QOL control.  A headless registry has no
        -- authoritative selection state, so exposing its generic rows would
        -- make the adapter appear usable and could permit an unsafe roll.
        if headless then return nil,"Atlas Auto Jelly requires the visible native UI",false end
        local r=registry();if not r then return nil,nil,false end
        local rows={}
        for _,v in ipairs(all(r))do rows[#rows+1]=row(v)end
        return rows,nil,true
    end
    function N.set(bound,desired)
        if bound.Headless then
            assert(bound.Alive(),"Atlas headless control unloaded")
            local before=bound.Read();bound.Set(desired)
            assert(bound.Read()==desired,"Atlas headless setter did not confirm: "..bound.Name)
            return before,desired
        end
        assert(type(desired)=="boolean","Invalid Atlas 1.2 switch value")
        local before=state(bound.Cell)
        if before~=desired then if H.call then H.call(bound.Callback)else bound.Callback()end end
        local deadline=H.clock()+3
        while state(bound.Cell)~=desired and H.clock()<deadline do H.wait(0.05)end
        assert(state(bound.Cell)==desired,"Atlas 1.2 switch did not synchronize: "..bound.Name)
        return before,desired
    end
    function N.field(desired)
        local headless=H.headless and H.headless()
        if headless then return headless.field(desired)end
        local r=registry();if not r then return nil,nil,false end
        local d=r.farming and r.farming.field1
        assert(type(d)=="table"and d.Value2=="field1"and type(d.Value1)=="table"and H.instance(d.Button,"TextButton"),
            "Atlas 1.2 main field binding unavailable")
        local before=d.Value1.field1
        assert(type(before)=="string"and d.Button.Text:find(before,1,true),"Atlas 1.2 main field state unavailable")
        if desired and desired~=before then
            local item=d.Items and d.Items[desired];local b=item and item[1]
            assert(H.instance(b,"TextButton"),"Atlas 1.2 field option unavailable: "..desired)
            local cs=H.connections(b.MouseButton1Click)
            assert(#cs==1 and type(cs[1].Function)=="function","Atlas 1.2 field callback unavailable")
            if H.call then H.call(cs[1].Function)else cs[1].Function()end
            local deadline=H.clock()+2
            while d.Value1.field1~=desired and H.clock()<deadline do H.wait(0.05)end
            assert(d.Value1.field1==desired and d.Button.Text:find(desired,1,true),"Atlas 1.2 main field did not synchronize")
        end
        return d.Value1.field1,nil,true
    end
    function N.number(name,key)
        local headless=H.headless and H.headless()
        if not headless then return nil,nil,false end
        local row,why=headless.named(name,key)
        if row then assert(row.Kind=="slider","Headless control is not a slider")end
        return row,why,true
    end
    return N
end

