from pathlib import Path
src=Path('work/model.py').read_text()
exec(src[:src.index("group('Telaio')")].split('def wheel(')[0])
import numpy as np
bpy.ops.import_scene.gltf(filepath=os.path.abspath('work/source/kinki.glb'))
body=bpy.context.object;body.name='Kinki'
for node in body.data.materials[0].node_tree.nodes:
 if node.type=="TEX_IMAGE": node.image=bpy.data.images.load(os.path.abspath("work/tuta.jpg"))
a=np.empty(len(body.data.vertices)*3,dtype='f');body.data.vertices.foreach_get('co',a)
v=a.reshape(-1,3)*1.77+[0,0,.88049]
x,y,z=v.T
def ease(t):
 t=t.clip(0,1);return t*t*(3-2*t)
rear=y>0
foot=1-ease((z-.14)/.31)
angle=np.where(rear,.69,-.32)*foot
dx=x-np.where(rear,.067,-.05)
dy=y-np.where(rear,.265,-.19)
X=x+dx*(np.cos(angle)-1)-dy*np.sin(angle)
Y=y+dy*(np.cos(angle)-1)+dx*np.sin(angle)
X+=np.where(rear,np.interp(z,[0,.15,.4,.6,.94],[-.282,-.282,-.20,-.157,-.2]),np.interp(z,[0,.15,.52,.94],[.103,.103,.08,-.2]))
Y+=np.where(rear,np.interp(z,[0,.14,.31,.58,.91],[-.212,-.212,-.118,-.048,-.036]),np.interp(z,[0,.14,.31,.58,.91],[.135,.135,.075,.034,-.036]))
Y=np.sign(Y)*(abs(Y)-.90*np.maximum(0,abs(Y)-.158)*ease((z-.81)/.2)*(1-ease((z-1.36)/.12)))
Z=z+.224-.068*ease((z-.12)/.86)
X+=.106*ease((z-.98)/.55)
# Keep gaze level
t=ease((z-1.44)/.1)*.26
Z+=(x+.05)*np.sin(t)+(z-1.5)*(np.cos(t)-1)
X+=(x+.05)*(np.cos(t)-1)-(z-1.5)*np.sin(t)
body.data.vertices.foreach_set('co',np.stack([X,Y,Z],1).astype('f').flatten());body.data.update()
for f in body.data.polygons:f.use_smooth=True
navy=mat('Tuta','35466b');white=mat('Banda','e9e6d9');cuff=mat('Polso','af3627');skin=mat('Pelle','b87852');glove=mat('Guanto','21202a')
for s in [-1,1]:
 group('Braccio'+str(s))
 pts=[(-.166,.143,1.605,.062),(-.166,.17,1.58,.090),(-.163,.202,1.54,.088),(-.16,.22,1.47,.077),(-.15,.239,1.41,.083),(-.15,.248,1.375,.075),(-.15,.251,1.35,.083),(-.14,.258,1.32,.074),(-.118,.264,1.302,.083),(-.083,.268,1.295,.073),(-.044,.27,1.298,.066),(-.03,.27,1.299,.068),(-.018,.27,1.30,.054)]
 vs=[];fs=[]
 for i,(xx,yy,zz,r) in enumerate(pts):
  ang=max(0,min(1,(i-5)/4))*1.57
  for k in range(24):
   u=k*tau/24;rr=r*(1+.035*sin(5*u+i))
   vs.append((xx+rr*sin(u)*cos(ang),s*(yy+rr*cos(u)),zz+rr*sin(u)*sin(ang)))
   if i:
    l=i*24+k;b=i*24+(k+1)%24;f=(l-24,b-24,b,l)
    fs.append(f if s>0 else f[::-1])
 fs.append(tuple(range(23,-1,-1)) if s>0 else tuple(range(24)))
 arm=mesh('Manica',vs,fs,navy);arm.data.materials.append(white)
 for f in arm.data.polygons:
  if f.index%24 in (0,23):f.material_index=1
 rod((-.023,s*.27,1.30),(.008,s*.27,1.302),.056,cuff,.051)
 rod((.005,s*.27,1.302),(.129,s*.274,1.324),.05,skin,.032,20)
 oval((.148,s*.275,1.329),(.052,.054,.029),glove)
 for k in range(4):
  yy=s*(.24+.023*k)
  path([(.156,yy,1.338),(.19,yy,1.324),(.194,yy,1.297),(.174,yy,1.28)],.012,glove,10)
 oval((.141,s*.232,1.30),(.027,.017,.022),glove)
exec(src[src.index('# Keep the independent'):src.index("sc.render.engine=")].replace('/rider.glb','/kinki.glb'))
