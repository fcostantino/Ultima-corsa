extends SceneTree

func _initialize():
	call_deferred("run")

func touch(id,p,down=true):
	var e = InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	root.push_input(e,true)

func run():
	var g = load("res://main.tscn").instantiate()
	g.manual=true
	root.add_child(g)
	await process_frame
	touch(0,Vector2(210,410))
	touch(0,Vector2.ZERO,false)
	touch(1,Vector2(105,344))
	touch(2,Vector2(854,452))
	g.controls()
	if not g.gas or g.aim.y>-.8:
		quit(1)
		return
	var drag = InputEventScreenDrag.new()
	drag.index=2
	drag.position=Vector2(855,319)
	root.push_input(drag,true)
	g.controls()
	g.advance(.016)
	if not g.s.bike.boost or g.aim.y>-.8:
		quit(1)
		return
	touch(2,Vector2.ZERO,false)
	g.controls()
	if g.turbo or g.aim.y>-.8:
		quit(1)
		return
	touch(1,Vector2.ZERO,false)
	g.pause_game()
	await process_frame
	touch(4,Vector2(490,500))
	if not g.nav.safe or g.nav.path.size()<2:
		quit(1)
		return
	touch(4,Vector2(490,500),false)
	g.pause_game()
	g.start()
	var pilot = preload("res://tests/pilot.gd").new()
	for i in 66000:
		if i%60==0:
			g.navigate()
			if g.nav.path.is_empty() or g.nav.path[-1]!=g.arrival:
				push_error("Route interrupted at "+str(g.s.bike.p))
				quit(1)
				return
		var a = pilot.next(g.s)
		g.aim=a[0]
		g.gas=a[1]
		g.brake=a[2]
		g.turbo=a[3]
		g.advance(1.0/60)
		if g.mode=="end": break
	print("TURN ",g.s.times," stars ",g.s.stars," sync ",g.s.sync)
	if g.mode!="end" or g.s.delivered!=4 or g.s.sync<2:
		quit(1)
		return
	await process_frame
	touch(3,Vector2(210,430))
	if g.mode!="ride" or g.s.elapsed>0 or g.s.leg!=0 or not g.fingers.is_empty():
		quit(1)
		return
	print("PASS route, launch, dual touch, drag, release, pause, missions and restart")
	for voice in g.audio.get_children(): voice.stop()
	await create_timer(.35).timeout
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	quit(0)
