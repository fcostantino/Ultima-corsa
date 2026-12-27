const {createCanvas}=require('@napi-rs/canvas'),C=createCanvas(2048,2048),c=C.getContext('2d')
let seed=487,R=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296),pick=a=>a[Math.floor(R()*a.length)]
function rect(x,y,w,h,t){c.fillStyle=t;c.fillRect(x,y,w,h)}
function oval(x,y,w,h,t){c.fillStyle=t;c.beginPath();c.ellipse(x,y,w,h,0,0,7);c.fill()}
function l(x,y,a,b,w,t){c.lineWidth=w;c.strokeStyle=t;c.beginPath();c.moveTo(x,y);c.lineTo(a,b);c.stroke()}
function fade(x,y,w,h,...cols){let g=c.createLinearGradient(x,y,x+w,y+h);cols.forEach((v,i)=>g.addColorStop(i/(cols.length-1),v));return g}
function glow(x,y,r,col){let g=c.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,col);g.addColorStop(1,'#ff912500');rect(x-r,y-r,2*r,2*r,g)}
function txt(x,y,s,w,t,font){c.fillStyle=t;c.font=font;c.textAlign='center';c.fillText(s,x,y,w)}
let ink='#20192a',gold='#ffd07e'
for(let f=0;f<6;f++){
 c.save();c.translate(f%3*672,Math.floor(f/3)*768);c.beginPath();c.rect(0,0,672,768);c.clip()
 let wall=['#bd6550','#d99c67','#a14e3e','#d2aa84','#917381','#cf7e49'][f], dark=pick(['#162538','#352136','#2a353d'])
 rect(0,0,672,768,wall);rect(0,0,672,768,fade(0,0,0,750,'#2d204d99','#501d4144','#271729df'))
 for(let i=0;i<8000;i++)rect(R()*672,R()*768,1+R()*5,R()*4,pick(['#ffdca913','#12092314']))
 for(let i=0;i<20;i++)rect(0,38*i,26-i%2*4,36,'#ffcc9960')
 for(let j=0;j<3;j++){
  let y=56+j*166
  rect(0,y-18,672,7,'#4e293966');rect(0,y-20,672,3,'#ebac87')
  for(let i=0;i<5;i++){
   let x=47+129*i,on=R()<.52
   rect(x-7,y,77,122,'#402538b0');rect(x-5,y-3,72,115,'#e1a476');rect(x,y,62,107,ink)
   rect(x+5,y+5,52,98,on?fade(0,y,0,105,'#ff9b40','#ffe797','#e56824'):fade(0,y,0,108,'#15203c','#3c3651'))
   if(on){glow(x+30,y+57,112,'#ff9722a0');rect(x+7,y+6,10,95,'#fff5ce6b');rect(x+43,y+6,11,95,'#fff7dd80')}
   rect(x+29,y,4,107,'#552f36');rect(x,y+30,62,4,'#53232b')
   for(let a of [-27,63]){rect(x+a,y,25,108,dark);for(let n=0;n<21;n++)rect(x+a+3,y+n*5,19,1,'#767185')}
   rect(x-8,y+108,79,6,'#ffd392')
   if((i+j+f)%3!==0){
    rect(x-23,y+112,111,12,'#512632');rect(x-24,y+110,111,5,'#ffc386')
    for(let n=0;n<12;n++)rect(x-20+n*9,y+74,2,36,ink)
    rect(x-23,y+73,108,4,ink);rect(x-21,y+98,104,2,ink)
    for(let n=0;n<35;n++){
     let a=R()*68+x,b=y+84+R()*22;oval(a,b,7,5,pick(['#383628','#203933','#21302d','#516441']));if(n%3===0)oval(a,b-6,5,4,pick(['#ff4851','#b91d46','#ff9860']))
    }
   }
  }
 }
 rect(0,521,672,240,'#5b3738');rect(0,520,672,9,'#ffbc72')
 for(let i=0;i<4;i++){let x=i*162+26
 rect(x-8,564,154,204,ink);rect(x,570,138,178,fade(0,585,0,160,'#ae4327','#ffc261','#ffde97','#9c492c'))
 for(let k=0;k<8;k++){rect(x+17*k,705-R()*18,10,46,'#8e3e2669')}
 for(let a of [12,104]){rect(x+a,570,2,75,'#40242a');oval(x+a,643,12,6,'#fff6b8');glow(x+a,651,49,'#ffec86')}
 rect(x+66,570,7,210,ink);rect(x,664,139,6,ink);rect(x,734,142,27,'#301d29')}
 glow(360,658,315,'#ffa02566')
 rect(0,530,672,64,dark)
 txt(336,578,['PANZEROTTI','BAR  •  SPORT','PIZZERIA','OSTERIA','GELATERIA','CAFFÈ  02'][f],566,gold,'bold 44px serif')
 for(let x=0;x<672;x+=24)rect(x,598,24,28,(x%48==0)?'#a5312d':'#ffce87')
 rect(0,626,672,4,'#481c28');rect(0,750,672,18,'#362634')
 rect(0,0,672,24,ink);rect(0,22,672,9,'#e69861');rect(0,31,672,12,'#3c2536')
 rect(658,0,9,768,'#20192ca6');rect(659,0,2,768,'#ee944a')
 c.restore()
}
c.translate(0,1536)
rect(0,0,512,512,'#332f42')
for(let y=0;y<512;y+=32)for(let x=-32*(y%64>0);x<512;x+=64){
 let t=R()*25|0;rect(x+1,y+1,62,30,'rgb('+(80+t)+','+(71+t)+','+(79+t)+')');rect(x+2,y,61,2,'#dab8aa87');rect(x+3,y+3,R()*59,1,'#f9d1c955')
}
for(let n=0;n<85000;n++)rect(R()*512,R()*512,1+R()*6,1,pick(['#00113024','#ffdaab24']))
// Flowering plane tree
for(let n=0;n<12;n++){l(702,490,694,224,18,ink);l(696,330+R()*64,560+R()*269,125+R()*80,7,'#382635')}
for(let n=0;n<2500;n++){
 let a=R()*6.28,r=Math.sqrt(R()),x=699+Math.cos(a)*r*161,y=167+Math.sin(a)*r*145
 oval(x,y,7+R()*12,6+R()*9,pick(y>225?['#252330','#1e3038','#474335']:['#263643','#454632','#655932','#343d38','#5b5035']))
 if(R()<.26)oval(x-5,y+5,5,2,pick(['#c48a39','#ab6631','#e6a14a']))
}
for(let i=0;i<3;i++){
 let x=920+i*90,y=233+(i%2)*18,t=pick(['#541e3b','#1f2636','#77553e','#20334c'])
 l(x-8,y+117,x-18,y+237,20,ink);l(x+9,y+117,x+18,y+236,20,ink)
 rect(x-32,y+229,28,10,'#cca98e');rect(x+7,y+230,32,8,'#cca98e')
 oval(x,y+65,37,48,t);rect(x-29,y+63,58,77,t);oval(x,y+14,21,28,'#b67351');oval(x-2,y+2,23,20,ink)
 l(x-24,y+50,x-39,y+119,13,t);l(x+24,y+50,x+39,y+118,14,t)
}
// crown
c.save();c.translate(1024,106)
for(let [r,t] of [[95,'#221933'],[89,'#ff9d16'],[80,'#ffd966'],[72,'#382235']])oval(0,0,r,r,t)
c.beginPath();for(let [x,y] of [[-53,-29],[-23,-10],[0,-43],[23,-10],[53,-29],[39,24],[-39,24]])c.lineTo(x,y)
c.fillStyle='#ffcf43';c.fill();rect(-36,31,72,7,'#fff19b');c.restore()
// tram
c.save();c.translate(1160,0)
rect(13,54,300,428,'#2e2030');rect(23,66,280,388,'#db7621')
rect(35,91,256,61,ink);txt(163,134,'3  DUOMO',238,'#fff4ad','bold 38px sans-serif')
for(let i=0;i<3;i++){rect(32+91*i,176,83,151,ink);rect(37+91*i,181,73,137,fade(0,181,0,130,'#f6b868','#504359','#151930'))}
rect(19,326,282,37,'#ffe0a6');rect(24,447,277,19,'#372835')
for(let i of [60,260]){oval(i,410,19,19,ink);oval(i,410,14,14,'#fffac1');glow(i,410,55,'#ffba3a99')}
rect(73,24,179,29,'#251c39');rect(147,0,14,48,ink);c.restore()
// lantern
glow(1620,128,124,'#ffb326');glow(1620,128,79,'#ffab25');glow(1620,128,38,'#fff0bd')
oval(1620,128,12,18,'#ffffdd')
for(let x=0;x<8;x++)rect(1504+x*40,356,40,64,x%2?'#ff602c':'#fff0d3')
rect(1504,417,320,12,ink)
for(let i=0;i<2;i++)rect(1531+i*251,429,11,76,ink)
rect(1850,260,184,244,'#ffe6ac');rect(1855,265,174,234,'#33243c');txt(1942,370,'ARRIVO',160,'#ffdd62','bold 36px sans-serif')
require('fs').writeFileSync('a.png',C.toBuffer('image/png'))
