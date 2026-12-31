-- The game owns the controls. Auto Jelly is derived from the choices in
-- SettingsBox, not a separate toggle in the Atlas window.
local M={}
function M.create(rs,cache,load,connections,sets)
    local tools=load(rs.AutoJellyTools)
    local module=rs.Gui.AutoJellySettingsBox
    local ui=load(module)
    local api={}
    local stage,originalHigher,settingRarity
    local function read()
        assert(tools.SETTINGS_BOX_ENABLED==true and ui.IsOpen()==false,"Auto Jelly settings unavailable or being edited")
        ui.Init()
        ui.Refresh()
        local box=module.SettingsBox.Box
        local stats=cache:Get()
        assert(type(stats.Settings)=="table","Auto Jelly settings missing")
        local s=tools.GetSettings(stats)
        local selected=sets.copySet(s.BeeTypes)
        assert(type(s.BeeTypes)=="table" and sets.sameSet(selected,s.BeeTypeSet),"Auto Jelly target list mismatch")
        local available,count={},0
        local mythics,rarities={},{}
        for _,bee in ipairs(tools.GetTargetableBeeTypes())do
            local name=bee.Name
            assert(not available[name],"Duplicate Auto Jelly control")
            available[name]=true
            rarities[name]=bee.Rarity
            if bee.Rarity=="Mythic"then mythics[name]=true end
            local stroke=box.BeeList[bee.Rarity.."Grid"][name.."Button"].Highlight
            assert(stroke.Transparency==(selected[name] and 0 or 1),"Auto Jelly highlight mismatch for "..name)
            count+=1
        end
        local drawn=0
        for _,child in ipairs(box.BeeList:GetDescendants())do
            if child.Name=="Highlight" and child:IsA("UIStroke")then drawn+=1 end
        end
        assert(count>0 and drawn==count,"Auto Jelly list incomplete")
        for name in pairs(selected)do assert(available[name],"Unknown selected bee")end
        local gifted=box.GiftedRow.CheckBox.CheckMark.Visible
        local higher=box.StopHigherRow.CheckBox.CheckMark.Visible
        local mutation=box.MutationRow.CheckBox.CheckMark.Visible
        local rarity=box.RarityRow.CheckBox.CheckMark.Visible
        local enabled=tools.IsOn(s)
        assert(type(enabled)=="boolean" and type(gifted)=="boolean" and type(higher)=="boolean"
            and gifted==s.Gifted and higher==s.StopForHigher and mutation==s.Mutation
            and rarity==(#s.Rarities>0) and box.OffButton.AutoButtonColor==tools.HasChoices(s),
            "Auto Jelly checkboxes disagree with settings")
        local untilMythic=rarity and not s.AnyRarity and #s.Rarities==1 and s.Rarities[1]=="Mythic"
        assert(not mutation and (not rarity and not s.AnyRarity or untilMythic or settingRarity) and #s.MutationTypes==0,
            "Unexpected Auto Jelly rarity or mutation modifier")
        return {selected=selected,enabled=enabled,requireGiftedOnly=gifted,higher=higher,
            untilMythic=untilMythic,canStopHigher=#s.HigherRarities>0,available=available,mythics=mythics,rarities=rarities,stopRarity=s.StopRarity}
    end
    api.read=read
    function api.snapshot()
        local now=read()
        local list={}
        for name in pairs(now.selected)do table.insert(list,name)end
        table.sort(list)
        return {enabled=now.enabled,requireGiftedOnly=now.requireGiftedOnly,selected=list,
            higher=now.higher,stopRarity=now.stopRarity,untilMythic=now.untilMythic}
    end
    -- Once the last eligible choice disappears the checkbox is dormant.
    -- Restore while the current choice still permits a verified change.
    local function restoreHigher(now,higher)
        if higher==nil or now.higher==higher then return now end
        if now.canStopHigher then ui.SetStopForHigher(higher)
        else
            -- The native row setter refuses dormant choices. Use the exact
            -- native persistence call it uses, without selecting a dummy bee.
            local key=tools.IGNORE_HIGHER_SETTING
            assert(type(key)=="string"and key~="","Native higher-rarity preference key unavailable")
            local settings=load(rs.ClientStatTools)
            assert(type(settings.SetSetting)=="function","Native settings setter unavailable")
            settings.SetSetting(key,not higher)
        end
        local after=read()
        assert(after.higher==higher and sets.sameSet(now.selected,after.selected)
            and after.requireGiftedOnly==now.requireGiftedOnly,"Higher-rarity preference not restored")
        return after
    end
    local function clear(now,higher)
        now=restoreHigher(now,higher)
        if now.enabled or now.requireGiftedOnly or next(now.selected)then ui.TurnOff();now=read()end
        assert(not now.enabled and not now.requireGiftedOnly and not next(now.selected)
            and (higher==nil or now.higher==higher),"Auto Jelly OFF not confirmed")
        stage=nil
        return now
    end
    function api.endStage()
        local now=clear(read(),originalHigher)
        originalHigher=nil
        return now
    end
    local function change(wanted,gifted,higher,stopRarity)
        local now=read()
        if now.untilMythic then ui.SetUntilRarity(false);now=read();assert(not now.untilMythic,"Until Rarity did not turn off")end
        for name in pairs(wanted)do assert(now.available[name],"Unavailable Auto Jelly target: "..name)end
        local function toggle(name,on)
            local expected=now.selected
            assert(not not expected[name]~=on,"Redundant Auto Jelly change")
            expected[name]=on or nil
            ui.ToggleBeeType(name)
            now=read()
            assert(sets.sameSet(expected,now.selected),"Auto Jelly selection did not synchronize")
        end
        local previous=now.selected
        for name in pairs(table.clone(previous))do if not wanted[name]then toggle(name,false)end end
        for name in pairs(wanted)do if not now.selected[name]then toggle(name,true)end end
        if now.requireGiftedOnly~=gifted then
            local rows=connections(module.SettingsBox.Box.GiftedRow.MouseButton1Click)
            assert(#rows==1 and rows[1].Enabled~=false and type(rows[1].Function)=="function","Gifted checkbox callback unavailable")
            rows[1].Function()
            now=read()
            assert(now.requireGiftedOnly==gifted and sets.sameSet(wanted,now.selected),"Gifted checkbox did not synchronize")
        end
        if now.canStopHigher and now.higher~=higher then
            ui.SetStopForHigher(higher)
            now=read()
            assert(now.higher==higher,"Higher-rarity checkbox did not synchronize")
        end
        if higher and now.canStopHigher and stopRarity and stopRarity~=now.stopRarity then
            ui.SetStopRarity(stopRarity)
            now=read()
            assert(now.stopRarity==stopRarity,"Higher-rarity threshold did not synchronize")
        end
        assert(sets.sameSet(wanted,now.selected) and now.requireGiftedOnly==gifted
            and (not now.canStopHigher or now.higher==higher),"Auto Jelly changed during setup")
        return now
    end
    function api.begin(names,key,options)
        options=options or {}
        local wanted=sets.copySet(names)
        local current=read()
        assert((next(wanted) or options.giftedOnly) and not wanted.Basic,"No valid jelly objective")
        local onlyMythics=true
        for name in pairs(wanted)do
            assert(current.available[name],"Unavailable Auto Jelly target: "..name)
            if not current.mythics[name]then onlyMythics=false end
        end
        key=key or "gifted"
        if originalHigher==nil then originalHigher=current.higher end
        -- A Mythic-only list has no higher rarity. Ordinary stage changes
        -- keep the current setting to avoid restoring and disabling it twice.
        if onlyMythics then current=restoreHigher(current,originalHigher)end
        if stage~=key then clear(current)end
        local now=change(wanted,options.gifted~=false,not options.giftedOnly,"Mythic")
        assert(now.enabled,"Auto Jelly did not enable")
        stage=key
        return now
    end
    function api.beginAnyMythic(key)
        local now=read()
        if now.untilMythic and not now.requireGiftedOnly and not next(now.selected)then stage=key;return now end
        clear(now)
        settingRarity=true
        local ok,result=pcall(function()
            ui.SetUntilRarity(true)
            read() -- Verify the intermediate native rarity state before selecting Mythic.
            ui.ToggleRarity("Mythic")
            local after=read()
            assert(after.untilMythic and after.enabled and not after.requireGiftedOnly and not next(after.selected),"Any Mythic setup not confirmed")
            return after
        end)
        settingRarity=nil
        assert(ok,result)
        stage=key;return result
    end
    function api.beginAnyGifted(key)
        key=key or "any-gifted"
        local current=read()
        if stage==key and current.enabled and current.requireGiftedOnly and not current.untilMythic
            and not current.higher and not next(current.selected)then return current end
        local now=api.begin({},key,{giftedOnly=true,gifted=true})
        now=restoreHigher(now,false)
        assert(now.enabled and now.requireGiftedOnly and not now.untilMythic and not now.higher
            and not next(now.selected),"Any gifted bee setup not confirmed")
        return now
    end
    function api.beginGiftedOrMythic(key)
        local current=read()
        local targets={}
        for name,rarity in pairs(current.rarities)do
            if rarity=="Rare"or rarity=="Epic"or rarity=="Legendary"then targets[#targets+1]=name end
        end
        table.sort(targets)
        assert(#targets>0,"Native lower-rarity bee list unavailable")
        local now=api.begin(targets,key or "gifted-or-mythic",{gifted=true})
        assert(now.enabled and now.requireGiftedOnly and not now.untilMythic and now.higher and now.stopRarity=="Mythic"
            and sets.sameSet(now.selected,sets.copySet(targets)),"Gifted bees / any Mythic setup not confirmed")
        return now
    end
    function api.restore(before)
        if before.untilMythic then
            restoreHigher(read(),before.higher)
            local now=api.beginAnyMythic("restore")
            assert(now.higher==before.higher,"Restored rarity preference disagrees")
            stage,originalHigher=nil,nil;return now
        end
        local wanted=sets.copySet(before.selected)
        assert(not wanted.Basic,"Basic must not be selected")
        local now=read()
        if not next(wanted) and not before.requireGiftedOnly then now=clear(now,before.higher)
        else
            restoreHigher(now,before.higher)
            now=change(wanted,before.requireGiftedOnly,before.higher,before.stopRarity)
        end
        assert(now.enabled==before.enabled and now.higher==before.higher and sets.sameSet(now.selected,wanted),"Auto Jelly restore not confirmed")
        stage,originalHigher=nil,nil
        return now
    end
    return api
end
return M
