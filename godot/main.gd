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
var nav = s.nav
var jacket = 0
var lead = Vector2.ZERO
var arrival = Vector2.ZERO

const Context = preload("res://context.gd")
const SAVE_PATH = "user://ticinese_vol3.cfg"
const WEATHER = ["Impara a leggere il 3", "Meno aderenza sulle curve", "Folla e consegne fragili", "Un anticipo sulla partenza", "La serata decisiva"]
var ctx = Context.new()
var selected_night = 0
var book = {}
var checkpoint = {}
var fork = {}
var practice = false
var stopped = [0.0,0.0,0.0]
var clean = false
var previous_best = 0.0
var chosen_alt = false
var next_save = 30.0
var run_started = false
var margin_before = null
var end_clock = 0.0
var notice = ""

func navigate():
	nav=s.nav
	s.refresh()
	arrival=s.target()
	lead=s.bike.p+nav.guidance(s.city)*220

func _ready():
	add_child(audio)
	if OS.is_debug_build(): RenderingServer.frame_post_draw.connect(boot_report,CONNECT_ONE_SHOT)
	if not manual: config.load(SAVE_PATH)
	book=config.get_value("game","book",{})
	checkpoint=config.get_value("game","checkpoint",{})
	selected_night=clampi(config.get_value("game","night",0),0,4)
	record=config.get_value("game","stars",0)
	jacket=clampi(config.get_value("game","jacket",0),0,record)
	low=config.get_value("game","low",false)
	if config.get_value("game","mute",false): audio.toggle()
	ctx.load_settings(config)
	Engine.max_fps=30 if low else 60
	cam=s.bike.p+Vector2(126,-22)
	update_scores()

func boot_report():
	print("TICINESE_MENU ",Time.get_ticks_msec())

func update_scores():
	var scores=book.get(selected_night,{})
	best=scores.get("best",0.0)
	bests=scores.get("splits",[]).duplicate()
	previous_best=scores.get("clean",0.0)

func save():
	if manual: return
	config.set_value("game","book",book)
	config.set_value("game","checkpoint",checkpoint)
	config.set_value("game","night",selected_night)
	config.set_value("game","stars",record)
	config.set_value("game","mute",audio.muted)
	config.set_value("game","low",low)
	config.set_value("game","jacket",jacket)
	ctx.save_settings(config)
	if config.save(SAVE_PATH)!=OK: notice="Salvataggio non riuscito"

func capture():
	return {"state":s.snapshot(),"stopped":stopped.duplicate(),"safe":nav.safe,"guided":s.city.guided,"pin":nav.pin,"night":s.night}

func autosave():
	if not run_started or s.leg==3: return
	checkpoint={"current":capture(),"fork":fork.duplicate(true),"practice":practice}
	next_save=s.elapsed+30
	save()

func restore_run(data):
	var game=Shift.new(data.night)
	if not game.restore(data.state.duplicate(true)): return false
	s=game
	selected_night=s.night
	update_scores()
	stopped=data.stopped.duplicate()
	nav=s.nav
	nav.safe=data.safe
	s.city.guided=data.get("guided",true)
	nav.pin=data.get("pin",-1)
	nav.last=-1
	navigate()
	change("choice" if s.choice_pending else "ride")
	cam=s.bike.p+s.bike.v*.45
	zoom=1
	run_started=true
	next_save=s.elapsed+30
	return true

func resume_run():
	if checkpoint.has("current") and restore_run(checkpoint.current):
		practice=checkpoint.practice
		fork=checkpoint.fork.duplicate(true)
		ctx.begin()
	else:
		checkpoint={}
		notice="Salvataggio incompatibile"
		save()

func change(next):
	fingers.clear()
	mode=next
	gas=false
	brake=false
	turbo=false
	aim=Vector2.ZERO

func start():
	if OS.is_debug_build(): print("TICINESE_RIDE ",Time.get_ticks_msec())
	s=Shift.new(selected_night)
	update_scores()
	ctx.begin()
	stopped=[0.0,0.0,0.0]
	fork={}
	margin_before=null
	practice=false
	run_started=true
	change("ride")
	navigate()
	cam=s.bike.p+Vector2(100,0)
	zoom=1
	audio.cues[0].play()
	autosave()

