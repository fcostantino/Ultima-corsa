extends RefCounted
const Route = preload("res://route.gd")
const Map = preload("res://ticinese.gd")
const HALF = Vector2(142,43) # half coach plus scooter radius
const STOP = 926
const LINE = [925,926,867,868,51,514,515,516,40,673,674,675,424,269]
var nav = Route.new()
var a = 925
var b = 926
var along = 0.0
var lateral = 0.0

var trams = []
var track = Curve2D.new()
var platform = 0.0
var limit = 30
var waiting = ""

var interventions = 0
var tram_hits = 0

var crossed = 0
var last_block = -1
var side = 0.0
var heading = Vector2.RIGHT
var lane = Vector2.DOWN
var distance = 0.0
var street = ""
var clock = 0.0
var in_stop = false
var committed = -1
var wet = false
var intended_exit = -1
var input_grace = 0.0
var previous_tangent = Vector2.RIGHT
var approach_radius = 0.0
var mandatory_wait = 0.0
var guided = true
var steer_input = 0.0
var back_held = 0.0

func _init():
	for i in LINE.size():
		var n=LINE[i]
		var d=nav.points[LINE[maxi(0,i-1)]].direction_to(nav.points[LINE[mini(LINE.size()-1,i+1)]])
		track.add_point(nav.points[n]-d.orthogonal()*26)
		if n==STOP: platform=track.get_baked_length()
	for offset in [630,4220,7970]:
		trams.append({"s":float(offset),"rest":0.0,"p":track.sample_baked(offset),"dir":Vector2.RIGHT,"old":track.sample_baked(offset)})
	enter(a,b)
	lateral=side

func enter(u,v):
	previous_tangent=heading
	back_held=0.0
	intended_exit=-1
	input_grace=0.0
	a=u
	b=v
	heading=nav.points[a].direction_to(nav.points[b])
	lane=-heading.orthogonal()
	distance=nav.points[a].distance_to(nav.points[b])
	var edge=nav.links[a][b]
	street=Map.NAMES[edge[2]]
	limit=edge[4]
	side=90 if street=="Corso San Gottardo" else (0 if edge[3] else (37 if edge[5] else 25))
	along=0.0
	last_block=-1
	committed=-1

func center():
	return nav.points[a]+heading*along

func spawn(bike):
	bike.p=center()+lane*lateral
	bike.nose=heading

static func officer(n):
	return n in [926,515,48,936,832] or n%13==0

static func crossing(n):
	return Map.NODES[n][2]!=0 or n in [926,515,48,936,832]

func phase(n):
	return fposmod(clock+n*1.71,14.0)

func pedestrian(n):
	return committed!=n and crossing(n) and phase(n)>=1 and phase(n)<6

func blocked(n):
	if committed==n or not crossing(n): return ""
	if officer(n) and phase(n)<6.4: return "ALT  •  Polizia locale"
	if pedestrian(n) or phase(n)<1: return "Precedenza ai pedoni"
	if Map.NODES[n][2]==2 and phase(n)<7: return "Semaforo rosso"
	return ""

# Relative swept rectangle in the frame of the moving coach. A stopped
# scooter cannot jump from one side of a carriage to the other.
static func sweep(old:Vector2,now:Vector2):
	var motion=now-old
	var first=0.0
	var last_t=1.0
	var normal=Vector2.ZERO
	for axis in 2:
		if absf(motion[axis])<.00001:
			if absf(old[axis])>=HALF[axis]: return []
			continue
		var t1=(-HALF[axis]-old[axis])/motion[axis]
		var t2=(HALF[axis]-old[axis])/motion[axis]
		if minf(t1,t2)>=first:
			first=minf(t1,t2)
			normal=Vector2.ZERO
			normal[axis]=-signf(motion[axis])
		last_t=minf(last_t,maxf(t1,t2))
		if first>last_t: return []
	if normal==Vector2.ZERO:
		if absf(old.x)>=HALF.x or absf(old.y)>=HALF.y: return []
		var gap=HALF-old.abs()
		var k=0 if gap.x<gap.y else 1
		normal[k]=1 if old[k]>=0 else -1
	var fixed=now
	var axis=0 if normal.x else 1
	fixed[axis]=normal[axis]*(HALF[axis]+.6)
	return [fixed,normal]

