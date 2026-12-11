extends "res://district.gd"

const Shift = preload("res://shift.gd")
const Sound = preload("res://sound.gd")
var s = Shift.new()
var audio = Sound.new()
var mode = "menu"
var fingers = {}
var stick = Vector2(122,418)
var aim = Vector2.ZERO
var gas = false
var brake = false
var turbo = false
var best = 0.0
var record = 0
var bests = []
var low = false
var clock = 0.0
var fresh = false
var reported = false
var config = ConfigFile.new()
var manual = false
var nav = preload("res://route.gd").new()
var jacket = 0
var lead = Vector2.ZERO
var arrival = Vector2.ZERO

func navigate():
	arrival = s.target()
	if s.leg==2 and s.stage==0:
		arrival = Vector2(clampf(round(s.bike.p.x/1280)*1280,1280,11520),3766)
		if absf(s.bike.p.y-3840)<105:
			arrival = Vector2(minf(s.bike.p.x+590,12780),3766)
			if s.bike.p.x>12050: arrival=Vector2(10240,3766)
	nav.refresh(s.bike.p,arrival)
	lead=nav.lead(s.bike.p,arrival)

func _ready():
	add_child(audio)
	if OS.is_debug_build(): RenderingServer.frame_post_draw.connect(boot_report,CONNECT_ONE_SHOT)
	config.load("user://ticinese.cfg")
	best = config.get_value("night","best",0.0)
	bests = config.get_value("night","splits",[])
	record = config.get_value("night","stars",0)
	jacket = mini(record,config.get_value("night","jacket",0))
	low = config.get_value("night","low",false)
	if config.get_value("night","mute",false): audio.toggle()
	Engine.max_fps = 30 if low else 60
	cam = s.bike.p+Vector2(126,-22)

func boot_report():
	print("TICINESE_MENU ",Time.get_ticks_msec())

func save():
	config.set_value("night","best",best)
	config.set_value("night","splits",bests)
	config.set_value("night","stars",record)
	config.set_value("night","mute",audio.muted)
	config.set_value("night","low",low)
	config.set_value("night","jacket",jacket)
	if not manual: config.save("user://ticinese.cfg")

func change(next):
	fingers.clear()
	mode = next
	gas = false
	brake = false
	turbo = false
	aim = Vector2.ZERO

func start():
	if OS.is_debug_build(): print("TICINESE_RIDE ",Time.get_ticks_msec())
	s = Shift.new()
	change("ride")
	navigate()
	cam = s.bike.p+Vector2(100,0)
	zoom = 1
	audio.cues[0].play()

func pause_game():
	if mode=="ride": change("map")
	elif mode=="map": change("ride")

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="ride": change("map")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: pause_game()

func press(id,p):
	if mode=="ride":
		if p.y<86 and p.x>755:
			change("map")
		else: fingers[id] = p
	elif mode=="map" and p.x<680:
		if p.y>477 and p.x>384:
			nav.safe = not nav.safe
			nav.key = Vector2i(-1,-1)
			navigate()
		elif s.leg==1:
			for n in s.left:
				if p.distance_to(map_pos(s.BARS[n]*s.SCALE))<36:
					s.selected = n
					navigate()
					change("ride")
	elif p.x>684 and mode=="map":
		if p.y>409: change("menu")
		elif p.y>320: change("ride")
		elif p.y>240:
			low = not low
			Engine.max_fps = 30 if low else 60
			save()
		elif p.y>158:
			audio.toggle()
			save()
	elif mode=="menu" and p.x>510 and p.y>342:
		jacket=(jacket+1)%(record+1)
		save()
	elif mode in ["menu","end"] and p.y>335: start()

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed: press(e.index,e.position)
		else: fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index]=e.position
	elif e is InputEventMouseButton and e.device!=-1:
		if e.pressed: press(-1,e.position)
		else: fingers.erase(-1)
	elif e is InputEventMouseMotion and fingers.has(-1): fingers[-1]=e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_M,KEY_P]: pause_game()
		elif e.keycode in [KEY_SPACE,KEY_ENTER] and mode in ["menu","end"]: start()

