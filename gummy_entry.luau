-- Native Gumdrop portal; no long flight, direct teleport call or uncertain retry.
return function(H)
    return function()
        assert(not H.pending(),"Unresolved request before Gummy Lair entry")
        local previous=H.env.FullHiveGummyEntryReceipt
        assert(not previous or previous.State=="verified","Earlier Gumdrop entry needs reconciliation")
        if H.inside()then return true end
        local s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 then return false end
        local part=H.part();if not part then return false end
        H.move(part);H.near(part)
        H.land(part)
        H.jump(part) -- One native jump into the portal prompt volume; never a spending retry.
        local ready=false
        for _=1,40 do
            H.wait(0.25)
            if H.ready(part)then ready=true;break end
        end
        if not ready then H.release();return false end
        s=H.refresh()
        if not H.allowed(s)or (s.Eggs.Gumdrops or 0)<1 or H.pending()or not H.canActivate()or not H.ready(part)then H.release();return false end
        H.near(part)
        local receipt={Kind="gummy-lair-entry",Owner=H.owner,Job=H.job,Before=s.Eggs.Gumdrops,State="pending"}
        H.env.FullHiveGummyEntryReceipt=receipt
        H.env.FullHiveUncertain=receipt;H.env.FullHivePending=receipt
        local ok,err=pcall(H.fire)
        if H.env.FullHivePending==receipt then H.env.FullHivePending=nil end
        assert(ok,"Gumdrop entry request uncertain: "..tostring(err))
        for _=1,40 do
            H.wait(0.25);local after=H.refresh()
            if after.Eggs.Gumdrops==receipt.Before-1 and H.inside()then
                assert(H.env.FullHiveUncertain==receipt,"Gumdrop entry receipt changed")
                receipt.State="verified";receipt.After=after.Eggs.Gumdrops
                H.env.FullHiveUncertain=nil;return true
            end
        end
        error("Gumdrop entry unconfirmed; receipt retained without retry",0)
    end
end