func choose(index):
	if mode!="choice" or not s.choice_pending: return
	s.choose(index)
	navigate()
	change("ride")
	autosave()

func retry_fork():
	if fork.is_empty(): return
	margin_before=s.margin
	if restore_run(fork):
		practice=true
		autosave()

func to_menu():
	autosave()
	run_started=false
	change("menu")
	update_scores()

func pause_game():
	if mode=="ride":
		autosave()
		map_note=""
		zoom_map=true
		frame_map()
		chosen_alt=nav.has_alternative(s.city)
		change("map")
	elif mode=="map": change("ride")
	elif mode in ["context","nights","replace","end","choice"]: to_menu()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if mode=="ride": pause_game()
		elif mode=="choice": autosave()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: pause_game()

func inside(p,x,y,w,h):
	return Rect2(x,y,w,h).has_point(p)

func press(id,p):
	if mode=="ride":
		if p.y<96 and (p.x>755 or p.x<318): pause_game()
		else: fingers[id]=p
	elif mode=="map":
		if inside(p,20,76,632,360):
			var best_node=-1
			var radius=27.0
			for i in nav.points.size():
				var dist=p.distance_to(map_pos(nav.points[i]))
				if dist<radius and not nav.links[i].is_empty():
					best_node=i
					radius=dist
			if best_node>=0 and nav.set_pin(s.city.b,s.goal(),best_node):
				map_note="Passaggio fissato"
				frame_map()
			else: map_note="Scegli un incrocio senza ritorni"
			navigate()
		elif inside(p,19,463,163,75):
			zoom_map=not zoom_map
			frame_map()
		elif inside(p,185,463,196,75):
			nav.set_pin(s.city.b,s.goal(),-1)
			map_note=""
			navigate()
		elif inside(p,680,80,265,76):
			s.city.guided=not s.city.guided
			s.city.input_grace=0
		elif inside(p,390,464,268,72) and chosen_alt:
			nav.pin=-1
			map_note=""
			nav.safe=not nav.safe
			nav.last=-1
			navigate()
		elif inside(p,685,412,252,70): to_menu()
		elif inside(p,685,317,252,78): change("ride")
		elif inside(p,685,232,252,78):
			low=not low
			Engine.max_fps=30 if low else 60
			save()
		elif inside(p,685,153,252,76):
			audio.toggle()
			save()
	elif mode=="menu":
		if inside(p,56,368,377,86):
			if checkpoint.is_empty(): start()
			else: resume_run()
		elif inside(p,55,272,385,91): change("nights")
		elif inside(p,535,397,385,75): change("context")
		elif inside(p,535,316,385,72):
			jacket=(jacket+1)%(record+1)
			save()
		elif inside(p,531,20,395,76) and ctx.suggested_night()>=0:
			selected_night=ctx.suggested_night()
			change("nights")
	elif mode=="nights":
		for i in 5:
			if inside(p,48,90+65*i,864,59):
				selected_night=i
				update_scores()
				if checkpoint.is_empty(): start()
				else: change("replace")
				return
		if p.y>424: change("menu")
	elif mode=="replace":
		if inside(p,490,300,300,75): start()
		elif inside(p,165,300,300,75): change("menu")
	elif mode=="context":
		var close_context=ctx.press(p)
		save()
		if close_context: change("menu")
	elif mode=="choice":
		if inside(p,48,166,418,290): choose(0)
		elif inside(p,493,166,419,290): choose(1)
		elif p.y>=466: to_menu()
	elif mode=="end":
		if inside(p,37,396,278,82): start()
		elif inside(p,333,396,290,82): retry_fork()
		elif inside(p,642,396,279,82): change("nights")
		elif p.y>=480: to_menu()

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
		elif mode=="choice" and e.keycode in [KEY_1,KEY_2]: choose(0 if e.keycode==KEY_1 else 1)
		elif mode=="end" and e.keycode==KEY_R: retry_fork()
		elif mode=="menu" and e.keycode==KEY_N: change("nights")
		elif e.keycode in [KEY_SPACE,KEY_ENTER] and mode in ["menu","end"]:
			if mode=="menu" and not checkpoint.is_empty(): resume_run()
			else: start()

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

	if turbo: gas=true

