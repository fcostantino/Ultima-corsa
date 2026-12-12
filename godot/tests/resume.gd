extends SceneTree

const Shift = preload("res://shift.gd")
const Pilot = preload("res://tests/pilot.gd")
var pilot = Pilot.new()

func advance(s):
	var input = pilot.next(s)
	s.step(Pilot.DT,input[0],input[1],input[2],input[3])

func fail_test(message):
	push_error(message)
	quit(1)

func _initialize():
	# Round-trip through the same format as a Godot local save. No test
	# writes to the player's save. Restart into a different initial night.
	var original = Shift.new(1)
	for i in 735: advance(original)
	var original_data = original.snapshot()
	var restored = Shift.new(0)
	var invalid = original_data.duplicate(true)
	invalid.city.b = -1
	if restored.restore(invalid) or restored.restore({"schema": 0}):
		fail_test("Invalid checkpoint was accepted")
		return
	if not restored.restore(bytes_to_var(var_to_bytes(original_data))):
		fail_test("Cannot reload serialized checkpoint")
		return
	if not restored.city.wet or not restored.bike.wet or restored.night != 1:
		fail_test("Lost rain physics")
		return
	for i in 900:
		advance(original)
		advance(restored)
		if original.bike.p.distance_to(restored.bike.p) > 0.1 or original.city.b != restored.city.b:
			fail_test("Trajectory diverged after restoring")
			return
	for i in Pilot.MAX_STEPS:
		if original.choice_pending: break
		advance(original)
	if not original.choice_pending:
		fail_test("Missing fork")
		return
	var fork = original.snapshot()
	var parked = original.bike.p
	var clock = original.elapsed
	for i in 120: advance(original)
	if original.elapsed != clock or original.bike.p != parked:
		fail_test("Choice consumed the player's time")
		return
	original.choose(0)
	for i in 360: advance(original)
	if not restored.restore(bytes_to_var(var_to_bytes(fork))) or not restored.choice_pending:
		fail_test("Missing fork checkpoint")
		return
	if restored.elapsed != clock or restored.bike.p != parked or restored.choice != -1:
		fail_test("Fork save mutated during play")
		return
	restored.choose(0)
	for i in 360: advance(restored)
	if original.bike.p.distance_to(restored.bike.p) > .1 or absf(original.margin-restored.margin) > .01:
		fail_test("Same fork did not reproduce the ride")
		return
	if not restored.restore(fork):
		fail_test("Cannot repeat decision")
		return
	restored.choose(1)
	if restored.goal() == original.goal() or restored.choice != 1 or restored.elapsed != clock:
		fail_test("Second branch did not change itinerary")
		return
	print("PASS resume, rain, rejected invalid saves, replay at same time, both fork destinations")
	quit()
