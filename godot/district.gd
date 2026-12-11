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


const Geo=preload("res://ticinese.gd")
const Graph=preload("res://route.gd")
var cells={}
var map_lines=PackedVector2Array()
var index_ready=false

func geo_points(row,start):
	var pts=PackedVector2Array()
	for i in range(start,row.size(),2):
		var p=Graph.world(row[i],row[i+1])
		if pts.is_empty() or pts[-1]!=p: pts.append(p)
	return pts

func index_item(kind,id,pts):
	if pts.size()<2: return
	var box=Rect2(pts[0],Vector2.ZERO)
	for p in pts: box=box.expand(p)
	box=box.grow(190)
	var data=[kind,id,pts,box]
	for x in range(floori(box.position.x/950),floori(box.end.x/950)+1):
		for y in range(floori(box.position.y/950),floori(box.end.y/950)+1):
			var key=Vector2i(x,y)
			if not cells.has(key): cells[key]={}
			cells[key][kind*10000+id]=data

func index_city(nav):
	for i in Geo.BUILDINGS.size():
		var pts=geo_points(Geo.BUILDINGS[i],1)
		if Geometry2D.triangulate_polygon(pts).size()>0: index_item(1,i,pts)
	for i in Geo.SEGS.size():
		var e=Geo.SEGS[i]
		index_item(2,i,PackedVector2Array([nav.points[e[0]],nav.points[e[1]]]))
	for i in Geo.RAILS.size(): index_item(3,i,geo_points(Geo.RAILS[i],0))
	for i in Geo.RIVERS.size(): index_item(0,i,geo_points(Geo.RIVERS[i],1))
	index_ready=true

func house(pts,id,box):
	var wall=Color(WALLS[id%6])
	var rise=clampf(Geo.BUILDINGS[id][0]*24,42,124)*zoom
	if box.get_center().y>cam.y: rise*=.3
	var up=Vector2(0,-rise)
	var roof=PackedVector2Array()
	for p in pts: roof.append(screen(p)+up)
	var clockwise=Geometry2D.is_polygon_clockwise(roof)
	for i in roof.size():
		var a=roof[i-1]-up
		var b=roof[i]-up
		if (b.x>a.x)!=clockwise: continue
		if b.x<a.x:
			var tmp=b
			b=a
			a=tmp
		var dx=b.x-a.x
		if dx<.5 or b.x<0 or a.x>960: continue
		var shade=wall.darkened(minf(.43,absf(b.y-a.y)/dx*.23))
		poly([a,b,b+up,a+up],shade)
		draw_line(a+up*.91,b+up*.91,shade.darkened(.29),4)
		var count=maxi(1,int(a.distance_to(b)/47))
		if dx/count<12: continue
		for k in count:
			var center=a.lerp(b,(k+.5)/count)
			if not Rect2(-40,0,1040,670).has_point(center): continue
			var w=minf(21,dx/count*.56)
			var v=center+up*.72-Vector2(w*.5,0)
			slab(v,w,rise*.39,INK)
			if (k+id)%3!=0:
				slab(v+Vector2(2,2),w-4,rise*.31,GOLD)
				draw_line(v+Vector2(w*.5,0),v+Vector2(w*.5,rise*.36),shade,2)
			draw_line(v+Vector2(-3,rise*.4),v+Vector2(w+3,rise*.4),shade.darkened(.55),3)
		if dx>153 and rise>54 and absf(a.y-b.y)<dx*.58:
			var c=(a+b)*.5
			slab(c-Vector2(62,51),124,51,INK)
			for j in 5: slab(c+Vector2(-58+j*24,-38),19,36,Color("ffb361"))
			slab(c-Vector2(67,67),134,25,Color("24333c"))
			label_at(c-Vector2(0,49),NAMES[id%10],14,PAPER,true)
			for j in 12: slab(c+Vector2(-66+j*11,-42),11,10,PAPER if j%2 else RED)
			halo(c,74,GOLD)
	draw_colored_polygon(roof,Color(ROOFS[id%6]))
	roof.append(roof[0])
	draw_polyline(roof,Color("916052"),2,true)
	var c=screen(box.get_center())+up
	if Geometry2D.is_point_in_polygon(c,roof):
		slab(c,31,16,INK)
		slab(c+Vector2(2,2),26,10,Color("90736d"))
		slab(c-Vector2(2,13),12,21,wall)
		slab(c-Vector2(4,16),16,5,INK)