func finish():
	run_started=false
	checkpoint={}
	end_clock=clock
	clean=s.city.interventions==0 and s.city.tram_hits==0 and s.broken==0
	fresh=not practice and (best==0 or s.elapsed<best)
	var scores=book.get(selected_night,{})
	var endings=scores.get("endings",[])
	if s.ending not in endings: endings.append(s.ending)
	scores["endings"]=endings
	if not practice:
		if fresh: best=s.elapsed
		if clean and (previous_best==0 or s.elapsed<previous_best): previous_best=s.elapsed
		scores["best"]=best
		scores["clean"]=previous_best
		record=maxi(record,s.stars)
		scores["stars"]=maxi(scores.get("stars",0),s.stars)
		scores["runs"]=scores.get("runs",0)+1
		for i in 3:
			if bests.size()<=i: bests.append(s.times[i])
			else: bests[i]=minf(bests[i],s.times[i])
		scores["splits"]=bests.duplicate()
		ctx.finish(s.elapsed,s.night,s.ending)
	book[selected_night]=scores
	save()
	change("end")

func advance(dt):
	if mode!="ride": return
	var old_leg=s.leg
	var old_stage=s.stage
	s.step(dt,aim,gas,brake,turbo)
	if s.city.waiting!="" and s.bike.v.length()<24: stopped[old_leg]+=dt
	if not reported and s.bike.v.length()>40:
		reported=true
		if OS.is_debug_build(): print("TICINESE_MOVING ",s.bike.p)
	if s.cue>=0: audio.cues[s.cue].play()
	if s.cue==1: s.tell("Tram 3   /   Contatto. Riparti nella corsia di destra.",2.0)
	if s.bell: audio.bell.play()
	cam=cam.lerp(s.bike.p+s.bike.v*.58,1-exp(-dt*5.6))
	zoom=lerpf(zoom,1.02-.00065*s.bike.v.length()-(.08 if s.surge else 0.0),1-exp(-dt*3))
	if s.leg==3: finish()
	elif s.choice_pending:
		fork=capture()
		change("choice")
		autosave()
	elif old_leg!=s.leg or old_stage!=s.stage or s.elapsed>=next_save: autosave()

func _physics_process(dt):
	if not manual and mode=="ride":
		controls()
		advance(dt)

func _process(dt):
	clock+=dt
	if mode=="ride": navigate()
	coat = [GOLD,MINT,RED,PAPER][jacket]
	audio.scene(s.night,s.leg,s.ending if mode=="end" else "",s.city.waiting if mode=="ride" else "")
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

var map_note=""
var zoom_map=false
var map_center=Vector2.ZERO
var map_scale=.012

func frame_map():
	var box=Rect2(s.bike.p.rotated(-Graph.ANGLE),Vector2.ZERO)
	for pt in (nav.points if zoom_map else nav.path):
		box=box.expand(pt.rotated(-Graph.ANGLE))
	map_center=box.get_center()
	map_scale=minf(572/maxf(2800,box.size.x),320/maxf(2600,box.size.y))
	map_lines.clear()
	var area=Rect2(18,76,642,360)
	for edge in Geo.SEGS:
		var a=map_pos(nav.points[edge[0]])
		var b=map_pos(nav.points[edge[1]])
		if area.has_point(a) or area.has_point(b) or area.intersects(Rect2(a,b-a).abs().grow(1)):
			map_lines.append(a)
			map_lines.append(b)

func map_pos(p):
	return Vector2(338,256)+(p.rotated(-Graph.ANGLE)-map_center)*map_scale