func controls():
	var x = int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y = int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	aim = Vector2(x,y).normalized()
	gas = Input.is_key_pressed(KEY_SPACE) or aim!=Vector2.ZERO
	brake = Input.is_key_pressed(KEY_CTRL)
	turbo = Input.is_key_pressed(KEY_SHIFT)
	for p in fingers.values():
		if p.x<460:
			var d = p-stick
			if d.length()>13:
				aim = Vector2(d.x-.28*d.y/.65,d.y/.65).normalized()
				# Snap both upright and perspective-aligned thumb strokes.
				if absf(aim.x)<.47: aim=Vector2(0,signf(aim.y))
				elif absf(d.y)<absf(d.x)*.32: aim=Vector2(signf(d.x),0)
		elif p.y>238:
			if p.x<772: brake=true
			elif p.y<377: turbo=true
			else: gas=true

func advance(dt):
	s.step(dt,aim,gas,brake,turbo)
	if not reported and s.bike.v.length()>40:
		reported=true
		if OS.is_debug_build(): print("TICINESE_MOVING ",s.bike.p)
	if s.cue>=0: audio.cues[s.cue].play()
	if s.bell: audio.bell.play()
	cam = cam.lerp(s.bike.p+s.bike.v*.48,1-exp(-dt*5.6))
	zoom = lerpf(zoom,1.03-.00046*s.bike.v.length(),1-exp(-dt*3))
	if s.leg==3:
		fresh = best==0 or s.elapsed<best
		if fresh: best = s.elapsed
		record = maxi(record,s.stars)
		for i in 3:
			if bests.size()<=i: bests.append(s.times[i])
			else: bests[i]=minf(bests[i],s.times[i])
		save()
		change("end")

func _physics_process(dt):
	if not manual and mode=="ride":
		controls()
		advance(dt)

func _process(dt):
	clock+=dt
	if mode=="ride": navigate()
	coat = [GOLD,MINT,RED,PAPER][jacket]
	audio.mix(s.bike,mode=="ride")
	queue_redraw()

func stamp(t):
	return "%02d:%02d" % [int(t)/60,int(t)%60]

func card(x,y,w,h,c):
	var style = StyleBoxFlat.new()
	style.bg_color = c
	style.set_corner_radius_all(12)
	draw_style_box(style,Rect2(x,y,w,h))

func title(p,t,size,c=PAPER):
	label_at(p+Vector2(2,3),t,size,INK)
	label_at(p,t,size,c)

func button(p,w,t,c=GOLD):
	card(p.x,p.y,w,53,c)
	label_at(p+Vector2(w*.5,34),t,19,INK,true)

func map_pos(p):
	return Vector2(55,91)+p*.045

