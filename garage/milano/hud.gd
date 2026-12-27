extends "res://pad.gd"
const Title=preload("res://milano/f.ttf")
const Map=preload("res://milano/ticinese.svg")
const Gold=Color("ffcc42")
const Ink=Color("141225")
var zones:={}

func touch(e):
	if e is InputEventScreenTouch and e.pressed:
		if game.mode=="menu":print("MILANO_TOUCH ",e.position)
		for a in zones:
			if zones[a].has_point(e.position):
				game.action(a)
				return
	if game.mode in ["play","count"]:
		if e.position.y<110 and e is InputEventScreenTouch and e.pressed:return
		super.touch(e)

func title(pos:Vector2,text:String,n:int,c:=W):
	draw_string(Title,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func button(a:String,x:float,y:float,w:float,text:String,primary:=false):
	var box:=Rect2(x,y,w,65)
	zones[a]=box
	panel(box,Gold if primary else Color("26233cee"),14)
	draw_string(Title,Vector2(x,y+44),text,HORIZONTAL_ALIGNMENT_CENTER,w,31,Ink if primary else W)

func _draw():
	if not game or game.road==null:return
	zones.clear()
	var w:=size.x
	var h:=size.y
	var center:=w/2
	var cy:=h/2
	var id:int=game.race
	var details:Array=game.RACES[id]
	var road=game.road
	var mode:String=game.mode
	if mode=="menu":
		for j in 90:
			draw_rect(Rect2(j*w*.008,0,w*.008+.5,h),Color(.035,.035,.115,.96*clampf(1.48-j/57.,0,1)))
		var y:=cy-360
		title(Vector2(68,y+132),"ULTIMA",142)
		title(Vector2(100,y+238),"CORSA",151,Gold)
		for j in 3:draw_line(Vector2(42+4*j,y+210-11*j),Vector2(95+4*j,y+210-11*j),Gold,6)
		label(Vector2(75,y+296),"M I L A N O    /    SFIDA   0%d  DI  03"%(id+1),21,Gold)
		title(Vector2(70,y+363),details[0].to_upper(),62)
		label(Vector2(76,y+406),details[1]+"   ·   %d m"%roundi(road.length),23,Gold)
		label(Vector2(76,y+456),details[2],23,W)
		label(Vector2(76,y+490),details[3],22,W)
		var best:float=game.records.get_value("best",str(id),0.)
		if best>0:label(Vector2(76,y+532),"Record  %.2f s"%best,20,GREEN)
		button("prev",74,y+560,68,"‹")
		button("next",154,y+560,68,"›")
		button("start",241,y+560,206,"GAREGGIA",true)
		button("map",462,y+560,138,"MAPPA")
		label(Vector2(76,y+674),"Trascina a sinistra per sterzare. Tieni premuto GAS.",18)
		button("sound",w-162,29,127,"MUTO" if game.muted else "AUDIO")
		return
	if mode=="map":
		draw_rect(Rect2(0,0,w,h),Color("101126ed"))
		var p:=Vector2(center-580,cy-285)
		draw_texture_rect(Map,Rect2(p,Vector2(600,570)),false)
		for n in 3:
			var route=game.Track.new(n)
			var line:=PackedVector2Array()
			for q in route.points:line.append(p+(q-Vector2(90,480))*.5)
			draw_polyline(line,Gold if n==id else W,7 if n==id else 3,true)
			if n==id:
				draw_circle(line[0],10,Gold)
				draw_line(line[-1],line[-1]-Vector2(0,32),W,4)
				draw_rect(Rect2(line[-1]-Vector2(0,33),Vector2(25,14)),Gold)
		label(p+Vector2(76,144),"Darsena",18)
		label(p+Vector2(438,87),"Ticinese",18)
		label(p+Vector2(116,350),"Navigli",18)
		var x:=center+62
		title(Vector2(x,cy-195),details[0].to_upper(),51,Gold)
		label(Vector2(x,cy-144),details[1]+"   ·   %d m"%roundi(road.length),24)
		label(Vector2(x,cy-80),"Tracciato reale semplificato.",22)
		label(Vector2(x,cy-46),"Edifici e ostacoli di fantasia.",22)
		label(Vector2(x,cy+18),"Frecce per guidare   •   Spazio per il turbo",21)
		label(Vector2(x,cy+52),"C per la visuale   •   Esc per la pausa",21)
		button("start",x,cy+114,207,"GAREGGIA",true)
		button("close",x+222,cy+114,168,"INDIETRO")
		label(Vector2(x,cy+234),"© OpenStreetMap contributors  /  ODbL 1.0",18)
		label(Vector2(x,cy+261),"openstreetmap.org/copyright",17,GREEN)
		label(Vector2(center-580,cy+312),"Kinki di Abrazafarolas  •  CC BY 4.0  •  Posa, texture e abiti adattati",17)
		return
	if mode in ["pause","over"]:
		draw_rect(Rect2(0,0,w,h),Color("0c0a2099"))
		panel(Rect2(center-384,cy-205,768,410),Color("151429f4"))
		label(Vector2(center-332,cy-147),details[0].to_upper(),22,Gold)
		title(Vector2(center-335,cy-52),"PAUSA" if mode=="pause" else ("BELLA, FRA!" if game.win else "RIVINCITA?"),85)
		label(Vector2(center-332,cy+1),details[2] if mode=="pause" else game.result,24)
		label(Vector2(center-332,cy+49),"%.2f s     •     %d corone     •     %d urti"%[game.clock,game.score,game.hits],23,Gold)
		var x:=center-332
		if mode=="pause":button("pause",x,cy+95,236,"RIPRENDI",true)
		else:button("next",x,cy+95,236,"PROSSIMA",game.win)
		button("start",x+252,cy+95,201,"RIPROVA",not game.win and mode=="over")
		button("home",x+469,cy+95,190,"SFIDE")
		return
	if game.impact>0:draw_rect(Rect2(0,0,w,h),Color(1,.15,.035,.23*game.impact))
	panel(Rect2(34,26,748,68),DARK,16)
	title(Vector2(54,73),details[1].to_upper(),31)
	title(Vector2(350,73),"%d m"%maxi(0,ceili(road.length-game.distance_run)),32,Gold)
	var score:String=("%d° / 2"%(1 if game.distance_run>game.rival_s else 2)) if id==0 else ("%d / 9"%game.score if id==1 else "%d / 1 URTI"%game.hits)
	title(Vector2(494,73),score,30)
	title(Vector2(641,73),"%.1f s"%maxf(0,game.clock if id==0 else (70 if id==1 else 62)-game.clock),32,Gold)
	draw_line(Vector2(53,92),Vector2(53+game.progress*708,92),Gold,4)
	button("sound",w-439,27,118,"MUTO" if game.muted else "AUDIO")
	button("camera",w-309,27,139,"VISTA "+("2" if game.high else "1"))
	button("pause",w-158,27,124,"PAUSA")
	var o:=origin if steering_id!=-1 else Vector2(192,h-145)
	draw_circle(o,101,DARK)
	draw_arc(o,101,0,TAU,64,W,2,true)
	title(o+Vector2(-87,13),"‹",47)
	title(o+Vector2(69,13),"›",47)
	draw_circle(o+Vector2(analog*65,0),35,Gold if steering_id!=-1 else W,true,-1,true)
	pedal(Vector2(w-315,h-121),151,"FRENO","brake",Color("ff8669"))
	pedal(Vector2(w-136,h-121),179,"GAS","gas",W)
	pedal(Vector2(w-136,h-263),179,"TURBO","boost",Gold)
	draw_line(Vector2(w-200,h-225),Vector2(w-200+1.28*game.turbo,h-225),Gold,6)
	panel(Rect2(center-78,h-69,156,56),DARK,15)
	title(Vector2(center-54,h-28),"%02d"%roundi(game.speed*3.6),40)
	title(Vector2(center-1,h-29),"km/h",25,Gold)
	var msg:String=game.notice if game.hint_time>0 else ""
	if mode=="count":msg=details[4] if game.countdown>1.8 else str(ceili(game.countdown/.6))
	if msg!="":
		var width:=Title.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,36).x
		panel(Rect2(center-width/2-26,123,width+52,60),Gold,11)
		title(Vector2(center-width/2,165),msg,36,Ink)