func map_view():
	var bg=Color("161a2b")
	slab(Vector2.ZERO,960,540,bg)
	for row in Geo.RIVERS:
		var line=PackedVector2Array()
		for p in geo_points(row,1): line.append(map_pos(p))
		draw_polyline(line,Color("356480"),6)
	if not map_lines.is_empty(): draw_multiline(map_lines,Color("62657a"),3)
	var track=PackedVector2Array([map_pos(s.bike.p)])
	for pt in nav.path: track.append(map_pos(pt))
	draw_polyline(track,MINT,5,true)
	for car in s.city.trams: draw_circle(map_pos(car.p),4,GOLD)
	if nav.pin>=0: draw_circle(map_pos(nav.points[nav.pin]),9,GOLD)
	draw_circle(map_pos(s.target()),13,INK)
	draw_arc(map_pos(s.target()),12,0,TAU,36,MINT,4)
	draw_circle(map_pos(s.bike.p),11,PAPER)
	draw_circle(map_pos(s.bike.p),8,RED)
	slab(Vector2.ZERO,960,76,bg)
	slab(Vector2(0,436),960,104,bg)
	slab(Vector2(660,0),300,540,bg)
	title(Vector2(27,32),"TICINESE   /   "+s.label()+"   •   %d m"%roundi(nav.remaining(s.city)),21)
	fit(Vector2(27,61),map_note if map_note!="" else "Tocca un incrocio per passarci. Rosso = tu, anello = meta.",17,620,GOLD)
	label_at(Vector2(27,457),"© OpenStreetMap contributors   •   ODbL",12)
	if chosen_alt: fit(Vector2(310,457),nav.alternative_info(s.city),14,340,MINT)
	button(Vector2(22,473),155,"Tragitto" if zoom_map else "Quartiere",PAPER)
	button(Vector2(188,473),193,"Togli tappa" if nav.pin>=0 else "Senza tappa",GOLD if nav.pin>=0 else PAPER)
	if chosen_alt: button(Vector2(399,473),247,"Via breve" if nav.safe else "Meno incroci",MINT)
	label_at(Vector2(698,35),"PAUSA   /   STERZO",17,GOLD)
	fit(Vector2(698,66),"Svolta da solo se lasci lo stick" if s.city.guided else "Se lasci lo stick vai dritto",15,246)
	button(Vector2(698,92),224,"Assistito" if s.city.guided else "Manuale",MINT)
	button(Vector2(698,166),224,"Audio   "+("OFF" if audio.muted else "ON"),PAPER)
	button(Vector2(698,243),224,"Limite   "+("30" if low else "60")+" fps",PAPER)
	button(Vector2(698,331),224,"Riprendi")
	button(Vector2(698,417),224,"Lascia turno",RED)

func fit(p,line,size,width,c=PAPER,center=false):
	while size>12 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	label_at(p,line,size,c,center)

func intro():
	slab(Vector2.ZERO,960,540,Color("14192735"))
	card(38,28,426,477,Color("171d31f7"))
	label_at(Vector2(70,73),"MILANO     /     TICINESE      •      23:47",16,MINT)
	title(Vector2(66,151),"ULTIMA",65)
	title(Vector2(66,214),"CORSA",65,GOLD)
	label_at(Vector2(71,254),"Una band. Due palchi. L’ultimo 3.",18)
	card(64,277,374,81,Color("293348"))
	label_at(Vector2(80,305),"CINQUE NOTTI    /    SCEGLI",14,MINT)
	label_at(Vector2(80,339),"%02d   %s"%[selected_night+1,Shift.NIGHTS[selected_night]],21)
	label_at(Vector2(405,330),"›",29,GOLD)
	var action="In strada    →"
	if not checkpoint.is_empty():
		action="Riprendi    /    "+stamp(checkpoint.current.state.shift.elapsed)
	button(Vector2(66,383),370,action)
	label_at(Vector2(69,475),notice if notice!="" else "Salvataggio automatico   •   Offline",15)
	card(540,320,380,67,Color("171d31f3"))
	label_at(Vector2(561,348),["Giacca miele","Giacca menta","Giacca corallo","Giacca crema"][jacket],18,coat)
	label_at(Vector2(561,372),"Tocca per cambiare" if record else "Prima stella per cambiare colore",14)
	card(540,401,380,67,Color("171d31f3"))
	label_at(Vector2(561,430),"Il tuo turno    ›",18,MINT)
	fit(Vector2(561,453),ctx.summary(),14,344)
	var suggestion=ctx.suggested_night()
	if suggestion>=0:
		card(540,28,380,60,INK)
		fit(Vector2(558,65),"Consiglio   /   "+Shift.NIGHTS[suggestion],17,343,GOLD)
	card(540,481,380,33,INK)
	label_at(Vector2(555,503),"© OpenStreetMap contributors   •   ODbL",14)

