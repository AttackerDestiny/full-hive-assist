"""Finish the visible walk-only Atlas build. No headless renderer is imported."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[1]
p=ROOT/'artifacts/atlas_visible.lua'
s=p.read_text(encoding="utf-8").replace('\r\n','\n')
# The old native initialization checkpoints become the same measured scheduler.
a=s.index('local atlasStartupLastYield = os.clock()');b=s.index('gameApi.Setup = function(api)',a)
helper=(ROOT/'atlas_visible_startup.luau').read_text(encoding='utf-8').replace('cooperative-2','visible-walk-1')
s=s[:a]+helper+'\nlocal function atlasStartupCheckpoint(stage,force) wallahiStartupCheckpoint(stage,stage=="ui-ready")end\n'+s[b:]
s=s.replace('atlasStartupRequire(','wallahiStartupRequire(')
# Preserve the native identity/task ownership, but remove the yielding C wrapper.
a=s.index('gameApi.SetupSecureCall = function()');b=s.index('-- Select a live, accessible tracked planter',a)
secure=(ROOT/'atlas_secure_call.luau').read_text(encoding='utf-8')
code="""local startPaused=getgenv().WallahiStartPaused
getgenv().WallahiStartPaused=nil
if type(startPaused)=="boolean"then state.stop=startPaused end
local createVisibleNativeCall=(function()
__FACTORY__
end)()
gameApi.SetupSecureCall=function()
 if not secureCall then secureCall=createVisibleNativeCall({identity=setthreadidentity,wait=task.wait,
  spawn=function(fn)threadCount+=1;local worker=task.spawn(fn);threads.list[threadCount]=worker;return worker end})end
end

""".replace('__FACTORY__',secure)
s=s[:a]+code+s[b:]
s=s.replace('visible-walk-1','visible-walk-2')

# Export only the real visible UI's existing native setters and verified reads.
registry="""local wallahiVisibleControls={Rows={}}
getgenv().WallahiVisibleControls=wallahiVisibleControls
local function wallahiRegisterControl(label,key,cell,button,read,set)
 if not key or type(cell)~="table"then return end
 local id=label..":"..key
 if wallahiVisibleControls.Rows[id]then wallahiVisibleControls.Rows[id]=false;return end
 wallahiVisibleControls.Rows[id]={Button=button,Key=key,NativeDirect=true,Read=read,Set=set}
