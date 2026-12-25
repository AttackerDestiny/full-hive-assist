export type Features = Record<string, boolean | string | number>;
export type Bee = {name:string;level:number;gifted:boolean;x?:number;y?:number};
export type Snapshot = {
 hive:{bees_owned?:number;bees_max?:number;gifted?:number;mythic?:number;avg_level?:number;hive_power?:number;top_bees?:Bee[];bees?:Bee[]};
 amulets:{id:string;name:string;equipped:boolean;rarity?:string;stars?:number}[];
 gear:{equipped?:{bee:string;item:string;level?:number}[];inventory_count?:number;collector?:string;backpack?:string;sprinkler?:string;guards?:{red?:string;blue?:string};owned?:string[]};
 progress:{pollen?:number;pollen_capacity?:number;quests_completed?:number;badges?:number;stickers_total?:number;stickers_unique?:number;playtime_seconds?:number;nectar?:Record<string,number>;planter_states?:{name:string;field:string;percent_complete:number;time_left_seconds?:number}[];stage?:string;activity?:string;version?:string};
 inventory:Record<string,unknown>;updated_at?:string;
};
export type Account = {id:string;name:string;roblox_user_id?:string;status:'online'|'idle'|'offline';last_seen_at?:string;honey:number;honey_per_hour:number;features:Features;feather_status?:Snapshot|null};
export type History = {recorded_at:string;honey:number;honey_per_hour:number};
export const nectars=['comforting','motivating','satisfying','refreshing','invigorating'];
export function record(v:unknown):Record<string,unknown>{return v!==null&&typeof v==='object'&&!Array.isArray(v)?v as Record<string,unknown>:{};}
export function features(v:unknown):Features {return Object.fromEntries(Object.entries(record(v)).filter(([,x])=>['boolean','number','string'].includes(typeof x)&&!(typeof x==='number'&&!Number.isFinite(x)))) as Features;}
export function signature(f:Features){return JSON.stringify(Object.fromEntries(Object.keys(f).sort().map(k=>[k,f[k]])));}
export function groups(accounts:Account[]){const m=new Map<string,Account[]>();for(const a of accounts){const k=signature(a.features);m.set(k,[...(m.get(k)||[]),a]);}return [...m.values()].sort((a,b)=>b.length-a.length||a[0].name.localeCompare(b[0].name));}
export function number(v:unknown):number|undefined {return typeof v==='number'&&Number.isFinite(v)?v:undefined;}
export function normalizeSnapshot(value:unknown):Snapshot {
 const root=record(value),s=record(root.feather_status??root);
 if(!['hive','amulets','gear','progress','inventory'].some(k=>k in s))throw new Error('JSON must contain Feather snapshot sections.');
 for(const k of ['hive','gear','progress','inventory'])if(s[k]!==undefined&&(s[k]===null||Array.isArray(s[k])||typeof s[k]!=='object'))throw new Error(`${k} must be an object.`);
 if(s.amulets!==undefined&&!Array.isArray(s.amulets))throw new Error('amulets must be an array.');
 const h=record(s.hive),p=record(s.progress),g=record(s.gear);
 const bee=(v:unknown):Bee|null=>{const b=record(v);return typeof b.name==='string'&&number(b.level)!==undefined?{name:b.name,level:b.level as number,gifted:b.gifted===true,...(number(b.x)!==undefined?{x:b.x as number,y:b.y as number}:{})}:null;};
 const bees=(v:unknown)=>Array.isArray(v)?v.map(bee).filter((x):x is Bee=>x!==null):undefined;
 const numeric=(obj:Record<string,unknown>,keys:string[])=>Object.fromEntries(keys.flatMap(k=>number(obj[k])===undefined?[]:[[k,obj[k]]]));
 const text=(obj:Record<string,unknown>,keys:string[])=>Object.fromEntries(keys.flatMap(k=>typeof obj[k]==='string'?[[k,obj[k]]]:[]));
 return {hive:{...numeric(h,['bees_owned','bees_max','gifted','mythic','avg_level','hive_power']),top_bees:bees(h.top_bees),bees:bees(h.bees)},
 amulets:(Array.isArray(s.amulets)?s.amulets:[]).flatMap(v=>{const a=record(v);return typeof a.name==='string'?[{id:String(a.id??a.name),name:a.name,equipped:a.equipped===true,rarity:typeof a.rarity==='string'?a.rarity:undefined,stars:number(a.stars)}]:[];}),
 gear:{...text(g,['collector','backpack','sprinkler']),inventory_count:number(g.inventory_count),guards:text(record(g.guards),['red','blue']),owned:Array.isArray(g.owned)?g.owned.filter((x):x is string=>typeof x==='string'):[],equipped:Array.isArray(g.equipped)?g.equipped.flatMap(v=>{const e=record(v);return typeof e.bee==='string'&&typeof e.item==='string'?[{bee:e.bee,item:e.item,level:number(e.level)}]:[];}):[]},
 progress:{...numeric(p,['pollen','pollen_capacity','quests_completed','badges','stickers_total','stickers_unique','playtime_seconds']),...text(p,['stage','activity','version']),nectar:Object.fromEntries(Object.entries(record(p.nectar)).flatMap(([k,v])=>number(v)===undefined?[]:[[k,Math.min(1,Math.max(0,v as number))]])),planter_states:Array.isArray(p.planter_states)?p.planter_states.flatMap(v=>{const q=record(v);return typeof q.name==='string'&&typeof q.field==='string'?[{name:q.name,field:q.field,percent_complete:Math.min(100,Math.max(0,number(q.percent_complete)??0)),time_left_seconds:number(q.time_left_seconds)}]:[];}):[]},inventory:record(s.inventory),updated_at:typeof s.updated_at==='string'?s.updated_at:undefined};
}
export const compact=(v:number|undefined)=>v===undefined?'—':new Intl.NumberFormat('en',{notation:'compact',maximumFractionDigits:2}).format(v).toLowerCase();
export function duration(v:number|undefined){if(v===undefined)return 'Unknown';const m=Math.floor(Math.max(0,v)/60);return m>=1440?`${Math.floor(m/1440)}d ${Math.floor(m%1440/60)}h`:m>=60?`${Math.floor(m/60)}h ${m%60}m`:`${m}m`;}
export function relative(v:string|undefined){if(!v)return 'Not reported';const s=Math.max(0,(Date.now()-new Date(v).getTime())/1000);return s<60?'just now':`${duration(s)} ago`;}
export function effectiveStatus(a:Account){return !a.last_seen_at||Date.now()-Date.parse(a.last_seen_at)>120000?'offline':a.status;}
export function aggregate(as:Account[]){const snapshots=as.flatMap(a=>a.feather_status?[a.feather_status]:[]);const gear=new Map<string,number>();for(const s of snapshots)for(const item of new Set([s.gear.collector,s.gear.backpack,s.gear.sprinkler,...s.gear.owned??[]].filter((v):v is string=>!!v)))gear.set(item,(gear.get(item)??0)+1);return {count:snapshots.length,gifted:snapshots.reduce((n,s)=>n+(s.hive.gifted??0),0),amulets:snapshots.reduce((n,s)=>n+s.amulets.filter(a=>a.equipped).length,0),stickers:snapshots.reduce((n,s)=>n+(s.progress.stickers_total??0),0),completion:snapshots.length?snapshots.reduce((n,s)=>n+(s.hive.bees_owned??0)/(s.hive.bees_max||50),0)/snapshots.length:0,gear:[...gear].sort((a,b)=>b[1]-a[1]).slice(0,3),nectar:Object.fromEntries(nectars.map(k=>{const values=snapshots.flatMap(s=>s.progress.nectar?.[k]===undefined?[]:[s.progress.nectar[k]]);return [k,values.length?values.reduce((a,b)=>a+b,0)/values.length:0];}))};}
export function friendly(e:unknown){const m=e instanceof Error?e.message:typeof e==='object'&&e&&'message' in e?String(e.message):String(e);return m.includes('ACCOUNT_LIMIT_REACHED')?'You have reached your account limit. Delete an account to add another.':m;}
