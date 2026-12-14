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
# Tonal shifts for clear air, rain, market lights, late service and the gig.
const SKY_COLORS = ["514950", "333e4b", "5a4347", "394252", "51384c"]
const ASPHALT = ["363849", "253647", "433942", "2e3544", "3c3046"]
const LAMP_COLORS = ["ffc36f", "ffd596", "ffad57", "bfdbef", "ffab77"]
var night_art := 0
var street_glow := GOLD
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
var roof_validity={}
var district_cell=Vector2i(-2000,-2000)
var district_items=[]
var crosswalk_axes={}
var walker_cycles={}
var walker_city_id=0
var street_figures=[]
var rain_strokes=PackedVector2Array()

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
		if pts.size()>=3: index_item(1,i,pts)
	for i in Geo.SEGS.size():
		var e=Geo.SEGS[i]
		index_item(2,i,PackedVector2Array([nav.points[e[0]],nav.points[e[1]]]))
		# Anchor both kerbs and their furniture to the same edge throughout
		# the ride, independently of cell iteration order and rider heading.
		var width=117 if e[2]==100 else (89 if e[5] else 65)
		var heading=nav.points[e[0]].direction_to(nav.points[e[1]])
		for n in [e[0],e[1]]:
			if not City.crossing(n): continue
			if not crosswalk_axes.has(n) or crosswalk_axes[n][1]<width:
				crosswalk_axes[n]=[heading,width]
	for i in Geo.RAILS.size(): index_item(3,i,geo_points(Geo.RAILS[i],0))
	for i in Geo.RIVERS.size(): index_item(0,i,geo_points(Geo.RIVERS[i],1))
	index_ready=true

func house(pts,id,box):
	if not roof_validity.has(id):
		roof_validity[id]=not Geometry2D.triangulate_polygon(pts).is_empty()
	if not roof_validity[id]: return
	var wall=Color(WALLS[id%6]).lerp(street_glow,.075)
	var rise=clampf(Geo.BUILDINGS[id][0]*24,42,124)*zoom
	rise*=lerpf(1.0,.3,smoothstep(-90.0,100.0,box.get_center().y-cam.y))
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
		draw_line(a+up*.93,b+up*.93,shade.lightened(.18),1.5)
		draw_line(a,b,Color("221c3088"),4)
		var count=maxi(1,int(a.distance_to(b)/47))
		if dx/count<12: continue
		for k in count:
			var center=a.lerp(b,(k+.5)/count)
			if not Rect2(-40,0,1040,670).has_point(center): continue
			var w=minf(21,dx/count*.56)
			var v=center+up*.72-Vector2(w*.5,0)
			slab(v,w,rise*.39,INK)
			if (k+id)%3!=0:
				slab(v+Vector2(2,2),w-4,rise*.31,street_glow if k%3 else PAPER)
				draw_line(v+Vector2(w*.5,0),v+Vector2(w*.5,rise*.36),shade,2)
			draw_line(v+Vector2(-3,rise*.4),v+Vector2(w+3,rise*.4),shade.darkened(.55),3)
			if rise>54 and w>16 and (id+k)%3==0:
				balcony(v+Vector2(w*.5,rise*.41),id+k)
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
	draw_polyline(roof,Color("98675a"),2,true)
	for j in range(1,roof.size()):
		var edge=roof[j]-roof[j-1]
		if edge.length_squared()<8500: continue
		var inside=edge.orthogonal().normalized()*(1 if clockwise else -1)
		draw_line(roof[j-1]+inside*3,roof[j]+inside*3,Color("271b3255"),4)
		if edge.length_squared()>23000:
			draw_line(roof[j-1]+inside*8,roof[j]+inside*8,Color("ffb07632"),1.5)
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
	var color=Color("897470") if outline else Color(ASPHALT[night_art])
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
			if k%760==520 or (night_art==2 and k==140 and id%3==0):
				street_feature(q,id+k,Geo.NAMES[e[2]])
			halo(q,87,street_glow)
			if night_art==1:
				wet_reflection(q,street_glow,k)
			if (k+id)%4==0:
				oval(q+Vector2(8,4),16,4,Color("120f243f"))
			draw_line(q,q-Vector2(0,63),INK,4)
			draw_circle(q-Vector2(0,64),11,INK)
			draw_circle(q-Vector2(0,64),7,PAPER)
			halo(q-Vector2(0,64),34,street_glow)
			if night_art in [3,4]:
				slab(q+Vector2(2,-56),21,31,Color("2a6372") if night_art==3 else Color("9d3f51"))
				label_at(q+Vector2(12,-34),"3" if night_art==3 else "♫",15,PAPER,true)
			if k==140:
				var sign=screen(p-side*(w+6))
				draw_line(sign,sign-Vector2(0,46),INK,4)
				speed_sign(sign-Vector2(0,50),e[4],16)
	for n in [e[0],e[1]]:
		if not City.crossing(n) or marks.has(n): continue
		marks[n]=true
		var p=s.nav.points[n]
		if not Rect2(-160,-140,1280,820).has_point(screen(p)): continue
		var dir=crosswalk_axes[n][0]
		var span=crosswalk_axes[n][1]
		var across=dir.orthogonal()
		for k in range(-span+10,span,19):
			var q=p+across*k
			draw_line(screen(q-dir*22),screen(q+dir*22),Color("b0a49b"),7*zoom)
		var signal_pole=p+across*(span+7)
		var halt=s.city.blocked(n)!=""
		if Geo.NODES[n][2]==2:
			street_figures.append([signal_pole,1,halt])
		var walk=walker_fraction(s.city,n,p)
		var feet=p+across*lerpf(-span-15,span+15,walk)
		street_figures.append([feet,0,n,false,walk>0.0 and walk<1.0,false])
		if City.officer(n):
			street_figures.append([p-across*(span+10)-dir*46,0,0,true,false,halt])

