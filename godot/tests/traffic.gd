extends SceneTree
const City=preload("res://city.gd")
const Drive=preload("res://drive.gd")
var failed=false
func verify(valid,message):
	if not valid:
		failed=true
		push_error(message)

func _initialize():
	var limit_test = Drive.new()
	limit_test.v = Vector2(150,0)
	limit_test.step(1.0/60,Vector2.RIGHT,true,false,true,false,150)
	verify(not limit_test.boost and is_equal_approx(limit_test.charge,1.0),"Wasteful turbo at 30 km/h")
	var way = City.new()
	way.b = 744
	way.nav.refresh(744,48)
	var metres = way.nav.meters_between(744,48)
	verify(absf(metres - 1230) < 2, "Expected road distance, not straight line")
	var alternative = way.nav.has_alternative(way)
	print("GUIDANCE 744->48 ",metres,"m alternative=",alternative)
	if alternative:
		var short_path = way.nav.path.duplicate()
		way.nav.safe = true
		way.nav.refresh(744,48)
		verify(way.nav.path != short_path and way.nav.path[-1] == way.nav.points[48], "Phantom alternative")
	for n in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var hit=City.sweep(n*300,-n*300)
		verify(not hit.is_empty() and hit[1]==n and hit[0].dot(n)>City.HALF.dot(n.abs()),"Coach penetration "+str(n))
	verify(City.sweep(Vector2(-300,60),Vector2(300,60)).is_empty(),"False parallel collision")
	var test=City.new()
	var scooter=Drive.new()
	test.spawn(scooter)
	# A stopped tram partly across our lane, approached at full throttle.
	var parked=test.trams[0]
	parked.s=220
	parked.rest=12.0
	parked.p=test.track.sample_baked(220)
	parked.old=parked.p
	parked.dir=test.heading
	var toward=(test.heading-test.lane*.95).normalized()
	for k in 235:
		test.step(scooter,1.0/60,toward,true,false,true)
		var loc=(scooter.p-parked.p).rotated(-parked.dir.angle()).abs()
		verify(loc.x>=City.HALF.x-.01 or loc.y>=City.HALF.y-.01,"Sustained contact penetrated coach")
	verify(test.tram_hits>0,"Contact scenario did not reach tram")
	var c=City.new()
	var b=Drive.new()
	c.spawn(b)
	var tram=c.trams[0]
	tram.dir=c.heading
	for n in [c.heading,-c.heading,c.lane,-c.lane]:
		tram.old=tram.p-c.heading*3
		var hit=c.collide(tram.old+n*180,tram.p-n*180)
		verify(not hit.is_empty() and hit[1].dot(n)>.99,"Moving tram collision")
	c.clock=wrapf(1.2-926*1.71,0,14)
	c.along=c.distance-135
	b.p=c.center()+c.lane*c.lateral
	b.v=c.heading*150
	for i in 100:
		c.step(b,1.0/60,c.heading,true,false,true)
		verify(b.v.length()<=150.01,"30 km/h cap")
	verify(c.pedestrian(926) and c.b==926 and c.distance-c.along>=74 and b.v.length()<1 and c.interventions==1,"Failed to yield")
	verify(not c.nav.links[49].has(48),"Wrong way on Lagrange")
	for i in 500: c.step(b,1.0/60,c.heading,true,false,false)
	verify(c.b!=926,"Failed to resume")
	print("TRAFFIC coach sides, relative sweep, limiter, pedestrians, officer, one-way and restart ",not failed)
	quit(1 if failed else 0)
