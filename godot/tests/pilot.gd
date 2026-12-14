extends RefCounted

# Inputs only. The driver obeys crossings and uses the same motion solver as
# a player. A replay may deliberately hold the brake after the decision.
const DT = 1.0 / 60.0
const MAX_STEPS = 60 * 25 * 60

func next(s):
	var c = s.city
	var aim = c.heading
	var gap = c.distance - c.along
	if gap < 140 and s.nav.path.size() > 1:
		aim = s.nav.path[0].direction_to(s.nav.path[1])
	var stop = s.leg == 1 or (s.leg == 2 and s.stage in [0,4])
	var braking = s.bike.v.length_squared() / (820.0 if c.wet else 980.0)
	var brake = c.b == s.goal() and stop and gap < 80 + braking
	if c.blocked(c.b) != "" and gap < 90 + braking:
		brake = true
	if gap > c.distance-2 and gap < 90 and (not stop or c.b != s.goal()):
		brake = false
	return [aim, not brake, brake, false]

func drive(game, dt, boost = false):
	if game.mode != "ride": return
	var a = next(game.s)
	game.aim = a[0]
	game.gas = a[1]
	game.brake = a[2]
	game.turbo = boost and not a[2]
	game.advance(dt)

func describe(s):
	return "night=%d choice=%d act=%d stage=%d elapsed=%.2f road=%d>%d gap=%.2f wait=%s" % [
		s.night, s.choice, s.leg, s.stage, s.elapsed, s.city.a, s.city.b,
		s.city.distance - s.city.along, s.city.waiting]
