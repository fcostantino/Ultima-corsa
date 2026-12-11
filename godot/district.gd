extends Node2D
const City = preload("res://city.gd")
const INK = Color("191d32")
const PAPER = Color("ffedc4")
const GOLD = Color("ffbd58")
const MINT = Color("81e1c5")
const RED = Color("f36b52")
const ROAD = Color("38394b")
const NAMES = ["PANIFICIO","LAVANDERIA","BAR BASSO","VINILI","FIORI","CINEMA","TRATTORIA","CAFFÈ","EDICOLA","JAZZ"]
const WALLS = ["9b554a","c37655","a96554","88717a","bc805b","647478"]
const ROOFS = ["533c4a","683f49","714649","444054","65434c","394252"]
var world_time = 0.0
var coat = GOLD
var cam := Vector2.ZERO
var zoom := 1.0
var mid = Vector2(480,262)
var font = ThemeDB.fallback_font

func project(p:Vector2):
	return Vector2(p.x+p.y*.28,p.y*.65)

func screen(p:Vector2):
	return mid+project(p-cam)*zoom

func label_at(p:Vector2,s:String,size=16,c=PAPER,center=false):
	if center: p.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func poly(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func slab(p,w,h,c):
	draw_rect(Rect2(p,Vector2(w,h)),c)

func oval(p:Vector2,w:float,h:float,c):
	draw_set_transform(p,0,Vector2(1,h/w))
	draw_circle(Vector2.ZERO,w,c)
	draw_set_transform(Vector2.ZERO)

func halo(p:Vector2,r:float,c:Color):
	for n in [1.0,.74,.52,.28]:
		oval(p,r*n,r*n*.63,Color(c,.075))

func plane(box:Rect2,h,c):
	var a = screen(box.position)-Vector2(0,h)
	var u = project(Vector2(box.size.x,0))*zoom
	var v = project(Vector2(0,box.size.y))*zoom
	poly([a,a+u,a+u+v,a+v],c)

func street(i,j):
	var o = Vector2(i*1280,j*960)
	var line = Color("666070")
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		if (axis.x and i==10) or (axis.y and j==8): continue
		var len_street = 1280 if axis.x else 960
		for k in range(155,len_street-135,91):
			var a = screen(o+axis*k)
			if a.x< -60 or a.y< -40 or a.x>1020 or a.y>570: continue
			if j!=4 or axis.y: draw_line(a,screen(o+axis*(k+35)),line,2)
		for side in [118,len_street-118]:
			for k in range(-72,80,21):
				var p = o+axis*side+axis.orthogonal()*k
				draw_line(screen(p),screen(p+axis*24),Color("90857f"),6)
	if j==4 and i<10:
		for k in [-18,18]:
			var a = screen(o+Vector2(0,k))
			var b = screen(o+Vector2(1280,k))
			draw_line(a,b,INK,6)
			draw_line(a,b,Color("aca198"),1.5)
	if i==10 or j==8: return
	var n = i+10*j
	for box in City.wings(i,j):
		building(box,n)
		n+=7
	var cut = o+Vector2(640,480)
	var direction = Vector2.DOWN if City.vertical(i,j) else Vector2.RIGHT
	for k in [-1,1]:
		var dir = direction*k
		var a = screen(cut+dir*(383 if direction.y else 543))
		var d = project(dir).normalized()
		for offset in [0,11]:
			var p = a-d*offset
			draw_polyline(PackedVector2Array([p+d*8+d.orthogonal()*9,p,p+d*8-d.orthogonal()*9]),GOLD,3)

func building(box:Rect2,n:int):
	var a = screen(box.position)
	var b = screen(box.end)
	if b.x< -60 or b.y< -42 or a.x>1015 or a.y>692: return
	var u = Vector2(box.size.x*zoom,0)
	var p = b-u
	var h = (72+n%4*9)*zoom
	var up = Vector2(0,-h)
	var wall = Color(WALLS[n%6])
	if box.position.y>5600: wall=wall.lerp(Color("468287"),.37)
	if box.position.y<1800: wall=wall.lerp(Color("da7845"),.32)
	var roof = Color(ROOFS[n%6])
	plane(box.grow(11),0,Color("796969"))
	plane(box,0,INK)
	# Cut away near walls so the street behind the roof stays visible.
	var gap = box.position.y-cam.y
	if gap>0 and gap<320: up.y *= lerpf(.26,1,smoothstep(100,320,gap))
	poly([a,a+up,p+up,p],wall.darkened(.49))
	poly([p,b,b+up,p+up],wall)
	plane(box,-up.y,roof)
	draw_line(a+up,p+up,wall.lightened(.12),3)
	draw_line(p+up,b+up,wall.lightened(.26),4)
	draw_line(p+up*.88,b+up*.88,wall.darkened(.32),4)
	
	# Terracotta tiles, chimneys and skylights.
	for k in range(14,int(box.size.y),23):
		var v = a+up+project(Vector2(0,k))*zoom
		if v.y<0 or v.y>548: continue
		draw_line(v,v+u,Color("200e232d"),2)
		if (k-14)%184==0:
			for m in range(68,int(u.x)-40,202):
				var c = v+Vector2(m,0)
				slab(c,24,9,INK)
				slab(c-Vector2(0,18),16,23,wall.darkened(.25))
				slab(c-Vector2(3,20),22,6,Color("312835"))
	terrace(a+up,u,box,n)
	for k in range(36,int(box.size.y)-25,64):
		var v = a+project(Vector2(0,k))*zoom
		if v.x< -20 or v.x>980 or v.y<0 or v.y>650: continue
		var w = project(Vector2(0,26))*zoom
		poly([v+up*.25,v+w+up*.25,v+w+up*.68,v+up*.68],GOLD if (k+n)%5<2 else INK)
	if b.y< -10: return
	for k in range(32,int(u.x)-18,55):
		var c = p+Vector2(k,0)
		if c.x< -50 or c.x>1000: continue
		slab(c+up*.7,24,-up.y*.32,INK)
		if (k+n)%7<4:
			slab(c+up*.67+Vector2(3,0),18,-up.y*.25,GOLD)
			draw_line(c+up*.7+Vector2(12,0),c+up*.37+Vector2(12,0),wall,2)
		draw_line(c+up*.32-Vector2(5,0),c+up*.32+Vector2(29,0),wall.darkened(.45),4)
	if -up.y>56 and n!=34 and n not in [11,36]:
		for k in range(100,int(u.x)-60,295):
			var c = p+Vector2(k,0)
			slab(c-Vector2(59,46),118,47,INK)
			for m in range(-51,52,26): slab(c+Vector2(m,-39),20,38,Color("e39253"))
			slab(c-Vector2(65,69),130,24,Color("263542"))
			label_at(c+Vector2(0,-52),NAMES[(n+k/5)%10],14,PAPER,true)
			for m in 10: slab(c+Vector2(-65+m*13,-45),13,10,RED if m%2 else PAPER)
			halo(c,69,GOLD)
	for k in range(12,int(u.x),285):
		var c = p+Vector2(k,4)
		if c.x< -60 or c.x>1020: continue
		if k==12 or n%3==0:
			halo(c,88,GOLD)
			draw_line(c,c+Vector2(0,-62),INK,4)
			draw_circle(c-Vector2(0,60),10,INK)
			draw_circle(c-Vector2(0,60),7,PAPER)
			halo(c-Vector2(0,60),34,GOLD)
		else:
			oval(c,27,7,Color("211c30"))
			draw_line(c,c-Vector2(0,30),INK,6)
			draw_circle(c-Vector2(0,38),28,Color("20323c"))
			draw_circle(c-Vector2(6,48),21,Color("345050"))
			draw_circle(c-Vector2(11,56),13,Color("536655"))

func carriage(p:Vector2):
	if p.x< -155 or p.x>1110 or p.y< -40 or p.y>635: return
	oval(p+Vector2(0,8),132,22,Color("171827b0"))
	halo(p+Vector2(129,0),68,PAPER)
	slab(p+Vector2(-115,-62),231,74,Color("a14e28"))
	slab(p+Vector2(-115,-57),231,61,Color("e99a35"))
	slab(p+Vector2(-115,-23),231,4,PAPER)
	for k in range(-108,103,21):
		slab(p+Vector2(k,-54),17,28,INK)
		slab(p+Vector2(k+2,-52),13,23,Color("ffe4a0"))
		if k%4!=0: draw_circle(p+Vector2(k+9,-34),6,Color("734645"))
	for k in [-87,60]:
		slab(p+Vector2(k,-54),22,57,Color("693734"))
		for m in [2,12]: slab(p+Vector2(k+m,-51),8,31,GOLD)
	poly([p+Vector2(-115,-62),p+Vector2(-128,-87),p+Vector2(104,-87),p+Vector2(116,-62)],Color("d5b384"))
	poly([p+Vector2(116,-62),p+Vector2(104,-87),p+Vector2(104,-12),p+Vector2(116,12)],Color("874237"))
	slab(p+Vector2(82,-63),33,24,INK)
	label_at(p+Vector2(87,-45),"15",17)
	draw_circle(p+Vector2(110,-8),6,PAPER)
	draw_polyline(PackedVector2Array([p+Vector2(25,-78),p+Vector2(-14,-103),p+Vector2(3,-119)]),INK,4)

func rider(b,skid):
	var p = screen(b.p)
	var f = project(b.nose).normalized()
	var side = f.orthogonal()
	var tilt = side*b.lean*9
	var head = p+f*4+tilt-Vector2(0,33)
	var front = p+f*21
	var back = p-f*19
	poly([front,front+f*154+side*45,front+f*154-side*45],Color("ffe49c22"))
	halo(front+f*82,52,PAPER)
	oval(p+Vector2(1,4),31,12,Color("141627b0"))
	for q in [front,back]:
		draw_line(q-f*8,q+f*8,INK,11,true)
		draw_line(q-f*5,q+f*5,Color("777683"),3,true)
	var c = p-Vector2(0,10)
	draw_line(c-f*18,c+f*18,INK,22,true)
	draw_line(c-f*18,c+f*18,RED,16,true)
	draw_line(c+f*14-side*13,c+f*14+side*13,INK,4,true)
	draw_circle(c+f*19,5,PAPER)
	draw_circle(c-f*21,5,RED)
	if skid: halo(c-f*21,28,RED)
	if b.boost:
		for j in [-1,1]:
			var q = back+side*8*j
			draw_line(q,q-f*30,GOLD,3,true)
	for j in [-1,1]:
		draw_line(head+Vector2(0,9),c+f*14+side*12*j,INK,9,true)
		draw_line(head+Vector2(0,9),c+f*14+side*12*j,coat,5,true)
	draw_circle(head+Vector2(0,11),13,INK)
	draw_circle(head+Vector2(0,11),10,coat)
	var bag = c-f*14-Vector2(0,9)
	slab(bag-Vector2(11,10),22,20,INK)
	slab(bag-Vector2(9,8),18,16,Color("459c91"))
	slab(bag-Vector2(9,5),18,3,PAPER)
	draw_circle(head,13,INK)
	draw_circle(head,10,Color("fff0cb"))
	draw_line(head+f*6-side*7,head+f*6+side*7,INK,6,true)
	draw_circle(head-f*5,3,RED)

func district(s,brake):
	slab(Vector2.ZERO,960,540,Color("202a3e"))
	plane(Rect2(-112,-112,13024,7904),0,ROAD)
	world_time=s.elapsed
	perimeter()
	canal()
	var x = floori(cam.x/1280)
	var y = floori(cam.y/960)
	for j in range(maxi(y-1,0),mini(y+2,9)):
		for i in range(maxi(x-1,0),mini(x+2,11)):
			street(i,j)
	for j in range(maxi(y-1,0),mini(y+2,9)):
		for i in range(maxi(x-1,0),mini(x+2,11)):
			landmarks(i,j,Vector2(i*1280,j*960))
	var dest = screen(s.target())
	if dest.distance_to(mid)<670:
		halo(dest,110,MINT)
		draw_set_transform(dest,0,Vector2(1,.65))
		draw_arc(Vector2.ZERO,94*zoom,0,TAU,56,MINT,5,true)
		draw_arc(Vector2.ZERO,(76+sin(s.elapsed*5)*6)*zoom,0,TAU,56,Color("81e1c590"),2,true)
		draw_set_transform(Vector2.ZERO)
		label_at(dest+Vector2(0,-72),s.label(),18,MINT,true)
	for k in 3: carriage(screen(City.tram(s.elapsed,k)))
	rider(s.bike,brake)
	if s.bike.impact>0:
		draw_arc(screen(s.bike.p),60-30*s.bike.impact,0,TAU,30,Color(RED,s.bike.impact),3)

func landmarks(i,j,o):
	# Roman colonnade, ticket booth, old tram shelter and striped market stalls.
	var p = screen(o+Vector2(120,-115))
	if j==4 and i==4:
		for k in 13:
			var c = p+Vector2(34*k,0)*zoom
			if c.x< -40 or c.x>1000: continue
			oval(c,20,5,INK)
			slab(c-Vector2(11,12),22,12,Color("957062"))
			slab(c-Vector2(8,88),16,79,Color("ca9c72"))
			slab(c-Vector2(7,87),4,76,PAPER)
			slab(c-Vector2(14,94),28,8,Color("eabf91"))
			slab(c-Vector2(18,106),36,12,Color("886354"))
			slab(c-Vector2(18,109),36,4,PAPER)
			if k%2==0: halo(c,49,GOLD)
	if j==4 and i%2==0:
		var c = screen(o+Vector2(265,110))
		if c.x> -120 and c.x<1080:
			slab(c-Vector2(67,70),134,70,Color("234043cb"))
			slab(c-Vector2(72,75),144,7,MINT)
			for k in [-64,-24,24,64]: slab(c+Vector2(k,-70),4,70,INK)
			slab(c-Vector2(44,25),88,9,Color("c38258"))
			slab(c+Vector2(85,-100),5,100,INK)
			slab(c+Vector2(68,-112),39,31,GOLD)
			label_at(c+Vector2(78,-90),"15",19,INK)
			halo(c+Vector2(0,-63),76,GOLD)
	if (j==2 and i==1) or (j==4 and i==6):
		var c = p+Vector2(34,0)
		slab(c-Vector2(61,132),176,126,Color("712d3f"))
		for k in 3:
			slab(c+Vector2(-50+k*53,-68),45,67,INK)
			slab(c+Vector2(-45+k*53,-60),35,45,Color("e79951"))
		slab(c-Vector2(76,115),205,50,INK)
		label_at(c+Vector2(26,-80),"C I N E M A" if j==2 else "C L U B   1 5",25,GOLD,true)
		for k in 17:
			for h in [-111,-69]:
				draw_circle(c+Vector2(-69+k*12,h),2.6,PAPER)
		halo(c,89,RED)
	if j==7 and i==10:
		for k in 5:
			var c = screen(o+Vector2(-212-147*k,-120))
			slab(c-Vector2(64,59),128,59,INK)
			for m in 10:
				slab(c+Vector2(-65+13*m,-68),13,29,PAPER if m%2 else RED)
				draw_circle(c+Vector2(-58+13*m,-39),7,PAPER if m%2 else RED)
			for m in 4:
				slab(c+Vector2(-59+m*30,-23),28,20,[GOLD,RED,MINT,RED][m])

func terrace(a,u,box,n):
	var height = box.size.y
	if n%3!=1:
		var yard = box.grow(-87)
		yard.position.y+=10
		yard.size.y-=24
		var start = a+project(Vector2(87,97))*zoom
		var w = Vector2(yard.size.x*zoom,0)
		var v = project(Vector2(0,yard.size.y))*zoom
		poly([start,start+w,start+w+v,start+v],Color("27283b"))
		var down = Vector2(0,32)
		poly([start,start+w,start+w+down,start+down],Color("754a48"))
		for i in range(16,int(w.x)-10,32):
			var c = start+Vector2(i,6)
			slab(c,12,20,INK)
			if (i+n)%3==1: slab(c+Vector2(2,2),8,16,GOLD)
		draw_line(start+Vector2(0,24),start+w+Vector2(0,24),INK,3)
		for k in range(65,int(yard.size.y)-20,100):
			var c = start+project(Vector2(46,k))*zoom
			if c.y>590 or c.y< -40: continue
			if k==65 and n%2==0:
				draw_line(c,c+w*.52,PAPER,1)
				for m in 5:
					var pt = c+w*.10*m
					slab(pt,16,15+m%3*4,[RED,PAPER,Color("628e98")][m%3])
			else:
				for m in range(0,int(w.x)-54,108):
					var pt = c+Vector2(m,0)
					oval(pt,35,16,INK)
					draw_circle(pt-Vector2(0,9),23,Color("254149"))
					draw_circle(pt-Vector2(5,16),18,Color("405d53"))
					draw_circle(pt-Vector2(8,21),11,Color("64734f"))
		draw_line(start+v,start+w+v,Color("a56552"),4)
	else:
		var ridge = a+project(Vector2(0,height*.48))*zoom
		poly([a,a+u,ridge+u,ridge],Color("19172c46"))
		draw_line(ridge,ridge+u,Color("955054"),6)
		for m in range(87,int(u.x)-86,155):
			var c = ridge+Vector2(m,27)
			poly([c,c+Vector2(48,0),c+Vector2(61,28),c+Vector2(13,28)],INK)
			for l in [0,1]:
				var p = c+Vector2(5+l*21,3)
				poly([p,p+Vector2(17,0),p+Vector2(27,21),p+Vector2(10,21)],Color("667083") if (n+m)%2 else Color("da925f"))
			if m%3==0:
				draw_line(c,c+Vector2(0,-81),INK,2)
				for k in 3: draw_line(c+Vector2(-18,-74+k*10),c+Vector2(18,-77+k*10),INK,2)

func canal():
	if cam.y<6930: return
	for i in range(maxi(0,floori(cam.x/320)-3),mini(41,floori(cam.x/320)+4)):
		var c = screen(Vector2(i*320,7782))
		var dx = Vector2(320*zoom,0)
		var v = project(Vector2(0,840))*zoom
		poly([c,c+dx,c+dx+v,c+v],Color("203947"))
		draw_line(c,c+dx,Color("b4765c"),13)
		draw_line(c+Vector2(0,11),c+dx+Vector2(0,11),INK,9)
		for k in range(0,320,64):
			var p = c+Vector2(k*zoom,0)
			draw_line(p,p-Vector2(0,24),INK,6)
			draw_line(p-Vector2(0,22),p+Vector2(64*zoom,-22),INK,3)
		for k in 35:
			var p = c+Vector2((k*57)%311+sin(world_time*2+k)*6,23+k*8)*zoom
			draw_line(p,p+Vector2(38,0),Color("386173"),2)
			if i%2: 
				var q = c+Vector2(66+sin(world_time*3+k)*12+k*2,20+k*6)*zoom
				draw_line(q,q+Vector2(18+k%5*4,0),Color("ffad5680"),3)

func perimeter():
	var row = floori(cam.y/960)
	var col = floori(cam.x/1280)
	for j in range(maxi(row-1,-1),mini(row+2,9)):
		if cam.x<890:
			building(Rect2(-1152,j*960-82,1038,938),83+j)
		if cam.x>11910:
			building(Rect2(12914,j*960-82,1038,938),64+j)
	if cam.y<610:
		for i in range(maxi(0,col-1),mini(10,col+2)):
			building(Rect2(i*1280-106,-1015,1264,899),72+i)
	# The four delivery bars face the street. Projecting signs identify the door.
	for idx in 4:
		var pt = [Vector2(-205,7585),Vector2(11520,-116),Vector2(12568,7570),Vector2(6596,4688)][idx]
		var p = screen(pt)
		if p.x< -114 or p.x>1074 or p.y< -50 or p.y>661: continue
		slab(p-Vector2(78,88),156,90,Color("234341"))
		slab(p-Vector2(69,54),138,55,INK)
		for m in 5:
			slab(p+Vector2(-62+26*m,-44),22,42,Color("d7884d"))
		slab(p-Vector2(85,98),170,39,Color("284645"))
		label_at(p-Vector2(0,71),["BAR ELIO","CLUB 33","ALBA","DA PINA"][idx],21,PAPER,true)
		for m in 14:
			var c = p+Vector2(-84+12*m,-59)
			slab(c,12,12,PAPER if m%2 else RED)
			draw_circle(c+Vector2(6,12),6,PAPER if m%2 else RED)
		halo(p,108,GOLD)
