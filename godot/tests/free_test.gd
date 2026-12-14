extends SceneTree
const Drive=preload("res://free/motion.gd")
var g
var failed=false

func check(ok,msg):
	if not ok:
		failed=true
		push_error(msg)

func touch(i,p,pressed=true):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=p
	e.pressed=pressed
	root.push_input(e,true)

func _initialize(): call_deferred("run")

func run():
	g=load("res://free/demo.tscn").instantiate()
	g.manual=true
	root.add_child(g)
	await process_frame
	for i in 3:
		touch(0,Vector2(88+i*166,45))
		touch(0,Vector2.ZERO,false)
		check(g.m.kind==i,"Vehicle selection")
		touch(2,g.GAS)
		touch(4,g.JOY+Vector2(68,-17))
		g.controls()
		check(g.gas and g.stick.y<0,"Multitouch")
		touch(4,Vector2.ZERO,false)
		g.controls()
		check(g.gas and g.stick==Vector2.ZERO,"Independent contact")
		for n in 110: g.advance(1./60)
		check(g.m.distance>170 and g.m.speed>180,"Acceleration")
		print("DRIVE ",g.m.NAMES[i]," speed=",g.m.speed," pos=",g.m.pos)
		touch(2,Vector2.ZERO,false)
		touch(3,g.STOP)
		g.controls()
		for n in 66: g.advance(1./60)
		check(g.m.speed==0,"Brake")
		g.pause()
		check(g.fingers.is_empty(),"Pause clear")
		touch(1,Vector2(461,394))
		check(g.m.pos==Drive.START and not g.paused,"Restart")
		await process_frame
	var m=Drive.new()
	m.pos=Vector2(2250,455)
	for n in 120:m.tick(1./60,Vector2.DOWN,true,false)
	check(m.pos.y<680 and m.hits>0,"Building contact")
	m.reset()
	m.pos=Vector2(1000,1390)
	m.tram_x=1100
	for n in 30:m.tick(1./60,Vector2.DOWN,true,false)
	check(m.pos.y<1470,"Tram footprint")
	for i in 3:
		m.reset()
		m.switch_to(i)
		for n in 75:m.tick(1./60,Vector2.LEFT,false,false)
		for n in 40:m.tick(1./60,Vector2.LEFT,true,false)
		check(m.pos.x<Drive.START.x and m.pos.x>740,"Park collision")
	if not failed: print("PASS free ride, 3 rides, steering, touch, collisions, restart")
	g.sound.silence()
	await create_timer(.15).timeout
	quit(1 if failed else 0)
