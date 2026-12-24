import fs from 'fs';import sharp from 'sharp';import {NodeIO,getBounds} from '@gltf-transform/core';import {ALL_EXTENSIONS} from '@gltf-transform/extensions';
import {weld,simplify,dedup,prune,textureCompress,flatten,join} from '@gltf-transform/functions';import {MeshoptSimplifier} from 'meshoptimizer';
await MeshoptSimplifier.ready;fs.mkdirSync('build/tex',{recursive:true});fs.mkdirSync('build/mdl',{recursive:true});
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS);
const target={stick_grenade:[2500,512],ammo_box:[1500,512],wooden_lantern_01:[2000,512],dead_tree_trunk:[1200,512],dead_tree_trunk_02:[1300,512],tree_stump_01:[1000,512],tree_stump_02:[1000,512],wooden_military_crate:[1500,512],root_cluster_01:[1800,512],hatchet:[1500,512]};
await Promise.all([
 ...fs.readdirSync('assets/tex').map(async f=>{const b=await sharp('assets/tex/'+f).resize(1024).webp({quality:f.endsWith('_r.jpg')?70:80}).toBuffer();fs.writeFileSync('build/tex/'+f.replace('.jpg','.webp'),b)}),
 ...Object.entries(target).map(async([id,[tri,tx]])=>{const d=await io.read(`assets/models/${id}/${id}.gltf`);let n=0;for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives())n+=(p.getIndices()?.getCount()||0)/3;
  await d.transform(dedup(),flatten(),weld(),simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,tri/n),error:.01}),prune(),textureCompress({encoder:sharp,targetFormat:'webp',resize:[tx,tx],quality:78}));
  await io.write(`build/mdl/${id}.glb`,d);let k=0;for(const m of d.getRoot().listMeshes())for(const p of m.listPrimitives())k+=p.getIndices().getCount()/3;
  const b=getBounds(d.getRoot().listScenes()[0]);console.log(id,n|0,'->',k|0,b.min.map(x=>x.toFixed(2))+'',b.max.map(x=>x.toFixed(2))+'',d.getRoot().listNodes().map(n=>n.getName()).join(','))})]);
