-- Interface-free Atlas controls. No Roblox UI Instances or synthetic signals.
return function(H)
    local R={Owner=H.owner,Job=H.job,Ready=false,Alive=true,Rows={},Log={}}
    local lifecycle={}
    local screen={Enabled=false,Button={Visible=false}}
    screen.Destroying={Connect=function(_,fn)
        lifecycle[#lifecycle+1]=fn
        return {Disconnect=function()for i,f in ipairs(lifecycle)do if f==fn then table.remove(lifecycle,i);break end end end}
    end}
    function screen:Destroy()
        if not R.Alive then return end
        R.Alive=false;R.Ready=false
        for _,fn in ipairs(lifecycle)do fn()end
    end
    function screen:FindFirstChild()return nil end
    local lastLog
    local function append(level,...)
        R.Log[#R.Log+1]={Level=level,At=H.time(),Values={...}}
        if #R.Log>50 then table.remove(R.Log,1)end
    end
    local function signature(level,...)
        local parts={level}
        for _,value in ipairs({...})do parts[#parts+1]=tostring(value)end
        return table.concat(parts,"\0")
    end
    local function log(level,...)
        local key=signature(level,...)
        if key==lastLog then return false end
        lastLog=key;append(level,...);return true
    end
    local logger={}
    local work={}
    local function clear(category,owner)
        local active=work[category]
        if active and(owner==nil or active.Owner==owner)then
            if active.Connection then active.Connection:Disconnect()end
            work[category]=nil
        end
    end
    function logger.work(category,owner,...)
        assert(owner~=nil,"Work log requires a lifecycle identity")
        local active=work[category]
        if active and active.Owner==owner then return false end
        clear(category)
        active={Owner=owner};work[category]=active
        if typeof(owner)=="Instance"then
            active.Connection=owner.Destroying:Connect(function()clear(category,owner)end)
        end
        lastLog=signature("log",...);append("log",...);return true
    end
    logger.workEnd=clear
    lifecycle[#lifecycle+1]=function()for category in pairs(work)do clear(category)end end
    logger.toggle=function()end
    for _,name in ipairs({"log","warn","error","debug","table","print"})do logger[name]=function(...)log(name,...)end end
    local function passive()
        return {Toggle=function()end,Refresh=function()end,SetVisible=function()end,SetTitle=function()end,
            IsVisible=function()return false end}
    end
    local function control(tab,folder,name,kind,callback,source,key,initial)
        local cell=type(source)=="string"and H.config[source]or source
        assert(cell==nil or type(cell)=="table","Invalid Atlas native config binding: "..name)
        local localValue={Value=initial};local bound=cell or localValue;local boundKey=cell and key or "Value"
        assert(boundKey~=nil,"Missing Atlas native config key: "..name)
        local row={Headless=true,Native=true,Name=name,Tab=tab,Folder=folder,Kind=kind,Cell=bound,Key=boundKey}
        row.Button={Parent=R,Text=rawget(bound,boundKey)==true and utf8.char(10003)or""}
        row.Label={Parent=row.Button,Text=name}
        function row.Alive()return R.Alive end
        function row.Read()assert(R.Alive,"Atlas control unloaded");return rawget(bound,boundKey)end
        function row.Set(value)
            assert(R.Alive,"Atlas control unloaded")
            if kind=="switch"then assert(type(value)=="boolean","Invalid switch value")end
            if kind=="slider"then assert(type(value)=="number"and value==value,"Invalid slider value")end
            local before=rawget(bound,boundKey)
            bound[boundKey]=value
            row.Button.Text=value==true and utf8.char(10003)or""
            if cell then H.save()end
            if callback then callback(value,before)end
            return before,row.Read()
        end
        row.Callback=function()return row.Set(not row.Read())end
        local api=passive();api.Set=row.Set;api.Read=row.Read
        api.SetValue=function()end;api.Row=row -- Native SetValue changes display text only.
        api.Add=function(item,selected)
            local current=row.Read()
            if type(current)=="table"then current[item]=selected==true;row.Set(current)end
        end
        api.Remove=function(item)local current=row.Read();if type(current)=="table"then current[item]=nil;row.Set(current)end end
        R.Rows[#R.Rows+1]=row
        if cell and rawget(cell,key)then row.Set(rawget(cell,key))end
        return api
    end
    local ui={Notify=function(...)log("notification",...)end,Modal=function()end,AmuletModal=function()end}
    function ui.AddTab(tab)
        local t=passive()
        function t.AddFolder(folder)
            local f=passive()
            f.AddHorizontalAlignment=passive
            f.AddLabel=function(text)return {Text=text}end
            f.AddButton=function(name,callback)local a=passive();a.Press=callback;return a end
            f.AddSwitch=function(name,callback,source,key,options)
                if options and options.WalkUnavailable then
                    local cell=type(source)=="string"and H.config[source]or source
                    if cell then cell[key]=false end
                    return passive()
                end
                return control(tab,folder,name,"switch",callback,source,key,false)
            end
            f.AddSlider=function(name,callback,min,max,source,key)return control(tab,folder,name,"slider",callback,source,key,min)end
            f.AddDropdown=function(name,items,keyed,callback,source,key,options)
                return control(tab,folder,name,"dropdown",callback,source,key,options and options.Multiple and{}or nil)
            end
            f.AddTextBox=function(name,callback,value,skip)
                local a=passive();a.Set=function(v)if callback then callback(v)end end
                if value and not skip then a.Set(value)end;return a
            end
            f.AddModal=passive;f.AddAmuletModal=passive;f.AddBeeModal=passive
            return f
        end
        return t
    end
    function R.named(name,key)
        local alias=name
        local found
        for _,row in ipairs(R.Rows)do
            if row.Name==alias and(key==nil or row.Key==key or name=="Auto Kill Coconut Crab"and row.Key=="killcrab")then
                assert(not found,"Ambiguous Atlas headless control: "..name);found=row
            end
        end
        return found,not found and("Atlas headless control unavailable: "..name)or nil,true
    end
    function R.rows(disabled)
        local out={};local progression=0
        for _,row in ipairs(R.Rows)do if disabled[row.Name]then
            out[#out+1]=row;if row.Name=="Auto Progression"then progression+=1 end
        end end
        assert(progression==1,"Atlas headless progression control unavailable or ambiguous")
        return out,nil,true
    end
    function R.field(value)
        local row,why=R.named("Field","field1")
        if not row then return nil,why,true end
        if value~=nil then row.Set(value)end
        return row.Read(),nil,true
    end
    R.screen=screen;R.ui=ui;R.logger=logger
    return R
end