end
"""
s=s.replace('gameApi.Setup = function(api)',registry+'\ngameApi.Setup = function(api)',1)
s=s.replace('return switchApi','''wallahiRegisterControl(text,configKey,configTable,switch,function()
                    assert(switch.Parent and configTable[configKey]==isOn,"Native checkbox changed")
                    assert(switch.Text==(isOn and utf8.char(10003)or""),"Native checkbox disagrees")
                    return isOn
                end,switchApi.Set)
                return switchApi''')
s=s.replace('return sliderApi','''wallahiRegisterControl(sliderTitle,configKey,configTable,button,function()
                    local current=configTable[configKey]
                    assert(button.Parent and tonumber(value.Text)==current,"Native slider disagrees")
                    return current
                end,sliderApi.Set)
                return sliderApi''')

# Yield at UI construction boundaries too.
s=re.sub(r'(^[\t ]*(?:ui|tabApi|folderApi)\.[A-Za-z_]+\s*=\s*function\([^\n]*\)[\t ]*$)',lambda m:m[1]+'\n\twallahiStartupCheckpoint("building UI",false)',s,flags=re.M)
# Split only the original node/link literals, never alter their values.
def fields(text):
 result=[];start=1;depth=0;q=None;esc=False
 for i in range(1,len(text)-1):
  c=text[i]
  if q:
   if esc:esc=False
   elif c=='\\':esc=True
   elif c==q:q=None
  elif c in ('"',"'"):q=c
  elif c in '{([':depth+=1
  elif c in '})]':depth-=1
  elif c==','and depth==0:
   v=text[start:i].strip()
   if v:result.append(v)
   start=i+1
 v=text[start:-1].strip()
 if v:result.append(v)
 return result
# Preserve literal waypoint entries while adding cooperative construction boundaries.
for name in ('pathNodes','pathLinks'):
 marker='\n\t'+name+' = {'
 a=s.index('{',s.index(marker));depth=0;q=None;esc=False;b=None
 for j in range(a,len(s)):
  c=s[j]
  if q:
   if esc:esc=False
   elif c=='\\':esc=True
   elif c==q:q=None
  elif c in ('"',"'"):q=c
  elif c=='{':depth+=1
  elif c=='}':
   depth-=1
   if depth==0:b=j+1;break
 assert b
 lines=['(function()','local values={}'];implicit=1;seen=set()
 for i,item in enumerate(fields(s[a:b]),1):
  m=re.match(r'^\[(\d+)\]\s*=\s*(.*)$',item,re.S)
  if m:index,value=int(m[1]),m[2]
  else:index,value=implicit,item;implicit+=1
  assert index not in seen;seen.add(index)
  lines.append(f'values[{index}]={value}')
  if i%32==0:lines.append(f'wallahiStartupCheckpoint("{name}",false)')
 lines+=['return values','end)()'];s=s[:a]+'\n'.join(lines)+s[b:]

# Basic balanced argument reader, preserving the exact target/property expressions.
def call_end(text,start):
 depth=0;q=None;esc=False
 for i in range(start,len(text)):
  c=text[i]
  if q:
   if esc:esc=False
   elif c=='\\':esc=True
   elif c==q:q=None
  elif c in ('"',"'"):q=c
  elif c=='(':depth+=1
  elif c==')':
   depth-=1
   if depth==0:return i
 raise ValueError('Unclosed call')
def args(text):return fields('{'+text+'}')
# UI fades/slides become immediate native GUI property assignments.
needle='TweenService:Create('
while needle in s:
 a=s.index(needle);o=a+len(needle)-1;e=call_end(s,o);parts=args(s[o+1:e]);assert len(parts)==3
 end=e+1
 if s.startswith(':Play()',end):end+=7
 s=s[:a]+'applyUIProperties('+parts[0]+','+parts[2]+')'+s[end:]
s=re.sub(r'^\s*tween:(?:Play|Cancel)\(\)\s*\n','\n',s,flags=re.M)
s=re.sub(r'^\s*tween\.Completed:Wait\(\)\s*\n','\n',s,flags=re.M)
s=s.replace('local v78 = TweenService','local v78 = nil').replace('local create = TweenService.Create','local create = nil')
s=re.sub(r'local tweenInfo = TweenInfo.new\([^\n]*\)','',s)
s=s.replace('create(v78, v79, tweenInfo, v80):Play()','applyUIProperties(v79,v80)')
for method,keys in [('TweenSizeAndPosition',('Size','Position')),('TweenSize',('Size',)),('TweenPosition',('Position',))]:
 pattern=re.compile(r'([A-Za-z_][\w.]*)\:'+method+r'\(')
 while (m:=pattern.search(s)):
  o=m.end()-1;e=call_end(s,o);parts=args(s[o+1:e]);assert len(parts)>=len(keys)
  assignments=';'.join(m[1]+'.'+k+'='+parts[i]for i,k in enumerate(keys))
  s=s[:m.start()]+assignments+s[e+1:]
s=s.replace('local TweenService = getService("TweenService")','local function applyUIProperties(object,properties) for key,value in pairs(properties)do object[key]=value end end')
# Hive conversion must observe one command's actual outcome before another.
conversion=(ROOT/'atlas_hive_conversion.luau').read_text(encoding='utf-8')
host="""local observeHiveConversion=(function()
__FACTORY__
end)()({env=getgenv(),owner=localPlayer.UserId,job=game.JobId,clock=os.clock,
 facts=function()
  local hive=localPlayer.Honeycomb.Value;local stats=gameApi:Cache();local balloon=stats.HiveBalloon
  return{hive=hive,platform=hive and hive.Platform.Value,phase=hive and hive.Phase.Value,
   pollen=stats.Pollen or 0,balloon=type(balloon)=="table"and(balloon.Pollen or 0)or 0}
 end,
 prompt=function(platform)return secureCall(require(game.ReplicatedStorage.Activatables.Hives).ButtonText,localPlayer,platform)end,
 search=function()return secureCall(require(game.ReplicatedStorage.Activatables.Hives).Search,localPlayer)end,
 fire=function(platform)secureCall(gameApi.Hives,localPlayer,platform)end})