func nights_view():
	slab(Vector2.ZERO,960,540,INK)
	title(Vector2(48,57),"Cinque notti a Ticinese",32)
	label_at(Vector2(628,55),"STELLE     /     FINALI     /     TEMPO",14,GOLD)
	for i in 5:
		var y=90+65*i
		var history=book.get(i,{})
		card(48,y,864,59,Color("315057") if i==selected_night else Color("273145"))
		label_at(Vector2(66,y+36),"0%d"%(i+1),17,MINT)
		label_at(Vector2(114,y+36),Shift.NIGHTS[i],19)
		fit(Vector2(306,y+35),WEATHER[i],16,288)
		label_at(Vector2(650,y+36),"%d/3"%history.get("stars",0),17,GOLD)
		label_at(Vector2(741,y+36),"%d/2"%history.get("endings",[]).size(),17,MINT)
		label_at(Vector2(819,y+36),stamp(history.best) if history.has("best") else "—",17)
	button(Vector2(48,449),216,"Menu",PAPER)
	label_at(Vector2(298,484),"Scegli una notte per partire. Ogni notte ha due finali.",17)
	if mode=="replace":
		slab(Vector2.ZERO,960,540,Color("111422ed"))
		title(Vector2(170,192),"Ricominciare da capo?",32)
		label_at(Vector2(170,244),"Perderai il turno sospeso. I record resteranno salvati.",19)
		button(Vector2(165,303),300,"Torna al menu",PAPER)
		button(Vector2(490,303),300,"Inizia la notte")

func fork_view():
	slab(Vector2.ZERO,960,540,Color("151c2d"))
	label_at(Vector2(48,47),"PIAZZA XXIV MAGGIO    /    TEO",16,MINT)
	title(Vector2(45,99),"L’ultima cassa, poi il tram.",36)
	label_at(Vector2(48,137),"Lea ha le chiavi del club. Il 3 riparte tra %s. Dove vai?"%stamp(s.choice_seconds()),19)
	for i in 2:
		var x=48+445*i
		var c=GOLD if i==0 else MINT
		card(x,168,418,282,Color("283449"))
		label_at(Vector2(x+23,204),"0%d    /    %s"%[i+1,"IL TITOLARE" if i==0 else "IL COMMESSO"],15,c)
		label_at(Vector2(x+22,252),"Gorizia" if i==0 else "Darsena",32)
		var bar=s.BARS[i]
		var meters=nav.meters_between(936,bar)+nav.meters_between(bar,926)
		label_at(Vector2(x+23,286),"%d m fino al 3   •   "%roundi(meters)+("firma %d s"%s.signature_seconds() if i==0 else "ritiro al volo"),17,c)
		label_at(Vector2(x+23,326),"Meno strada, ma devi firmare." if i==0 else "I piattini sono di porcellana fine.",17)
		label_at(Vector2(x+23,351),"Il tempo al banco scala dal margine." if i==0 else "Evita scossoni e riprese brusche.",16)
		button(Vector2(x+21,376),376,"Passa da "+("Gorizia" if i==0 else "Darsena"),c)
	label_at(Vector2(49,498),"Salva ed esci",17,GOLD)
	var note="Tempo in pausa. Se perdi il 3, cambia il concerto."
	if margin_before!=null: note="Tentativo precedente    /    %+.1f s sul 3"%margin_before
	label_at(Vector2(287,498),note,17)