func walker_fraction(city,n,p):
	# A pedestrian keeps the same kerb until a whole walk window is free.
	# Reserve the crossing from the nose through the tail of the 3, even
	# when it is stationary. A tram travels at most 124 world units/s.
	var phase=city.phase(n)
	var cycle=floori((city.clock+n*1.71)/14.0)
	var state=walker_cycles.get(n)
	if state==null or state[0]!=cycle:
		var from_right=n%2==1
		if state!=null and state[0]+1==cycle:
			from_right=state[1]!=state[2]
		var clear=city.committed!=n
		for car in city.trams:
			var local=(p-car.p).rotated(-car.dir.angle())
			if absf(local.y)<235 and local.x>=-160 and local.x<160+maxf(0,6-phase)*124:
				clear=false
				break
		# The line wraps near the southern end. Don't launch a crossing
		# in the coach's spawn footprint, even before it comes into view.
		if p.distance_squared_to(city.track.get_point_position(0))<900*900:
			for car in city.trams:
				if city.track.get_baked_length()-car.s<maxf(0,6-phase)*124:
					clear=false
					break
		state=[cycle,from_right,clear]
		walker_cycles[n]=state
	if phase<=1.0 and city.committed==n: state[2]=false
	var f=clampf((phase-1)/5,0,1) if state[2] else 0.0
	return 1.0-f if state[1] else f

