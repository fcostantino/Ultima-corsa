extends RefCounted
const City = preload("res://city.gd")
const TITLES = ["La prima al Corso","Porcellana","L’ultima del 15"]
const NOTES = [
	"Ida  /  Tre rulli e un finale. Passa nei cerchi senza fermarti.",
	"Teo  /  Le tazze di mia nonna. Scegli tu l’ordine, ma vai piano.",
	"Lea  /  Sono sul 15. Affiancami per prendere le chiavi!",
	"Lea  /  Presto, apri il locale prima che arrivi la band!"
]
const STOPS = ["Colonne","Lavandai","Mercato","Cinema Corso"]
const CAFES = ["Bar Elio","Club 33","Alba","Da Pina"]
const ROUTE = [Vector2(4.5,4),Vector2(4.5,0),Vector2(10,7),Vector2(1,2)]
const BARS = [Vector2(0,8),Vector2(9,0),Vector2(10,8),Vector2(5,5)]
const ENCORE = [Vector2(10,1),Vector2(3,8),Vector2(0,0),Vector2(6,4)]
const SCALE = Vector2(1280,960)
var bike = preload("res://drive.gd").new()
var leg := 0
var stage := 0
var left := [0,1,2,3]
var elapsed := 0.0
var split := 0.0
var times := []
var hits := [0,0,0]
var idle := [0.0,0.0,0.0]
var lengths := [0.0,0.0,0.0]
var balance := 1.0
var hold := 0.0
var sync := 0.0
var tip := 0.0
var rush := 0.0
var stars := 0
var message := ""
var remaining := 0.0
var cue := -1
var bell := false
var close := false
var selected := 0
var broken := 0
var early := 0
var delivered := 0
var cuts := 0
var entered = null



func _init():
	bike.p = Vector2(640,3776)
	message = NOTES[0]
	remaining = 5

func target():
	if leg==0: return ROUTE[stage]*SCALE + (Vector2(0,-70) if stage==0 else Vector2.ZERO)
	if leg==1: return BARS[selected]*SCALE
	if leg==2 and stage==0: return City.closest(elapsed,bike.p.x)+Vector2(0,-74)
	return ENCORE[clampi(stage-1,0,3)]*SCALE + (Vector2(0,-72) if stage==4 else Vector2.ZERO)

func label():
	if leg==0: return STOPS[stage]
	if leg==1: return CAFES[selected]
	if stage==0: return "Tram 15"
	return ["Chiavi","Amplificatore","Dischi","Club 15"][stage-1]

func nearest():
	for n in left:
		if bike.p.distance_to(BARS[n]*SCALE)<bike.p.distance_to(BARS[selected]*SCALE):
			selected = n

func tell(s:String,seconds=4.0):
	message = s
	remaining = seconds

func finish_leg():
	times.append(elapsed-split)
	split = elapsed
	stage = 0
	leg += 1
	if leg<3: tell(NOTES[leg],6)
	if leg==1: nearest()

func step(dt:float,aim:Vector2,gas:bool,brake:bool,turbo:bool):
	if leg==3: return
	cue = -1
	elapsed += dt
	remaining -= dt
	if tip>0:
		tip -= dt
		bike.v = Vector2.ZERO
		bike.boost = false
		idle[leg]+=dt
		return
	var rail = absf(bike.p.y-City.RAIL)<25
	var prev = bike.p
	var matching = leg==2 and stage==0
	var speed = bike.v.length()
	# Cruise alongside the tram once the rider has matched its lane.
	var tram = City.closest(elapsed,bike.p.x)
	var parallel = absf(bike.p.x-tram.x)<155 and absf(bike.p.y-tram.y)<111 and absf(bike.p.y-tram.y)>45
	if matching and parallel and gas and not turbo and not brake and bike.nose.x>.8:
		bike.v = bike.v.move_toward(Vector2(153,0),dt*420)
		gas = bike.v.length()<153
	bike.step(dt,aim,gas,brake,turbo,rail)
	var hit = City.resolve(bike,elapsed)
	# Reward a full crossing, never simply dipping into a passage.
	if City.alley(bike.p):
		if entered==null: entered=bike.p
		if hit: entered=bike.p
	elif entered!=null:
		if bike.p.distance_to(entered)>690 and speed>122:
			cuts += 1
			bike.charge = minf(1,bike.charge+.55)
			bike.cooldown=0
			cue = 0
			if remaining<=0: tell("Cortile pulito    /    +55% turbo",1.7)
		entered=null
	var near = bike.p.distance_to(tram)<450
	bell = near and not close
	close = near
	if hit:
		hits[leg] += 1
		cue = 1
		balance -= .42
	lengths[leg] += bike.p.distance_to(prev)
	if speed<24 and hold==0: idle[leg]+=dt
	var dist = bike.p.distance_to(target())
	if leg==0:
		if dist<97:
			cue = 0
			if speed>165: early+=1
			bike.charge = 1
			bike.cooldown = 0
			stage += 1
			if stage==4:
				if early==4: stars+=1
				balance = 1
				finish_leg()
			else: tell("Rullo %d / 3    •    Turbo pieno    •    Prossima fermata  %s" % [stage,label()])
	elif leg==1:
		var rough = speed>180 and (City.alley(bike.p) or rail or absf(bike.lean)>.55)
		if rough or bike.boost: balance -= dt*(.25 if bike.boost else .13)
		else: balance = minf(1,balance+dt*(.35 if speed<85 else .042))
		if balance<=0:
			broken+=1
			balance = 1
			tip = 3
			tell("Teo  /  Ferma la cassa! Tre secondi per legarla.",3)
		
		for n in left:
			if bike.p.distance_to(BARS[n]*SCALE)<100:
				selected = n
		hold = hold+dt if bike.p.distance_to(target())<98 and bike.v.length()<24 else 0.0
		if hold>=1.2:
			delivered+=1
			hold = 0
			cue = 0
			left.erase(selected)
			balance = 1
			if left.is_empty():
				if broken==0: stars+=1
				finish_leg()
			else:
				selected = left[0]
				nearest()
				tell("Teo  /  Caffè offerto. Restano %d locali." % left.size())
	elif matching:
		if parallel and absf(bike.v.x-153)<32:
			sync += dt
		if sync>=5:
			stage = 1
			cue = 0
			rush = 198
			tell(NOTES[3],6)
	else:
		rush -= dt
		if dist<98 and (stage<4 or speed<30):
			cue = 0
			stage+=1
			bike.charge = 1
			if stage==5:
				if rush>=0: stars+=1
				finish_leg()
			else: tell(["","", "Porta le chiavi al fonico.","Ora i vinili. Punta alle Colonne.","Ci siamo! Frena al Club 15."][stage])
