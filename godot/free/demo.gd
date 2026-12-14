extends Node2D
const Drive=preload("res://free/motion.gd")
const Shops=preload("res://free/shops.webp")
const Park=preload("res://free/park.webp")
const Rider=preload("res://free/rider.webp")
const Front=preload("res://free/front.webp")
const CREAM=Color("fff1cf")
const INK=Color("182039")
const SUN=Color("ffc65c")
const MINT=Color("95e6ce")
const CENTER=Vector2(480,307)
const JOY=Vector2(123,414)
const GAS=Vector2(843,424)
const STOP=Vector2(688,449)
var m=Drive.new()
var sound=preload("res://free/foley.gd").new()
var camera=m.pos
var z=1.
var pitch=.61
var fingers={}
var stick=Vector2.ZERO
var gas=false
var brake=false
var quiet=false
var paused=false
var manual=false
var reported=false
var switch_age=0.
var hud
var pool=[]
var used=0
var matte=ShaderMaterial.new()
var pavement
var grass
var glow
var font=ThemeDB.fallback_font

func _ready():
	var shader=Shader.new()
	shader.code="""shader_type canvas_item;
	void fragment(){
		vec4 tex = texture(TEXTURE,UV);
		float key = min(tex.r,min(tex.g,tex.b));
		COLOR.a *= 1.0-smoothstep(0.87,0.985,key);
	}"""
	matte.shader=shader
	pavement=tile(false)
	grass=tile(true)
	var gradient=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color("ffffff00")])
	glow=GradientTexture2D.new()
	glow.gradient=gradient
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	hud=Node2D.new()
	add_child(hud)
	hud.z_index=5
	hud.draw.connect(draw_hud)
	add_child(sound)
	Engine.max_fps=60
	if OS.is_debug_build():
		print("TICINESE_MENU ",Time.get_ticks_msec())
		RenderingServer.frame_post_draw.connect(ready_frame,CONNECT_ONE_SHOT)

func ready_frame():
	print("TICINESE_RIDE ",Time.get_ticks_msec())

func tile(lawn):
	var rng=RandomNumberGenerator.new()
	rng.seed=58
	var img=Image.create(192,96,false,Image.FORMAT_RGB8)
	var tint=0.
	for y in 96:
		for x in 192:
			var u=(x+12*(int(y/8)%2))%24
			if u==0 or x==0: tint=rng.randf_range(-.022,.021)
			var n=rng.randf_range(-.024,.024)+tint
			if not lawn and (y%8==0 or u==0): n-=.048
			var base=Color("505c42") if lawn else Color("736571")
			img.set_pixel(x,y,base+Color(n,n,n,0))
	return ImageTexture.create_from_image(img)

func clear_input():
	fingers.clear()
	gas=false
	brake=false
	stick=Vector2.ZERO

func select(index):
	clear_input()
	m.switch_to(index)
	switch_age=0.
	paused=false

func pause():
	paused=not paused
	clear_input()

func down(id,p):
	if paused:
		if Rect2(304,361,352,64).has_point(p):
			m.reset()
			select(m.kind)
		else: pause()
	elif p.y<90 and p.x>861: pause()
	elif p.y<90 and p.x>762: quiet=not quiet
	elif p.y<92 and p.x<523:
		select(clampi(int((p.x-18)/166),0,2))
	else: fingers[id]=p

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed: down(e.index,e.position)
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index): fingers[e.index]=e.position
	elif e is InputEventMouseButton and e.device!=-1:
		if e.pressed: down(-1,e.position)
		else: fingers.erase(-1)
	elif e is InputEventMouseMotion and fingers.has(-1): fingers[-1]=e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_1,KEY_2,KEY_3]: select(e.keycode-KEY_1)
		if e.keycode==KEY_R:
			m.reset()
			select(m.kind)
		if e.keycode in [KEY_P,KEY_ESCAPE]: pause()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and not manual and not paused and is_node_ready():
		pause()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: pause()

