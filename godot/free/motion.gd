extends RefCounted

const NAMES=["Monopattino","Fat e-bike","Booster Spirit"]
const MAXIMUM=[250.,336.,472.]
const THRUST=[265.,186.,293.]
const BRAKING=[410.,505.,625.]
const STEER=[4.45,3.05,3.42]
const GRIP=[15.,10.5,7.4]
const TRACK=1530.
const START=Vector2(778,945)
const BOUNDS=Rect2(0,0,3780,2140)
# Footprints are in road space. Tall sprites never determine contact.
const WALLS=[
	Rect2(210,730,510,330),Rect2(830,730,288,104),Rect2(1310,752,66,66),
	Rect2(1090,1132,62,62),Rect2(1410,1095,50,68),
	Rect2(2040,680,478,480),Rect2(2820,680,580,480),
	Rect2(1070,1780,1580,360),Rect2(3040,1800,390,310),
	Rect2(330,1770,380,54),Rect2(70,700,48,48)]
const CONES=[Vector2(1990,260),Vector2(2260,410),Vector2(2530,250),Vector2(2800,400),Vector2(3070,260)]
var pos=START
var angle=0.
var velocity=Vector2.ZERO
var speed=0.
var lean=0.
var wheel=0.
var kind=0
var time=0.
var tram_x=3700.
var bump=0.
var hits=0
var steering=0.
var distance=0.
var obstacles=[]

func _init():
	for box in WALLS: obstacles.append(box.grow(24))
	for p in CONES: obstacles.append(Rect2(p-Vector2(28,28),Vector2(56,56)))

func switch_to(index):
	kind=clampi(index,0,2)
	speed=0.
	velocity=Vector2.ZERO
	lean=0.
	steering=0.

func reset():
	pos=START
	angle=0.
	switch_to(kind)
	bump=0.

func contact():
	if speed>80 and bump<=0:
		hits+=1
		bump=.38
	speed=0.
	velocity=Vector2.ZERO

func tick(dt,stick,gas,brake,turn=0.):
	time+=dt
	bump=maxf(0,bump-dt)
	var future=tram_x-176*dt
	if future< -370 and pos.distance_to(Vector2(3780,TRACK))>380: future=4180
	if not (absf(pos.y-TRACK)<68 and pos.x<tram_x and tram_x-pos.x<310):
		tram_x=future
	var ratio=speed/MAXIMUM[kind]
	var target=MAXIMUM[kind] if gas else 0.
	var force=THRUST[kind]*(1.-.4*ratio) if gas else [103.,53.,76.][kind]
	if kind==1 and gas: force*=1.+.18*sin(wheel*.24)
	if brake:
		target=0.
		force=BRAKING[kind]
	speed=move_toward(speed,target,force*dt)
	var yaw=turn
	if stick.length()>.12:
		var delta=wrapf(stick.angle()-angle,-PI,PI)
		yaw=clampf(delta*2.8,-1.,1.)
	steering=lerpf(steering,yaw,1-exp(-dt*(18.-kind*3)))
	angle=wrapf(angle+steering*STEER[kind]*(1.15-.54*ratio)*dt,-PI,PI)
	lean=lerpf(lean,steering*ratio,1-exp(-dt*9))
	velocity=velocity.lerp(Vector2.from_angle(angle)*speed,1-exp(-dt*GRIP[kind]))
	if speed<1: velocity=Vector2.ZERO
	var next=pos+velocity*dt
	if not BOUNDS.has_point(next) or Rect2(tram_x-257,TRACK-64,514,128).has_point(next):
		contact()
		return
	for wall in obstacles:
		if wall.has_point(next):
			contact()
			return
	var moved=pos.distance_to(next)
	pos=next
	wheel+=moved/[10.,24.,16.][kind]
	distance+=moved
