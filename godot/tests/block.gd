extends SceneTree
func _initialize():
	var bike = preload("res://drive.gd").new()
	var worst = 0.0
	for goal in [Vector2(1280,0),Vector2(1280,960),Vector2(0,960),Vector2.ZERO]:
		for i in 600:
			bike.step(1.0/60,bike.p.direction_to(goal),true,false,false,abs(bike.p.y)<20)
			var d = minf(minf(abs(bike.p.x),abs(bike.p.x-1280)),minf(abs(bike.p.y),abs(bike.p.y-960)))
			worst = maxf(worst,d)
			if bike.p.distance_to(goal)<56: break
		if bike.p.distance_to(goal)>56:
			quit(1)
			return
	var start = bike.p
	for i in 60: bike.step(1.0/60,Vector2.ZERO,false,true,false,false)
	print("BLOCK corner excursion ",worst," stop ",bike.p.distance_to(start)," velocity ",bike.v.length())
	quit(0 if worst<105 and bike.v.length()<1 else 1)
