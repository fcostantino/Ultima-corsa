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

func move_touch(id,p):
	var drag = InputEventScreenDrag.new()
	drag.index = id
	drag.position = p
	root.push_input(drag,true)

func step_controls(ticks=1):
	for i in ticks:
		g.controls()
		g.advance(Pilot.DT)

func touch_error(reason):
	push_error("Touch failure: %s. gas=%s boost=%s brake=%s aim=%s speed=%.1f" % [
		reason,g.gas,g.turbo,g.brake,g.aim,g.s.bike.v.length()])
	return false

func test_touch():
	const GAS = Vector2(854,452)
	const BOOST = Vector2(855,319)
	const UP = Vector2(105,344)
	const RIGHT = Vector2(184,418)
	var origin = g.s.bike.p
	touch(2,BOOST)
	step_controls(12)
	if not g.gas or not g.turbo or not g.s.bike.boost or g.s.bike.p.distance_to(origin)<1 or g.s.bike.charge>=1:
		return touch_error("SPINTA alone did not start the scooter")
	step_controls(48)
	var charge = g.s.bike.charge
	step_controls(12)
	if not g.gas or not g.turbo or not g.s.surge or absf(g.s.bike.v.length()-150)>.1 or g.s.bike.charge>=charge:
		return touch_error("Held SPINTA must keep the arcade pace at 30 km/h")
	for i in 145:
		if g.s.surge and g.s.bike.charge<=.35: break
		step_controls()
	touch(2,Vector2.ZERO,false)
	step_controls()
	if g.turbo or g.gas or g.s.bike.v.length()>=150:
		return touch_error("Throttle did not stop after releasing SPINTA")
	if g.s.combos!=1 or g.s.bike.charge<.75:
		return touch_error("Timed boost release did not refill charge")
	g.start()
	touch(1,UP)
	touch(2,GAS)
	step_controls(3)
	if not g.gas or g.turbo or g.aim.y>-.8:
		return touch_error("Missing simultaneous steering and gas")
	var speed = g.s.bike.v.length()
	touch(3,BOOST)
	step_controls(3)
	if not g.gas or not g.turbo or not g.s.bike.boost or g.aim.y>-.8 or g.s.bike.v.length()<=speed:
		return touch_error("Three fingers must steer, accelerate and boost simultaneously")
	touch(3,Vector2.ZERO,false)
	step_controls()
	if not g.gas or g.turbo or g.aim.y>-.8:
		return touch_error("Releasing SPINTA lost GAS or steering")
	move_touch(2,BOOST)
	step_controls()
	if not g.gas or not g.turbo or not g.s.bike.boost or g.aim.y>-.8:
		return touch_error("Dragging GAS to SPINTA interrupted steering")
	move_touch(1,RIGHT)
	step_controls()
	if not g.gas or not g.turbo or g.aim.x<.9:
		return touch_error("Dragging steering while boosting failed")
	touch(2,Vector2.ZERO,false)
	step_controls()
	if g.turbo or g.gas or g.aim.x<.9:
		return touch_error("Releasing throttle lost steering")
	touch(1,Vector2.ZERO,false)
	step_controls()
	if not g.fingers.is_empty() or g.aim!=Vector2.ZERO or g.gas or g.turbo or g.brake:
		return touch_error("Residual inputs after release")
	return true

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
	if not test_touch():
		quit(1)
		return
	print("PASS standing boost, held limiter, simultaneous gas and boost, drag, independent steering and release")
	g.pause_game()
	await process_frame
	if g.mode != "map" or not g.fingers.is_empty():
		stop_test("Pause did not clear contacts")
		return
	tap(5,Vector2(790,115))
	if g.s.city.guided:
		stop_test("Manual steering switch failed")
		return
	tap(5,Vector2(100,495))
	if not g.zoom_map:
		stop_test("Missing district overview")
		return
	tap(5,g.map_pos(g.nav.points[38]))
	if g.nav.pin!=38 or g.nav.pin not in g.nav._path_ids or g.nav.path[-1]!=g.s.target():
		stop_test("Touch waypoint did not join the itinerary")
		return
	tap(5,Vector2(232,495))
	if g.nav.pin!=-1:
		stop_test("Waypoint stuck")
		return
	print("PASS map, tap waypoint, remove and manual steering")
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
