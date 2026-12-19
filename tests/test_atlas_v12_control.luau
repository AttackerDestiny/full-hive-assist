return function(create)
 local n=0;local function check(v,m)assert(v,m);n+=1 end
 local function fixture(detachedBinding)
  local root={};local now,searches,clicks=0,0,0;local callbacks,values={},{}
  local function instance(v,k)return type(v)=='table'and(v.Class==k or k=='GuiObject'and(v.Class=='Frame'or v.Class=='TextButton'))end
  local function control(text,config,key)
   local frame={Class='Frame',Parent={},Attached=true};function frame:IsDescendantOf(p)return self.Attached and p==root end
   local b={Class='TextButton',Text='',Parent=frame,MouseButton1Click={}}
   local title={Class='TextLabel',Text=text,Parent=b}
   local m={Text=text,TextButton=b,Title=title,Instance=frame,Toggled=false,Value1=config,Value2=key}
   local function click()clicks+=1;m.Toggled=not m.Toggled;b.Text=m.Toggled and utf8.char(10003)or'';if config then config[key]=m.Toggled end end
   callbacks[b.MouseButton1Click]={{Function=click}};values[click]={m}
   return m
  end
  local pause=control('Stop Everything');local config={prog=false,farmfireflies=false,crab=false}
  local prog=control('Auto Progression',config,'prog');local fireflies=control('Farm Fireflies',config,'farmfireflies');local crab=control('Auto Kill Coconut Crab',config,'crab')
  local r={home={stop_everything=pause},farming={fireflies=fireflies},toys={prog=prog},combat={crab=crab},uicolor={}}
  local button={Class='TextButton',Text='   Field: Pine Tree Forest'};local cfg={field1='Pine Tree Forest'}
  local option={Class='TextButton',MouseButton1Click={}}
  callbacks[option.MouseButton1Click]={{Function=function()clicks+=1;cfg.field1='Sunflower Field';button.Text='   Field: Sunflower Field'end}}
  r.farming.field1={Value1=cfg,Value2='field1',Button=button,Items={['Sunflower Field']={option}}}
  local tables={r}
  local api=create({root=function()return root end,attached=function(part)return detachedBinding==true and part==pause.Instance end,clock=function()return now end,wait=function(dt)now+=dt end,
   instance=instance,tables=function()searches+=1;return tables end,connections=function(signal)return callbacks[signal]or{}end,
   values=function(f)return values[f]or{}end})
  return {api=api,r=r,pause=pause,prog=prog,config=config,values=values,callbacks=callbacks,
   counts=function()return searches,clicks end,time=function(v)now=v end,tables=function(v)tables=v end}
 end
 local f=fixture();local row,_,detected=f.api.named('Stop Everything')
 check(detected and row.Cell==f.pause and row.Key=='Toggled','Pause binds the native switch state instead of old one-element cells')
 local before,after=f.api.set(row,true);check(not before and after and f.pause.TextButton.Text==utf8.char(10003),'Native click synchronizes Stop Everything checkbox')
 f.api.set(row,true);local searches,clicks=f.counts();check(clicks==1,'Idempotent desired pause does not click twice')
 f.api.set(row,false);check(f.pause.Toggled==false,'Native pause can be restored to the original state')
 for _=1,50 do f.api.named('Farm Fireflies','farmfireflies')end
 searches=f.counts();check(searches==1,'Positive registry remains cached through ordinary polling')
 local fire=f.api.named('Farm Fireflies','farmfireflies');f.api.set(fire,true)
 check(f.config.farmfireflies and fire.Cell.Toggled,'Named switch uses native callback and actual config proof')
 local crab=f.api.named('Auto Kill Coconut Crab','crab');f.api.set(crab,true)
 check(f.config.crab,'Coconut Crab uses the new crab config key')
 local rows=f.api.rows({['Auto Progression']=true,['Farm Fireflies']=true})
 check(#rows==2 and rows[1].Name=='Auto Progression','Spender controls resolve from their canonical grouped registry')
 local selected,_,yes=f.api.field();check(yes and selected=='Pine Tree Forest','Main field reads Field1 native config and UI together')
 selected=f.api.field('Sunflower Field');check(selected=='Sunflower Field','Main field option invokes its native GUI callback')
 check(not pcall(f.api.field,'Missing Field'),'Unavailable field cannot fabricate a switch')
 f.config.prog=true
 check(not pcall(f.api.named,'Auto Progression'),'UI/config disagreement blocks control use')
 f=fixture();f.pause.TextButton.Text=utf8.char(10003)
 check(not pcall(f.api.named,'Stop Everything'),'Checkbox disagreement does not infer a native pause')
 f=fixture();f.tables({});local missing,_,native=f.api.named('Stop Everything')
 check(missing==nil and not native,'Atlas1.0 remains eligible for its legacy discovery path')
 for _=1,50 do f.api.named('Stop Everything')end
 searches=f.counts();check(searches==1,'Negative discovery has a cooldown instead of repeated GC scans')
 f.time(6);f.api.named('Stop Everything');searches=f.counts();check(searches==2,'Unavailable registry is retried after cooldown')
 f=fixture();f.pause.Instance.Attached=false
 missing,_,native=f.api.named('Stop Everything');check(not missing and not native,'Detached old registry cannot control a live Atlas session')
 f=fixture(true);f.pause.Instance.Attached=false
 row,_,native=f.api.named('Stop Everything')
 check(native and row.Cell==f.pause,'Exact native tab callback binding proves detached active Home contents')
 f.api.set(row,true);check(f.pause.Toggled,'Detached native Home switch remains callable and verified')
 f=fixture();local second=fixture();f.tables({f.r,second.r})
 -- Both fixtures must point at the same actual UI root for the ambiguity test.
 second.pause.Instance.IsDescendantOf=function()return true end
 check(not pcall(f.api.named,'Stop Everything'),'Multiple live native registries fail closed')
 f=fixture();row=f.api.named('Stop Everything')
 row.Callback=function()end
 check(not pcall(f.api.set,row,true)and f.pause.Toggled==false,'A callback without a confirmed checkbox transition cannot succeed')
 return {passed=n}
end