func controls():
	stick=Vector2.ZERO
	gas=Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE)
	brake=Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	for p in fingers.values():
		if p.x<455:
			var diff=p-JOY
			if diff.length()>13: stick=Vector2(diff.x,diff.y/pitch).normalized()
		elif p.y>230:
			if p.x>=765: gas=true
			else: brake=true

func _physics_process(dt):
	if paused or manual: return
	controls()
	var turn=int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A))
	advance(dt,turn)

func advance(dt,turn=0.):
	m.tick(dt,stick,gas,brake,turn)
	switch_age+=dt
	var cross=1.-smoothstep(80.,390.,minf(absf(m.pos.x-1775),absf(m.pos.x-3570)))
	var lift=cross*smoothstep(40.,193.,m.speed)
	pitch=lerpf(pitch,.61+.16*lift,1.-exp(-dt*3.))
	z=lerpf(z,1.08-.21*lift-.00029*m.speed,1.-exp(-dt*4.))
	camera=camera.lerp(m.pos+m.velocity*.43,1.-exp(-dt*6.))
	if not reported and m.distance>12:
		reported=true
		print("TICINESE_MOVING ",m.pos)

func _process(_dt):
	sound.update(m,quiet or paused,brake)
	queue_redraw()
	hud.queue_redraw()

func pt(p):
	return CENTER+(p-camera)*Vector2(1,pitch)*z

func box(x,y,w,h,c):
	draw_rect(Rect2(pt(Vector2(x,y)),Vector2(w,h*pitch)*z),c)

func line(x,y,x2,y2,c,w):
	draw_line(pt(Vector2(x,y)),pt(Vector2(x2,y2)),c,w*z,true)

func oval(p,w,h,c):
	draw_set_transform(pt(p),0,Vector2(z,z*pitch))
	draw_circle(Vector2.ZERO,w,c) if w==h else ellipse(w,h,c)
	draw_set_transform(Vector2.ZERO)

func ellipse(w,h,c):
	var pts=PackedVector2Array()
	for i in 24: pts.append(Vector2.from_angle(i*TAU/24)*Vector2(w,h))
	draw_colored_polygon(pts,c)

func stamp(tex,src,base,height,flip=false,tilt=0.,opacity=1.,squash=1.):
	var p=pt(base)
	if p.x< -height*z or p.x>960+height*z or p.y< -10 or p.y>550+height*z: return
	if pool.size()==used:
		var obj=Sprite2D.new()
		obj.material=matte
		obj.region_enabled=true
		obj.region_filter_clip_enabled=true
		obj.centered=false
		add_child(obj)
		pool.append(obj)
	var node=pool[used]
	used+=1
	node.visible=true
	node.texture=tex
	node.region_rect=src
	node.offset=Vector2(-src.size.x*.5,-src.size.y)
	node.position=p
	node.rotation=tilt
	node.scale=Vector2(squash,1)*height*z/src.size.y
	node.flip_h=flip
	node.modulate=Color(1,1,1,opacity)

func light(p,w,h,tint):
	var size=Vector2(w,h)*z
	draw_texture_rect(glow,Rect2(pt(p)-size*.5,size),false,tint)

func lamp(x,y):
	var base=pt(Vector2(x,y))
	var top=base-Vector2(0,132)*z
	draw_circle(base,6*z,INK)
	draw_line(base,top,INK,4*z)
	draw_line(top,top+Vector2(28,0)*z,INK,4*z)
	top+=Vector2(28,5)*z
	draw_circle(top,10*z,INK)
	draw_circle(top+Vector2(0,3),7*z,SUN)
	draw_texture_rect(glow,Rect2(top-Vector2(49,46),Vector2(98,98)),false,Color("ffc1579a"))