func road(id,pts,outline):
	var e=Geo.SEGS[id]
	var a=screen(pts[0])
	var b=screen(pts[1])
	var t=pts[0].direction_to(pts[1])
	var w=117 if e[2]==100 else (89 if e[5] else 65)
	if outline: w+=16
	var r=project(t.orthogonal())*w*zoom
	var color=Color("857473") if outline else ROAD
	poly([a+r,b+r,b-r,a-r],color)
	for p in [a,b]: oval(p,w*zoom,w*.66*zoom,color)

func details(id,pts,s,marks):
	var e=Geo.SEGS[id]
	var a=pts[0]
	var b=pts[1]
	var t=a.direction_to(b)
	var side=t.orthogonal()
	var w=117 if e[2]==100 else (89 if e[5] else 65)
	for k in range(140,int(a.distance_to(b))-95,95):
		var p=a+t*k
		var c=screen(p)
		if not Rect2(-180,-160,1320,900).has_point(c): continue
		if not e[3] and e[2]!=100: draw_line(c,screen(p+t*43),Color("8d837b"),2)
		if e[3] and k%285==140:
			draw_line(screen(p-t*21),screen(p+t*21),PAPER,3)
			draw_polyline(PackedVector2Array([screen(p+side*9),screen(p+t*21),screen(p-side*9)]),PAPER,3)
		if k%380==140:
			var q=screen(p+side*(w+9))
			halo(q,83,GOLD)
			draw_line(q,q-Vector2(0,63),INK,4)
			draw_circle(q-Vector2(0,64),11,INK)
			draw_circle(q-Vector2(0,64),7,PAPER)
			halo(q-Vector2(0,64),34,GOLD)
			if k==140:
				var sign=screen(p-side*(w+6))
				draw_line(sign,sign-Vector2(0,46),INK,4)
				speed_sign(sign-Vector2(0,50),e[4],16)
	for n in [e[0],e[1]]:
		if not City.crossing(n) or marks.has(n): continue
		marks[n]=true
		var p=s.nav.points[n]
		if not Rect2(-160,-140,1280,820).has_point(screen(p)): continue
		var dir=t
		if n==s.city.b: dir=s.city.heading
		var across=dir.orthogonal()
		for k in range(-w+10,w,19):
			var q=p+across*k
			draw_line(screen(q-dir*22),screen(q+dir*22),Color("b0a49b"),7*zoom)
		var phase=s.city.phase(n)
		var traffic_light=screen(p+across*(w+2))
		if Geo.NODES[n][2]==2:
			draw_line(traffic_light,traffic_light-Vector2(0,72),INK,5)
			slab(traffic_light-Vector2(11,96),22,48,INK)
			draw_circle(traffic_light-Vector2(0,85 if s.city.blocked(n)!="" else 59),7,RED if s.city.blocked(n)!="" else MINT)
		var f=clampf((phase-1)/5,0,1)
		if s.city.committed==n: f=0.0
		if n%2: f=1-f
		person(screen(p+across*lerpf(-w-13,w+13,f)),id,false,s.city.pedestrian(n),false)
		if City.officer(n):
			person(screen(p-across*(w+1)-dir*46),0,true,false,s.city.blocked(n)!="")

func speed_sign(p,value,r):
	draw_circle(p,r,RED)
	draw_circle(p,r*.81,PAPER)
	label_at(p+Vector2(0,r*.32),str(value),int(r*.94),INK,true)

func person(p,id,police,walking,halt):
	var foot=sin(world_time*9)*6 if walking else 1
	oval(p,12,5,Color("18182a90"))
	for sign_x in [-1,1]:
		draw_line(p-Vector2(0,17),p+Vector2(sign_x*(4+foot),0),INK,5,true)
	var jacket=Color("193453") if police else [RED,MINT,GOLD,Color("b38598")][id%4]
	draw_line(p-Vector2(0,14),p-Vector2(0,32),INK,17,true)
	draw_line(p-Vector2(0,14),p-Vector2(0,32),jacket,13,true)
	draw_circle(p-Vector2(0,37),8,INK)
	draw_circle(p-Vector2(0,36),6,Color("dca27a"))
	if police:
		slab(p-Vector2(10,47),20,8,PAPER)
		draw_line(p-Vector2(6,29),p+Vector2(6,-17),PAPER,3)
		var hand=p+Vector2(16,-49 if halt else -13)
		draw_line(p+Vector2(5,-28),hand,INK,6)
		draw_circle(hand,8,PAPER)
		draw_circle(hand,5,RED)
	else:
		slab(p-Vector2(7,45),14,6,INK)
		draw_line(p-Vector2(6,28),p+Vector2(-10+foot,-15),jacket,5)
		slab(p+Vector2(6,-19),10,13,Color("ac7756"))