func end_view():
	slab(Vector2.ZERO,960,540,INK)
	concert(s.ending=="Cortile",clock-end_clock)
	label_at(Vector2(42,43),("RIVINCITA" if practice else "FINE TURNO")+"     /     %d SU 3 STELLE"%s.stars,16,GOLD)
	title(Vector2(40,90),"In cortile" if s.ending=="Cortile" else "Al Club Tabacchi",32)
	fit(Vector2(42,124),s.result_text,17,444)
	title(Vector2(40,182),stamp(s.elapsed),44,MINT)
	label_at(Vector2(201,176),"Tram   %+.1f s"%s.margin,21,GOLD)
	var note="Rivincita fuori classifica" if practice else ("Nuovo primato" if fresh else "Miglior tempo   "+stamp(best))
	if not practice: note+="    •    Pulito   "+(stamp(previous_best) if previous_best>0 else "—")
	fit(Vector2(42,221),note,17,448)
	for k in 5:
		var x=[43,307,453,617,787][k]
		label_at(Vector2(x,271),["TAPPA","TEMPO","ATTESA","URTI","PERSONALE"][k],14,GOLD)
	for i in 3:
		for k in 5:
			var line=[s.TITLES[i],stamp(s.times[i]),stamp(s.required_stops[i]),str(s.hits[i]),stamp(bests[i]) if bests.size()>i else "—"][k]
			label_at(Vector2([43,307,453,617,787][k],301+i*29),line,17)
	fit(Vector2(43,390),"Banco %d s     •     Cassa %d × 3 s     •     Frenate assistite %d     •     %s"%[s.service_time,s.broken,s.city.interventions,"Rilasci %d   •   Segni %d"%[s.combos,s.marks_hit[0]+s.marks_hit[1]+s.marks_hit[2]]],16,875,MINT)
	button(Vector2(40,413),273,"Riprova la notte")
	button(Vector2(337,413),282,"Riparti dal bivio",MINT)
	button(Vector2(643,413),275,"Cambia notte",PAPER)
	label_at(Vector2(42,511),"Menu   ←",17,GOLD)
	fit(Vector2(200,510),"Attesa = soste obbligatorie. La rivincita conserva l’orario del bivio.",16,710)

func dial(p,r,t,down,c):
	draw_circle(p,r,Color("171d30d9") if not down else c)
	draw_arc(p,r,0,TAU,48,c,3,true)
	label_at(p+Vector2(0,6),t,17,INK if down else c,true)

