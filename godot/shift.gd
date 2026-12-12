extends RefCounted

const City = preload("res://city.gd")
const NIGHTS = ["Prova generale","Pavé bagnato","Mercato","Ultimo tram","Prima in sala"]
const TITLES = ["Il film di Ida","Porcellana","Le chiavi del 3"]
const STOPS = ["Bertacchi","Via Pavia","Conchetta","Cinema Torricelli"]
const CAFES = ["Gorizia","Darsena","Largo Mahler","XXIV Maggio"]
const ROUTE = [867,744,489,64]
const BARS = [780,1024,119,936]
const ENCORE = [868,515,166,836]
const COURTYARD = 437
const OPENING = [
	"Ida  /  Mia sorella Lea suona nel film. Recuperi i tre rulli?",
	"Ida  /  Il pavé è bagnato. Anticipa le frenate col proiettore carico.",
	"Ida  /  Smontano il mercato. Occhio agli incroci sul corso.",
	"Ida  /  Stasera il 3 finisce prima. Lea conta su di noi.",
	"Ida  /  Sala piena. Per la stella porta i rulli in due minuti."
]
const REELS = [
	"Ida  /  La prima scena? Qui sul corso. Lo riconosci?",
	"Ida  /  Quel fischio sul secondo rullo è il tram di papà.",
	"Ida  /  L’ultimo è muto. Stasera la musica la fa Lea."
]
const WINDOWS = [101,108,109,82,103]
const SERVICE = [2,14,32,2,24]
const CLOSING = [162,166,156,151,154]

var city = City.new()
var nav = city.nav
var bike = preload("res://drive.gd").new()
var night := 0
var leg := 0
var stage := 0
var left := [2]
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
var selected := 2
var broken := 0
var early := 0
var delivered := 0
var choice_pending := false
var choice := -1
var ending := ""
var margin := 0.0
var result_text := ""
var service_time := 0
var required_stops := [0.0,0.0,0.0]
var assist_at_reel := 0
var hits_at_reel := 0
var lid_time := 0.0
var coast := 0.0
var reel_bonus := 0
var streak := 0
var marks_hit := [0,0,0]
var mark_result := ""
var mark_flash := 0.0
var last_turbo := false
var last_power := false
var attempted := {}
var surge := false
var combos := 0
var flash := 0.0
var low_warning := false
var final_warning := false
var late_warning := false

func _init(index:int=0):
	night=clampi(index,0,4)
	city.wet=night==1
	# Different services and crossing phases, repeatable on every retry.
	city.clock=night*2.35
	city.spawn(bike)
	tell(OPENING[night],5)
	refresh()

func goal():
	if leg==3: return COURTYARD if ending=="Cortile" else ENCORE[3]
	if leg==0: return ROUTE[stage]
	if leg==1: return BARS[selected]
	if stage==0: return City.STOP
	if stage==4 and ending=="Cortile": return COURTYARD
	return ENCORE[clampi(stage-1,0,3)]

func refresh():
	nav.refresh(city.b,goal())

func target():
	return nav.points[goal()]

func label():
	if leg==3: return "Cortile Balilla" if ending=="Cortile" else "Club Tabacchi"
	if leg==0: return STOPS[stage]
	if leg==1: return CAFES[selected]
	if stage==0: return "Fermata del 3"
	if stage==4 and ending=="Cortile": return "Cortile Balilla"
	return ["Lagrange","Via Pavia","Il fonico","Club Tabacchi"][stage-1]

func tell(line:String,seconds=4.0):
	message=line
	remaining=seconds

func choice_seconds() -> int:
	return WINDOWS[night]+reel_bonus

func signature_seconds() -> int:
	return SERVICE[night]

func choose(index:int):
	if not choice_pending or index not in [0,1]: return
	choice_pending=false
	choice=index
	selected=index
	left=[selected]
	margin=choice_seconds()
	if choice==0:
		tell("Teo  /  Al Gorizia firma il titolare. Conta %d s al banco." % signature_seconds(),5)
	else:
		tell("Teo  /  In Darsena ritirano al volo. Occhio ai piattini sottili!",5)
	refresh()

func countdown(seconds:float):
	var count=maxi(0,ceili(seconds))
	return "%02d:%02d"%[count/60,count%60]