func draw_road_users(s,brake):
	# Depth is measured at each figure's feet. The crossing can be
	# between the rider and the tram, so a fixed order is not sufficient.
	for car in s.city.trams: street_figures.append([car.p,2,car])
	street_figures.append([s.bike.p,3])
	street_figures.sort_custom(func(a,b): return a[0].y<b[0].y)
	for item in street_figures:
		var screen_point=screen(item[0])
		match item[1]:
			0: person(screen_point,item[2],item[3],item[4],item[5])
			1:
				draw_line(screen_point,screen_point-Vector2(0,72),INK,5)
				slab(screen_point-Vector2(11,96),22,48,INK)
				draw_circle(screen_point-Vector2(0,85 if item[2] else 59),7,RED if item[2] else MINT)
			2:
				carriage(item[2])
				if item[0].y>s.bike.p.y and item[0].distance_to(s.bike.p)<190:
					draw_arc(screen(s.bike.p)-Vector2(0,26),25,0,TAU,36,MINT,2)
			3: rider(s.bike,brake)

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
		var open_door=door and car.rest>0.35
		var h=.06 if door else .38
		poly([q+up*h,r+up*h,r+up*.91,q+up*.91],INK)
		if open_door:
			draw_line(q+up*.09,r+up*.09,GOLD,4)
			continue
		poly([q+up*(h+.05)+u*2,r+up*(h+.05)-u*2,r+up*.86-u*2,q+up*.86+u*2],Color("ffdda0"))
		if not door and i%3: draw_circle(q+u*9+up*.5,5,Color("874635"))
	var roof_center=p+up
	draw_line(roof_center-u*72,roof_center+u*72,Color("8f7358"),12)
	draw_line(roof_center-u*72,roof_center+u*72,Color("e1c498"),7)
	if car.rest>.35:
		halo(a+u*40,35,GOLD)
	if night_art==1: wet_reflection(p,GOLD,3)
	var front=b.lerp(c,.5)
	draw_circle(front+up*.3,6,PAPER)
	halo(front+up*.3,32,GOLD)
	slab(b+up-Vector2(27,1),27,24,INK)
	label_at(b+up+Vector2(-14,17),"3",16,PAPER,true)
	draw_polyline(PackedVector2Array([p+up+u*22,p+up*1.37-u*20,p+up*1.62]),INK,4)

func district(s,brake):
	if not index_ready: index_city(s.nav)
	world_time=s.elapsed
	night_art=clampi(s.night,0,4)
	street_glow=Color(LAMP_COLORS[night_art])
	slab(Vector2.ZERO,960,540,Color(SKY_COLORS[night_art]))
	var start=Vector2i((cam/950).floor())
	if start!=district_cell:
		var items={}
		for x in range(-1,2):
			for y in range(-1,2):
				items.merge(cells.get(start+Vector2i(x,y),{}))
		district_items=items.values()
		district_cell=start
	var layers=[[],[],[],[]]
	var bounds=Rect2(cam-Vector2(760,600),Vector2(1520,1200))
	for item in district_items:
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
	harbour()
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
	local_landmarks()
	if s.city.get_instance_id()!=walker_city_id:
		walker_cycles.clear()
		walker_city_id=s.city.get_instance_id()
	street_figures.clear()
	var marks={}
	for item in layers[2]: details(item[1],item[2],s,marks)
	var gap=s.ribbon_gap()
	if gap<780:
		var center=s.city.center()+s.city.heading*gap+s.city.lane*s.city.side
		var tint=MINT if gap<=153 else GOLD
		for i in [-1,0,1]:
			var mark=center+s.city.heading*i*32
			var tip=screen(mark+s.city.heading*25)
			for side in [-1,1]:
				draw_line(screen(mark+s.city.lane*side*51),tip,Color(tint,.87),6,true)
	var dest=screen(s.target())
	if dest.distance_to(mid)<650:
		halo(dest,116,MINT)
		draw_set_transform(dest,0,Vector2(1,.65))
		draw_arc(Vector2.ZERO,121*zoom,0,TAU,64,MINT,5,true)
		draw_set_transform(Vector2.ZERO)
		label_at(dest-Vector2(0,88),s.label(),18,MINT,true)
	draw_road_users(s,brake)
	if night_art==1: rainfall(s.bike.v)

# Windows, flower boxes and wrought-iron balconies sit above the shutters.
func balcony(p:Vector2,flower_seed:int):
	slab(p+Vector2(-16,-1),32,4,INK)
	slab(p+Vector2(-16,-12),32,2,INK)
	for n in range(-15,16,6):
		slab(p+Vector2(n,-11),2,11,INK)
	var flower=p+Vector2(-8 if flower_seed%2 else 8,-9)
	slab(flower-Vector2(6,0),12,7,Color("be6147"))
	draw_circle(flower-Vector2(2,2),5,Color("375451"))
	draw_circle(flower+Vector2(3,-2),3.5,Color("6d885c"))
	draw_circle(flower+Vector2(1,-5),2,RED)

