extends SceneTree

func _initialize():
	var replay=preload("res://shift.gd").new()
	var test_driver=preload("res://tests/pilot.gd").new()
	for i in 66000:
		var controls=test_driver.next(replay)
		if replay.leg==0 and replay.elapsed>18.9 and replay.elapsed<23.3 and replay.city.tram_hits==0:
			controls[0]=(replay.city.heading-replay.city.lane*.94).normalized()
		replay.step(1.0/60,controls[0],controls[1],controls[2],replay.elapsed>1 and replay.elapsed<3.8)
		if replay.cue==1: print("COACH_CONTACT ",replay.elapsed," ",replay.bike.v.length())
		if replay.leg==3: break
	print("RECOVERY ",replay.city.tram_hits," ",replay.leg," ",replay.elapsed)
	if replay.city.tram_hits<1 or replay.leg!=3:
		quit(1)
		return
	var s = preload("res://shift.gd").new()
	var pilot = preload("res://tests/pilot.gd").new()
	for i in 100000:
		var a = pilot.next(s)
		s.step(1.0/60,a[0],a[1],a[2],a[3])
		if i%3600==0: print("TIME ",i/60," ",s.leg," ",s.stage," ",s.bike.p," to ",s.target()," sync ",s.sync," road ",s.city.a," -> ",s.city.b," gap ",s.city.distance-s.city.along," ",s.city.waiting)
		if s.leg==3: break
	print("TURN ",s.times," ",s.hits," ",s.stars," ",s.elapsed," interventions ",s.city.interventions)
	quit(0 if s.leg==3 else 1)
