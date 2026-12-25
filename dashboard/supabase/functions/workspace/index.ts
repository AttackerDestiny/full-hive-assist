import {admin,json,preflight,reply} from '../_shared/http.ts';
import {object,sha256} from '../_shared/validation.ts';
Deno.serve(async(req:Request)=>{const early=preflight(req);if(early)return early;try{const body=object(await json(req));const db=admin();let id:string;let raw:string|undefined;
 if(body.action==='create'){
  raw='fk_live_'+[...crypto.getRandomValues(new Uint8Array(32))].map(n=>n.toString(16).padStart(2,'0')).join('');
  const hash=await sha256(raw);const email=crypto.randomUUID()+'@workspace.feather.invalid';
  const {data,error}=await db.auth.admin.createUser({email,email_confirm:true,password:crypto.randomUUID()+crypto.randomUUID(),user_metadata:{full_name:'Feather workspace'}});
  if(error||!data.user)return reply(req,{error:'Workspace could not be created.'},500);
  id=data.user.id;
  const {error:save}=await db.from('workspace_keys').insert({user_id:id,key_hash:hash});
  const {error:ingest}=save?{error:save}:await db.from('api_keys').insert({user_id:id,key_hash:hash,label:'Workspace master key'});
  if(save||ingest){await db.auth.admin.deleteUser(id);return reply(req,{error:'Workspace key could not be saved.'},500);}
 }else if(body.action==='login'){
  if(typeof body.key!=='string'||!/^fk_live_[a-f0-9]{64}$/.test(body.key))return reply(req,{error:'Invalid workspace key.'},401);
  const {data,error}=await db.from('workspace_keys').select('user_id').eq('key_hash',await sha256(body.key)).maybeSingle();
  if(error||!data)return reply(req,{error:'Invalid workspace key.'},401);id=data.user_id;
 }else return reply(req,{error:'Unknown action.'},400);
 const {data:{user},error:find}=await db.auth.admin.getUserById(id);
 if(find||!user?.email)return reply(req,{error:'Workspace unavailable.'},500);
 const {data:link,error:issue}=await db.auth.admin.generateLink({type:'magiclink',email:user.email});
 if(issue||!link.properties?.hashed_token)return reply(req,{error:'Session could not be opened.'},500);
 return reply(req,{token_hash:link.properties.hashed_token,...(raw?{key:raw}:{})});
 }catch{return reply(req,{error:'Invalid workspace request.'},400);}});
