return function(native,sets)
    assert(type(sets.listSet)=="function","Runtime selected-target report helper must be exported")
    local passed=0
    local function check(ok,msg)assert(ok,msg);passed+=1 end
    local function fixture()
        local s={BeeTypes={},BeeTypeSet={},Gifted=false,StopForHigher=true,Mutation=false,
            Rarities={},AnyRarity=false,MutationTypes={},HigherRarities={},StopRarity="Legendary"}
        local stats={Settings=s}
        local bees={{Name="Demo",Rarity="Epic"},{Name="Fire",Rarity="Epic"},{Name="Music",Rarity="Legendary"},{Name="Spicy",Rarity="Mythic"}}
        local strokes,actions={},{}
        local list={EpicGrid={},LegendaryGrid={},MythicGrid={},GetDescendants=function()return strokes end}
        for _,bee in ipairs(bees)do
            local stroke={Name="Highlight",IsA=function(_,kind)return kind=="UIStroke"end}
            table.insert(strokes,stroke)
            list[bee.Rarity.."Grid"][bee.Name.."Button"]={Highlight=stroke}
        end
        local function row()return {CheckBox={CheckMark={}},MouseButton1Click={}}end
        local box={BeeList=list,GiftedRow=row(),StopHigherRow=row(),RarityRow=row(),MutationRow=row(),OffButton={}}
        local rs={AutoJellyTools={},ClientStatTools={},Gui={AutoJellySettingsBox={SettingsBox={Box=box}}}}
        local tools={SETTINGS_BOX_ENABLED=true,IGNORE_HIGHER_SETTING="AutoJellyIgnoreHigher"}
        local ui={}
        local f={s=s,box=box,bees=bees,strokes=strokes,actions=actions,ui=ui,tools=tools}
        local function record(action)table.insert(actions,action)end
        function tools.GetTargetableBeeTypes()return bees end
        function tools.GetSettings(input)assert(input==stats);return input.Settings end
        function tools.HasChoices(v)return #v.BeeTypes>0 or v.Gifted or v.Mutation or #v.Rarities>0 end
        function tools.IsOn(v)return tools.HasChoices(v)end
        function ui.IsOpen()return f.editing==true end
        function ui.Init()f.initialized=true end
        function ui.Refresh()
            assert(f.initialized)
            for i,stroke in ipairs(strokes)do
                if bees[i]then stroke.Transparency=s.BeeTypeSet[bees[i].Name]and 0 or 1 end
            end
            box.GiftedRow.CheckBox.CheckMark.Visible=s.Gifted
            box.StopHigherRow.CheckBox.CheckMark.Visible=s.StopForHigher
            box.MutationRow.CheckBox.CheckMark.Visible=s.Mutation
            box.RarityRow.CheckBox.CheckMark.Visible=#s.Rarities>0
            box.OffButton.AutoButtonColor=tools.HasChoices(s)
            if f.afterRefresh then f.afterRefresh()end
        end
        function ui.ToggleBeeType(name)
            record(name)
            if f.noToggle then return end
            if s.BeeTypeSet[name]then
                s.BeeTypeSet[name]=nil;table.remove(s.BeeTypes,table.find(s.BeeTypes,name))
            else
                s.BeeTypeSet[name]=true;table.insert(s.BeeTypes,name)
            end
            s.HigherRarities=(#s.BeeTypes>0 and not (#s.BeeTypes==1 and s.BeeTypeSet.Spicy))and {"Mythic"}or{}
        end
        function ui.TurnOff()
            record("off")
            if f.noOff then return end
            s.BeeTypes={};s.BeeTypeSet={};s.Gifted=false;s.HigherRarities={};s.Rarities={};s.AnyRarity=false
        end
        function ui.SetUntilRarity(on)
            s.AnyRarity=on;s.Rarities=on and {'Rare','Epic','Legendary','Mythic'}or {}
        end
        function ui.ToggleRarity(name)s.AnyRarity=false;s.Rarities={name}end
        function ui.SetStopForHigher(on)
            assert(#s.HigherRarities>0);record("higher");if not f.noHigher then s.StopForHigher=on end
        end
        function ui.SetStopRarity(rarity)record("threshold");s.StopRarity=rarity end
        local function gifted()record("gifted");if not f.noGift then s.Gifted=not s.Gifted end end
        f.rows={{Enabled=true,Function=gifted}}
        local function connections(signal)
            assert(signal==box.GiftedRow.MouseButton1Click);return f.rows
        end
        local function load(module)
            if module==rs.AutoJellyTools then return tools end
            if module==rs.ClientStatTools then
                assert(f.dormantSetter,"Native dormant preference setter unavailable in this fixture")
                return {SetSetting=function(key,value)
                    assert(key==tools.IGNORE_HIGHER_SETTING and type(value)=="boolean")
                    record("dormant-higher");s.StopForHigher=not value
                end}
            end
            assert(module==rs.Gui.AutoJellySettingsBox);return ui
        end
        f.api=native.create(rs,{Get=function()return stats end},load,connections,sets)
        return f
    end
    for _,higher in ipairs({true,false})do
        local t=fixture()
        t.s.StopForHigher=higher
        local before=t.api.snapshot()
        t.api.begin({"Demo"},"initial")
        check(t.api.snapshot().higher,"Higher stop enabled during active roll")
        table.clear(t.actions)
        t.api.endStage()
        t.api.endStage()
        t.api.restore(before)
        local after=t.api.snapshot()
        check(after.higher==higher and not after.enabled and #after.selected==0,"Restore dormant preference through explicit OFF")
        check(table.concat(t.actions,",")==(higher and "off"or "higher,off"),"Restore once before clearing, with no dummy target")
    end
    do
        local t=fixture()
        t.s.StopForHigher=false
        local before=t.api.snapshot()
        t.api.begin({"Demo"},"initial")
        table.clear(t.actions)
        t.noHigher=true
        check(not pcall(t.api.endStage)and table.concat(t.actions,",")=="higher","Failed higher readback must not clear eligible choice")
        check(t.api.snapshot().selected[1]=="Demo","Unconfirmed restore keeps the original eligible selection")
        t.noHigher=false
        t.api.begin({"Spicy"},"discovery")
        check(not t.api.snapshot().higher and not t.api.read().canStopHigher,"Restore higher before a Mythic-only transition")
        t.api.endStage()
        t.s.StopForHigher=true
        table.clear(t.actions)
        check(not pcall(t.api.restore,before)and #t.actions==0,"Dormant mismatch cannot be reported restored or select a dummy bee")
    end
    local f=fixture()
    local api=f.api
    do
        local t=fixture()
        local result=t.api.beginAnyMythic('rarity-snapshot')
        check(result.enabled and result.untilMythic and not result.requireGiftedOnly and not next(result.selected),'Existing rarity snapshots remain restorable')
        t.api.endStage()
        check(not t.api.read().enabled,'Leaving any Mythic clears rarity mode')
        t.api.beginAnyMythic('rarity-snapshot')
        result=t.api.begin({'Demo'},'failsafe')
        check(not result.untilMythic and result.requireGiftedOnly and result.selected.Demo,'A later gifted stage deliberately removes rarity mode')
    end
    do
        local t=fixture();t.dormantSetter=true
        t.api.beginAnyMythic('prior-state')
        local before=t.api.snapshot()
        table.clear(t.actions)
        local result=t.api.beginAnyGifted('ssa-discovery')
        check(result.enabled and result.requireGiftedOnly and not result.untilMythic and not result.higher
            and not next(result.selected),'SSA uses Any Bee / Gifted with rarity and higher stop OFF')
        for _,action in ipairs(t.actions)do check(action~='Demo'and action~='Fire'and action~='Spicy','No dummy bee selection for dormant preference')end
        table.clear(t.actions);t.api.beginAnyGifted('ssa-discovery')
        check(#t.actions==0,'Repeated SSA setup leaves confirmed selections and modifiers alone')
        t.api.restore(before)
        check(t.api.read().untilMythic and t.api.read().higher==before.higher,'Restore previous rarity and dormant preference after verified work')
        t.api.begin({'Demo','Fire'},'preparation')
        result=t.api.beginAnyGifted('ssa-next')
        check(not next(result.selected)and result.requireGiftedOnly and not result.higher,'SSA transition deliberately clears previous multi-target set')
    end
    do
        local t=fixture()
        local result=t.api.begin({'Demo','Fire'},'failsafe')
        check(result.higher and result.stopRarity=='Mythic','Failsafes stop at Mythic without Legendary threshold')
        result=t.api.begin({},'legendary',{giftedOnly=true})
        check(result.enabled and result.requireGiftedOnly and next(result.selected)==nil,'Legendary preparation uses gifted option without selected species')
        result=t.api.begin({'Demo'},'recovery',{gifted=false})
        check(result.enabled and not result.requireGiftedOnly and result.higher and result.stopRarity=='Mythic','Normal recovery can use Mythic stop without gifted constraint')
    end
    do
        local t=fixture()
        local result=t.api.beginGiftedOrMythic('ssa-mixed')
        check(result.requireGiftedOnly and result.higher and result.stopRarity=='Mythic'and not result.untilMythic,'SSA keeps gifted requirement and unconditional Mythic stop')
        check(result.selected.Demo and result.selected.Fire and result.selected.Music and not result.selected.Spicy,'Select all eligible lower rarities without selecting Mythics')
        table.clear(t.actions);t.api.beginGiftedOrMythic('ssa-mixed')
        check(#t.actions==0,'Confirmed SSA mixed settings are not repeatedly toggled')
    end
    local before=api.snapshot()
    check(not before.enabled and before.higher and not api.read().canStopHigher,"Dormant higher preference does not enable Auto Jelly")
    api.endStage()
    check(#f.actions==0,"Already off requires no input")
    api.begin({"Demo","Fire"},"quota")
    local now=api.snapshot()
    check(now.enabled and now.requireGiftedOnly and now.higher and table.concat(now.selected,",")=="Demo,Fire","Confirm selected names, gifted and higher")
    table.clear(f.actions)
    api.begin({"Fire","Demo"},"quota")
    check(#f.actions==0,"Reordered goals never retoggle")
    api.begin({"Fire"},"quota")
    check(table.concat(f.actions,",")=="Demo"and api.snapshot().selected[1]=="Fire","Remove only completed target")
    table.clear(f.actions)
    for _,bad in ipairs({{},{"Basic"},{"Music","Music"},{"Absent"}})do
        check(not pcall(api.begin,bad,"other")and #f.actions==0,"Reject invalid choices before changing stages")
    end
    api.begin({"Music"},"other")
    check(f.actions[1]=="off"and not table.find(f.actions,"higher")and table.concat(api.snapshot().selected,",")=="Music","Stage change preserves disabled higher without redundant writes")
    api.restore(before)
    now=api.snapshot()
    check(not now.enabled and not now.requireGiftedOnly and #now.selected==0 and now.higher,"Restore inactive higher preference before clearing")
    f.ui.ToggleBeeType("Fire")
    before=api.snapshot()
    api.begin({"Music"},"legendary")
    f.s.StopRarity="Mythic"
    api.restore(before)
    now=api.snapshot()
    check(now.enabled and not now.requireGiftedOnly and now.higher and now.stopRarity==before.stopRarity
        and table.concat(now.selected,",")=="Fire","Restore previous active choices and threshold")
    f.noOff=true
    check(not pcall(api.endStage),"Unconfirmed native OFF fails")
    local function rejects(change,method,msg)
        local test=fixture()
        change(test)
        check(not pcall(test.api[method],{"Fire"}),msg)
        return test
    end
    rejects(function(t)t.editing=true end,"read","User editing settings blocks reads")
    rejects(function(t)t.box.BeeList.EpicGrid.FireButton=nil end,"read","Missing target control")
    rejects(function(t)table.insert(t.bees,t.bees[1])end,"read","Duplicate target controls")
    rejects(function(t)table.insert(t.strokes,t.strokes[1])end,"read","Unexpected extra highlight")
    rejects(function(t)t.s.BeeTypes={"Fire"}end,"read","Cache set mismatch")
    rejects(function(t)t.afterRefresh=function()t.strokes[1].Transparency=0 end end,"read","Highlight disagrees with cache")
    rejects(function(t)t.afterRefresh=function()t.box.GiftedRow.CheckBox.CheckMark.Visible=true end end,"read","Checkbox disagrees with cache")
    rejects(function(t)t.s.Mutation=true end,"read","Unexpected mutation modifier")
    rejects(function(t)t.s.Rarities={"Legendary"}end,"read","Unexpected rarity modifier")
    rejects(function(t)t.rows={}end,"begin","Missing gifted callback")
    rejects(function(t)t.rows[2]=t.rows[1]end,"begin","Ambiguous gifted callbacks")
    rejects(function(t)t.rows[1].Enabled=false end,"begin","Disabled gifted callback")
    rejects(function(t)t.noGift=true end,"begin","Unconfirmed gifted toggle fails")
    local failed=rejects(function(t)t.noToggle=true end,"begin","Unconfirmed selection fails")
    check(table.concat(failed.actions,",")=="Fire","Unconfirmed selection is never replayed")
    return {passed=passed}
end
