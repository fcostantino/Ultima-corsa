extends SceneTree
const City=preload("res://city.gd")
const Drive=preload("res://drive.gd")
var failed=false
func verify(valid,message):
	if not valid:
		failed=true
		push_error(message)

func _initialize():
	for n in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var hit=City.sweep(n*300,-n*300)
		verify(not hit.is_empty() and hit[1]==n and hit[0].dot(n)>City.HALF.dot(n.abs()),"Coach penetration "+str(n))
	verify(City.sweep(Vector2(-300,60),Vector2(300,60)).is_empty(),"False parallel collision")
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
