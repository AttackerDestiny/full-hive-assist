return function(runtime)
    local n=0;local function check(v,m)assert(v,m);n+=1 end
    local body=assert(runtime:match("(local function syncHideTokens%(%).-)\nlocal function assertAtlasPaused"))
    local make=assert(loadstring("return function(H)local Config,Report,env=H.config,H.report,H.env;local hideTokensKnown,hideTokensDirty,hideTokensBusy=H.known,H.known,false;local function atlasAccess(f)return f()end;local function atlasNamedToggleRaw(label,key)assert(label=='Hide Tokens'and key=='tokens');assert(not H.missing,'missing');return H.row end;local function setAtlasNamedToggle(label,key,v)H.writes+=1;if not H.reject then H.row.Cell.tokens=v;H.row.Button.Text=v and utf8.char(10003)or ''end end;local function saveSettings()H.saves+=1 end;"..body.." return {step=syncHideTokens,request=function(v)Config.HideTokens=v;hideTokensKnown=true;hideTokensDirty=true end}end"))()
    local function host(actual,known,desired)
        return {config={HideTokens=desired},report={},env={FullHivePending={Name='unchanged'}},known=known,writes=0,saves=0,row={Cell={tokens=actual},Key='tokens',Button={Text=actual and utf8.char(10003)or ''}}}
    end
    local H=host(true,false,false);local c=make(H);c.step()
    check(H.writes==0 and H.config.HideTokens and H.report.HideTokens.Enabled,"First run adopts existing Atlas setting without toggling")
    c.request(false);c.step()
    check(H.writes==1 and H.row.Cell.tokens==false and H.report.HideTokens.Enabled==false,"Off uses native Atlas callback and confirms its checkbox")
    c.step();check(H.writes==1,"Stable setting is idempotent")
    H.row.Cell.tokens=true;H.row.Button.Text=utf8.char(10003);c.step()
    check(H.config.HideTokens and H.writes==1,"External Atlas change syncs back without fighting user")
    check(H.env.FullHivePending.Name=='unchanged',"Visibility never clears an item or stats request")
    H=host(false,true,true);c=make(H);c.step()
    check(H.writes==1 and H.report.HideTokens.Enabled,"Saved preference applies once at startup")
    H=host(false,true,true);H.missing=true;c=make(H);c.step()
    check(H.writes==0 and H.report.HideTokens.Error and H.report.HideTokens.Enabled==nil,"Missing control reports unavailable without claiming success")
    H.missing=false;c.step();check(H.report.HideTokens.Enabled==true,"Pending preference retries when Atlas becomes available")
    H=host(false,true,true);H.reject=true;c=make(H);c.step()
    check(H.report.HideTokens.Error and H.report.HideTokens.Enabled==nil,"Rejected switch never claims confirmed state")
    H=host(false,true,true);H.config.DryRun=true;c=make(H);c.step()
    check(H.writes==0 and H.report.HideTokens.Enabled==false,"Dry run preserves actual Atlas state")
    return {passed=n}
end
