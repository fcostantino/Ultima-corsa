extends SceneTree
var game
func _initialize():
	call_deferred("test")

func touch(i,x,y,on=true):
	var e=InputEventScreenTouch.new()
	e.position=Vector2(x,y)
	e.index=i
	e.pressed=on
	game._input(e)

func step(n:int):
	for i in n:game._physics_process(1./60)

func test():
	root.size=Vector2i(1280,720)
	game=load("res://milano/milano.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.save_records=false
	game.records.clear()
	for mat in [game.matte,game.glow]:
		assert(mat.shader.get_shader_uniform_list().size()>0)
	for key in ["atlas","facades","granite","street","trolley","foliage","skyline"]:
		var tex=game.matte.get_shader_parameter(key)
		assert(tex is Texture2D and tex.get_width()>512)
	assert(game.window_light.is_inside_tree())
	var a=game.district.get_child(0).get_child(0).mesh.surface_get_arrays(0)
	assert(a[Mesh.ARRAY_VERTEX].size()>0 and a[Mesh.ARRAY_COLOR].size()==a[Mesh.ARRAY_VERTEX].size())
	await process_frame
	await process_frame
	print("HUD ",game.pad.size, " ",game.pad.zones)
	assert(game.mode=="menu" and absf(game.road.length-682.36)<.1)
	assert(game.pad.zones.has("map"))
	touch(0,511,597)
	assert(game.mode=="map")
	await process_frame
	touch(0,786,502)
	assert(game.mode=="count")
	step(175)
	await process_frame
	touch(1,1120,592)
	step(67)
	assert(game.speed>6)
	touch(2,180,621)
	var e=InputEventScreenDrag.new()
	e.position=Vector2(279,621)
	e.index=2
	game._input(e)
	step(18)
	assert(game.offset>.5)
	touch(2,279,621,false)
	touch(1,1120,592,false)
	touch(1,1155,447)
	step(6)
	assert(game.held("boost") and game.turbo<62.)
	touch(1,1155,447,false)
	touch(1,989,618)
	step(4)
	assert(game.held("brake") and game.matte.get_shader_parameter("braking")>0.)
	touch(1,989,618,false)
	await process_frame
	touch(3,1101,50)
	assert(game.high)
	print("MILANO_HUD_OK")
	game.action("pause")
	var prev=game.distance_run
	step(20)
	assert(game.distance_run==prev)
	game.action("pause")
	game.action("home")
	assert(game.pad.fingers.is_empty() and game.speed==0)
	for id in 3:
		game.select_race(id)
		game.action("start")
		step(170)
		game.pad.fingers[0]="brake"
		step(4400)
		assert(game.mode=="over" and not game.win)
		game.action("start")
		step(170)
		game.pad.fingers[0]="gas"
		game.pad.fingers[1]="boost"
		for k in 5400:
			var x=0.
			if id==2:
				x=1.6
				for o in game.objects:
					if o.kind=="barrier" and absf(o.s-game.distance_run)<10:x=.15
			else:
				for o in game.objects:
					if o.kind=="prize" and o.s>game.distance_run-.1:
						x=o.x
						break
			game.pad.analog=clampf((x-game.offset)*2,-1,1)
			step(1)
			if game.mode=="over":break
		print("RACE ",id," ",game.result," ",game.clock," ",game.score," ",game.hits)
		assert(game.win and game.mode=="over")
		assert(game.vehicle.transform.is_finite())
		assert(game.camera.transform.is_finite())
		await process_frame
	game.select_race(2)
	game.action("start")
	step(170)
	game.pad.fingers[0]="gas"
	game.pad.analog=-.5
	step(2800)
	assert(game.hits==2 and not game.win)
	game.select_race(0)
	game.simple=true
	game.action("start")
	game.pad.fingers[0]="gas"
	step(260)
	assert(game.speed>1 and game.distance_run>0)
	game.free()
	print("MILANO_OK")
	quit()
