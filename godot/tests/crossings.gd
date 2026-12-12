extends SceneTree
func _initialize():
	var city=preload("res://city.gd").new()
	var view=preload("res://district.gd").new()
	var bike=preload("res://drive.gd").new()
	bike.p=Vector2(-1e5,-1e5)
	view.index_city(city.nav)
	var prev={}
	var collisions=0
	var jumps=0
	var walks=0
	for tick in 2400:
		city.clock+=.05
		city.run_trams(.05,bike)
		for n in city.LINE:
			if not city.crossing(n): continue
			var p=city.nav.points[n]
			var f=view.walker_fraction(city,n,p)
			if absf(f-prev.get(n,f))>.011: jumps+=1
			prev[n]=f
			if f==0 or f==1: continue
			walks+=1
			var feet=p+view.crosswalk_axes[n][0].orthogonal()*lerpf(-132,132,f)
			for car in city.trams:
				var pos=(feet-car.p).rotated(-car.dir.angle()).abs()
				if pos.x<133 and pos.y<34:
					collisions+=1
					if collisions<4: print("Collision ",n," ",tick)
	print("2 min: jumps=",jumps," collisions=",collisions," moving samples=",walks," axes=",view.crosswalk_axes.size())
	view.free()
	quit(1 if jumps+collisions>0 else 0)
