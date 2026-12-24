// genera gli alberi con ez-tree (MIT) e li salva come dati grezzi per il kit
globalThis.document={createElementNS:()=>({addEventListener(){},removeEventListener(){},set src(v){}}),createElement:()=>({getContext:()=>null})};
const {Tree}=await import('@dgreenheck/ez-tree');const {MeshoptSimplifier}=await import('meshoptimizer');await MeshoptSimplifier.ready;
import fs from 'fs';
const S=(b,o)=>{for(const k in o){if(o[k]&&typeof o[k]==='object'&&!Array.isArray(o[k])&&b[k])S(b[k],o[k]);else b[k]=o[k]}};
const D={sections:{0:9,1:5,2:3,3:1},segments:{0:8,1:5,2:3,3:3}};
const L=[
 ['quercia1','Oak Medium',.27,{seed:35729,branch:{...D},leaves:{count:7,size:4.4}}],
 ['quercia2','Oak Large',.27,{seed:1187,branch:{...D,children:{0:9,1:4,2:3}},leaves:{count:6,size:5.6}}],
 ['quercia3','Oak Medium',.24,{seed:911,branch:{...D,children:{0:7,1:4,2:3}},leaves:{count:7,size:4.4}}],
 ['frassino1','Ash Medium',.24,{seed:4242,branch:{...D},leaves:{count:7,size:4.3}}],
 ['frassino2','Ash Large',.23,{seed:77,branch:{...D,children:{0:9,1:4,2:2}},leaves:{count:7,size:6}}],
 ['betulla1','Aspen Medium',.24,{seed:5,branch:{...D,children:{0:12,1:4,2:2}},leaves:{count:14,size:3.3}}],
 ['betulla2','Aspen Large',.2,{seed:21,branch:{...D,children:{0:12,1:5,2:0}},leaves:{count:16,size:4.2}}],
 ['pino1','Pine Large',.3,{seed:3,branch:{start:{1:.26},children:{0:58},sections:{0:9,1:3},segments:{0:7,1:3}},leaves:{count:13,size:3.7}}],
 ['pino2','Pine Medium',.32,{seed:8,branch:{start:{1:.24},children:{0:50},sections:{0:8,1:3},segments:{0:7,1:3}},leaves:{count:13,size:2.9}}],
 ['pino3','Pine Small',.26,{seed:15,branch:{children:{0:46},sections:{0:7,1:3},segments:{0:6,1:3}},leaves:{count:9,size:2.6}}],
 ['salice1','Oak Large',.25,{seed:60,branch:{...D,children:{0:9,1:5,2:3},force:{strength:-.022},length:{0:30,1:24,2:20,3:16},start:{1:.6},sections:{0:8,1:6,2:4,3:5}},leaves:{type:'ash',count:13,size:3.4,angle:14}}],
 ['secco1','Oak Medium',.25,{seed:99,branch:{...D,children:{0:7,1:4,2:2}},leaves:{count:0}}],
 ['secco2','Ash Medium',.22,{seed:13,branch:{...D,children:{0:8,1:3,2:2},gnarliness:{0:.06,1:.2,2:.25}},leaves:{count:0}}],
 ['cespuglio1','Bush 1',.075,{seed:1,branch:{sections:{0:2,1:3,2:2,3:1},segments:{0:3,1:3,2:3,3:3}},leaves:{count:6,size:4.6}}],
 ['cespuglio2','Bush 2',.08,{seed:9,branch:{sections:{0:2,1:3,2:2},segments:{0:3,1:3,2:3}},leaves:{count:8,size:4.6}}],
 ['cespuglio3','Bush 3',.05,{seed:4,branch:{sections:{0:2,1:3,2:2,3:1},segments:{0:3,1:3,2:3,3:3},children:{0:9,1:3,2:3}},leaves:{count:3,size:5.4}}],
 ['madre','Oak Large',1.15,{seed:2024,branch:{children:{0:14,1:6,2:3},sections:{0:16,1:10,2:5,3:2},segments:{0:18,1:9,2:5,3:3},radius:{0:3.4,1:.8},length:{0:36,1:36,2:17},gnarliness:{0:.03,1:.12,2:.16},start:{1:.35}},leaves:{count:12,size:3.4}}],
];
fs.mkdirSync('/home/claude/build/trees',{recursive:true});
for(const [n,p,s,o] of L){const t=new Tree();t.loadPreset(p);S(t.options,o);t.generate();
 const g=t.branchesMesh.geometry,q=t.leavesMesh.geometry,A=(g,k)=>Array.from(g.attributes[k].array),I=g=>Array.from(g.index.array);
 const pos=new Float32Array(g.attributes.position.array),idx=new Uint32Array(g.index.array);const [li]=MeshoptSimplifier.simplifySloppy(idx,pos,3,null,Math.min(idx.length,3*Math.round(Math.max(40,idx.length/3*.16))),.1);
 let li2=li;{const [x]=MeshoptSimplifier.simplify(idx,pos,3,3*Math.round(idx.length/3*.2),.12);if(x.length>30)li2=x}
 const nl=q.attributes.position?q.attributes.position.count:0;
 fs.writeFileSync(`/home/claude/build/trees/${n}.json`,JSON.stringify({s,bark:t.options.bark.type,leaf:t.options.leaves.type,bs:t.options.bark.textureScale,b:{p:A(g,'position'),n:A(g,'normal'),u:A(g,'uv'),i:I(g),l:Array.from(li2)},f:nl?{p:A(q,'position'),n:A(q,'normal'),u:A(q,'uv'),i:I(q)}:null}));
 console.log(n,'rami',idx.length/3,'lod',li2.length/3,'foglie',nl/2)}