func wet_reflection(p:Vector2,c:Color,seed_id:int):
	for j in 10:
		var q=p+Vector2(5*sin(j*4.5+seed_id+world_time*2),4+j*6)
		var length=4+6*absf(sin(world_time+seed_id+j*7.1))
		draw_line(q-Vector2(length,0),q+Vector2(length,0),Color(c,.35-j*.027),2)

func rainfall(velocity:Vector2):
	# A single batch with motion relative to the camera. No texture or shader.
	rain_strokes.resize(176)
	var drift=Vector2(-2.2,7)-project(velocity)*.016
	for i in 88:
		var x=fposmod(i*569-world_time*89-cam.x*.32,1000)-20
		var y=fposmod(i*131+world_time*(327+i%5*35)-cam.y*.25,580)-20
		var p=Vector2(x,y)
		rain_strokes[i*2]=p
		rain_strokes[i*2+1]=p+drift*(.64+.16*(i%4))
	draw_multiline(rain_strokes,Color("bcdef34a"),1.15)

func street_feature(p:Vector2,serial:int,street:String):
	var q=p+Vector2(32,-4)
	if night_art==2:
		# Fruit crates under striped canvas.
		slab(q+Vector2(-30,-45),60,46,INK)
		slab(q+Vector2(-29,-21),58,19,Color("885044"))
		for i in 7:
			var fruit=q+Vector2(i*8-24,-22)
			draw_circle(fruit,5,[RED,MINT,GOLD][i%3])
			draw_circle(fruit-Vector2(2,5),4,GOLD if i%2 else RED)
			var awning=q+Vector2(i*10-35,-48)
			slab(awning,10,12,PAPER if i%2 else RED)
			draw_circle(awning+Vector2(5,12),5,PAPER if i%2 else RED)
		halo(q-Vector2(0,32),42,GOLD)
	elif night_art==4:
		slab(q+Vector2(-18,-57),36,57,INK)
		slab(q+Vector2(-15,-54),30,46,Color("ae4554"))
		label_at(q-Vector2(0,34),"♫",18,PAPER,true)
		label_at(q-Vector2(0,15),"LIVE",11,GOLD,true)
	elif street=="Corso San Gottardo" and serial%2:
		for i in [-1,1]:
			draw_arc(q+Vector2(15*i,-7),9,0,TAU,14,INK,2)
		draw_polyline(PackedVector2Array([q+Vector2(-15,-7),q+Vector2(-6,-19),q-Vector2(0,7),q+Vector2(12,-21),q+Vector2(15,-7)]),Color("ae7257"),2)
		draw_line(q-Vector2(13,20),q-Vector2(4,20),INK,3)
	else:
		oval(q,22,6,Color("17203299"))
		draw_line(q,q-Vector2(0,38),INK,6)
		var crown=q-Vector2(0,48)
		draw_circle(crown,23,Color("213338"))
		draw_circle(crown-Vector2(9,8),17,Color("385449"))
		draw_circle(crown-Vector2(15,13),11,Color("6a7850"))

func harbour():
	# Boat positions are anchored to the water polygon, independently of zoom.
	for n in 4:
		var p=screen(Graph.world(667+n*27,791+n%2*4))
		if not Rect2(-170,-120,1300,800).has_point(p): continue
		var sway=sin(world_time*1.72+n)
		var c=p+Vector2(1.3*sway,sway*2)
		oval(c+Vector2(0,6),59,13,Color("162b39"))
		poly([c+Vector2(-63,-9),c+Vector2(57,-9),c+Vector2(45,5),c+Vector2(-46,5)],Color("bf6041"))
		slab(c-Vector2(35,33),72,24,PAPER)
		for k in 5: slab(c+Vector2(-31+k*13,-30),10,16,Color("23414c"))
		slab(c-Vector2(39,37),81,5,Color("39807d"))
		draw_line(c+Vector2(-20,-37),c+Vector2(-20,-61),INK,3)
		draw_circle(c+Vector2(-20,-62),4,GOLD)
		halo(c+Vector2(-20,-62),27,GOLD)
		wet_reflection(c,GOLD,n)
		for k in 9:
			var v=c+Vector2(k*13-49,18+sin(world_time+k)*9)
			draw_line(v,v+Vector2(14,0),Color("8bc8ce77"),1.5)

