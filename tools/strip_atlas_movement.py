"""Remove movement exploits from the generated production Atlas source."""
from pathlib import Path
import re
p=Path(__file__).resolve().parents[1]/'artifacts/atlas_headless.lua'
s=p.read_text(encoding='utf-8')
def replace_region(start,end,replacement):
    global s
    a=s.index(start);b=s.index(end,a)
    s=s[:a]+replacement+s[b:]
replace_region('stopMovement = function()', '\nlocal threads =', '''stopMovement = function()
    local humanoid=getHumanoid()
    if humanoid.Health>0 then humanoid:MoveTo(getRootPart().Position)end
    state.break1=true
    if state.gyro then state.gyro:Destroy();state.gyro=nil end
end
''')
replace_region('\t\tlocal function v69(target)', '\n\t\tconnections:Add("collectibles"', '')
s=re.sub(r'\n\t\t\tif cfg.detected.fastraretween.*?\n\t\t\telseif u ==', '\n\t\t\tif u ==',s,count=1,flags=re.S)
replace_region('\t\ttweenTo = function(', '\n\tlocal nativeAtlasRouteWait', '') if '\t\ttweenTo = function(' in s else None
# Main movement function ends immediately before the native walking controller.
if '\ttweenTo = function(' in s:
    a=s.index('\ttweenTo = function(')
    b=s.index('\n\tend\n',a)+len('\n\tend\n')
    s=s[:a]+s[b:]
s=s.replace('local tweenTo\n','')
s=re.sub(r'if cfg.vars.movement ~= "Tween" then\s*(travelTo\([^\n]+\))\s*else\s*(?:target \+= Vector3.new\(0, 7, 0\)\s*)?tweenTo\([^\n]+\)\s*end',r'\1',s)
replace_region('\t\tTokenSpawn = function(tokenData)', '\n\t\tDupedTokenSpawn =', '''\t\tTokenSpawn = function(tokenData)
            local tokenEntry={Name=true,Position=tokenData.Pos,Rainbow=tokenData.Rainbow,Icon=tokenData.Icon}
            local list=tokenData.Icon=="rbxassetid://1629547638"and tracked.tokenlink or tracked.tokens
            list[tokenEntry]=true;threadCount+=1
            threads.list[threadCount]=task.delay(tokenData.Dur,function()if tracked then list[tokenEntry]=nil end end)
        end,
''')
s=re.sub(r'\n\t\t\tif useTween then.*?\n\t\t\tend\n', '\n',s,count=1,flags=re.S)
s=s.replace('if not useTween then','if true then').replace('useTween','unusedMovementOption')
replace_region('\t\t\t\tlocal Movement = config.AddFolder("Movement")', '\n\t\t\t\tMovement.AddButton("Copy Discord"', '''\t\t\t\tlocal Movement=config.AddFolder("Movement")
                local Settings=config.AddFolder("Settings",true)
                cfg.vars.movement="Walk"
                controls["Use Red Cannon"]=Movement.AddSwitch("Use Red Cannon",function(v)setCannonPaths(v)end,"vars","cannon")
                Movement.AddSwitch("Use Jump Shortcuts",function(v)setJumpPaths(v)end,"vars","jumpshortcuts")
''')
replace_region('\t\t\t\tlocal function flyTo(', '\n\t\t\t\tlocal eggIconIds =', '')
s=re.sub(r'task.wait\(cfg.vars.tweenspeed > 20 and 6 or cfg.vars.tweenspeed > 10 and 4 or 2\)', 'task.wait(2)',s)
s=s.replace('pcall(tweenTo, stickerPart.Position)','pcall(travelTo, stickerPart.Position,"Sticker")')
s=s.replace('local TweenService = getService("TweenService")\n','')
s=s.replace('cfg.vars.movement ~= "Tween"','true').replace('cfg.vars.movement == "Tween"','false')
s=s.replace('cfg.detected.fastshowertween','false').replace('cfg.detected.fastcoconuttween','false')
# Keep only the native walking combat implementation, not a disabled second method.
# Legacy local combat platforms bypassed real map geometry. Keep Stick Bug's
# existing grounded farming/avoidance branch and the real Tunnel Bear approach.
replace_region('\t\t\tlocal platform = state.platform\n\t\t\tlocal now = os.clock()',
               '\n\t\t\tthreads:Cancel("stickbugfield")', '\t\t\tlocal now=os.clock()\n')
replace_region('\n\t\t\t\t\tif not v126 then\n',
               '\n\t\t\t\t\t\tif getFieldAt(getRootPart().Position) ~= currentField then',
               '\n\t\t\t\t\tdo\n')
replace_region('\t\t\t\t\tif cfg.vars.movement == "Walk" then\n\t\t\t\t\t\tlocal platform = state.platform',
               '\n\t\t\t\t\treportStatus(3)\n\t\t\t\t\tlogger.log("Killing Tunnel Bear")', '')
for signature in ('if cfg.combat.commandomethod ~= "Tween" then','if cfg.combat.crabmethod ~= "Tween" then'):
    start=s.index(signature)
    line=s.rfind('\n',0,start)+1;indent=s[line:start]
    other=s.index('\n'+indent+'else\n',start)
    end=s.index('\n'+indent+'end\n',other)
    body=start+len(signature)
    s=s[:start]+'do'+s[body:other]+s[end:]
replace_region('\t\t\t\tlocal crabMethodDropdown = nil', '\n\t\t\t\tcrabFolder.AddSwitch("Auto Oil"', '\t\t\t\tcfg.combat.crabmethod="Walk"\n')
s=re.sub(r'^.*commandoFolder.AddDropdown\("Kill Method".*\n','',s,flags=re.M)
s=re.sub(r'^.*stickBugFolder.AddSwitch\("Tween In Circle".*\n','',s,flags=re.M)
s=re.sub(r'\n\t\tif cfg.misc.autorejoin2 then.*?\n\t\tend', '',s,count=1,flags=re.S)
s=re.sub(r'\n\tconnections:Add\("reconnect", TeleportService.TeleportInitFailed:Connect\(function\(\).*?\n\tend\)\)', '',s,count=1,flags=re.S)
s=s.replace('local TeleportService = getService("TeleportService")\n','')
# This option deleted fences, invisible walls, hive supports and navigation links.
# Remove the entire destructive map callback; it must never bypass collisions.
replace_region('\t\t\t\tantiLagFolder.AddSwitch("Destroy Decorations",', '\n\t\t\t\tdestroyTexturesSwitch.Set', '\t\t\t\tcfg.antilag.decorations=false\n')
# Legacy saved speed/movement fields are discarded, never applied.
s=re.sub(r'^\s*(?:walkspeedenabled|walkspeed|walkdynamic|walkspeed2|tweenspeed|fastraretween|fastshowertween|fastcoconuttween)\s*=.*\n','',s,flags=re.M)
s=s.replace('gentleTween','unusedArrivalOption').replace('fasttween','collectionBusy').replace('stopfasttween','collectionHold')
s=s.replace('Tween = true','WalkUnavailable = true')
s=s.replace('tweenTo','travelTo')
if re.search(r'TweenService|WalkSpeed\s*=|Instance.new\("AlignPosition"\)|noclip|\bCanCollide\s*=|platform.Position\s*=',s):
    raise RuntimeError('Production Atlas still contains a movement exploit')
p.write_text(s,encoding='utf-8')

