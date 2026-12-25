import fs from 'node:fs/promises';
import {createClient} from '@supabase/supabase-js';
const root=new URL('../',import.meta.url);
const env=Object.fromEntries((await fs.readFile(new URL('.env.local',root),'utf8')).trim().split(/\r?\n/).map(x=>{const i=x.indexOf('=');return[x.slice(0,i),x.slice(i+1)];}));
const sb=createClient(env.VITE_SUPABASE_URL,env.VITE_SUPABASE_ANON_KEY,{auth:{persistSession:false}});
const file=new URL('.workspace-private.json',root);let key,token;
try{const old=JSON.parse(await fs.readFile(file,'utf8'));key=old.key;const {data,error}=await sb.functions.invoke('workspace',{body:{action:'login',key}});if(error)throw error;token=data.token_hash;}catch(e){if(e.code!=='ENOENT')throw e;const {data,error}=await sb.functions.invoke('workspace',{body:{action:'create'}});if(error)throw error;if(data.error)throw new Error(data.error);key=data.key;token=data.token_hash;await fs.writeFile(file,JSON.stringify({key,endpoint:env.VITE_SUPABASE_URL+'/functions/v1/ingest'},null,2),{mode:0o600});}
const {data,error}=await sb.auth.verifyOtp({token_hash:token,type:'magiclink'});if(error)throw error;
await fs.writeFile(new URL('.session-private.json',root),JSON.stringify(data.session),{mode:0o600});
console.log(JSON.stringify({workspaceReady:true,userId:data.user.id,keyFile:'.workspace-private.json',endpoint:env.VITE_SUPABASE_URL+'/functions/v1/ingest'}));