func hud():
	var b = s.bike
	card(25,17,292,74,INK)
	label_at(Vector2(42,42),"%d / 3     %s" % [s.leg+1,s.TITLES[s.leg]],16,GOLD)
	label_at(Vector2(42,74),s.label()+"   ·   %d m"%roundi(nav.remaining(s.city)),20)
	card(776,17,160,59,INK)
	label_at(Vector2(789,54),"MAPPA   Ⅱ   "+stamp(s.elapsed),16)
	var status=s.objective()
	card(333,17,418,59,INK)
	fit(Vector2(542,47),status,18,390,PAPER,true)
	var ratio=s.progress()
	slab(Vector2(351,58),380,5,Color("4d4856"))
	slab(Vector2(351,58),380*ratio,5,MINT if ratio>.3 or s.leg==0 else RED)
	var dir = project(lead-b.p).normalized()
	var pos = screen(b.p)+dir*91
	if nav.remaining(s.city)>6:
		var side = dir.orthogonal()
		poly([pos+dir*16,pos-dir*9+side*12,pos-dir*4,pos-dir*9-side*12],MINT)
	if s.hold>0: draw_arc(screen(b.p),45,0,TAU*s.hold/1.2,40,MINT,6)
	dial(stick,77,"",false,Color("f9e8be94"))
	draw_circle(stick+project(aim).normalized()*46,27,PAPER)
	dial(Vector2(700,446),49,"FRENO",brake,PAPER)
	dial(Vector2(855,448),64,"GAS",gas,GOLD)
	dial(Vector2(855,315),49,("RICARICA" if b.cooldown>0 else ("MOLLA" if s.surge and b.charge>=.18 and b.charge<=.38 else "SPINTA")),turbo,MINT)
	draw_arc(Vector2(855,315),56,-PI/2,-PI/2+TAU*b.charge,50,MINT,5)
	draw_arc(Vector2(855,315),61,-PI/2+TAU*.18,-PI/2+TAU*.38,18,GOLD,5)
	if s.flash>0:
		label_at(Vector2(854,236),"Perfetto! +50%",16,GOLD,true)
	elif s.surge:
		label_at(Vector2(854,236),"Molla sul giallo",16,GOLD,true)
	card(323,466,304,47,INK)
	speed_sign(Vector2(355,489),s.city.limit,19)
	label_at(Vector2(502,497),"%02d  km/h" % roundi(b.v.length()*.2),22,PAPER,true)
	card(273,388,378,68,Color("191d32ec"))
	fit(Vector2(462,413),s.city.street,16,361,PAPER,true)
	fit(Vector2(462,443),("Auto  ·  " if s.city.guided and aim==Vector2.ZERO else "Stick  ·  ")+nav.turn_info(s.city),17,357,MINT,true)
	var hint = ""
	if s.remaining>0: hint=s.message
	elif s.elapsed<12: hint="GAS segue la rotta. Stick per deviare. MAPPA per scegliere." if s.city.guided else "Sterzo manuale. Indica la strada col pollice sinistro."
	elif s.elapsed<19: hint="Tieni SPINTA da sola. Rilascia sul giallo per recuperare energia."
	elif s.leg==1 and s.delivered==0: hint="Proteggi le tazze. Rallenta in curva e frena nel cerchio."
	elif s.leg==2 and s.stage==0:
		hint="Frena alla fermata di San Gottardo. Resta nel cerchio due secondi."
	elif s.leg==2 and s.stage==4: hint="Frena nel cerchio del concerto."
	if (s.leg==1 or (s.leg==2 and s.stage in [0,4])) and s.city.b==s.goal() and s.city.distance-s.city.along<340:
		hint="FRENA   /   Resta nel cerchio" if s.leg==1 or s.stage==4 else "Fermati qui per due secondi"
	elif s.city.waiting!="": hint=s.city.waiting
	elif s.city.blocked(s.city.b)!="" and s.city.distance-s.city.along<450: hint="FRENA    /    "+s.city.blocked(s.city.b)
	if s.leg==1 and s.balance<.35 and s.tip<=0: hint="Cassa instabile! Rallenta sotto i 17 km/h."
	var gap=s.ribbon_gap()
	if gap<700 and s.city.waiting=="" and s.tip<=0:
		var ready=gap<=153
		card(288,149,384,51,INK)
		var action=s.ribbon_action()
		if action=="Premi SPINTA" and turbo: action="Rilascia e ripremi SPINTA"
		fit(Vector2(480,177),action+("   ORA!" if ready else "   sul verde"),18,368,MINT if ready else GOLD,true)
		slab(Vector2(301,186),358,5,Color("515467"))
		slab(Vector2(538,186),121,5,MINT)
		slab(Vector2(301+354*clampf((700-gap)/826,0,1),182),5,13,PAPER)
	elif s.mark_flash>0:
		card(291,148,378,42,INK)
		fit(Vector2(480,175),s.mark_result+"   ×"+str(s.streak),17,365,MINT,true)
	if hint!="":
		card(161,101,638,40,Color("191d32ee"))
		fit(Vector2(480,127),hint,16,612,PAPER,true)

func _draw():
	if mode=="context": ctx.draw_ui(self)
	elif mode in ["nights","replace"]: nights_view()
	elif mode=="choice": fork_view()
	elif mode=="map": map_view()
	elif mode=="end": end_view()
	else:
		if mode=="menu":
			cam=s.bike.p+Vector2(-190,-34)
			zoom=1.42
		district(s,brake)
		if mode=="menu": intro()
		else: hud()