func carriage(car):
	var p=screen(car.p)
	if not Rect2(-220,-180,1400,930).has_point(p): return
	var u=project(car.dir)*zoom
	var v=-project(car.dir.orthogonal())*zoom
	var up=Vector2(0,-58*zoom)
	var a=p-u*122+v*22
	var b=p+u*122+v*22
	var c=p+u*122-v*22
	var d=p-u*122-v*22
	poly([a,b,c,d],INK)
	poly([a,b,b+up,a+up],Color("d67b25"))
	poly([b,c,c+up,b+up],Color("974525"))
	poly([a+up,b+up,c+up,d+up],Color("d2b388"))
	draw_line(a+up*.25,b+up*.25,PAPER,4)
	for i in 11:
		var q=a+u*(6+21*i)
		var r=q+u*17
		var door=i in [1,2,8,9]
		var h=.06 if door else .38
		poly([q+up*h,r+up*h,r+up*.91,q+up*.91],INK)
		poly([q+up*(h+.05)+u*2,r+up*(h+.05)-u*2,r+up*.86-u*2,q+up*.86+u*2],Color("ffdda0"))
		if not door and i%3: draw_circle(q+u*9+up*.5,5,Color("874635"))
	var front=b.lerp(c,.5)
	draw_circle(front+up*.3,6,PAPER)
	halo(front+up*.3,32,GOLD)
	slab(b+up-Vector2(27,1),27,24,INK)
	label_at(b+up+Vector2(-14,17),"3",16,PAPER,true)
	draw_polyline(PackedVector2Array([p+up+u*22,p+up*1.37-u*20,p+up*1.62]),INK,4)

func district(s,brake):
	if not index_ready: index_city(s.nav)
	world_time=s.elapsed
	slab(Vector2.ZERO,960,540,Color("56515a"))
	var visible_items={}
	var start=Vector2i((cam/950).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			visible_items.merge(cells.get(start+Vector2i(x,y),{}))
	var layers=[[],[],[],[]]
	var bounds=Rect2(cam-Vector2(760,600),Vector2(1520,1200))
	for item in visible_items.values():
		if bounds.intersects(item[3]): layers[item[0]].append(item)
	for item in layers[0]:
		var pts=PackedVector2Array()
		for p in item[2]: pts.append(screen(p))
		if Geo.RIVERS[item[1]][0]: draw_colored_polygon(pts,Color("244c57"))
		else:
			draw_polyline(pts,INK,341*zoom)
			draw_polyline(pts,Color("234650"),314*zoom)
			draw_polyline(pts,Color("376877"),6)
			for j in range(1,pts.size()):
				var a=pts[j-1]
				var b=pts[j]
				for i in range(0,int(a.distance_to(b)),27):
					var q=a+a.direction_to(b)*i
					if q.x< -200 or q.x>1160 or q.y< -150 or q.y>680: continue
					q+=Vector2(sin(i*3.1+world_time)*96,0)
					draw_line(q,q+Vector2(25,0),Color("689390"),2)
	layers[1].sort_custom(func(a,b):return a[3].end.y<b[3].end.y)
	for item in layers[1]:
		if item[3].get_center().y>=cam.y: house(item[2],item[1],item[3])
	for outline in [true,false]:
		for item in layers[2]: road(item[1],item[2],outline)
	for item in layers[3]:
		var rails=PackedVector2Array()
		for p in item[2]: rails.append(screen(p))
		draw_polyline(rails,INK,24*zoom)
		draw_polyline(rails,Color("99908b"),20*zoom)
		draw_polyline(rails,ROAD,16*zoom)
	# Draw façades over pavement with only a low roof in the foreground.
	for item in layers[1]:
		if item[3].get_center().y<cam.y:
			house(item[2],item[1],item[3])
	var marks={}
	for item in layers[2]: details(item[1],item[2],s,marks)
	var dest=screen(s.target())
	if dest.distance_to(mid)<650:
		halo(dest,116,MINT)
		draw_set_transform(dest,0,Vector2(1,.65))
		draw_arc(Vector2.ZERO,121*zoom,0,TAU,64,MINT,5,true)
		draw_set_transform(Vector2.ZERO)
		label_at(dest-Vector2(0,88),s.label(),18,MINT,true)
	for car in s.city.trams:
		if car.p.y<=s.bike.p.y: carriage(car)
	rider(s.bike,brake)
	for car in s.city.trams:
		if car.p.y>s.bike.p.y:
			carriage(car)
			if car.p.distance_to(s.bike.p)<190:
				draw_arc(screen(s.bike.p)-Vector2(0,26),25,0,TAU,36,MINT,2)
