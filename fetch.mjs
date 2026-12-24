import fs from 'fs';import path from 'path';
const H={headers:{'User-Agent':'game-asset-fetch/1.0'}};
const get=async u=>{const r=await fetch(u,H);if(!r.ok)throw Error(r.status+u);return Buffer.from(await r.arrayBuffer())};
const files=async id=>JSON.parse(await get('https://api.polyhaven.com/files/'+id));
const T=['brown_mud_03','brown_mud_02','excavated_soil_wall','sparse_grass','snow_02','weathered_planks','bark_brown_02','hessian_230','burned_ground_01','muddy_tracks'];
for(const id of T){try{const f=await files(id);
 for(const [k,n] of [['Diffuse','d'],['nor_gl','n'],['arm','r']]){const j=f[k]?.['1k']?.jpg;if(!j){console.log('no',id,k);continue}fs.writeFileSync(`assets/tex/${id}_${n}.jpg`,await get(j.url))}
 console.log('tex',id)}catch(e){console.log('ERR',id,e.message)}}
const M=['bolt_action_rifle_7_62','stick_grenade','ammo_box','wooden_lantern_01','dead_tree_trunk','dead_tree_trunk_02','tree_stump_01','tree_stump_02','wooden_military_crate','root_cluster_01','hatchet'];
for(const id of M){try{const f=await files(id);const g=f.gltf['1k'].gltf;const d='assets/models/'+id;fs.mkdirSync(d,{recursive:true});
 fs.writeFileSync(`${d}/${id}.gltf`,await get(g.url));
 for(const [p,i] of Object.entries(g.include)){if(p.includes('..'))continue;const q=path.join(d,p);fs.mkdirSync(path.dirname(q),{recursive:true});fs.writeFileSync(q,await get(i.url))}
 console.log('mdl',id)}catch(e){console.log('ERR',id,e.message)}}
for(const id of ['kloofendal_48d_partly_cloudy_puresky','overcast_soil_puresky','belfast_sunset_puresky']){try{const f=await files(id);fs.writeFileSync(`assets/${id}.hdr`,await get(f.hdri['1k'].hdr.url));console.log('hdr',id)}catch(e){console.log('ERR',id,e.message)}}