""".replace('__FACTORY__',conversion)
s=s.replace('convertHoney = function()',host+'\nconvertHoney = function()',1)
a=s.index('local activateResult = input:pressActivateButton()',s.index(host));b=s.index('\n\t\t\t\tend)',a)
s=s[:a]+'''local conversionState=observeHiveConversion()
                    if conversionState=="empty"then v124=true
                    elseif conversionState=="needs-position"then error("Native owned-hive interaction area is not confirmed",0)
                    elseif conversionState=="unavailable"then error("Native owned-hive conversion is unavailable",0)end
                    -- pending/making: remain here, observe silently, never toggle again.
'''+s[b:]

# Re-evaluate a walking destination when a newly observed warning makes it unsafe.
a=s.index('logger.log("Killing Coconut Crab")');b=s.index('if not (not combat.killcommando',a)
crab=s[a:b]
crab=crab.replace('local target2 = nil','local target2 = nil\n                        local crabMoveAt=0')
crab=crab.replace('nextMoveTime','crabMoveAt')
needle='local constraints = { nowait = true, avoid = v135, skipoverlap = true }'
assert needle in crab
crab=crab.replace(needle,'if target2 and isPathClear(target2,v135,true,true)then v133=nil;target2=nil end\n                                '+needle)
s=s[:a]+crab+s[b:]
s=s.replace('local tween = applyUIProperties','local visualUpdate = applyUIProperties')

# Saved preferences cannot restore removed movement methods or Night tasks.
s=s.replace('toyUse.Do = function(toySelf, name, v141)','toyUse.Do = function(toySelf, name, v141)\n            if name=="Night Memory Match"then return end')
s=s.replace('switch.MouseButton1Click:Connect(function()', 'switch.MouseButton1Click:Connect(function()\n                    if configSource=="memorymatch"and configKey=="night"then return end',1)
s=s.replace('switchApi.Set = function(newState)','switchApi.Set = function(newState)\n                    if configSource=="memorymatch"and configKey=="night"then newState=false end',1)
# Discard removed preferences after every saved preset merge, before workers start.
sanitizer="""local function wallahiSanitizePreferences()
 cfg.vars.movement="Walk"
 for _,key in ipairs({"walkspeedenabled","walkspeed","walkspeed2","walkdynamic","tweenspeed"})do cfg.vars[key]=nil end
 cfg.combat.crabmethod="Walk";cfg.combat.commandomethod="Walk"
 cfg.memorymatch.night=false
 if cfg.detected then cfg.detected.fastraretween=nil;cfg.detected.fastshowertween=nil;cfg.detected.fastcoconuttween=nil end
end
wallahiSanitizePreferences()
"""
s=s.replace('local cache = {}',sanitizer+'\nlocal cache = {}',1)
s=s.replace('mergeTable(cfg, result)','mergeTable(cfg, result);wallahiSanitizePreferences()')
s=s.replace('movement = "Tween"','movement = "Walk"')
# Removed movement features no longer offer a dependency on that movement mode.
s=re.sub(r'if not \(not options or not options\.Tween or cfg\.vars\.movement ~= "Walk"\) then.*?elseif not \(not options or not options\.Hook', 'if not (not options or not options.Hook',s,count=1,flags=re.S)
s=re.sub(r'if not isOn and options and options\.Tween and cfg\.vars\.movement == "Walk" then.*?elseif not isOn and options and options\.Hook','if not isOn and options and options.Hook',s,count=1,flags=re.S)
# Optional executable add-ons are outside the reviewed walk-only build.
s=s.replace('return loadstring(game:HttpGet(getUrl("hivehub.lua")))()','return warn("External hive add-on is unavailable in the walk-only build")')
s=s.replace('loadstring(game:HttpGet("https://raw.githubusercontent.com/Developer-Ural/AncientHUB/refs/heads/main/main.script"))()','warn("This standalone build supports Bee Swarm Simulator only")')

# Avoid reloading an unreviewed original movement build via this build's Reload button.
s=s.replace('loadstring(game:HttpGet(getUrl("script.lua")))()','loadstring(game:HttpGet("https://raw.githubusercontent.com/AttackerDestiny/wallahi/main/loader.lua"))()')
assert 'FullHiveAtlasHeadless'not in s and 'createHeadlessControls'not in s
assert not re.search(r'WalkSpeed\s*=|(?<!Respect)CanCollide\s*=|CanTouch\s*=|TweenService|TweenInfo|Instance.new\("(?:AlignPosition|AlignOrientation|BodyVelocity|BodyPosition)"\)',s)
p.write_text(s,encoding='utf-8',newline='\n')
