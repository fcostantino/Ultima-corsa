extends RefCounted
const City = preload("res://city.gd")
const TITLES = ["La prima al Corso","Porcellana","Le chiavi del 3"]
const NOTES = [
	"Ida  /  Tre rulli per il cinema. Segui le frecce e rispetta le strisce.",
	"Teo  /  Le tazze di mia nonna. Scegli tu l’ordine, ma vai piano.",
	"Lea  /  Scendo dal 3 a San Gottardo. Aspettami alla fermata!",
	"Lea  /  Hai le chiavi. Il fonico ti aspetta per le prove."
]
const STOPS = ["Bertacchi","San Gottardo","Via Pavia","Cinema Sforza"]
const CAFES = ["Gorizia","Darsena","Lagrange","XXIV Maggio"]
const ROUTE = [867,51,744,48]
const BARS = [780,1024,51,936]
const ENCORE = [868,515,832,836]
var city=City.new()
var nav=city.nav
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

func _init():
	city.spawn(bike)
	message = NOTES[0]
	remaining = 5
	refresh()

func goal():
	if leg==0: return ROUTE[stage]
	if leg==1: return BARS[selected]
	if leg==2 and stage==0: return City.STOP
	return ENCORE[clampi(stage-1,0,3)]

func refresh():
	nav.refresh(city.b,goal())

func target():
	return nav.points[goal()]

func label():
	if leg==0: return STOPS[stage]
	if leg==1: return CAFES[selected]
	if stage==0: return "Fermata del 3"
	return ["Lagrange","Via Pavia","Il fonico","Club Tabacchi"][stage-1]

func nearest():
	for n in left:
		if bike.p.distance_to(nav.points[BARS[n]])<bike.p.distance_to(nav.points[BARS[selected]]):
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
	cue=-1
	elapsed+=dt
	remaining-=dt
	var prev=bike.p
	var speed=bike.v.length()
	if tip>0:
		tip-=dt
		brake=true
		gas=false
		turbo=false
	var hit=city.step(bike,dt,aim,gas,brake,turbo)
	var near=false
	for car in city.trams:
		if bike.p.distance_to(car.p)<430: near=true
	bell=near and not close
	close=near
	if hit:
		hits[leg]+=1
		cue=1
		balance-=.42
	lengths[leg]+=bike.p.distance_to(prev)
	if speed<24 and hold==0: idle[leg]+=dt
	var at_stop=city.b==goal() and city.distance-city.along<115
	if leg==0:
		if at_stop:
			cue=0
			if city.interventions==0 and city.tram_hits==0: early+=1
			bike.charge=1
			bike.cooldown=0
			stage+=1
			if stage==4:
				if early==4: stars+=1
				balance=1
				finish_leg()
			else: tell("Rullo %d / 3    •    Prossima fermata  %s"%[stage,label()])
	elif leg==1:
		var rough=speed>145 and absf(bike.lean)>.42
		if rough or bike.boost: balance -= dt*(.25 if bike.boost else .13)
		else: balance = minf(1,balance+dt*(.35 if speed<85 else .042))
		if balance<=0:
			broken+=1
			balance = 1
			tip = 3
			tell("Teo  /  Ferma la cassa! Tre secondi per legarla.",3)
		

		hold=hold+dt if at_stop and bike.v.length()<24 else 0.0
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

	elif stage==0:
		if at_stop and bike.v.length()<15 and city.in_stop: sync+=dt
		if sync>=2:
			stage=1
			cue=0
			rush=112
			tell(NOTES[3],6)
	else:
		rush-=dt
		if at_stop and (stage<4 or speed<30):
			cue=0
			stage+=1
			bike.charge=1
			if stage==5:
				if rush>=0: stars+=1
				finish_leg()
			else: tell(["","", "Prossima tappa, via Pavia.","Prendi i cavi dal fonico.","Frena davanti al Club Tabacchi."][stage])
	if leg<3: refresh()
