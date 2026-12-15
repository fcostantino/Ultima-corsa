extends Node3D
const R := 18.0
const HALF := 100.0+PI*R
const LENGTH := HALF*2
const GATES := [[22.,-1.6],[45.,1.7],[70.,-1.7],[95.,1.5],[HALF+16.,1.7],[HALF+36.,-1.7],[HALF+56.,1.7],[HALF+77.,-1.7]]
const BUMPS := [81.,HALF+86.,HALF+89.]
const INK := Color("242936")
const IVORY := Color("eedfc1")
const AMBER := Color("ffac38")
const RED := Color("df5233")
const MINT := Color("41dac4")
var batches := {}

# Arc length and lateral offset are shared by visuals, camera and hit tests.
static func frame(d:float,side:=0.0)->Transform3D:
	d=fposmod(d,LENGTH)
	var back:=d>=HALF
	var s:=fmod(d,HALF)
	var a:=maxf(0,s-100)/R
	var p:=Vector3(minf(s,100)-50+sin(a)*R,0,-R*cos(a))
	if back:
		p=-p
		a+=PI
	var b:=Basis(Vector3.UP,-a)
	return Transform3D(b,p+b.z*side)

static func rise(s:float)->float:
	var h:=0.
	for x in BUMPS:
		h=maxf(h,.052*clampf(1-absf(s-x)/.58,0,1))
	return h

func block(t:Transform3D,local:Vector3,size:Vector3,c:Color,kind:=0,rot:=0.):
	if not batches.has(kind): batches[kind]=[]
	batches[kind].append([Transform3D(t.basis*Basis(Vector3.UP,rot)*Basis.from_scale(size),t*local),c])

func build():
	var step:=LENGTH/240
	for i in 240:
		var s:=step*i
		var t:=frame(s)
		var bend:=fmod(s,HALF)>100
		if i%4==0:
			block(t,Vector3(0,.01,0),Vector3(1.7,.014,.085),Color("aaa7a2"))
		for k in [-1,1]:
			var span:float=step*(1-k*4.5/R if bend else 1.)+.085
			block(t,Vector3(0,.012,k*4.08),Vector3(span,.015,.11),IVORY)
			block(t,Vector3(0,.06,k*4.49),Vector3(span,.12,.43),RED if i%4<2 else IVORY)
			block(t,Vector3(0,.32,k*4.98),Vector3(span+.09,.64,.36),INK)
			block(t,Vector3(0,.56,k*4.78),Vector3(span,.09,.04),AMBER if i%3==0 else Color("596072"))
			if i%5==0:
				block(t,Vector3(0,.9,k*4.88),Vector3(.095,.68,.095),INK)
				block(t,Vector3(0,1.15,k*4.88),Vector3(.14,.22,.14),IVORY,2)
			if i%12==0:
				block(t,Vector3(0,2.7,k*5.45),Vector3(.11,5.4,.11),INK)
				block(t,Vector3(0,5.39,k*4.8),Vector3(.25,.13,1.55),INK)
				block(t,Vector3(0,5.31,k*4.32),Vector3(.25,.06,.64),Color("ffcd82"),2)
			if i%6==0 and k==-1:
				block(t,Vector3(0,1.65,-7),Vector3(.3,3.3,.3),Color("453037"))
				for n in 3:
					block(t,Vector3(n*.64-.65,3.4+sin(i+n),-7),Vector3(2.95,3.65,2.95),[Color("344a48"),Color("435044"),Color("303a40")][n],1)
		if bend and i%3==0:
			block(t,Vector3(0,1.01,-4.97),Vector3(1.3,.7,.13),INK)
			for k in [-1,1]:
				var sign_t:=Transform3D(t.basis*Basis(Vector3.BACK,k*-.6),t*Vector3(0,1.01+k*.123,-4.88))
				block(sign_t,Vector3.ZERO,Vector3(.49,.088,.05),AMBER,2)
	for i in range(-10,11):
		for k in [-1,1]:
			var h:=9.+fposmod(i*13.7+k*7.,13.)
			var t:=Transform3D(Basis.IDENTITY,Vector3(i*11,0,k*39))
			block(t,Vector3(0,h/2,0),Vector3(10.9,h,11),[Color("785049"),Color("916651"),Color("5c5057")][posmod(i,3)])
			block(t,Vector3(0,h,0),Vector3(11.25,.42,11.3),INK)
			for level in int(h/3):
				for j in 4:
					block(t,Vector3(-3.9+j*2.6,1.7+level*3,-k*5.55),Vector3(1.15,1.66,.15),Color("fdba69") if posmod(i*7+level*11+j*3,5)<2 else INK)
	for k in [-1,1]:
		for i in range(-4,5):
			var t:=Transform3D(Basis.IDENTITY,Vector3(k*86,0,i*10))
			block(t,Vector3(0,5,0),Vector3(10,10+i%3,9.95),Color("70565b"))
			for j in 3:
				block(t,Vector3(-5*k,5,j*2.6-2.6),Vector3(.2,3,1.3),Color("ffa959") if j==1 else INK)
	for g in GATES:
		var t:=frame(g[0],g[1])
		block(t,Vector3(0,.022,0),Vector3(.28,.02,2.65),MINT,2)
		for k in [-1,1]:
			block(t,Vector3(0,.4,k*1.35),Vector3(.18,.8,.18),RED)
			block(t,Vector3(0,.62,k*1.35),Vector3(.195,.145,.195),IVORY,2)
			for j in 3:
				block(t,Vector3(-1-j*1.35,.025,k*.43),Vector3(1.1,.015,.14),MINT,0,k*.65)
	for s in BUMPS:
		for i in 12:
			var u:float=s+(i-5.5)*.095
			block(frame(u),Vector3(0,rise(u)-.018,0),Vector3(.105,.04,8.35),AMBER if i in [2,3,8,9] else INK)
	for i in 20:
		block(frame(0),Vector3(0,.026,(i-9.5)*.4),Vector3(.65,.02,.4),IVORY if i%2 else INK)
	for kind in batches:
		var data:Array=batches[kind]
		var mesh:Mesh=BoxMesh.new()
		if kind==1:
			mesh=SphereMesh.new()
			mesh.radial_segments=7
			mesh.rings=4
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=1
		if kind==2: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material=mat
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		mm.instance_count=data.size()
		for i in data.size():
			mm.set_instance_transform(i,data[i][0])
			mm.set_instance_color(i,data[i][1])
		var obj:=MultiMeshInstance3D.new()
		obj.multimesh=mm
		obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(obj)
	batches.clear()
