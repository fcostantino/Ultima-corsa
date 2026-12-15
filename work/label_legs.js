// Run on the original output of work/mount.py with node work/label_legs.js.
const fs=require('node:fs')
const file='garage/kinki.glb'
const load=()=>fs.readFileSync(file).toString('base64')
const parse=(f)=>{let b=load('glb').replace(/\s/g,''),s='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/',u=new Uint8Array(b.length*3/4);for(let i=0,k=0;i<b.length;i+=4){let n=(s.indexOf(b[i])<<18)|(s.indexOf(b[i+1])<<12)|(Math.max(0,s.indexOf(b[i+2]))<<6)|Math.max(0,s.indexOf(b[i+3]));u[k++]=n>>16;u[k++]=n>>8;u[k++]=n}let h=new Uint32Array(u.buffer,0,5),bin=28+h[3],g=JSON.parse(String.fromCharCode(...u.slice(20,bin-8)));function get(i){let a=g.accessors[i],v=g.bufferViews[a.bufferView];return new ({5123:Uint16Array,5126:Float32Array,5125:Uint32Array}[a.componentType])(u.buffer,bin+(v.byteOffset||0)+(a.byteOffset||0),a.count*({VEC3:3,SCALAR:1,VEC2:2}[a.type]))}let m=g.meshes[0].primitives[0],p=get(m.attributes.POSITION),faces=get(m.indices);return f(g,p,faces,u.slice(0,h[2]),bin)}
const addWeights=(g,p,f,u,bin)=>{
const groups=(p,f,h)=>{let n=p.length/3,root=Array.from({length:n},(_,i)=>i),lookup=new Map;function get(i){while(root[i]!=i){root[i]=root[root[i]];i=root[i]}return i}function union(a,b){if(p[a*3+1]<h&&p[b*3+1]<h)root[get(a)]=get(b)}for(let i=0;i<n;i++){let k=p.slice(i*3,i*3+3).join();if(lookup.has(k))union(i,lookup.get(k));else lookup.set(k,i)}for(let i=0;i<f.length;i+=3){union(f[i],f[i+1]);union(f[i],f[i+2]);union(f[i+1],f[i+2])}let ar={};for(let i=0;i<n;i++)if(p[i*3+1]<h)(ar[get(i)]??=[]).push(i);return Object.values(ar).sort((a,b)=>b.length-a.length)}
const legs=groups(p,f,.85)
if(legs.length!=2)throw Error('Missing legs')
const mask=new Float32Array(p.length/3*2)
for(let i=0;i<p.length/3;i++)mask[i*2]=Math.min(1,Math.max(0,.5-(p[3*i+2]-.01)*5))
for(const part of legs){
 let side=part.reduce((s,i)=>s+p[3*i],0)/part.length<-.1?1:0
 for(const i of part)mask[i*2]=side
}
let base=g.buffers[0].byteLength
let view=g.bufferViews.push({buffer:0,byteOffset:base,byteLength:mask.byteLength,target:34962})-1
g.buffers[0].byteLength+=mask.byteLength
g.meshes[0].primitives[0].attributes.TEXCOORD_1=g.accessors.push({bufferView:view,componentType:5126,count:mask.length/2,type:'VEC2'})-1
let json=JSON.stringify(g)
while(json.length%4)json+=' '
let dest=28+json.length,out=new Uint8Array(dest+g.buffers[0].byteLength)
new Uint32Array(out.buffer,0,5).set([0x46546c67,2,out.length,json.length,0x4e4f534a])
out.set(Array.from(json,c=>c.charCodeAt(0)),20)
new Uint32Array(out.buffer,dest-8,2).set([g.buffers[0].byteLength,0x004e4942])
out.set(u.subarray(bin,bin+base),dest)
out.set(new Uint8Array(mask.buffer),dest+base)
return out}
fs.writeFileSync(file,parse(addWeights))
