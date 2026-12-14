extends SceneTree
var g
var frame=0
var node=0
var path=[Vector2(1710,945),Vector2(1710,219),Vector2(170,219),Vector2(170,540),Vector2(1750,540),Vector2(1750,1370),Vector2(3610,1370),Vector2(3600,498),Vector2(1800,498),Vector2(1770,1700),Vector2(500,1670)]
func _initialize():
	g=load("res://free/demo.tscn").instantiate()
	g.manual=true
	root.add_child(g)
func _physics_process(dt):
	if node<path.size():
		var d=path[node]-g.m.pos
		if d.length()<47 and g.m.speed<85:
			print("STOP ",node," frame ",frame," at ",g.m.pos)
			node+=1
			if node in [2,5]: g.select(1 if node==2 else 2)
		else:
			g.stick=d.normalized()
			var diff=absf(Vector2.from_angle(g.m.angle).angle_to(g.stick))
			g.brake=d.length()<g.m.speed*g.m.speed/(2*g.m.BRAKING[g.m.kind])+25 or diff>.65
			g.gas=frame>50 and not g.brake
	g.advance(dt)
	if frame in [20,210,455,650,764,875,1150,1440,1710,2036]:
		print("VIEW ",frame," ",g.m.pos," hits ",g.m.hits)
		if DisplayServer.get_name()!="headless": RenderingServer.frame_post_draw.connect(snap.bind(frame),CONNECT_ONE_SHOT)
	if frame==2142: g.sound.silence()
	if frame==2100 and node>=6: print("PASS video")
	frame+=1
	return false
func snap(i):
	var img=root.get_texture().get_image()
	img.resize(720,405)
	print("FREE",i," ",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.87)))
