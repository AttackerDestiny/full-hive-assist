$ErrorActionPreference='Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try{
    $access=Get-Content atlas_npc_access.luau -Raw
    $claim=Get-Content atlas_npc_claim.luau -Raw
    $source=Get-Content artifacts/atlas_startup_yield.lua -Raw
    $body=@'
        -- NPC_ACCESS_BEGIN
        local createNPCAccess=(function()
__ACCESS__
        end)()
        local createNPCClaim=(function()
__CLAIM__
        end)()
        local nativeNPCReport={Owner=localPlayer.UserId,Job=game.JobId,State="installed",Source=true,Admission={},Dialogs={}}
        ((getgenv and getgenv())or _G).AtlasNPCClaimFix=nativeNPCReport
        local npcAccess=createNPCAccess({mode=function()return cfg.vars.movement end,position=function()return getRootPart().Position end,
            support=function()
                local opt=RaycastParams.new();opt.FilterType=Enum.RaycastFilterType.Exclude;opt.FilterDescendantsInstances={localPlayer.Character}
                opt.RespectCanCollide=true;local hit=workspace:Raycast(getRootPart().Position,Vector3.new(0,-10,0),opt);return hit and hit.Instance
            end,
            signature=function()
                local s=gameApi.ClientStatCache:Get();local keys={}
                for name,value in pairs(s.Badges or{})do keys[#keys+1]=name..":"..tostring(value)end;table.sort(keys)
                return tostring(cfg.vars.cannon)..":"..tostring(cfg.vars.jumpshortcuts)..":"..tostring(getHumanoid().JumpPower)..":"..tostring(s.UnlockedCells)..":"..table.concat(keys,",")
            end,
            path=function(from,to)return findPath(from,to,cfg.vars.cannon==true)end,
            report=function(label,allowed,signature)nativeNPCReport.Admission[label]={Allowed=allowed,Signature=signature}end})
        local v132=createNPCClaim({npc=function(label)return label=="Onett"and(workspace.NPCs:FindFirstChild("Onett With Stickers")or workspace.NPCs.Onett)or workspace.NPCs:FindFirstChild(label)end,
            position=function()return getRootPart().Position end,access=npcAccess,travel=goTo,dialog=gameGui.Dialog,skip=skipDialog,
            visited=function(name)return(gameApi.ClientStatCache:Get().NPCs or{})[name]end,
            log=function(label)logger.log("Auto Quest: Claiming",label)end,
            activate=function(npc)
                assert(distanceTo(npc.Platform.Position)<=12,"NPC is no longer nearby")
                local previous=getthreadidentity();setthreadidentity(5);local ok,why=pcall(gameApi.NPCs,localPlayer,npc);setthreadidentity(previous);assert(ok,why)
            end,
            dialogOpened=function()
                local event=Instance.new("BindableEvent");local done=false
                local c=gameGui.Dialog:GetPropertyChangedSignal("Visible"):Connect(function()if gameGui.Dialog.Visible then event:Fire()end end)
                task.delay(2,function()if not done then event:Fire()end end)
                if not gameGui.Dialog.Visible then event.Event:Wait()end
                done=true;c:Disconnect();event:Destroy();return gameGui.Dialog.Visible
            end,
            changed=function()questData.data=nil;questData.data2=nil;questData.time=nil end,
            report=function(label,state)nativeNPCReport.Dialogs[label]={State=state,At=os.time()}end})
        -- NPC_ACCESS_END

'@
    $body=$body.Replace('__ACCESS__',$access).Replace('__CLAIM__',$claim)
    if($source.Contains('-- NPC_ACCESS_BEGIN')){
        $pattern='        -- NPC_ACCESS_BEGIN.*?        -- NPC_ACCESS_END\r?\n\r?\n'
    }else{
        $pattern='        local claimRetry=\{\}.*?(?=\t\tv129 = function\(options\))'
    }
    $regex=[regex]::new($pattern,[Text.RegularExpressions.RegexOptions]::Singleline)
    if($regex.Matches($source).Count -ne 1){throw 'Native NPC source integration is ambiguous'}
    $source=$regex.Replace($source,[Text.RegularExpressions.MatchEvaluator]{param($m)$body},1)
    [IO.File]::WriteAllText((Join-Path $PWD 'artifacts/atlas_startup_yield.lua'),$source,[Text.UTF8Encoding]::new($false))
}finally{Pop-Location}
