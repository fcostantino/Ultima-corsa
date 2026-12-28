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
 const white=[1,1,1],dark=[.065,.077,.124],light=[1,.79,.38],red=[.97,.23,.09],stone=[.39,.33,.32]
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
 function tree(x,s,n,h){
  face(x,.11,h*.51,h,s,white,10,[n*2048/3+3,4,675,2040])
  out=G;floor(x-1.6,x+1.6,s-.95,s+.9,.133,dark,6);out=A
 }
 function cafe(x,s,n){
  const u=[.006,.237,.518,.748,.998],w=1.86*(u[n+1]-u[n])*3.08
  const h=n===1?1.67:1.923
  face(x,.075,w,h,s,white,11,[u[n]*2048,3,2048*(u[n+1]-u[n]),2042])
  out=G;floor(x-w*.65,x+w*.65,s-.48,s+.48,.131,dark,6);out=A
 }
 function halo(x,y,s,w,k=5){
  out=G;face(x,y-w/2,w,w,s,white,k);out=A
 }
 for(let s=-48;s<end;s+=4){
  let t=s+4
  floor(-3.8,3.8,s,t,0,white,2)
  floor(3.8,9,s,t,.11,[1.34,1.26,1.1],3)
  floor(wet?-5.65:-9,-3.8,s,t,.11,[1.15,1.14,1.23],3)
  for(let i of [-1,1]){
    wall(i*3.8,-.04,.15,s,t,stone);floor(i*3.8,i*4,s,t,.116,[.47,.40,.37])
    if(idx===2){
     for(let v of [.99,2.38]){
      floor(v*i-.06,v*i+.06,s,t,.01,dark);floor(v*i,v*i+.045,s,t,.016,[.88,.62,.44])
     }
    }
  }
  if(idx===1&&s<204){floor(-26,-5.65,s,t,.11,[.42,.45,.51],3);if(s%8===0)tree(-9,s,(s/8+9)%3,8.35+R()*1.7);if(s%16===0)cafe(-6.87,s+3,(s/16+4)%4)}
  if(wet){
   floor(-26,-5.65,s,t,-.65,white,4)
   wall(-5.65,-1,1.11,s,t,dark);floor(-26,-21,s,t,0,stone)
   wall(-21,-1,1,s,t,dark)
   for(let h of [.36,.81,1.13]){wall(-5.48,h,.048,s,t,dark);floor(-5.52,-5.44,s,t,h+.048,stone)}
   for(let j=0;j<4;j++)prism(-5.45,.1,s+j,.067,1.09,.075,dark)
   if(s%8===0)prism(-5.45,.11,s,.183,1.13,.21,dark)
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
  let last=-1
  for(let s=-46;s<end;){
   let n=(last+1+Math.floor(R()*3))%4
   last=n
   let len=12+R()*5,t=s+len,h=12.8+R()*3.7,xx=x+side*R()*.68
   let far=side<0&&wet,shade=far?[.84,.82,.91]:[1,.98,.98]
   let flip=R()>.62?-side:side
   wall(xx,.08,h,s,t,shade,9,[1024*(n%2)+(flip>0?1017:7),Math.floor(n/2)*1024+8,flip>0?-1010:1010,1007])
   // Return walls and cornices give the street a stepped silhouette.
   face(xx+side*4,.07,8,h,s,[.22,.16,.17])
   wall(xx-side*.1,h-.1,.21,s,t,dark)
   Q(P(xx-side*.3,h,t),P(xx-side*.3,h,s),P(xx+side*2,h+2,s),P(xx+side*2,h+2,t),[.21,.11,.14])
   for(let b=0;b<2;b++)prism(xx+side*1.3,h+1,s+3+5*b,.62,1.8,.7,[.22,.146,.15])
   for(let y of [.265,.495,.705]){
    let a=s+.414*len,b=s+.587*len
    floor(xx,xx-side*.55,a,b,h*y+.14,stone)
    wall(xx-side*.55,h*y,.14,a,b,[.26,.19,.18])
    wall(xx-side*.55,h*y+1,.063,a,b,dark)
    for(let i=0;i<9;i++)face(xx-side*.55,h*y,.034,1,a+(b-a)*i/8,dark)
   }
   if(!far){
    if(n===0||n===3){
     let tint=n===3?[.095,.185,.18]:[.39,.09,.075]
     let a=s+1.1,b=t-2.1
     for(let j=0;j<24;j++){
      let u=a+(b-a)*j/24,v=a+(b-a)*(j+1)/24
      let cloth=tint.map(k=>k*(j%2?.87:1.09))
      Q(P(xx-side*1.36,2.77,u),P(xx-side*1.36,2.77,v),P(xx,3.54,v),P(xx,3.54,u),cloth)
      wall(xx-side*1.36,2.61,.16,u,v,cloth)
     }
     wall(xx-side*1.37,2.61,.024,a,b,light)
     for(let v=a+.26;v<b;v+=.77){
      face(xx-side*1.22,2.50,.075,.09,v,[1,.91,.72])
      halo(xx-side*1.22,2.55,v-.07,.72,7)
     }
     cafe(xx-side*1.79,s+3.1,1)
    }else if(n===1)cafe(xx-side*2.08,s+3,2)
    if(R()>.15)cafe(xx-side*(1.85+R()*.5),s+len*.6,R()>.57?3:0)
    if(R()>.33)tree(xx-side*2.63,t-1.2,Math.floor(R()*3),6.2+R()*3.5)
   }else{
    tree(-22.5,s+4,n%3,6+R()*3)
    cafe(-21.75,s+8,0)
   }
   s=t
  }
 }
 for(let s=-28;s<end;s+=14){
  for(let x of wet?[-20.8,-4.85,4.52]:[-4.5,4.5]){
   let a=x-Math.sign(x)*.38
   prism(x,.08,s,.105,3.72,.1,dark);prism(x,.08,s,.23,.61,.21,dark)
   prism((a+x)*.5,3.85,s,.68,.069,.11,dark);prism(x,3.72,s,.15,.25,.12,dark)
   prism(a,3.22,s,.243,.445,.229,[1,.938,.72])
   prism(a,3.66,s-.04,.40,.088,.36,dark)
   prism(a,3.74,s,.21,.115,.22,dark)
   prism(a,3.18,s-.04,.33,.055,.32,dark)
   for(let u of [-.118,.118])face(a+u,3.2,.022,.49,s-.03,dark)
   halo(a,3.44,s-.12,3.12)
   out=G;floor(x-.47,x+.47,s-.5,s+.41,.125,dark,6);out=A
  }
  if(idx===2){
   for(let i of [-1,1])wall(i*1.7,4.52,.025,s,s+14,dark)
   face(0,4.54,16,.028,s,dark)
  }else if(s%56===14){
   for(let j=0;j<16;j++){
    let x=-5+j*.78,y=6.9-.81*cos(x*.36),y2=6.9-.81*cos((x+.78)*.36)
    Q(P(x,y,s),P(x+.78,y2,s),P(x+.78,y2-.03,s),P(x,y-.03,s),dark)
    face(x,y-.12,.075,.095,s,light);halo(x,y-.09,s-.04,.90,7)
   }
  }
 }
 if(wet)for(let s of (idx===0?[41,143,348,554]:[348,554])){
   for(let j=0;j<32;j++){
    let x=-21+j*.48,y=.3+2.6*sin(j*PI/32),h=.3+2.6*sin((j+1)*PI/32)
    for(let d of [0,1.05])Q(P(x,y+d,s),P(x+.48,h+d,s),P(x+.48,h+d-.13,s),P(x,y+d-.13,s),dark)
    face(x,y,.053,1.1,s,dark)
    Q(P(x,y,s),P(x+.48,h,s),P(x+.48,h,s+2.25),P(x,y,s+2.25),stone)
    Q(P(x,y-.08,s),P(x+.48,h-.08,s),P(x+.48,h-.35,s),P(x,y-.35,s),[.27,.20,.205])
    if(j%8===0){face(x,y,.074,2.1,s,dark);face(x,y+2,.2,.29,s,light);halo(x,y+2.13,s-.06,1.62)}
    if(j%4===0)face(x,y+.91,.076,.07,s-.03,light)
   }
 }
 for(let i=0;i<18;i++)for(let j=0;j<3;j++)floor(-3.8+i*.422,-3.8+(i+1)*.422,route.len+j*.42,route.len+(j+1)*.42,.022,(i+j)%2?dark:white)
 face(0,3.1,8.4,.94,route.len,dark);for(let x of [-4,4])prism(x,0,route.len,.16,4.2,.2,light)
 for(let i=-6;i<7;i++)face(i*.58,3.34,.28,.52,route.len-.03,i%2?white:light)
 function object(fn){let ar=[];out=ar;fn();return ar}
 function sprite(w,y,h,col,k,r){function pt(x,y){return [x,y,0,0,0,0]}
 Q(pt(-w/2,y+h),pt(w/2,y+h),pt(w/2,y),pt(-w/2,y),col,k,r)}
 let prize=object(()=>sprite(1.04,.59,1.04,white,13,[922,1541,204,204]))
 let barrier=object(()=>{
  function pt(x,y,z=0){return [x,y,z,0,0,0]}
  function plank(x,y,w,h,z,col){
   Q(pt(x,y,z),pt(x+w,y,z),pt(x+w,y+h,z),pt(x,y+h,z),col)
   Q(pt(x,y+h,z),pt(x+w,y+h,z),pt(x+w,y+h,z+.078),pt(x,y+h,z+.078),col.map(k=>Math.min(k*1.45,1)))
   for(let u of [x,x+w])Q(pt(u,y,z),pt(u,y,z+.078),pt(u,y+h,z+.078),pt(u,y+h,z),col.map(k=>k*.57))
  }
  for(let x of [-.72,.72]){
   plank(x-.115,.005,.23,.09,-.077,dark)
   plank(x-.042,.08,.084,.94,.045,[.22,.21,.23])
   plank(x-.085,.991,.17,.046,.017,dark)
   plank(x-.062,1.04,.124,.116,.017,[1,.6,.165])
  }
  for(let y of [.31,.71]){
   plank(-.97,y,1.94,.2,0,[.842,.8,.725])
   for(let i=0;i<5;i++){
    let x=-.94+i*.388
    Q(pt(x,y,-.012),pt(x+.176,y,-.012),pt(x+.308,y+.2,-.012),pt(x+.132,y+.2,-.012),[.82,.146,.054])
   }
   for(let x of [-.72,.72])plank(x-.016,y+.09,.032,.031,-.018,dark)
  }
 })
 let shade=object(()=>Q([-1,.024,-1.65,0,0,0],[1,.024,-1.65,0,0,0],[1,.024,.98,0,0,0],[-1,.024,.98,0,0,0],[.029,.016,.06],6))
 let tram=object(()=>{
  sprite(2.40,.028,3.775,white,12,[292,924,467,1084])
  for(let x of [-1.17,1.17]){
   Q([x,3.71,0,0,0,0],[x,3.71,11,0,0,0],[x,.048,11,0,0,0],[x,.048,0,0,0,0],white,12,[36,27,1974,841])
  }
  Q([-1.17,3.61,0,0,0,0],[1.17,3.61,0,0,0,0],[1.17,3.61,11,0,0,0],[-1.17,3.61,11,0,0,0],dark)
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