func map_view():
	slab(Vector2.ZERO,960,540,Color("161a2bf9"))
	title(Vector2(48,53),"TICINESE    /    "+stamp(s.elapsed),26)
	for i in 10:
		for j in 8:
			for box in City.wings(i,j):
				draw_rect(Rect2(map_pos(box.position),box.size*.045),Color("474254"))
	draw_line(map_pos(Vector2(0,3840)),map_pos(Vector2(12800,3840)),GOLD,3)
	if nav.path.size()>1:
		var track = PackedVector2Array()
		for pt in nav.path: track.append(map_pos(pt))
		draw_polyline(track,Color("90ead6cc"),3,true)
	for k in 3: draw_circle(map_pos(City.tram(s.elapsed,k)),6,GOLD)
	if s.leg==1:
		for n in s.left:
			var p = map_pos(s.BARS[n]*s.SCALE)
			draw_circle(p,11,MINT)
			label_at(p+Vector2(-20,29),s.CAFES[n],14)
	else:
		var stops = s.ROUTE if s.leg==0 else s.ENCORE
		for i in range(s.stage if s.leg==0 else maxi(0,s.stage-1),4):
			draw_circle(map_pos(stops[i]*s.SCALE),6,Color("ac9982"))
	draw_arc(map_pos(s.target()),15,0,TAU,36,MINT,4)
	draw_circle(map_pos(s.bike.p),8,RED)
	label_at(Vector2(49,507),"Tocca un bar per sceglierlo" if s.leg==1 else "Rosso  /  tu      Verde  /  meta",17)
	button(Vector2(399,473),247,"Via larga" if nav.safe else "Via breve",MINT)
	label_at(Vector2(699,66),"IN PAUSA",20,GOLD)
	label_at(Vector2(699,112),s.label(),23)
	button(Vector2(698,166),224,"Audio   "+("OFF" if audio.muted else "ON"),PAPER)
	button(Vector2(698,243),224,"Limite   "+("30" if low else "60")+" fps",PAPER)
	button(Vector2(698,331),224,"Riprendi")
	button(Vector2(698,417),224,"Lascia turno",RED)

func intro():
	slab(Vector2.ZERO,960,540,Color("15152938"))
	card(42,43,421,448,Color("191d32f2"))
	label_at(Vector2(75,93),"MILANO    /    TICINESE      •      23:47",17,GOLD)
	title(Vector2(72,181),"ULTIMA",72)
	title(Vector2(72,252),"CORSA",72,GOLD)
	label_at(Vector2(77,303),"Tre clienti. Una notte a Milano.",19)
	label_at(Vector2(77,345),("Record   "+stamp(best)+"     •     %d / 3 stelle"%record) if best else "Un turno    /    10–15 minuti",17,MINT)
	button(Vector2(75,391),350,"In strada    →")
	label_at(Vector2(76,471),"Due pollici   •   direzione a sinistra, gas a destra",14)

	card(553,390,350,76,Color("191d32ed"))
	label_at(Vector2(728,420),["Giacca miele","Giacca menta","Giacca corallo","Giacca crema"][jacket],19,coat,true)
	label_at(Vector2(728,448),"Tocca per cambiare colore" if record else "Una stella sblocca il primo colore",15,PAPER,true)

func end_view():
	slab(Vector2.ZERO,960,540,Color("161a2bf9"))
	label_at(Vector2(63,59),"FINE TURNO     /     TICINESE                         %d SU 3 STELLE" % s.stars,18,GOLD)
	title(Vector2(60,136),stamp(s.elapsed),60)
	label_at(Vector2(282,117),"Nuovo record" if fresh else "Record   "+stamp(best),22,MINT)
	for k in 3:
		var x = [68,378,511,654,790][k]
		label_at(Vector2(x,178),["TAPPA","TEMPO","FERMO"][k],14,GOLD)
	label_at(Vector2(654,178),"URTI",14,GOLD)
	label_at(Vector2(790,178),"PERSONALE",14,GOLD)
	for i in 3:
		var y = 216+i*46
		for k in 5:
			label_at(Vector2([68,378,511,654,790][k],y),[s.TITLES[i],stamp(s.times[i]),stamp(s.idle[i]),str(s.hits[i]),stamp(bests[i])][k],20)
	label_at(Vector2(68,363),"Passaggi veloci  %d/4       Cassa da legare  %d × 3 s       Club  %s" % [s.early,s.broken,"in tempo" if s.rush>=0 else "+%d s"%ceili(-s.rush)],18,MINT)
	button(Vector2(66,413),347,"Riprova subito    →")
	label_at(Vector2(452,438),"Cortili puliti   %d     •     +55%% turbo ciascuno" % s.cuts,17,GOLD)
	label_at(Vector2(452,465),"Fermo = sotto 5 km/h, escluse le soste al bar",15)

func dial(p,r,t,down,c):
	draw_circle(p,r,Color("171d30d9") if not down else c)
	draw_arc(p,r,0,TAU,48,c,3,true)
	label_at(p+Vector2(0,6),t,17,INK if down else c,true)

