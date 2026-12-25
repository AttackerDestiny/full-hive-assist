// Clean one-time maintenance of every currently connected session. No rejoins.
import { pathToFileURL } from 'node:url';
import path from 'node:path';
const revision=process.argv[2];
const targetAccount=process.argv[3];
if(!/^[a-f0-9]{7,40}$/.test(revision||''))throw Error('Pass a published Git commit');
const sdk=path.join(process.env.USERPROFILE,'roblox-executor-mcp/node_modules/@modelcontextprotocol/sdk/dist/esm/client');
const {Client}=await import(pathToFileURL(path.join(sdk,'index.js')));
const {StreamableHTTPClientTransport}=await import(pathToFileURL(path.join(sdk,'streamableHttp.js')));
const client=new Client({name:'feather-published-maintenance',version:'1'});
await client.connect(new StreamableHTTPClientTransport(new URL('http://127.0.0.1:16384/mcp')));
try{
 const listing=await client.callTool({name:'list-clients',arguments:{}});
 const rows=listing.content.flatMap(x=>(x.text||'').split('\n')).filter(x=>x.includes(' | '));
 for(const row of rows){
  if(targetAccount&&!row.includes(` | ${targetAccount} @ `))continue;
  const clientId=row.trim().split(' | ')[0];
  const code=`local e=getgenv();local id='${revision}';e.FeatherPublishedMaintenance=e.FeatherPublishedMaintenance or{};assert(not e.FeatherPublishedMaintenance[id],'This published maintenance was already dispatched; inspect its record');assert(not e.FullHiveLoaderBusy and not e.FullHiveReloadBusy,'Another load is active');assert((not e.FullHivePending or e.FullHivePending.Name=='RetrievePlayerStats') and not e.AutoHivePendingRequest and not e.FullHiveUncertain and not e.AutoHiveUncertain and not e.FullHiveStarRunning and not e.AutoGiftedStarRunning,'Unresolved work blocks deployment');assert(not e.AtlasGummyEntryReceipt or e.AtlasGummyEntryReceipt.State=='verified','Unresolved native Gummy receipt');local h=e.FullHiveAtlasHeadless;if not h then assert(not e.FullHiveRunning and not _G.atlas,'A different Atlas session is already present');local initial={State='bootstrap',Commit=id,Owner=game.Players.LocalPlayer.UserId,Job=game.JobId};e.FeatherPublishedMaintenance[id]=initial;task.spawn(function()local ok,why=pcall(function()assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/main/start.luau',true)))()end);if not ok then initial.State='blocked';initial.Error=tostring(why)end end);return end;assert(h.Ready and h.Alive,'Expected a healthy headless Atlas');local stop=assert(h.named('Stop Everything'));local paused=e.FullHiveReport and e.FullHiveReport.PauseRequested==true;local atlasPaused=not e.FullHiveAtlasOwned and stop.Read()==true;local r={State='stopping',Commit=id,Owner=game.Players.LocalPlayer.UserId,Job=game.JobId,PreviousPause=paused,PreviousAtlasPause=atlasPaused,OldStartedAt=e.FullHiveReport and e.FullHiveReport.StartedAt};e.FeatherPublishedMaintenance[id]=r;e.FullHiveStartPaused=paused;e.FullHiveStop=true;task.spawn(function()local ok,why=pcall(function()local untilTime=os.clock()+55;while e.FullHiveRunning and os.clock()<untilTime do task.wait(.2)end;assert(not e.FullHiveRunning and not e.FullHivePending and not e.AutoHivePendingRequest and not e.FullHiveUncertain and not e.AutoHiveUncertain and not e.FullHiveAtlasOwned,'Old lifecycle cleanup is blocked');assert(not(e.FullHiveReport or{}).CleanupError,'Old cleanup failed');h.screen:Destroy();assert(not h.Alive,'Old Atlas is still alive');if e.FeatherQuietHUD then e.FeatherQuietHUD.Stop()end;r.State='loading-atlas';assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/'..id..'/artifacts/atlas_headless.lua',true)))();local fresh=assert(e.FullHiveAtlasHeadless);assert(fresh~=h and fresh.Ready and fresh.Alive,'Fresh Atlas did not start');if atlasPaused then assert(fresh.named('Stop Everything')).Set(true)end;e.FullHiveStartPaused=paused;r.State='loading-feather';assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/AttackerDestiny/full-hive-assist/'..id..'/core.luau',true)))();r.State='dispatched';r.NewStartedAt=e.FullHiveReport and e.FullHiveReport.StartedAt end);if not ok then r.State='blocked';r.Error=tostring(why)end end)`;
  const result=await client.callTool({name:'execute',arguments:{clientId,code}});
  console.log(JSON.stringify({row,result}));
 }
}finally{await client.close()}
