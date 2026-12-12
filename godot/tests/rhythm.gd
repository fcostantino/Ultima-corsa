extends SceneTree

func _initialize():
	var s=preload("res://shift.gd").new(2)
	var pilot=preload("res://tests/pilot.gd").new()
	var reversals=0
	for tick in 36000:
		if s.choice_pending: s.choose(0)
		var a=pilot.next(s)
		var prev=s.city.a
		var ready=s.ribbon_gap()<=100
		var push=s.ribbon_action()=="Premi SPINTA"
		s.step(pilot.DT,Vector2.ZERO,a[1] and s.lid_time<=0 and (not ready or push),a[2],ready and push)
		if s.city.b==prev: reversals+=1
		if s.leg==3:break
	print("RHYTHM marks=",s.marks_hit," reversals=",reversals," sec=",s.elapsed," ending=",s.ending)
	if s.leg!=3 or s.marks_hit.min()<1 or reversals>1:
		push_error("Missing timing challenge or repeated reversal")
		quit(1)
		return
	quit()
