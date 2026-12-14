"""Blender 4.3+ | working units metres, X forward, Z up. Rebuild with blender -b -P model.py."""
import bpy, math, sys, os, random
from mathutils import Vector as V, Euler, Matrix
from math import pi, tau, sin, cos, copysign
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
random.seed(64)
parts={}; nodes={}; mats={}
out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../garage')
def col(s):
 c=[int(s[i:i+2],16)/255 for i in [0,2,4]]
 return [v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in c]+[1]
def mat(name,s,rough=.63,metal=0,emit=0):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.diffuse_color=col(s)
 bs=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',col(s)),('Roughness',rough),('Metallic',metal),('Emission Color',col(s)),('Emission Strength',emit)]:bs.inputs[k].default_value=v
 mats[name]=m
 return m
ink=mat('Black rubber','121823'); coal=mat('Treads','262937');blue=mat('Anodized navy','21354a',.32,.42)
steel=mat('Steel','8796a2',.29,.72);edge=mat('Chamfer','cdd6d3',.28,.6)
red=mat('Vermilion','fa5323',.34,.19);gold=mat('Amber','ffb628',.4,.15)
mint=mat('Reflective','a9f3da',.3,0,.4);lamp=mat('Headlamp','fff4c4',.25,0,2.4);tail=mat('Rear light','ff2815',.25,0,1.7)
j=mat('Giallo','ffad13');jd=mat('Saffron','dc600d');jl=mat('Sun','ffce49')
teal=mat('Petrol','15454b',.48);deep=mat('Dark petrol','102b33');iv=mat('Canvas','fff0cd'); white=mat('Laces','fff9e6')
pant=mat('Cargo','2d3249');fold=mat('Pocket','424863');gum=mat('Gum','b36737')
skin=mat('Skin','b9643b');cheek=mat('Gold skin','d18151');lip=mat('Mouth','733431')
hair=mat('Curls','261b26');brown=mat('Curl highlights','442932');shell=mat('Helmet enamel','14626a',.28,.18)
def group(name,p=(0,0,0),parent=None):
 global current
 ob=bpy.data.objects.new(name,None);sc.collection.objects.link(ob);ob.location=p;ob.empty_display_size=.06
 if parent:ob.parent=nodes[parent];ob.matrix_parent_inverse=nodes[parent].matrix_world.inverted()
 nodes[name]=ob;parts[name]=[];current=name;bpy.context.view_layer.update()
def add(o,m,smooth=False):
 o.data.materials.append(m)
 if smooth:
  for p in o.data.polygons:p.use_smooth=True
 parts[current].append(o);return o
def mesh(name,vs,fs,m,smooth=True):
 me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
 o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);return add(o,m,smooth)
def box(p,d,m,b=0,r=(0,0,0)):
 bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=r);o=bpy.context.object
 o.data.transform(Matrix.Diagonal((*d,1)))
 if b:
  mod=o.modifiers.new('Edges','BEVEL');mod.width=b;mod.segments=3;mod.harden_normals=True
  bpy.ops.object.modifier_apply(modifier=mod.name)
 return add(o,m)