func run_trams(dt,bike):
	in_stop=false
	for car in trams:
		car.old=car.p
		var local=(bike.p-car.p).rotated(-car.dir.angle())
		if car.rest>0:
			car.rest-=dt
			in_stop=true
		elif not (local.x>HALF.x-1 and local.x<HALF.x+28 and absf(local.y)<HALF.y+3):
			var before=car.s
			car.s+=dt*124
			if before<platform and car.s>=platform:
				car.s=platform
				car.rest=9.0
				in_stop=true
			if car.s>track.get_baked_length():
				if bike.p.distance_to(track.get_point_position(0))<210:
					car.s=track.get_baked_length()
				else:
					car.s=0.0
					car.old=track.get_point_position(0)
			car.p=track.sample_baked(car.s)
		car.dir=track.sample_baked(maxf(0,car.s-32)).direction_to(track.sample_baked(car.s+32))

func collide(old,pos):
	for car in trams:
		if Geometry2D.get_closest_point_to_segment(Vector2.ZERO,old-car.old,pos-car.p).length_squared()>26000: continue
		var rot=car.dir.angle()
		var result=sweep((old-car.old).rotated(-rot),(pos-car.p).rotated(-rot))
		if not result.is_empty(): return [car.p+result[0].rotated(rot),result[1].rotated(rot)]
	return []

# Only legal outgoing edges compete for the stick. A short hold keeps the
# chosen side street selected if the thumb lifts just before the junction.
func _select_exit(aim,remain,dt):
	var exits=nav.links[b]
	var guided_exit=nav.via.get(b,-1)
	input_grace=maxf(0,input_grace-dt)
	var has_stick=aim.length_squared()>.0256
	var pulling_back=has_stick and aim.dot(heading)<-.93
	back_held=back_held+dt if pulling_back else 0.0
	if not has_stick:
		if input_grace>0 and intended_exit>=0: return intended_exit
		if guided and guided_exit>=0: return guided_exit
		return nav.choose(a,b,Vector2.ZERO)
	# A held heading into a bend should not select a reverse link. At a
	# fork a deliberate pull-back or a signed U-turn still remains possible.
	var pick=nav.choose(a,b,aim)
	if pick==a and exits.size()>1:
		if not pulling_back or (guided_exit!=a and back_held<.32):
			pick=nav.choose(a,b,heading)
	# Small thumb jitter near a fork must not alternate between branches.
	# Always accept a deliberate, exact heading, including the replay pilot.
	if remain<=Route.PREVIEW:
		if input_grace>0 and intended_exit>=0 and intended_exit!=pick and intended_exit!=a:
			var prior=aim.dot(nav.points[b].direction_to(nav.points[intended_exit]))
			var candidate=aim.dot(nav.points[b].direction_to(nav.points[pick]))
			if candidate<.997 and candidate-prior<.085: pick=intended_exit
		intended_exit=pick
		input_grace=.38
	return pick

