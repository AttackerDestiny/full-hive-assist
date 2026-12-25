import { pathToFileURL } from 'node:url';
import path from 'node:path';
const [revision,version]=process.argv.slice(2);
if(!/^[a-f0-9]{7,40}$/.test(revision||'')||!/^\d+\.\d+\.\d+$/.test(version||''))throw Error('Pass the published commit and expected version');
const sdk=path.join(process.env.USERPROFILE,'roblox-executor-mcp/node_modules/@modelcontextprotocol/sdk/dist/esm/client');
const {Client}=await import(pathToFileURL(path.join(sdk,'index.js')));
const {StreamableHTTPClientTransport}=await import(pathToFileURL(path.join(sdk,'streamableHttp.js')));
const c=new Client({name:'feather-published-verification',version:'1'});
await c.connect(new StreamableHTTPClientTransport(new URL('http://127.0.0.1:16384/mcp')));
try{
 const listing=await c.callTool({name:'list-clients',arguments:{}});
 for(const row of listing.content.flatMap(x=>(x.text||'').split('\n')).filter(x=>x.includes(' | '))){
  const clientId=row.trim().split(' | ')[0];
  const code=`local e=getgenv();local r=e.FullHiveReport or{};local h=e.FullHiveAtlasHeadless;local m=e.FeatherPublishedMaintenance and e.FeatherPublishedMaintenance['${revision}'];local verified=e.FullHiveVersion=='${version}'and e.FullHiveRunning==true and h and h.Ready and h.Alive and h.Owner==game.Players.LocalPlayer.UserId and h.Job==game.JobId and e.FullHiveAtlasToyAdmission~=nil and r.Error==nil and r.CleanupError==nil and(not m or r.StartedAt~=m.OldStartedAt);if verified and m then m.State='verified';m.NewStartedAt=r.StartedAt end;local p=r.Planters;local a=r.LastPlanterAction;local log={};if h then for i=math.max(1,#h.Log-2),#h.Log do local x=h.Log[i];local s={};for _,v in ipairs(x.Values or{})do if type(v)~='table'then s[#s+1]=tostring(v)end end;log[#log+1]=table.concat(s,' ')end end;return {Account=game.Players.LocalPlayer.Name,Verified=verified,Version=e.FullHiveVersion,Running=e.FullHiveRunning,StartedAt=r.StartedAt,Phase=r.Phase,Activity=r.Activity,Error=r.Error,PlanterMonitorError=r.PlanterMonitorError,Pending=e.FullHivePending~=nil,Uncertain=e.FullHiveUncertain~=nil,Maintenance=m and{State=m.State,Error=m.Error,Old=m.OldStartedAt,New=m.NewStartedAt},Planters=p and{Status=p.Status,Active=#(p.Active or{}),ObservedAt=p.ObservedAt,Action=p.Action},LastPlanter=a and{Kind=a.Kind,Type=a.Type,Field=a.Field,ProvedAt=a.ProvedAt},Walk=_G.AtlasWalkReport,Log=log}`;
  console.log(JSON.stringify({row,result:await c.callTool({name:'get-data-by-code',arguments:{clientId,code,timeout:10000,maxOutputChars:2300}})}));
 }
}finally{await c.close()}