func objective() -> String:
	if leg==0:
		if lid_time>0: return "Lascia il gas  %.1f / 1 s  •  %d s"%[coast,ceili(lid_time)]
		if night==4: return "Rulli %d/3   •   Prima %s"%[stage,countdown(120-elapsed)]
		return "Rulli %d/3   •   %d passaggi puliti"%[stage,early]
	if leg==1:
		if hold>0: return "Consegna   %.1f / 1,2 s"%hold
		if choice>=0: return "Cassa %d%%   •   Tram %s"%[roundi(balance*100),countdown(margin)]
		return "Tazze %d/3   •   Frena per 1,2 s"%delivered
	if stage==0:
		if sync>0: return "Fermata   %.1f / 2 s"%sync
		return "Tram %s   •   Fermati 2 s"%countdown(margin) if margin>=0 else "Piano B   •   Fermati 2 s"
	return "%s   •   Concerto %s"%[ending,countdown(rush)]

func progress() -> float:
	if leg==3: return 1.0
	if lid_time>0: return coast
	if leg==0: return stage/4.0
	if leg==1: return balance
	if stage==0: return sync*.5 if sync>0 else clampf(margin/choice_seconds(),0,1)
	return clampf(rush/CLOSING[night],0,1)

func finish_leg():
	times.append(elapsed-split)
	split=elapsed
	stage=0
	leg+=1
	if leg==1:
		tell("Teo  /  Ida offre il caffè. Le tazze di nonna sono nel bauletto.",6)
	elif leg==2:
		tell("Lea  /  Fermati al 3 per due secondi. Poi tocca al fonico.",5)

func reel():
	cue=0
	if city.interventions==assist_at_reel and city.tram_hits==hits_at_reel:
		early+=1
	assist_at_reel=city.interventions
	hits_at_reel=city.tram_hits
	bike.charge=1
	bike.cooldown=0
	stage+=1
	if stage==4:
		if early==4 and (night!=4 or elapsed<=120): stars+=1
		balance=1
		finish_leg()
	else:
		tell(REELS[stage-1],5)

func loose_lid(dt:float,gas:bool,turbo:bool):
	if stage!=2 or lid_time<0: return
	if lid_time==0:
		if remaining>0: return
		lid_time=9
		tell("Ida  /  Si apre la latta! Lascia il gas per un secondo.",5)
	lid_time-=dt
	coast=coast+dt if not gas and not turbo else 0.0
	if coast>=1:
		reel_bonus+=8
		lid_time=-1
		tell("Ida  /  Presa! Niente riavvolgimento. Hai 8 s in più per il 3.")
		cue=0
	elif lid_time<=0:
		lid_time=-1
		tell("Ida  /  Pellicola da riavvolgere. Me ne occupo io.")

func porcelain(dt,at_stop,hit,old_speed):
	var fragile=choice==1
	var stress=1.65 if fragile else 1.0
	if night==1: stress*=1.22
	if hit: balance-=.43*stress
	if bike.boost or (old_speed>126 and absf(bike.lean)>.4):
		balance-=dt*stress*(.26 if bike.boost else .16)
	else:
		balance=minf(1,balance+dt*(.31 if old_speed<81 else .032))
	if balance<.33 and not low_warning:
		tell("Teo  /  Le sento tintinnare da qui. Rallenta sotto i 16 km/h.")
		low_warning=true
	if balance>.7: low_warning=false
	if balance<=0:
		broken+=1
		balance=1
		tip=3
		tell("Teo  /  Cinghia lenta! Ti fermo tre secondi per fissarla.",3)
	hold=hold+dt if at_stop and bike.v.length()<24 and tip<=0 else 0.0
	if hold<1.2: return
	delivered+=1
	hold=0
	cue=0
	balance=1
	if delivered==1:
		selected=3
		left=[selected]
		tell("Teo  /  La tazza blu era di papà. Portala in piazza XXIV Maggio.")
	elif delivered==2:
		choice_pending=true
		left=[]
		bike.v=Vector2.ZERO
		bike.boost=false
		remaining=0
	else:
		# Compress service into a cut, advancing the appointment rather
		# than making the rider wait with the controls locked.
		service_time=signature_seconds() if choice==0 else 0
		margin-=service_time
		left=[]
		if broken==0: stars+=1
		finish_leg()
		if service_time>0: tell("Teo  /  Firmato in %d s. Ora fermati al 3 per due secondi!"%service_time,5)