func step(bike,dt,aim,gas,brake,turbo):
	clock+=dt
	bike.wet=wet
	run_trams(dt,bike)
	waiting=""
	var old=bike.p
	var rail=street=="Corso San Gottardo"
	var remain=distance-along
	# A small neutral band and a low-pass filter isolate lane placement
	# from thumb wobble. Ease the offset out as the rider commits to a turn.
	var raw=aim.dot(lane) if aim.dot(heading)>.38 else 0.0
	var steer=signf(raw)*maxf(0,absf(raw)-.08)/.92
	steer_input=lerpf(steer_input,steer,1.0-exp(-dt*(9.0 if wet else 13.0)))
	var room=smoothstep(65.0,170.0,remain)
	var wanted=side if rail else side*minf(1,remain/180)
	wanted=clampf(wanted+steer_input*room*(82 if rail else 38),-47,99 if rail else 51)
	var dir=(heading+lane*clampf((wanted-lateral)/64,-.75,.75)).normalized()
	var stop=blocked(b)
	var stop_line=maxf(2,distance-75)
	if along>stop_line+.1 and stop=="": committed=b
	var approaching=stop!="" and along<=stop_line+.1
	var braking_divisor=820.0 if wet else 980.0
	var auto_brake=approaching and stop_line-along<=bike.v.length_squared()/braking_divisor+10
	if approaching and bike.v.length()<24 and stop_line-along<32:
		mandatory_wait+=dt
	if auto_brake:
		waiting=stop
		if last_block!=b and bike.v.length()>85 and not brake and (gas or turbo):
			interventions+=1
			last_block=b
	# Anticipate lower speed limits and tight bends on the following street.
	var next=_select_exit(aim,remain,dt)
	var cap=float(limit)*5
	if next>=0:
		var out=nav.points[b].direction_to(nav.points[next])
		var corner=clampf(heading.dot(out),0,1)
		var exit_speed=minf(nav.links[b][next][4]*5,(58 if wet else 70)+corner*180)
		cap=minf(cap,sqrt(exit_speed*exit_speed+(610 if wet else 720)*maxf(0,remain-8)))
		# Start the lean before reaching the intersection. Blend incoming and
		# outgoing tangents across both sides of the vertex, even on a U-turn.
		var radius=minf(76.0,distance*.45)
		if remain<radius and not approaching:
			dir=dir.rotated(heading.angle_to(out)*.5*(1.0-smoothstep(0.0,radius,remain)))
		elif along<approach_radius:
			dir=dir.rotated(-previous_tangent.angle_to(heading)*.5*(1.0-smoothstep(0.0,approach_radius,along)))
	bike.step(dt,dir,gas and not auto_brake,brake or auto_brake,turbo and not auto_brake,rail,cap)
	var moved=maxf((bike.p-old).dot(heading),bike.v.length()*dt*.43)
	var adjust=lerpf(lateral,wanted,1-exp(-dt*(6.5 if wet else 9.0)))
	lateral=move_toward(lateral,adjust,bike.v.length()*dt*.67)
	along+=maxf(0,moved)
	if approaching and along>=stop_line:
		along=stop_line
		bike.v=Vector2.ZERO
		waiting=stop
	# Keep the world position continuous across links with different widths
	# and tangents. Sweep the actual movement, including lateral corrections.
	var target=center()+lane*lateral
	bike.p=old.move_toward(target,bike.v.length()*dt*1.12)
	var impact=collide(old,bike.p)
	if not impact.is_empty():
		bike.p=impact[0]
		along=clampf((bike.p-nav.points[a]).dot(heading),0,distance)
		lateral=(bike.p-center()).dot(lane)
		var hard=bike.impact<=0
		bike.v=Vector2.ZERO
		waiting="Tram 3  •  lascia spazio"
		if hard:
			bike.impact=1
			tram_hits+=1
		return hard
	if along>=distance and next>=0:
		var incoming=heading
		var future=nav.points[b].direction_to(nav.points[next])
		if incoming.dot(future)<.8:
			for car in trams:
				if car.p.distance_to(nav.points[b])<190:
					along=distance-1
					bike.v=Vector2.ZERO
					waiting="Dai precedenza al tram"
					return false
		if crossing(b): crossed+=1
		var prev=bike.p
		enter(b,next)
		approach_radius=minf(76.0,distance*.45)
		lateral=clampf((prev-center()).dot(lane),-105,105)
		# Keep velocity, heading and lean continuous. Do not snap to the new
		# lane or jump across a tram on a change of segment.
		bike.v=bike.v.limit_length(limit*5)
	return false
