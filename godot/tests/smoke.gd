extends SceneTree

const Pilot = preload("res://tests/pilot.gd")
var pilot = Pilot.new()
var g

func _initialize():
	call_deferred("run")

func touch(id,p,down=true):
	var e = InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = down
	root.push_input(e,true)

func tap(id,p):
	touch(id,p)
	touch(id,p,false)

func drive_to(mode):
	for tick in Pilot.MAX_STEPS:
		if g.mode == mode: return true
		if g.mode != "ride": break
		if tick%60 == 0:
			g.navigate()
			if g.nav.path.is_empty() or g.nav.path[-1] != g.arrival:
				push_error("Route interrupted at " + pilot.describe(g.s))
				return false
		pilot.drive(g,Pilot.DT)
	push_error("Expected %s. Got %s at %s" % [mode, g.mode, pilot.describe(g.s)])
	return false

func stop_test(reason):
	push_error(reason)
	quit(1)

func run():
	g = load("res://main.tscn").instantiate()
	g.manual = true
	root.add_child(g)
	await process_frame
	tap(0,Vector2(210,410))
	if g.mode != "ride":
		stop_test("Menu tap did not start game")
		return
	touch(1,Vector2(105,344))
	touch(2,Vector2(854,452))
	g.controls()
	if not g.gas or g.aim.y > -.8:
		stop_test("Missing simultaneous steering and gas")
		return
	var drag = InputEventScreenDrag.new()
	drag.index = 2
	drag.position = Vector2(855,319)
	root.push_input(drag,true)
	g.controls()
	g.advance(Pilot.DT)
	if not g.s.bike.boost or g.aim.y > -.8:
		stop_test("Gas to turbo drag interrupted steering")
		return
	touch(2,Vector2.ZERO,false)
	g.controls()
	if g.turbo or g.aim.y > -.8:
		stop_test("Independent finger release failed")
		return
	touch(1,Vector2.ZERO,false)
	g.pause_game()
	await process_frame
	if g.mode != "map" or not g.fingers.is_empty():
		stop_test("Pause did not clear contacts")
		return
	if g.nav.has_alternative(g.s.city):
		tap(4,Vector2(490,500))
		if not g.nav.safe or g.nav.path.size() < 2:
			stop_test("Alternate route tap failed")
			return
	g.pause_game()
	g.start()
	if not drive_to("choice"):
		quit(1)
		return
	var fork_time = g.s.elapsed
	var fork_pos = g.s.bike.p
	await process_frame
	for i in 2:
		if i == 1:
			g.retry_fork()
			await process_frame
			if g.mode != "choice" or not g.s.choice_pending or absf(fork_time-g.s.elapsed)>.1 or fork_pos.distance_to(g.s.bike.p)>1:
				stop_test("Retry failed to restore time and position at fork")
				return
		g.choose(i)
		if not drive_to("end"):
			quit(1)
			return
		print("TURN ",g.s.times," stars ",g.s.stars," choice ",g.s.choice," ending ",g.s.ending)
		if g.s.choice != i or g.s.delivered != 3 or g.s.sync < 2 or g.s.ending.is_empty():
			stop_test("Incomplete story at concert")
			return
		await process_frame
	tap(3,Vector2(210,430))
	if g.mode != "ride" or g.s.elapsed > 0 or g.s.leg != 0 or not g.fingers.is_empty() or g.s.choice != -1:
		stop_test("New shift failed to reset inputs, choice or clock")
		return
	print("PASS route, launch, dual touch, drag, release, pause, choice, checkpoint, missions and restart")
	for voice in g.audio.get_children():
		if voice is AudioStreamPlayer: voice.stop()
	await create_timer(.35).timeout
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	quit(0)