def oval(p,d,m,r=(0,0,0),n=14):
 bpy.ops.mesh.primitive_uv_sphere_add(segments=n,ring_count=max(6,n//2),location=p,rotation=r)
 o=bpy.context.object;o.scale=d;return add(o,m,True)
def rod(a,b,w,m,w2=None,n=12):
 q=V(b)-V(a)
 bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=w,radius2=w if w2==None else w2,depth=q.length,location=(V(a)+V(b))*.5)
 o=bpy.context.object;o.rotation_euler=q.to_track_quat('Z','Y').to_euler()
 for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
 return add(o,m)
def path(pts,w,m,n=6):
 vs=[];fs=[];pts=list(map(V,pts));u=None
 for i,p in enumerate(pts):
  t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
  if u==None:u=t.orthogonal()
  v=t.cross(u).normalized();u=v.cross(t)
  for k in range(n):
   vs.append(p+w*(u*cos(tau*k/n)+v*sin(tau*k/n)))
   a=i*n+k;b=i*n+(k+1)%n
   if i:fs.append((a-n,b-n,b,a))
 return mesh('Piping',vs,fs,m)
def ring(p,r,w,m,n=34):
 path([(p[0]+r*cos(tau*k/n),p[1],p[2]+r*sin(tau*k/n)) for k in range(n+1)],w,m,8)
def lathe(p,profile,m,n=40):
 vs=[];fs=[]
 for i,(y,r) in enumerate(profile):
  for k in range(n):
   a=tau*k/n;vs.append(V(p)+V((r*cos(a),y,r*sin(a))))
   j=i*n+k;l=i*n+(k+1)%n
   if i:fs.append((j-n,j,l,l-n))
 return mesh('Turned',vs,fs,m)
def loft(rows,m,n=18,power=1):
 vs=[];fs=[]
 for i,(x,y,z,rx,ry) in enumerate(rows):
  f=lambda v:copysign(abs(v)**power,v)
  for k in range(n):
   t=tau*k/n;vs.append((x+rx*f(cos(t)),y+ry*f(sin(t)),z))
   a=i*n+k;b=i*n+(k+1)%n
   if i:fs.append((a-n,b-n,b,a))
 fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
 return mesh('Cut',vs,fs,m)
def spring(a,b):
 a=V(a);d=V(b)-a;u=V((0,1,0));v=d.normalized().cross(u)
 rod(a,a+d*.57,.017,ink);rod(a+d*.48,a+d,.011,edge)
 for t in (0,.86):rod(a+d*t,a+d*(t+.14),.03,blue)
 path([a+d*(.13+.75*i/80)+.024*(u*cos(tau*6*i/80)+v*sin(tau*6*i/80)) for i in range(81)],.0055,red)
def wheel(x):
 p=(x,0,.158)
 lathe(p,[(-.043,.096),(-.052,.116),(-.051,.142),(-.035,.152),(0,.155),(.035,.152),(.051,.142),(.052,.116),(.043,.096)],ink)
 lathe(p,[(-.045,.074),(-.047,.098),(.047,.098),(.045,.074),(-.045,.074)],blue)
 rod((x,-.053,.158),(x,.053,.158),.039,coal,n=24)
 for s in [-1,1]:
  ring((x,.047*s,.158),.093,.0037,gold)
  for i in range(28):
   t=tau*i/28
   box((x+.154*cos(t),s*.022,.158+.154*sin(t)),(.007,.042,.016),coal,.001,(s*.32,-t,0))
  for i in range(6):
   t=tau*i/6
   rod((x+.024*cos(t),.037*s,.158+.024*sin(t)),(x+.086*cos(t+.28),.037*s,.158+.086*sin(t+.28)),.007,steel,.011,7)
 lathe(p,[(-.057,.05),(-.057,.072),(-.053,.072),(-.053,.05),(-.057,.05)],steel,32)
 for i in range(12):
  t=tau*i/12;rod((x+.062*cos(t),-.059,.158+.062*sin(t)),(x+.062*cos(t),-.057,.158+.062*sin(t)),.004,ink,n=7)
def beam(a,b,w,h,m):
 d=V(b)-V(a)
 return box((V(a)+V(b))/2,(d.length,w,h),m,min(w,h)*.2,(0,-math.atan2(d.z,d.x),0))
group('Telaio')
box((-.046,0,.158),(.83,.215,.086),blue,.029)
box((-.05,0,.207),(.794,.208,.022),ink,.01)
for k in range(22):box((-.41+k*.033,0,.221),(.012,.166,.005),coal,.002)
for s in (-1,1):
 box((-.046,.108*s,.169),(.712,.009,.012),red,.003)
 for x in (-.389,.299):rod((x,.109*s,.146),(x,.115*s,.146),.007,edge,n=6)
beam((.26,0,.174),(.431,0,.373),.108,.088,blue)
beam((.316,0,.17),(.424,0,.335),.115,.025,red)
beam((-.326,0,.205),(-.476,0,.315),.164,.036,blue)
box((-.484,0,.309),(.017,.134,.023),tail,.005,(0,.4,0))
group('Sterzo',(.407,0,.36),'Telaio')
base=V((.439,0,.312));d=V((-.24,0,.967))
for a,b,r,m in [(0,.106,.064,blue),(.109,.151,.057,red),(.151,.178,.06,ink),(.178,.872,.039,teal),(.872,.914,.046,red),(.914,1,.031,steel)]:
 rod(base+d*a,base+d*b,r,m,n=18)
for t in [.235,.26,.285]:rod(base+d*t,base+d*(t+.011),.04,iv,n=18)
for sy in [-1,1]:
 path([(.213,0,1.271),(.208,.112*sy,1.271),(.168,.206*sy,1.304),(.16,.339*sy,1.304)],.015,blue,10)
 rod((.164,.216*sy,1.304),(.157,.342*sy,1.304),.023,ink)
 rod((.158,.337*sy,1.304),(.158,.35*sy,1.304),.024,red)
 path([(.164,.203*sy,1.306),(.209,.208*sy,1.287),(.211,.312*sy,1.278)],.006,steel)
 path([(.175,.22*sy,1.30),(.25,.189*sy,1.20),(.29,.094*sy,1.135),(.304,.042*sy,1.07),(.448,.046*sy,.445),(.47,.055*sy,.34),(.51,.063*sy,.20)],.005,ink)
box((.184,0,1.299),(.094,.109,.037),ink,.012,(0,-.34,0))
box((.178,0,1.32),(.063,.075,.006),mint,.003,(0,-.34,0))
rod((.206,0,1.20),(.31,0,1.20),.056,blue,.048,18)
rod((.309,0,1.20),(.315,0,1.20),.041,lamp,n=18)
for sign in [1,-1]:
 x=.566*sign;parent='Sterzo' if sign==1 else 'Telaio';name='Forcella' if sign==1 else 'Braccio'
 group(name,(sign*.365,0,.169),parent)
 for s in [-1,1]:
  y=.077*s
  beam((sign*.349,y,.161),(x,y,.158),.034,.046,blue)
  beam((sign*.368,y*1.24,.17),(x,y*1.24,.163),.006,.013,red)
  for X in [x,sign*.366]:
   rod((X,y,.158),(X,s*.102,.158),.017,steel)
   rod((X,.101*s,.158),(X,s*.109,.158),.011,ink,n=6)
  top=(sign*.422,y,.347 if sign==1 else .298)
  spring((sign*.524,y,.166),top)
  rod(top,(top[0],0,top[2]),.019,blue)
  if sign==1:beam((.349,y,.161),(.43,y,.349),.028,.036,blue)
 box((x-sign*.046,-.061,.193),(.041,.024,.065),red,.007,(0,sign*.41,0))
 # Curved one-piece mudguard with an inset amber accent.
 vs=[];fs=[]
 for k in range(23):
  a=.68+k*.084
  for h,(w,r) in enumerate([(-.064,.167),(-.064,.186),(-.05,.194),(0,.199),(.05,.194),(.064,.186),(.064,.167)]):
   vs.append((x+sign*r*cos(a),w,.158+r*sin(a)))
   if k and h:
    q=len(vs)-1;face=(q-8,q-1,q,q-7)
    fs.append(face if sign<0 else face[::-1])
 mesh('Mudguard',vs,fs,blue)
 for y in (-.062,.062):
  path([(x+sign*.189*cos(.88+i*.08),y,.158+.189*sin(.88+i*.08))for i in range(17)],.002,red,5)
 group('Ruota'+name,(x,0,.158),name);wheel(x)
group('Rider',(-.34,0,1.08),'Telaio')
# Staggered stance. Each cuff meets a separately built sneaker.
for s in [-1,1]:
 y=s*.063; x=-.245 if s<0 else .058
 hip=-.367; knee=-.245 if s<0 else -.035
 group('Gamba_'+str(s),(hip,y,1.067),'Rider')
 loft([(x-.033,y,.379,.048,.045),(x-.036,y,.406,.063,.063),(x-.054,y,.44,.084,.073),(x-.049,y,.469,.076,.073),(knee-.036,y,.613,.091,.081),(knee,y,.715,.097,.083),(knee-.011,y,.765,.085,.081),((knee+hip)*.5,y, .898,.135,.10),(hip,s*.083,1.04,.133,.105),(hip,s*.078,1.13,.124,.091)],pant,16,.82)
 rod((x-.028,y,.337),(x-.032,y,.404),.060,ink,.069)
 box(((knee+hip)*.5,y+s*.09,.906),(.172,.053,.17),fold,.022,(0,-.52,0))
 box(((knee+hip)*.5-.029,y+s*.117,.959),(.179,.023,.052),pant,.009,(0,-.52,0))
 box(((knee+hip)*.5-.034,y+s*.133,.957),(.056,.005,.014),gold,.001,(0,-.52,0))
 loft([(x+.014,y,.224,.139,.058),(x+.014,y,.235,.145,.061),(x+.014,y,.254,.146,.06),(x+.014,y,.265,.143,.06)],gum,16,.55)
 loft([(x+.014,y,.245,.144,.062),(x+.014,y,.278,.144,.062),(x+.014,y,.29,.135,.06),(x-.024,y,.323,.095,.056),(x-.041,y,.362,.069,.056)],iv,16,.58)
 box((x-.092,y,.311),(.058,.118,.074),teal,.016)
 for k in range(3):
  box((x-.024+k*.032,y+.058*s,.292),(.015,.008,.043),red,.003,(0,.57,0))
  rod((x+.017+k*.026,y-.033,.334-k*.009),(x+.017+k*.026,y+.033,.334-k*.009),.004,white,n=6)
group('Giacca',(-.35,0,1.111),'Rider')
loft([(-.368,0,1.,.115,.151),(-.373,0,1.06,.146,.197),(-.345,0,1.16,.135,.173)],pant)
loft([(-.364,0,1.074,.136,.185),(-.344,0,1.15,.151,.199)],jd)
loft([(-.355,0,1.111,.138,.187),(-.356,0,1.148,.178,.225),(-.35,0,1.201,.174,.221),(-.352,0,1.228,.161,.21),(-.324,0,1.272,.185,.217),(-.307,0,1.337,.167,.208),(-.266,0,1.48,.174,.22),(-.227,0,1.58,.163,.232),(-.217,0,1.649,.115,.184),(-.208,0,1.681,.088,.12)],j,22,.86)
path([(-.217,0,1.11),(-.174,0,1.17),(-.182,0,1.23),(-.132,0,1.274),(-.13,0,1.34),(-.084,0,1.488),(-.056,0,1.58),(-.092,0,1.656)],.007,jd)
oval((-.386,0,1.588),(.144,.226,.139),jd,(0,.24,0))
oval((-.358,0,1.633),(.156,.237,.108),j,(0,.18,0))
rod((-.214,0,1.555),(-.163,0,1.77),.086,skin)
oval((-.201,0,1.663),(.124,.163,.068),deep)
for s in [-1,1]:
 sy=s*.202
 path([(-.129,s*.069,1.67),(-.058,s*.065,1.604),(-.078,s*.072,1.503)],.005,iv)
 group('Manica_'+str(s),(-.238,sy,1.564),'Giacca')
 loft([(-.188,s*.284,1.244,.055,.064),(-.212,s*.279,1.291,.095,.084),(-.244,s*.26,1.382,.078,.084),(-.238,s*.25,1.418,.09,.093),(-.231,s*.231,1.519,.094,.1),(-.233,sy,1.576,.098,.104),(-.233,sy,1.635,.063,.071),(-.232,sy,1.65,.025,.02)],j)
 rod((-.235,s*.243,1.46),(-.23,s*.236,1.502),.096,iv,.098,n=18)
 rod((-.233,s*.248,1.445),(-.232,s*.244,1.463),.095,deep,n=18)
 oval((-.194,s*.279,1.298),(.102,.087,.085),j)
 rod((-.20,s*.278,1.301),(.081,s*.287,1.308),.085,j,.062,18)
 rod((-.132,s*.282,1.301),(-.098,s*.283,1.302),.084,jl,.08,16)
 rod((.039,s*.286,1.307),(.097,s*.285,1.304),.069,jd,.056,16)
 rod((.077,s*.285,1.307),(.12,s*.284,1.307),.056,deep,.043)
 oval((.148,s*.279,1.326),(.063,.053,.034),ink)
 oval((.137,s*.245,1.299),(.034,.024,.021),ink)
 for k in range(4):oval((.19,s*(.25+.019*k),1.31),(.018,.012,.027),coal)
# Roll-top courier bag and webbing.
group('Zaino',(-.455,0,1.38),'Giacca')
box((-.519,0,1.367),(.191,.341,.362),deep,.05,(0,.225,0))
box((-.619,0,1.326),(.055,.301,.188),teal,.019,(0,.225,0))
box((-.506,0,1.529),(.231,.366,.112),teal,.041,(0,.225,0))
box((-.601,0,1.438),(.061,.34,.087),iv,.012,(0,.225,0))
for s in [-1,1]:
 box((-.615,s*.117,1.424),(.041,.032,.205),ink,.004,(0,.225,0))
 box((-.639,s*.117,1.40),(.024,.043,.039),red,.007,(0,.225,0))
 path([(-.53,s*.127,1.56),(-.35,s*.14,1.653),(-.205,s*.122,1.669),(-.112,s*.121,1.565),(-.132,s*.132,1.48),(-.31,s*.215,1.299),(-.53,s*.141,1.246)],.022,deep,8)
# Graphic embroidered chevron.
for s in [-1,1]:rod((-.64,s*.052,1.458),(-.65,0,1.418),.009,red,n=7)
group('Testa',(-.169,0,1.71),'Giacca')
loft([(-.078,0,1.686,.047,.061),(-.089,0,1.711,.084,.09),(-.121,0,1.754,.123,.119),(-.137,0,1.818,.133,.135),(-.145,0,1.898,.136,.135),(-.157,0,1.951,.096,.095),(-.164,0,1.98,.036,.03)],cheek,28)
oval((-.008,0,1.78),(.024,.023,.019),skin)
path([(-.007,-.041,1.754),(-.001,-.017,1.747),(-.001,.018,1.746),(-.006,.032,1.75)],.0037,lip)
for s in [-1,1]:
 oval((-.018,s*.057,1.817),(.011,.026,.016),white,(0,0,s*.42))
 oval((-.009,s*.053,1.817),(.009,.013,.016),hair)
 oval((-.001,s*.05,1.823),(.003,.004,.004),white,n=8)
 path([(-.01,s*.025,1.846),(-.022,s*.064,1.857),(-.037,s*.088,1.847)],.007,hair)
 oval((-.156,s*.131,1.784),(.029,.024,.042),skin)
 path([(-.128,s*.134,1.84),(-.098,s*.119,1.746),(-.074,s*.085,1.705),(-.059,0,1.679)],.009,deep)
for k in range(18):
 t=tau*k/18;fr=max(0,cos(t));z=1.798+.071*fr-.028*max(-cos(t),0)
 oval((-.17+.128*cos(t),.127*sin(t),z),(.044,.045,random.uniform(.038,.053)),brown if k%4==0 else hair,n=10)
loft([(-.175,0,1.845,.157,.16),(-.17,0,1.866,.174,.18),(-.175,0,1.921,.173,.181),(-.178,0,1.995,.142,.144),(-.18,0,2.035,.083,.086),(-.18,0,2.051,.004,.004)],shell,28)
oval((-.042,0,1.883),(.117,.163,.016),deep,(0,.098,0),24)
for s in [-1,1]:
 oval((-.203,s*.153,1.848),(.093,.036,.064),shell)
 rod((-.163,s*.17,1.842),(-.163,s*.194,1.842),.026,gold,n=16)
 for i in range(3):oval((-.236+.039*i,s*.176,1.925),(.012,.009,.009),ink,n=8)
for y in [-.025,.025]:
 path([(-.344,y,1.871),(-.347,y,1.921),(-.316,y,1.991),(-.26,y,2.032),(-.18,y,2.05),(-.096,y,2.032),(-.037,y,1.994),(-.003,y,1.927),(.002,y,1.886)],.009,iv,8)
# Keep the independent pivot of each mechanical or clothing assembly.
for key,objects in parts.items():
 if not objects:continue
 bpy.ops.object.select_all(action='DESELECT')
 for o in objects:o.select_set(True)
 bpy.context.view_layer.objects.active=objects[0]
 bpy.ops.object.join()
 o=bpy.context.object;par=nodes[key];o.data.transform(par.matrix_world.inverted()@o.matrix_world)
 o.parent=par;o.matrix_parent_inverse=Matrix.Identity(4);o.matrix_basis=Matrix.Identity(4);o.name='Mesh_'+key
 bpy.ops.object.material_slot_remove_unused()
bpy.context.view_layer.update()
print('TRIS',sum(sum(len(f.vertices)-2 for f in o.data.polygons) for o in sc.objects if o.type=='MESH'))
bpy.ops.export_scene.gltf(filepath=out+'/rider.glb',export_format='GLB',export_cameras=False,export_lights=False,export_yup=True)
sc.render.engine='CYCLES';sc.cycles.samples=32;sc.cycles.use_denoising=False
sc.render.resolution_percentage=100
sc.world=bpy.data.worlds.new('Cielo');sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.51,.59,.78,1)
sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.48
def aim(o,p):
 o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