func handoff(dt,at_stop):
	# Lea waits on the pavement until departure. No dependency on an
	# unrelated tram frame or on a vehicle blocked elsewhere on the line.
	sync=sync+dt if at_stop and bike.v.length()<15 else 0.0
	if sync<2: return
	ending="Club" if margin>=0 else "Cortile"
	stage=1
	cue=0
	rush=CLOSING[night]
	if ending=="Club":
		tell("Lea  /  Sei in tempo! Ecco le chiavi. Passa a prendere i cavi.",6)
	else:
		tell("Lea  /  Il 3 è partito. Teo ci presta il cortile! Porta i cavi.",6)

func encore(at_stop,speed):
	if not at_stop or (stage==4 and speed>=30): return
	cue=0
	stage+=1
	bike.charge=1
	if stage==5:
		if rush>=0 and margin>=0: stars+=1
		if ending=="Club":
			result_text="Lea attacca il tema. In sala, Ida canta con lei."
		else:
			result_text="Lea suona in cortile. Ai balconi battono il tempo."
		if rush<0: result_text="Bis acustico al club. Ida accende la sala." if ending=="Club" else "Bis in cortile. La sala è già chiusa."
		finish_leg()
	elif stage==2: tell("Lea  /  Cavi a bordo. In via Pavia c’è una chitarra per te.")
	elif stage==3: tell("Ida  /  Il fonico ha il proiettore. Ti aspetta in via Brioschi.")
	elif ending=="Club": tell("Lea  /  Ultimo metro. Frena al club, ti tengo la porta!")
	else: tell("Teo  /  Gira per via Balilla e frena nel cortile. Ho fatto posto.")

# Long blocks carry one or two one-shot timing windows. The seed belongs
# to the street and night, so retries are learnable and cannot farm a loop.
func ribbon_gap():
	if city.distance<1210 or lid_time>0: return INF
	var count=2 if city.distance>2800 else 1
	for slot in count:
		var key=Vector3i(city.a,city.b,leg*2+slot)
		if attempted.has(key): continue
		var variation=((city.b+night*3+slot*7+leg)%5-2)*.028
		return city.distance*((slot+1.0)/(count+1.0)+variation)-city.along
	return INF

func ribbon_action():
	if leg==1: return "Lascia il gas"
	if leg==2 and stage%2==0: return "Lascia il gas"
	return "Premi SPINTA"

func ribbons(dt,gas,brake,turbo):
	mark_flash=maxf(0,mark_flash-dt)
	var release=last_power and not (gas or turbo)
	var pulse=turbo and not last_turbo
	last_power=gas or turbo
	last_turbo=turbo
	var gap=ribbon_gap()
	if gap>153: return
	var ok=gap>=-126 and bike.v.length()>75 and not brake and (pulse if ribbon_action()=="Premi SPINTA" else release)
	if not ok and gap>=-126: return
	var slot=1 if attempted.has(Vector3i(city.a,city.b,leg*2)) else 0
	attempted[Vector3i(city.a,city.b,leg*2+slot)]=true
	if not ok:
		streak=0
		return
	streak+=1
	marks_hit[leg]+=1
	cue=0
	mark_flash=1.6
	bike.charge=minf(1,bike.charge+.35)
	bike.cooldown=0
	if leg==0:
		reel_bonus+=1
		mark_result="Fotogramma!   +1 s per il tram"
	elif leg==1:
		balance=1
		mark_result="Cassa stabile   •   Spinta +35%"
	else:
		if stage==0: margin+=2
		else: rush+=2
		mark_result="A tempo!   +2 s"

