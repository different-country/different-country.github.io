import fs from 'node:fs';
import {createClient} from '@supabase/supabase-js';

const url=process.env.SUPABASE_URL;
const serviceKey=process.env.SUPABASE_SERVICE_ROLE_KEY;
if(!url||!serviceKey) throw new Error('Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY');
const db=createClient(url,serviceKey,{auth:{persistSession:false}});
const seed=JSON.parse(fs.readFileSync(new URL('../public-seed.json',import.meta.url),'utf8'));
const rows=[];
for(const c of seed.countries){
  let flag_path=null;
  if(c.flag?.startsWith('data:')){
    const match=c.flag.match(/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.+)$/s);
    if(match){
      const mime=match[1],ext=mime==='image/webp'?'webp':mime==='image/png'?'png':mime==='image/svg+xml'?'svg':'jpg';
      flag_path=`seed/${c.id}.${ext}`;
      const {error}=await db.storage.from('country-flags').upload(flag_path,Buffer.from(match[2],'base64'),{contentType:mime,upsert:true});
      if(error) throw error;
    }
  }
  rows.push({id:c.id,name:c.name,capital:c.capital,gov:c.gov,motto:c.motto,description:c.desc,flag_path,author_id:null,created_at:new Date(Number(c.created_at)||Date.now()).toISOString()});
}
for(const row of rows){
  const payload={...row};delete payload.author_id;
  const {error}=await db.from('country_entries').upsert(payload,{onConflict:'id'});
  if(error) throw error;
}
console.log(`Imported ${rows.length} seed countries.`);
