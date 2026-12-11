extends RefCounted
const City = preload("res://city.gd")
var phase = 0
var key = ""
var turn = false
var anchor = Vector2.ZERO

func next(s):
	var b = s.bike
	var id = str([s.leg,s.stage,s.selected])
	if id != key:
		key = id
		phase = 0
		anchor = Vector2(round(b.p.x/1280)*1280,round(b.p.y/960)*960)
	var dest = s.target()
	var wait = s.leg==2 and s.stage==0
	if wait: dest = Vector2(6400,3766)
	if dest.y==3840: dest.y-=68
	if anchor.y==3840: anchor.y-=68
	var goal = Vector2(dest.x,anchor.y)
	if s.leg==0 and s.stage==1: phase=1
	if phase==0 and absf(goal.x-b.p.x)<(28 if s.leg==0 and s.stage==0 else 56): phase=1
	if phase==1: goal = dest
	var dist = b.p.distance_to(goal)
	var stop = phase==1 and (wait or s.leg==1 or (s.leg==2 and s.stage==4))
	var brake = stop and dist < 34+b.v.length_squared()/1000
	if s.leg==0 and s.stage==0 and absf(b.p.x-dest.x)<170: brake = b.v.length()>95
	if wait and phase==1 and dist<68: phase=2
	if phase==2:
		goal = Vector2(b.p.x+150,3766)
		if City.closest(s.elapsed,b.p.x).x>=b.p.x-110 and City.closest(s.elapsed,b.p.x).x<b.p.x+155: phase=3
		brake = true
	if phase==3:
		goal = Vector2(b.p.x+150,3766)
		brake = false
		if b.p.x>12200:
			phase=0
			anchor.y=3766
	return [b.p.direction_to(goal),not brake,brake,false]
