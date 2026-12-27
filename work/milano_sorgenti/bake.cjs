// Mesh baker for Godot. Node.js, no packages. Source coordinates in metres.
// © OpenStreetMap contributors, ODbL 1.0, simplified Milan street network.
const fs=require('fs'),geo=require('./ticinese.json')
const PI=Math.PI,cos=Math.cos,sin=Math.sin,clamp=(v,l,h)=>Math.max(l,Math.min(v,h))
let allRoutes=geo.routes.map(ids=>{
 let D=[0],P=ids.map(i=>geo.points[i])
 for(let i=1;i<P.length;i++)D.push(D[i-1]+Math.hypot(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1]))
 const len=D.at(-1)
 function xy(s){
  let j=1;while(j<P.length-1&&D[j]<s)j++
  let r=(s-D[j-1])/(D[j]-D[j-1]);return P[j].map((x,i)=>P[j-1][i]*(1-r)+x*r)
 }
 function frame(s,x=0){
  let a=xy(s-11),b=xy(s+11),o=xy(s),t=Math.atan2(b[0]-a[0],a[1]-b[1])
  return [o[0]+x*cos(t),-o[1]-x*sin(t),t]
 }
 return {len,xy,frame,P}
})
let route=allRoutes[0],idx=0
function city(){
 let A=[],G=[],out=A,seed=250
 const R=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296),end=route.len+145
 const white=[1,1,1],dark=[.088,.083,.15],light=[1,.79,.38],red=[.97,.23,.09],stone=[.56,.42,.42]
 let P=(x,y,s)=>{let [a,b]=route.frame(s,x);return[a,y,b,x,s,0]}
 function Q(a,b,c,d,col=white,k=0,r=[0,0,2048,2048]){
  const [x,y,w,h]=r
  function add(p,u,v){out.push(...p,...col,(x+u*w)/2048,(y+v*h)/2048,k)}
  add(a,0,0);add(b,1,0);add(c,1,1);add(a,0,0);add(c,1,1);add(d,0,1)
 }
 function floor(x,x2,s,t,y,col,k=0){Q(P(x,y,s),P(x2,y,s),P(x2,y,t),P(x,y,t),col,k)}
 function face(x,y,w,h,s,col,k=0,r){Q(P(x-w/2,y+h,s),P(x+w/2,y+h,s),P(x+w/2,y,s),P(x-w/2,y,s),col,k,r)}
 function wall(x,y,h,s,t,col,k=0,r){Q(P(x,y+h,s),P(x,y+h,t),P(x,y,t),P(x,y,s),col,k,r)}
 function prism(x,y,s,w,h,d,c){
  face(x,y,w,h,s,c);wall(x-Math.sign(x)*w/2,y,h,s,s+d,c.map(k=>k*.72));floor(x-w/2,x+w/2,s,s+d,y+h,c.map(v=>v*1.27))
 }
 let wet=idx!==2
 for(let s=-48;s<end;s+=4){
  let t=s+4
  floor(-3.8,3.8,s,t,0,white,2)
  floor(3.8,9,s,t,.11,[1.34,1.26,1.1],3)
  floor(wet?-5.65:-9,-3.8,s,t,.11,[1.15,1.14,1.23],3)
  for(let i of [-1,1]){
    wall(i*3.8,-.04,.15,s,t,stone);floor(i*3.8,i*4,s,t,.116,[.95,.74,.54])
    if(idx===2){
     for(let v of [.99,2.38]){
      floor(v*i-.06,v*i+.06,s,t,.01,dark);floor(v*i,v*i+.045,s,t,.016,[.88,.62,.44])
     }
    }
  }
  if(idx===1&&s<204){floor(-26,-5.65,s,t,.11,[.42,.45,.51],3);if(s%8===0)face(-8,.1,7,9,s,white,1,[514,1538,360,496])}
  if(wet){
   floor(-26,-5.65,s,t,-.65,white,4)
   wall(-5.65,-1,1.11,s,t,dark);floor(-26,-21,s,t,0,stone)
   wall(-21,-1,1,s,t,dark)
   for(let h of [.36,.81,1.13]){wall(-5.48,h,.048,s,t,dark);floor(-5.52,-5.44,s,t,h+.048,stone)}
   for(let j=0;j<4;j++)prism(-5.45,.1,s+j,.067,1.09,.075,dark)
   if(s%8===0)prism(-5.45,.11,s,.26,1.13,.3,stone)
  }
  if(s%16===0){
   for(let i of [-1,1]){
    prism(i*4.05,.11,s,.14,.67,.15,dark);face(i*4.05,.64,.146,.1,s-.003,light)
   }
  }
  if(s%112===32&&idx===2)for(let x=-3.55;x<3.6;x+=.92)floor(x,x+.42,s,s+2.9,.006,[.72,.59,.56])
 }
 for(let side of [-1,1]){
  let x=side<0?(wet?-24:-8.1):7.6
  for(let s=-46;s<end;){
   let n=Math.floor(R()*6),len=13+Math.floor(R()*5),t=s+len,h=13+R()*5,xx=x+side*R()*.56
   let far=side<0&&wet,shade=far?[.74,.65,.82]:[.97,.94,.98]
   wall(xx,-.15,h,s,t,shade,9,[672*(n%3)+(side>0?670:2),Math.floor(n/3)*768+2,side>0?-668:668,764])
   face(xx+side*4,-.14,8,h,s,[.31,.18,.26])
   wall(xx-side*.1,h-.2,.24,s,t,dark)
   Q(P(xx-side*.3,h,t),P(xx-side*.3,h,s),P(xx+side*2,h+2,s),P(xx+side*2,h+2,t),[.28,.129,.19])
   for(let b=0;b<3;b++)prism(xx+side*1.3,h+1,s+3+4*b,.62,1.8,.7,[.25,.126,.17])

   if(!far){
    if(n!==4)for(let i=0;i<17;i++){
     let a=s+len*i/17,b=s+len*(i+1)/17
     let tint=i%2?(n%2?[.6,.18,.146]:[.12,.28,.26]):[1,.74,.46]
     Q(P(xx-side*1.65,2.81,a),P(xx-side*1.65,2.81,b),P(xx,3.62,b),P(xx,3.62,a),tint)
     wall(xx-side*1.65,2.58,.23,a,b,tint)
    }
    if(n!==4)face(xx-side*2.03,.12,2.0,1.84,s+3,white,1,[874,1756,290,268])
    for(let a of [s+1.5,s+6,s+10]){
     prism(xx-side*1.92,.1,a,.09,.75,.1,dark);prism(xx-side*1.92,.81,a-.3,.78,.07,.63,[.82,.38,.2])
    }
    if(R()>.39)face(xx-side*2.6,.1,4,5.5,s+12,white,1,[514,1538,360,496])
   }
   for(let i=0;i<2;i++)for(let j of [1,3]){
    let u=s+(j+.04)*len/5,v=u+len*.185,y=(.32+.215*i)*h
    floor(xx,xx-side*.65,u,v,y,stone)
    wall(xx-side*.65,y,.08,u,v,dark);wall(xx-side*.65,y+.83,.057,u,v,dark)
    for(let k=0;k<8;k++)face(xx-side*.65,y,.04,.84,u+(v-u)*k/8,dark)
   }
   s=t
  }
 }
 for(let s=-28;s<end;s+=14){
  for(let x of wet?[-20.8,-4.85,4.52]:[-4.5,4.5]){
   let a=x-Math.sign(x)*.28
   prism(x,.08,s,.105,3.72,.1,dark);prism(x,.08,s,.23,.61,.21,dark)
   prism((a+x)*.5,3.74,s,.49,.07,.12,dark)
   prism(a,3.25,s,.26,.45,.25,[1,.91,.64]);prism(a,3.65,s-.04,.4,.12,.34,dark)
   out=G;face(a,2.09,2.78,2.78,s-.16,white,5,[1497,1540,246,246]);out=A
  }
  if(s%56===14){
   for(let j=0;j<16;j++){
    let x=-5+j*.78,y=6.9-.81*cos(x*.36),y2=6.9-.81*cos((x+.78)*.36)
    Q(P(x,y,s),P(x+.78,y2,s),P(x+.78,y2-.03,s),P(x,y-.03,s),dark)
    face(x,y-.12,.095,.13,s,light)
   }
  }
 }
 if(wet)for(let s of (idx===0?[117,348,554]:[348,554])){
   for(let j=0;j<32;j++){
    let x=-21+j*.48,y=.3+2.6*sin(j*PI/32),h=.3+2.6*sin((j+1)*PI/32)
    for(let d of [0,1.05])Q(P(x,y+d,s),P(x+.48,h+d,s),P(x+.48,h+d-.13,s),P(x,y+d-.13,s),dark)
    face(x,y,.05,1.1,s,dark)
   }
 }
 for(let i=0;i<18;i++)for(let j=0;j<3;j++)floor(-3.8+i*.422,-3.8+(i+1)*.422,route.len+j*.42,route.len+(j+1)*.42,.022,(i+j)%2?dark:white)
 face(0,3.1,8.4,.94,route.len,dark);for(let x of [-4,4])prism(x,0,route.len,.16,4.2,.2,light)
 for(let i=-6;i<7;i++)face(i*.58,3.34,.28,.52,route.len-.03,i%2?white:light)
 function object(fn){let ar=[];out=ar;fn();return ar}
 function sprite(w,y,h,col,k,r){function pt(x,y){return [x,y,0,0,0,0]}
 Q(pt(-w/2,y+h),pt(w/2,y+h),pt(w/2,y),pt(-w/2,y),col,k,r)}
 let prize=object(()=>sprite(1.24,.49,1.24,white,1,[922,1541,204,204]))
 let barrier=object(()=>sprite(1.9,0,1.04,white,1,[1501,1877,326,169]))
 let shade=object(()=>Q([-1,.024,-1.65,0,0,0],[1,.024,-1.65,0,0,0],[1,.024,.98,0,0,0],[-1,.024,.98,0,0,0],[.029,.016,.06],6))
 let tram=object(()=>{
  sprite(2.69,.035,4.23,white,1,[1160,1537,325,500])
  for(let x of [-1.22,1.22]){
    function side(y,h,s,t,col){Q([x,y,s,0,0,0],[x,y,t,0,0,0],[x,y+h,t,0,0,0],[x,y+h,s,0,0,0],col)}
    side(.22,3.45,0,10,[.76,.33,.06]);side(1.3,.27,-.01,10,[.99,.72,.37])
    for(let s=.24;s<10;s+=1.1){side(1.68,1.3,s,s+.93,dark);Q([x*1.01,2,s,0,0,0],[x*1.01,2,s+.9,0,0,0],[x*1.01,2.88,s+.9,0,0,0],[x*1.01,2.88,s,0,0,0],[.99,.62,.22])}
  }
 })
 return {A,G,prize,barrier,shade,tram}
}

const tracks=[]
for(idx=0;idx<3;idx++){
 route=allRoutes[idx]
 const output=city()
 tracks.push(route.P)
 for(const name in output){
  if(idx&&name!='A'&&name!='G')continue
  fs.writeFileSync(__dirname+'/'+name+(name==='A'||name==='G'?idx:'')+'.bin',Buffer.from(new Float32Array(output[name]).buffer))
 }
}
fs.writeFileSync(__dirname+'/../../garage/milano/percorsi.gd','extends RefCounted\n# © OpenStreetMap contributors, ODbL 1.0\nconst POINTS = '+JSON.stringify(tracks)+'\n')
