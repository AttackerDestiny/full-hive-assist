import {describe,it,expect} from 'vitest';
import {aggregate,features,groups,normalizeSnapshot,signature,effectiveStatus} from '../src/lib/model';
import {validateBody,sha256} from '../supabase/functions/_shared/validation';
import demo from '../src/demo.json';
import type {Account} from '../src/lib/model';
const accounts:Account[]=demo.accounts.map(a=>({...a,status:a.status as Account['status'],feather_status:a.feather_status?normalizeSnapshot(a.feather_status):null}));
describe('Feather data contracts',()=>{
 it('canonicalizes equivalent features regardless of key order',()=>expect(signature({b:false,a:2})).toBe(signature({a:2,b:false})));
 it('groups the three demo peers separately from GoldRush',()=>{expect(groups(accounts).map(g=>g.length)).toEqual([3,1]);expect(groups(accounts)[1][0].name).toBe('GoldRush');});
 it('regroups immediately when a feature changes',()=>{const copy=accounts.map(a=>({...a,features:{...accounts[0].features}}));expect(groups(copy)).toHaveLength(1);copy[0].features.extra=true;expect(groups(copy).map(g=>g.length)).toEqual([3,1]);});
 it('normalizes every section and accepts wrapped imports',()=>{const s=normalizeSnapshot(accounts[0]);expect(s.hive.bees_owned).toBe(50);expect(s.amulets).toHaveLength(6);expect(s.gear.collector).toBe('Petal Wand');expect(s.progress.nectar?.comforting).toBe(.62);});
 it('rejects malformed JSON structures without crashing on missing optional values',()=>{expect(()=>normalizeSnapshot({})).toThrow();expect(()=>normalizeSnapshot({hive:[]})).toThrow();expect(normalizeSnapshot({hive:{}}).amulets).toEqual([]);expect(()=>normalizeSnapshot({amulets:{}})).toThrow();});
 it('clamps nectar and excludes malformed bee records',()=>{const s=normalizeSnapshot({hive:{bees:[{},null,{name:'Baby',level:10,gifted:true}]},progress:{nectar:{a:2,b:-1}}});expect(s.hive.bees).toHaveLength(1);expect(s.progress.nectar).toEqual({a:1,b:0});});
 it('aggregates counts, actual snapshot coverage and averaged nectar',()=>{const a=aggregate(accounts);expect(a.count).toBe(3);expect(a.gifted).toBe(accounts.reduce((n,a)=>n+(a.feather_status?.hive.gifted??0),0));expect(a.nectar.comforting).toBeGreaterThan(0);});
 it('treats stale heartbeats as offline',()=>expect(effectiveStatus({...accounts[0],last_seen_at:'2020-01-01'})).toBe('offline'));
 it('ignores nested non-feature values',()=>expect(features({a:true,b:{key:'secret'}})).toEqual({a:true}));
 it('validates the ingestion contract',()=>{expect(validateBody({name:'Example',honey:20,feather_status:{amulets:[]}}).name).toBe('Example');for(const body of [{name:''},{name:'X',honey:NaN},{name:'X',honey:2**54},{name:'X',features:{x:[]}},{name:'X',feather_status:{amulets:{}}}])expect(()=>validateBody(body)).toThrow();});
 it('uses standard SHA-256 key hashing',async()=>expect(await sha256('abc')).toBe('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
});
