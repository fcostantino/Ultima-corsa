extends RefCounted

const CRUISE = 232.0
var p := Vector2.ZERO
var v := Vector2.ZERO
var nose := Vector2.RIGHT
var lean := 0.0
var charge := 1.0
var boost := false
var cooldown := 0.0
var impact := 0.0

func step(dt: float, aim: Vector2, gas: bool, brake: bool, turbo: bool, rail: bool, cap:float=362.0):
	cooldown = maxf(0, cooldown-dt)
	impact = maxf(0, impact-dt*3)
	var speed = v.length()
	var delta = nose.angle_to(aim) if aim.length() > .16 else 0.0
	boost = turbo and not brake and charge > 0 and cooldown <= 0
	charge = clampf(charge + dt*(-.32 if boost else .066), 0, 1)
	if charge == 0:
		cooldown = 4
	var turn = lerpf(6.8, 2.9, minf(1,speed/362))
	nose = nose.rotated(clampf(delta,-dt*turn,dt*turn)).normalized()
	lean = lerpf(lean,clampf(delta*1.7,-1,1)*minf(1,speed/140),1-exp(-9*dt))
	var limit = minf(cap,362.0 if boost else 204.0)
	var target = limit if (gas or boost) and not brake else 0.0
	var force = 515 if brake else (64 if target == 0 else (276 if boost else 164))
	speed = minf(cap,move_toward(speed,target,force*dt))
	var grip = 6 if rail else (8 if boost else 13)
	v = v.lerp(nose*speed,1-exp(-grip*dt)).limit_length(speed)
	if v.length_squared() > .001:
		v = v.normalized()*speed
	p += v*dt

func hit(normal: Vector2):
	var hard = v.dot(normal) < -74 and impact <= 0
	if v.dot(normal) < 0:
		v = v.slide(normal)*(.73 if hard else 1.0)
	if hard:
		impact = 1
	return hard
