extends RefCounted

const CRUISE = 204.0
const BOOST_SPEED = 362.0
var p := Vector2.ZERO
var v := Vector2.ZERO
var nose := Vector2.RIGHT
var lean := 0.0
var charge := 1.0
var boost := false
var cooldown := 0.0
var impact := 0.0
var wet := false

func step(dt:float,aim:Vector2,gas:bool,brake:bool,turbo:bool,rail:bool,cap:float=BOOST_SPEED):
	cooldown=maxf(0,cooldown-dt)
	impact=maxf(0,impact-dt*3)
	var speed=v.length()
	var delta=nose.angle_to(aim) if aim.length()>.16 else 0.0
	var peak=minf(cap,BOOST_SPEED)
	# Holding turbo also holds the throttle. A governed scooter at its limit
	# uses no boost charge, emits no boost trail and does not shake the cargo.
	var armed=turbo and not brake and charge>0 and cooldown<=0
	boost=armed and speed+.1<peak
	# High torque off the line, easing as the motor reaches cruise speed.
	var release=smoothstep(45.0,204.0,speed)
	var force=lerpf(423.0,312.0,release) if boost else lerpf(247.0,177.0,release)
	if wet: force*=.88
	var target=peak if armed else minf(cap,CRUISE)
	if brake:
		target=0
		force=430.0 if wet else 515.0
	elif not (gas or turbo):
		target=0
		force=64.0
	var next_speed=minf(cap,move_toward(speed,target,force*dt))
	if boost:
		charge=maxf(0,charge-.00118*(next_speed-speed))
		if charge<=0: cooldown=4
	elif not turbo or brake or cooldown>0:
		charge=minf(1,charge+dt*.066)
	var turn=lerpf(7.5,3.8,minf(1,speed/BOOST_SPEED))
	nose=nose.rotated(clampf(delta,-dt*turn,dt*turn)).normalized()
	lean=lerpf(lean,clampf(delta*1.7,-1,1)*minf(1,speed/140),1-exp(-9*dt))
	var grip=6.0 if rail else (8.0 if boost else 13.0)
	if wet: grip*=.72
	v=v.lerp(nose*next_speed,1-exp(-grip*dt)).limit_length(next_speed)
	if v.length_squared()>.001:
		v=v.normalized()*next_speed
	p+=v*dt

func hit(normal:Vector2):
	var hard=v.dot(normal)<-74 and impact<=0
	if v.dot(normal)<0:
		v=v.slide(normal)*(.73 if hard else 1.0)
	if hard: impact=1
	return hard