func local_landmarks():
	var gate=screen(Graph.world(899,785))
	if Rect2(-210,-30,1380,790).has_point(gate):
		# Porta Ticinese. Recessed pillars, sandstone pediment and two gaslights.
		oval(gate,143,23,Color("231f3099"))
		for k in 3:
			slab(gate+Vector2(-136+k*7,-k*6),272-k*14,7,Color("af8371"))
		slab(gate-Vector2(95,124),190,110,Color("443540"))
		slab(gate-Vector2(39,105),78,94,Color("242738"))
		for x in [-96,-61,61,96]:
			var q=gate+Vector2(x,-13)
			slab(q-Vector2(12,104),24,104,Color("c98b66"))
			slab(q-Vector2(11,104),13,104,Color("f3c385"))
			slab(q-Vector2(16,111),32,11,PAPER)
			slab(q-Vector2(15,9),30,10,Color("eac195"))
		slab(gate-Vector2(126,149),252,26,Color("ca9b77"))
		label_at(gate-Vector2(0,129),"P O R T A   T I C I N E S E",14,INK,true)
		poly([gate-Vector2(136,148),gate-Vector2(0,195),gate+Vector2(136,-148)],Color("f3ce9f"))
		poly([gate-Vector2(108,151),gate-Vector2(0,187),gate+Vector2(108,-151)],Color("af725b"))
		for k in [-1,1]:
			var c=gate+Vector2(k*123,-56)
			draw_line(c,c+Vector2(0,54),INK,4)
			draw_circle(c,8,GOLD)
			halo(c,62,GOLD)
	var stop=screen(Graph.world(884,1058))
	if Rect2(-160,-50,1280,740).has_point(stop):
		slab(stop-Vector2(65,64),130,62,Color("1b464c"))
		slab(stop-Vector2(70,77),140,25,INK)
		label_at(stop-Vector2(0,59),"3   SAN GOTTARDO",13,GOLD,true)
		for k in range(-60,61,30): slab(stop+Vector2(k,-51),4,51,Color("669791"))
		slab(stop-Vector2(45,18),90,8,Color("c08254"))
		halo(stop-Vector2(0,49),53,GOLD)
		if night_art==3:
			for k in 4: person(stop+Vector2(k*25-31,7),k,false,false,false)