func scenery():
	# Details stay in world space while the camera rises.
	for i in 245:
		var x=159+fposmod(i*389.1,1390.)
		var y=664+fposmod(i*93.1,541.)
		if absf(x-camera.x)>700 or (x<735 and y<1065): continue
		var tint=Color("dfaf6685") if i%4==0 else Color("93994090")
		if y>884 and y<995: tint=Color("734a384a")
		line(x,y,x+6,y-3,tint,2)
		if i%6==0: line(x-2,y,x-5,y-10,Color("283d388c"),2)
	for x in [125,757,1190,1700,2130,2600,3160,3550]:
		if absf(camera.x-x)>770: continue
		var y=103 if x!=1700 else 633
		lamp(x,y)
		light(Vector2(x,y),383,273,Color("ffaa533e"))
	for x in [775,1200,1550]:
		light(Vector2(x,790),382,293,Color("f7ad5242"))
	for x in [927,1140,1440,2070,3060]:
		var y=359 if x%2==0 else 1288
		var v=Vector2(x,y)
		oval(v,24,24,Color("302c3c"))
		oval(v,20,20,Color("635665"))
		for j in range(-10,16,6): line(x-12,y+j,x+12,y+j,INK,1)
	for x in [135,930,1860,2610,3390]:
		for i in 4:
			line(x+i*42,1338,x+i*42+22,1317,Color("d9b685a8"),4)
			line(x+i*42,1338,x+i*42+22,1359,Color("d9b685a8"),4)
	# Public drinking fountain at the end of the park.
	oval(Vector2(1435,1133),53,44,Color("334038"))
	oval(Vector2(1435,1133),41,34,Color("658489"))
	line(1435,1140,1435,1000,Color("172f32"),31)
	line(1432,1140,1432,1000,Color("326455"),21)
	line(1435,1020,1469,1020,Color("ac9457"),5)
	line(1469,1020,1469,1133,Color("b1edf0a1"),2)
	oval(Vector2(1435,1000),23,18,Color("25564b"))
	oval(Vector2(1435,988),10,10,Color("829360"))

func ground():
	draw_rect(Rect2(0,0,960,540),Color("28253b"))
	var corner=pt(Vector2(-900,-100))
	draw_set_transform(corner,0,Vector2(z,z*pitch/.61))
	draw_texture_rect(pavement,Rect2(0,0,5580,1560),true,Color("c2b9c9"))
	draw_set_transform(Vector2.ZERO)
	for y in [0,2140]:
		line(-150,y,3980,y,Color("cfad89"),7)
	for x in range(-250,4080,180):
		var tree=Vector2(x,2420+sin(x)*41)
		stamp(Park,Rect2(802,0,734,534),tree,246)
	for x in [0,3780]:
		for y in range(40,2140,190):
			if abs(camera.x-x)<730:
				stamp(Park,Rect2(802,0,734,534),Vector2(x+(-145 if x==0 else 145),y+105),224)
		box(x-14,0,28,2140,Color("c8aa89"))
		for y in range(10,2140,120): box(x-14,y,28,57,Color("434055"))
	box(0,-50,3780,176,Color("b5957c"))
	for x in range(0,3780,82): line(x,5,x,126,Color("856b66"),1)
	line(0,126,3780,126,CREAM,5)
	for x in range(70,3780,113):
		if abs(x-1775)>172: box(x,351,57,5,Color("dfcaa578"))
	for x in [1600,3270]:
		for y in range(163,552,48): box(x,y,114,21,Color("f7e1bf99"))
	for y in [1488,1572]:
		line(-700,y,4480,y,INK,13)
		line(-700,y,4480,y,Color("bfad96"),5)
		line(-700,y+4,4480,y+4,Color("766d7b"),2)
	for x in range(220,3800,290):
		light(Vector2(x,65),399,278,Color("ffb64a34"))
	# Permeable park paths and two built blocks create three cross streets.
	box(148,651,1410,565,Color("c3a484"))
	draw_texture_rect(grass,Rect2(pt(Vector2(158,663)),Vector2(1388,540*pitch)*z),true)
	box(743,652,70,565,Color("ad9472"))
	box(810,884,740,113,Color("ad9472"))
	for x in range(179,1540,43):
		if abs(x-778)>58: box(x,658,30,9,Color("354638"))
	for block in [m.WALLS[4+1],m.WALLS[6],m.WALLS[8]]:
		box(block.position.x-33,block.position.y-36,block.size.x+66,block.size.y+70,Color("b29479"))
		box(block.position.x,block.position.y,block.size.x,block.size.y,Color("513844"))
		for j in range(0,int(block.size.y),28):
			box(block.position.x,block.position.y+j,block.size.x,13,Color("874b41"))
	box(1070,1780,1580,430,Color("214457"))
	for i in 96:
		var x=1070+fposmod(i*129+m.time*15,1500)
		var y=1790+(i*67)%395
		line(x,y,x+46+sin(i+m.time)*20,y,Color("efbf754c") if i%3 else Color("78ced76a"),3)
	line(1070,1780,2650,1780,CREAM,8)
	for x in range(1080,2650,104):
		line(x,1780,x,1714,INK,6)
	line(1080,1714,2640,1714,INK,4)
	for p in m.CONES:
		oval(p,30,13,Color("31233990"))
		var q=pt(p)
		draw_colored_polygon(PackedVector2Array([q+Vector2(-16,0),q-Vector2(0,43),q+Vector2(16,0)]),Color("ff7838"))
		draw_line(q+Vector2(-8,-15),q+Vector2(8,-15),CREAM,6)

