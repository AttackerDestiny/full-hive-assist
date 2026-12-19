return function(create)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local a,b={Vector=true},{Vector=true}
 local bucket={token={[1]=a},tokenlink={[2]=b}}
 local state={field={['Coconut Field']=bucket},tokensmap={[1]={'Coconut Field','token',nil,nil,30,'123'},[2]={'Coconut Field','tokenlink',nil,nil,30,'456'}},dupedtokens={}}
 local now,searches=0,0;local owner={};local list={state}
 local get=create({anchor=function()return owner end,clock=function()return now end,
  vector=function(v)return type(v)=='table'and v.Vector==true end,tables=function()searches+=1;return list end})
 local filter,view,detected=get();local token,link
 for item in pairs(view.tokens)do token=item end;for item in pairs(view.tokenlink)do link=item end
 check(detected and token.ID==1 and token.Position==a and token.Icon=='rbxassetid://123','Mirror only verified native ID/position/icon data')
 check(link.ID==2 and link.Position==b,'Native token links retain their separate category')
 filter.TokenSpawn({ID=1});check(state.tokensmap[1][6]=='123'and bucket.token[1]==a,'Renderer suppression verifies the already tracked spawn without feeding or rewriting Atlas data')
 check(not pcall(filter.TokenSpawn,{ID=99}),'Untracked renderer spawn fails so the original rendering can proceed')
 view.tokens[token]=nil;view.Refresh();check(view.tokens[token]==nil and state.tokensmap[1]~=nil,'A reached local mirror token is not reinserted or deleted from Atlas')
 state.tokensmap[1]=nil;bucket.token[1]=nil;view.Refresh()
 state.tokensmap[1]={'Coconut Field','token',nil,nil,60,'123'};bucket.token[1]=a;view.Refresh()
 local found=false;for item in pairs(view.tokens)do found=found or item.ID==1 end
 check(found,'Native ID removal retires the old local visitation mark')
 get();check(searches==1,'Native tracker discovery is cached for the verified UI owner')
 now=100;view.Refresh();check(next(view.tokens)==nil and next(view.tokenlink)==nil,'Expired native entries are removed from the mirror without changing source state')
 check(state.tokensmap[1]~=nil,'Expiry cleanup never edits the native token map')
 owner=nil;local _,_,native=get();check(not native,'Atlas1.0 uses its original token bridge')
 owner={};list={state,{field=state.field,tokensmap={},dupedtokens={}}}
 check(not pcall(get),'Ambiguous native tracker states fail closed')
 return {passed=n}
end
