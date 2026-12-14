extends SceneTree

const Shift = preload("res://shift.gd")
const Pilot = preload("res://tests/pilot.gd")
var pilot = Pilot.new()
var failures = 0
var endings = {}

func fail_at(s, reason):
	failures += 1
	push_error(reason + " " + pilot.describe(s))

func play(night, choice, delay = 0):
	var s = Shift.new(night)
	var forks = 0
	var turns = 0
	var goals = []
	var wait_ticks = 0
	for tick in Pilot.MAX_STEPS:
		if s.choice_pending:
			forks += 1
			s.choose(choice)
			if s.choice != choice or s.choice_pending or forks > 1:
				fail_at(s, "Choice not accepted exactly once")
				return
			wait_ticks = delay * 60
		if goals.is_empty() or goals[-1] != s.goal():
			goals.append(s.goal())
		var a = pilot.next(s)
		if wait_ticks > 0:
			wait_ticks -= 1
			a = [Vector2.ZERO, false, true, false]
		var last_a = s.city.a
		var last_b = s.city.b
		var old_dir = s.city.heading
		s.step(Pilot.DT, a[0], a[1], a[2], a[3])
		if last_a != s.city.a:
			if s.city.a != last_b or not s.nav.links[s.city.a].has(s.city.b):
				fail_at(s, "Discontinuous street or forbidden turn")
				return
			if old_dir.dot(s.city.heading) < 0.8: turns += 1
		if s.bike.v.length() > s.city.limit * 5 + 0.1:
			fail_at(s, "Exceeded street limit")
			return
		if tick % 3600 == 0 and tick > 0:
			print("TIME ",pilot.describe(s))
		if s.leg == 3: break
	print("TURN ",pilot.describe(s)," turns=",turns," goals=",goals,
		" times=",s.times," stars=",s.stars," margin=",s.margin," ending=",s.ending)
	if s.night != night or s.leg != 3 or forks != 1 or turns < 2:
		fail_at(s,"Incomplete itinerary")
		return
	if s.delivered != 3 or s.sync < 2 or s.times.size() != 3 or s.result_text.is_empty():
		fail_at(s,"Missing story outcome")
		return
	if (780 if choice == 0 else 1024) not in goals:
		fail_at(s,"Wrong bar")
		return
	if s.ending != ("Club" if s.margin >= 0 else "Cortile"):
		fail_at(s,"Ending inconsistent with departure")
		return
	endings[s.ending] = true

func _initialize():
	for night in 5:
		for choice in 2:
			play(night, choice)
			if failures: break
		if failures: break
	if not failures and not endings.has("Cortile"):
		# Deliberately miss the tram using the brake. Never edit the timer.
		play(0, 0, 220)
	if not failures and endings.size() != 2:
		push_error("Expected at least one reachable club and one courtyard concert")
		failures += 1
	if not failures: print("PASS 10 shifts, 5 nights, 2 routes, both endings")
	quit(1 if failures else 0)