func rider():
	var kind=m.kind
	var dir=Vector2.from_angle(m.angle)
	var ratio=m.speed/m.MAXIMUM[kind]
	var bob=sin(m.wheel*(.28 if kind==1 else 1.))*ratio*(3.3 if kind==1 else 1.)
	var h=[147.,148.,157.][kind]
	var height=h+maxf(0,1.-switch_age*3.)*6.
	var base=m.pos+Vector2(0,3+bob)
	var tilt=m.lean*.128*dir.y+dir.x*(.033*ratio+(.033 if brake else 0.))
	var mirror=dir.x<0
	if absf(dir.x)<.36:
		stamp(Front,Rect2(512 if dir.y>0 else 0,512*kind+34,512,452),base,height,false,tilt)
	else:
		var col=0 if absf(dir.y)<.405 else (1 if dir.y<0 else 2)
		var src=Rect2(col*512,[0,341,690 if col==2 else 686][kind],512,[340,344,333 if col==2 else 337][kind])
		stamp(Rider,src,base,height,mirror,tilt,1.,1.-.055*absf(dir.y))

func world():
	ground()
	scenery()
	var actors=[]
	for i in 7:
		var r=[3,0,1,2,3,1,3][i]
		var src=Rect2(768*(r%2),516*int(r/2),767,513 if r<2 else 506)
		stamp(Shops,src,Vector2(293+i*540,49),389)
	for entry in [[2,2279,1160],[3,3110,1160],[2,3235,2110]]:
		var r=entry[0]
		actors.append([Vector2(entry[1],entry[2]),Shops,Rect2(768*(r%2),516*int(r/2),767,506),360 if r!=3 else 416])
	actors.append([Vector2(465,1060),Park,Rect2(782,538,752,474),329])
	actors.append([Vector2(974,830),Park,Rect2(0,7,800,522),144])
	oval(Vector2(974,813),113,32,Color("211d2b88"))
	for p in [Vector2(1343,810),Vector2(1121,1190),Vector2(97,738),Vector2(451,1811),Vector2(635,1811)]:
		oval(p,89,44,Color("18182e66"))
		actors.append([p,Park,Rect2(802,0,734,534),249])
	var tram=Vector2(m.tram_x,m.TRACK)
	actors.append([tram,Park,Rect2(0,543,772,477),295])
	oval(tram,236,48,Color("22192b8a"))
	oval(m.pos,43+absf(cos(m.angle))*19,21,Color("1c1528a4"))
	var f=Vector2.from_angle(m.angle)
	light(m.pos+f*113,158,99,Color("ffe5a373"))
	if m.speed>140:
		for i in 4:
			var a=m.pos-f*(65+fposmod(m.distance+i*87,110))+f.orthogonal()*(23-i*14)
			draw_line(pt(a),pt(a-f*m.speed*.1),Color("f7c77882"),2)
	actors.append([m.pos,null])
	actors.sort_custom(func(a,b):return a[0].y<b[0].y)
	for item in actors:
		if item[1]==null:
			rider()
			continue
		var d=item[0]-m.pos
		var cover=d.y>0 and d.y*pitch<item[3]+120 and absf(d.x)<item[3]*.77+55
		var opacity=1.
		if cover:
			opacity=smoothstep(.35,1.,maxf(absf(d.x)/(item[3]*.77+55),d.y*pitch/(item[3]+120)))
		stamp(item[1],item[2],item[0],item[3],false,0.,opacity)
	for i in range(used,pool.size()): pool[i].hide()