func step(dt:float,aim:Vector2,gas:bool,brake:bool,turbo:bool):
	cue=-1
	bell=false
	if leg==3 or choice_pending: return
	elapsed+=dt
	remaining-=dt
	if choice>=0 and ending=="":
		margin-=dt
		if margin<=0 and not late_warning:
			late_warning=true
			tell("Lea  /  Ho lasciato un biglietto alla fermata. C’è un piano B.")
		elif margin<25 and margin>0 and not final_warning:
			final_warning=true
			tell("Lea  /  Ultimi secondi prima che chiudano le porte!")
	var prev=bike.p
	var speed=bike.v.length()
	if tip>0:
		tip-=dt
		brake=true
		gas=false
		turbo=false
	ribbons(dt,gas,brake,turbo)
	# Arcade pace scales street motion, never the deadline or stop timer.
	flash=maxf(0,flash-dt)
	if surge and not turbo and not brake and bike.charge>=.18 and bike.charge<=.38:
		bike.charge+=.5
		combos+=1
		flash=1.1
		cue=0
	surge=turbo and not brake and bike.cooldown<=0 and bike.charge>0 and speed>=140 and city.waiting==""
	var hit=city.step(bike,dt*(2.25 if surge else 1.65),aim,gas,brake,turbo)
	if surge and not hit and bike.v.length()>135:
		bike.boost=true
		bike.charge=maxf(0,bike.charge-dt*.24)
		if bike.charge<=0: bike.cooldown=5
	else: surge=false
	var near=false
	for car in city.trams:
		if bike.p.distance_to(car.p)<430: near=true
	bell=near and not close
	close=near
	if hit:
		hits[leg]+=1
		cue=1
	lengths[leg]+=bike.p.distance_to(prev)
	if speed<24:
		if city.waiting!="" or hold>0 or sync>0: required_stops[leg]+=dt
		else: idle[leg]+=dt
	var at_stop=city.b==goal() and city.distance-city.along<115
	if leg==0:
		loose_lid(dt,gas,turbo)
		if at_stop:
			if stage==2: lid_time=-1
			reel()
	elif leg==1: porcelain(dt,at_stop,hit,speed)
	elif stage==0: handoff(dt,at_stop)
	else:
		rush-=dt
		encore(at_stop,speed)
	if leg<3: refresh()

# Local checkpoints contain simulation state only. Restore every mutable
# crossing, scooter and tram field so alternatives share the same timeline.
const SAVE_KEYS = ["night","leg","stage","left","elapsed","split","times","hits","idle","lengths",
	"balance","hold","sync","tip","rush","stars","message","remaining","close","selected",
	"broken","early","delivered","choice_pending","choice","ending","margin","result_text",
	"attempted","last_turbo","last_power","marks_hit","streak","mark_result","mark_flash","combos","surge","flash","lid_time","coast","reel_bonus","service_time","required_stops","assist_at_reel","hits_at_reel","low_warning","final_warning","late_warning"]
const BIKE_KEYS = ["p","v","nose","lean","charge","boost","cooldown","impact","wet"]
const CITY_KEYS = ["a","b","along","lateral","clock","waiting","interventions","tram_hits","crossed","last_block","committed","trams","in_stop",
	"intended_exit","input_grace","previous_tangent","approach_radius","mandatory_wait","steer_input","back_held","guided"]

func snapshot() -> Dictionary:
	var data={"schema":4,"shift":{},"bike":{},"city":{},"safe":nav.safe}
	for k in SAVE_KEYS: data.shift[k]=get(k)
	for k in BIKE_KEYS: data.bike[k]=bike.get(k)
	for k in CITY_KEYS: data.city[k]=city.get(k)
	return data.duplicate(true)

func restore(data:Dictionary) -> bool:
	if data.get("schema")!=4: return false
	var d=data.duplicate(true)
	for part in ["shift","bike","city"]:
		if not (d.get(part) is Dictionary): return false
	if not d.shift.has_all(SAVE_KEYS) or not d.bike.has_all(BIKE_KEYS) or not d.city.has_all(CITY_KEYS): return false
	if d.shift.night not in range(5) or d.shift.leg not in range(3): return false
	if d.city.a not in range(nav.links.size()) or not nav.links[d.city.a].has(d.city.b): return false
	if d.shift.stage not in range(5) or (d.shift.leg==0 and d.shift.stage>3): return false
	if d.shift.selected not in range(4): return false
	for k in SAVE_KEYS: set(k,d.shift[k])
	for k in BIKE_KEYS: bike.set(k,d.bike[k])
	city.enter(d.city.a,d.city.b)
	for k in CITY_KEYS: city.set(k,d.city[k])
	city.wet=night==1
	nav.safe=d.get("safe",false)
	cue=-1
	bell=false
	refresh()
	return true