func hud():
	var b = s.bike
	card(25,17,292,74,INK)
	label_at(Vector2(42,42),"%d / 3     %s" % [s.leg+1,s.TITLES[s.leg]],16,GOLD)
	label_at(Vector2(42,74),s.label()+"   ·   %d m"%roundi(b.p.distance_to(s.target())/18),20)
	card(776,17,160,59,INK)
	label_at(Vector2(792,54),stamp(s.elapsed)+"   Ⅱ  MAP",17)
	var status = ["Rulli  %d/3    •    Passa a 34 km/h"%s.stage,"Tazze  %d/4    •    Frena e resta 1,2 s"%s.delivered,("Affianca il 15   %.1f / 5 s"%s.sync if s.stage==0 else "Club   "+stamp(maxf(s.rush,0)))][s.leg]
	card(333,17,418,59,INK)
	label_at(Vector2(542,47),status,18,PAPER,true)
	var ratio = [float(s.stage)/3,s.balance,s.sync/5 if s.stage==0 else maxf(s.rush/198,0)][s.leg]
	slab(Vector2(351,58),380,5,Color("4d4856"))
	slab(Vector2(351,58),380*ratio,5,MINT if ratio>.3 or s.leg==0 else RED)
	var dir = project(lead-b.p).normalized()
	var pos = screen(b.p)+dir*91
	if b.p.distance_to(arrival)>120:
		var side = dir.orthogonal()
		poly([pos+dir*16,pos-dir*9+side*12,pos-dir*4,pos-dir*9-side*12],MINT)
	if s.hold>0: draw_arc(screen(b.p),45,0,TAU*s.hold/1.2,40,MINT,6)
	dial(stick,77,"",false,Color("f9e8be94"))
	draw_circle(stick+project(aim).normalized()*46,27,PAPER)
	dial(Vector2(700,446),49,"FRENO",brake,PAPER)
	dial(Vector2(855,448),64,"GAS",gas,GOLD)
	dial(Vector2(855,315),49,"TURBO",turbo,MINT)
	draw_arc(Vector2(855,315),56,-PI/2,-PI/2+TAU*b.charge,50,MINT,5)
	card(386,466,188,47,INK)
	label_at(Vector2(480,497),"%02d  km/h" % roundi(b.v.length()*.2),22,PAPER,true)
	var hint = ""
	if s.remaining>0: hint=s.message
	elif s.elapsed<12: hint="Indica la direzione col pollice sinistro. Tieni GAS a destra."
	elif s.elapsed<19: hint="Scorri dal gas al turbo. Le doppie frecce indicano i cortili."
	elif s.leg==1 and s.delivered==0: hint="MAP per scegliere il bar. Evita il turbo e le curve strette."
	elif s.leg==2 and s.stage==0:
		if absf(b.p.y-3840)>120: hint="Raggiungi la linea oro. Aspetta il 15 a lato dei binari."
		elif s.sync>0 and b.p.distance_to(s.target())<220: hint="Lea  /  Così! Tieni il gas, ti passo le chiavi dal finestrino."
		else: hint="Aspetta a lato dei binari. Tieni GAS verso destra quando arriva il 15."
	elif s.leg==2 and s.stage==4: hint="Frena nel cerchio del Club 15."
	if s.leg==1 and s.balance<.35 and s.tip<=0: hint="Cassa instabile! Rallenta sotto i 17 km/h."
	if hint!="":
		card(161,101,638,40,Color("191d32ee"))
		label_at(Vector2(480,127),hint,16,PAPER,true)

func _draw():
	if mode=="map": map_view()
	elif mode=="end": end_view()
	else:
		if mode=="menu":
			cam=s.bike.p+Vector2(-190,-34)
			zoom=1.42
		district(s,brake)
		if mode=="menu": intro()
		else: hud()