func _draw():
	used=0
	world()

func panel(rect,c=Color("111b31df"),radius=15):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	hud.draw_style_box(style,rect)

func label_at(p,t,size=17,c=CREAM):
	var w=font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	hud.draw_string(font,p-Vector2(w*.5,0),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func dial(p,r,down,c):
	hud.draw_circle(p,r,c if down else Color("142038a6"))
	hud.draw_arc(p,r,0,TAU,56,c,2.,true)

func draw_hud():
	panel(Rect2(18,18,498,61))
	for i in 3:
		var x=18+166*i
		if i==m.kind: panel(Rect2(x+5,23,156,51),SUN,11)
		label_at(Vector2(x+83,55),m.NAMES[i],17,INK if i==m.kind else CREAM)
	panel(Rect2(783,18,160,56))
	label_at(Vector2(825,53),"Muto" if quiet else "Audio",16)
	for x in [895,906]: hud.draw_rect(Rect2(x,36,5,20),CREAM)
	if paused:
		hud.draw_rect(Rect2(0,0,960,540),Color("13182ebb"))
		panel(Rect2(182,67,596,407),Color("1a2338"))
		label_at(Vector2(480,115),"Giro libero",29,SUN)
		label_at(Vector2(480,165),"Tieni il gas e punta lo stick verso la strada.",19)
		label_at(Vector2(480,198),"Puoi girarti anche da fermo. Tocca un mezzo per cambiarlo.",16)
		label_at(Vector2(480,245),"Nord   /   Minimarket e slalom",18,MINT)
		label_at(Vector2(480,276),"Centro   /   Parchetto e officina",18,MINT)
		label_at(Vector2(480,307),"Sud   /   Tram e Naviglio",18,MINT)
		panel(Rect2(304,361,352,64),SUN)
		label_at(Vector2(480,401),"Torna al parchetto",21,INK)
		label_at(Vector2(480,453),"Tocca altrove per riprendere",16)
		return
	dial(JOY,78,false,CREAM)
	var pointer=Vector2(stick.x,stick.y*pitch).normalized()
	hud.draw_circle(JOY+pointer*46,29,CREAM)
	var angle=Vector2(cos(m.angle),sin(m.angle)*pitch).angle()
	hud.draw_arc(JOY,83,angle-.2,angle+.2,10,SUN,6,true)
	dial(GAS,71,gas,SUN)
	dial(STOP,49,brake,CREAM)
	label_at(GAS+Vector2(0,8),"GAS",23,INK if gas else SUN)
	label_at(STOP+Vector2(0,6),"FRENO",16,INK if brake else CREAM)
	panel(Rect2(394,452,172,63))
	label_at(Vector2(480,491),"%02d   km/h"%roundi(m.speed*[.08,.0744,.0953][m.kind]),23)
	hud.draw_rect(Rect2(411,500,138*m.speed/m.MAXIMUM[m.kind],4),SUN)
	if switch_age<5. and m.distance<180. and not gas:
		panel(Rect2(249,376,462,44))
		label_at(Vector2(480,404),"Tieni GAS   •   Punta lo stick per scegliere la direzione",16)
	if m.bump>.12:
		label_at(Vector2(480,355),"Gira lo stick per ripartire",16,SUN)