# End-of-shift vignette. All figures remain inside Rect2(500,40,420,210).
func concert(outdoor:bool,time:float):
	var base=Vector2(500,40)
	var beat=sin(time*TAU*1.6)
	var sway=sin(time*TAU*.4)
	var lamp=GOLD if outdoor else MINT
	slab(base,420,210,Color("26344a") if outdoor else Color("4a263d"))
	if outdoor:
		draw_circle(base+Vector2(335,31),18,PAPER)
		for j in 17:
			var star=base+Vector2(10+j*24,7+(j*73)%29)
			draw_circle(star,1.3,Color(PAPER,.65+sin(j+time)*.3))
		for j in 7:
			var p=base+Vector2(j*60,42+(j*73)%34)
			slab(p,60,104,Color("844653") if j%2 else Color("965850"))
			slab(p,60,6,Color("4b3243"))
			slab(p+Vector2(12,-10),9,12,Color("663c49"))
			for k in 3:
				var win=p+Vector2(k*17+6,15)
				slab(win,12,22,INK)
				if (k+j)%3:
					slab(win+Vector2(2,2),8,16,GOLD)
					draw_line(win+Vector2(6,0),win+Vector2(6,22),INK,1)
			draw_line(p+Vector2(0,40),p+Vector2(60,40),INK,3)
		for j in 2:
			var prev=base+Vector2(0,13+j*23)
			for k in range(1,21):
				var lamp_point=base+Vector2(k*21,13+j*23+sin(k*PI/20)*(26-j*12))
				draw_line(prev,lamp_point,INK,2)
				if k<20:
					draw_circle(lamp_point+Vector2(0,3),3.7,PAPER if k%3 else RED)
				prev=lamp_point
	else:
		for j in 14:
			slab(base+Vector2(j*30,0),15,166,Color("673044"))
		for j in 4:
			var src=base+Vector2(45+j*110,10)
			var foot=base+Vector2(79+j*87+21*sway,168)
			var light=RED if j%2 else MINT
			poly([src,foot-Vector2(53,0),foot+Vector2(53,0)],Color(light,.15))
			draw_circle(src,9,light)
		draw_arc(base+Vector2(210,46),40,0,TAU,48,GOLD,2,true)
		draw_arc(base+Vector2(210,46),36,0,TAU,48,RED,1,true)
		label_at(base+Vector2(210,42),"CLUB",13,PAPER,true)
		label_at(base+Vector2(210,62),"TABACCHI",12,GOLD,true)
	slab(base+Vector2(0,157),420,53,Color("291b30"))
	slab(base+Vector2(0,163),420,4,lamp)
	for j in [17,361]:
		var amp=base+Vector2(j,103)
		slab(amp,42,54,INK)
		draw_circle(amp+Vector2(21,30),15,Color("38414d"))
		draw_circle(amp+Vector2(21,30),8,Color("141723"))
		slab(amp+Vector2(6,6),30,4,GOLD)
	for j in 3:
		var feet=base+Vector2(112+j*96,157)
		var pulse=sin(time*TAU*.8+j)
		var collar=feet+Vector2(3*pulse,-46+beat*2)
		var face=collar+Vector2(pulse*2,-13)
		var fabric=[MINT,GOLD,RED][j]
		for sign_x in [-1,1]:
			draw_line(feet+Vector2(11*sign_x,0),feet+Vector2(4*sign_x,-25),INK,8,true)
		draw_line(feet-Vector2(0,23),collar,INK,25,true)
		draw_line(feet-Vector2(0,23),collar,fabric,20,true)
		draw_circle(face,13,INK)
		draw_circle(face+Vector2(3,3),9,Color("ecab7f"))
		oval(face+Vector2(-1,-5),11,6,INK)
		draw_circle(face+Vector2(6,3),1.6,INK)
		if j==1:
			# Vocalist and mic stand.
			draw_circle(face-Vector2(10,9),7,INK)
			var mic=feet+Vector2(17,-55)
			draw_line(feet+Vector2(21,0),mic,INK,3)
			draw_line(mic,mic-Vector2(6,0),INK,6)
			draw_line(collar,mic,fabric,6)
			draw_line(collar,collar-Vector2(21,13+beat*6),fabric,6)
		elif j==0:
			# Bass and fretting hand.
			var body=feet+Vector2(-5,-28)
			var neck=body+Vector2(45,-18+3*pulse)
			draw_line(body,neck,INK,7)
			draw_line(body,neck,PAPER,2)
			draw_circle(body,14,Color("b45637"))
			draw_circle(body+Vector2(11,-4),9,Color("b45637"))
			draw_circle(body+Vector2(4,-2),5,INK)
			draw_line(collar,body+Vector2(2,4*beat),MINT,6)
			draw_circle(body.lerp(neck,.65),4,PAPER)
		else:
			# Drummer and moving sticks.
			for side_sign in [-1,1]:
				var fist=collar+Vector2(18*side_sign,9+beat*side_sign*6)
				draw_line(collar,fist,fabric,6)
				draw_line(fist,fist-Vector2(4*side_sign,13+beat*side_sign*11),PAPER,2)
			draw_circle(feet-Vector2(0,19),21,INK)
			draw_circle(feet-Vector2(0,19),17,PAPER)
			draw_circle(feet-Vector2(0,19),7,RED)
			oval(feet+Vector2(23,-36),13,4,GOLD)
	for j in 19:
		var head=base+Vector2(13+j*21.85,182+7*sin(time*5+j*.72)+j%4)
		var dark=Color("18182b") if j%2 else Color("101422")
		oval(head,10,12,dark)
		slab(Vector2(head.x-12,head.y+8),24,202-head.y+base.y,dark)
		if j%4==2:
			draw_line(head+Vector2(5,15),head+Vector2(18,-21+5*beat),dark,6,true)
