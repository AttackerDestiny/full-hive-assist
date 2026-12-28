-- Native Gumdrop portal; no long flight, direct teleport call or uncertain retry.
return function(H)
    local function freshTouch(part,baseline)
        local stamp=H.touch()
        if type(stamp)~="number"or stamp<=baseline then return end
        local age=H.serverTime()-stamp
        if age>=0 and age<2 and H.ready(part) then return stamp end
    end
    local function contact(part)
        H.land(part)
        local baseline=H.touch()
        if type(baseline)~="number"or H.pending()or not H.jump(part) then return end
        -- A single jump can reach the server well after ten seconds. Give
        -- replication the same window as Atlas, never loosen stamp freshness.
        local deadline=H.clock()+35
        while H.clock()<deadline do
            H.wait(.25)
            if H.clock()>deadline or H.pending()or not H.ready(part)then return end
            local stamp=freshTouch(part,baseline)
            if stamp then return stamp,baseline end
        end
    end
    local function enter()
        assert(not H.pending(),"Unresolved request before Gummy Lair entry")
        local previous=H.env.FullHiveGummyEntryReceipt
        assert(not previous or previous.State=="verified","Earlier Gumdrop entry needs reconciliation")
        if H.inside()then return true end
        local s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 then return false end
        local part=H.part();if not part then return false end
        if H.move(part)==false then return false end
        H.near(part)
        s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 or H.pending()then H.release();return false end
        local touch,baseline=contact(part)
        if not touch or not H.canActivate()or H.pending()or H.stock()~=s.Eggs.Gumdrops
            or not freshTouch(part,baseline)then H.release();return false end
        H.near(part)
        local receipt={Kind="gummy-lair-entry",Owner=H.owner,Job=H.job,Before=s.Eggs.Gumdrops,State="pending",TouchTime=touch}
        H.env.FullHiveGummyEntryReceipt=receipt
        H.env.FullHiveUncertain=receipt;H.env.FullHivePending=receipt
        local ok,err=pcall(H.fire)
        if H.env.FullHivePending==receipt then H.env.FullHivePending=nil end
        assert(ok,"Gumdrop entry request uncertain: "..tostring(err))
        -- Watch local replication first. A delayed transfer must not turn
        -- into repeated stats requests or a second activation.
        local deadline=H.clock()+35
        while H.clock()<deadline do
            H.wait(0.25)
            if H.inside()and H.stock()==receipt.Before-1 then
                local after=H.refresh()
                if after.Eggs.Gumdrops~=receipt.Before-1 or not H.inside()then break end
                assert(H.env.FullHiveUncertain==receipt,"Gumdrop entry receipt changed")
                receipt.State="verified";receipt.After=after.Eggs.Gumdrops
                H.env.FullHiveUncertain=nil;return true
            end
        end
        error("Gumdrop entry unconfirmed; receipt retained without retry",0)
    end
    return enter,contact
end
