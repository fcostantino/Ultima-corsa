extends SceneTree

func _initialize():
	var s = preload("res://shift.gd").new()
	var pilot = preload("res://tests/pilot.gd").new()
	for i in 100000:
		var a = pilot.next(s)
		s.step(1.0/60,a[0],a[1],a[2],a[3])
		if i%3600==0: print("TIME ",i/60," ",s.leg," ",s.stage," ",s.bike.p," to ",s.target()," sync ",s.sync," road ",s.city.a," -> ",s.city.b," gap ",s.city.distance-s.city.along," ",s.city.waiting)
		if s.leg==3: break
	print("TURN ",s.times," ",s.hits," ",s.stars," ",s.elapsed," interventions ",s.city.interventions)
	quit(0 if s.leg==3 else 1)