def area(pos,power,size,rgb):
 bpy.ops.object.light_add(type='AREA',location=pos);o=bpy.context.object;o.data.energy=power;o.data.shape='DISK';o.data.size=size;o.data.color=rgb;aim(o,(0,0,1.))
area((3,-3,4),430,3,(1.,.82,.64));area((-2,2,3.8),640,2.4,(1.,.66,.35));area((-1,-3,2),140,2,(.55,.76,1))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.001));bpy.context.object.data.materials.append(mat('Stone','525d70'))
bpy.ops.object.camera_add();cam=bpy.context.object;sc.camera=cam;cam.data.lens=64
sc.view_settings.look='AgX - Medium High Contrast'
sc.render.image_settings.file_format='PNG'
bpy.ops.wm.save_as_mainfile(filepath=out+'/../work/rider.blend')
for angle in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []):
 sc.render.resolution_x=720;sc.render.resolution_y=900
 cam.location={'side':(0,-4.75,1.25),'hero':(3.35,-3.35,1.77),'rear':(-3.3,-3.35,1.7),'close':(1.05,-1.23,1.93),'wheel':(1.62,-1.26,.56)}[angle]
 aim(cam,(-.05,0,1.04) if angle not in ('wheel','close') else ((.397,0,.29) if angle=='wheel' else (-.14,0,1.65)))
 sc.render.filepath=out+'/'+angle+'.png';bpy.ops.render.render(write_still=True)
