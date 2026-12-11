extends SceneTree
var game
var frame = 0
var pilot = preload("res://tests/pilot.gd").new()

func _initialize():
	game = load("res://main.tscn").instantiate()
	game.manual = true
	root.add_child(game)

# Cut out long straights by driving through them between takes. No state edits.
func drive(dt):
	if game.mode!="ride": return
	var a = pilot.next(game.s)
	game.aim=a[0]
	game.gas=a[1]
	game.brake=a[2]
	game.turbo=game.s.elapsed>1 and game.s.elapsed<3.8
	game.advance(dt)

func _physics_process(dt):
	if frame==84: game.start()
	if frame in [468,906,1284,1710]:
		for i in 66000:
			var s = game.s
			if game.mode!="ride": break
			if frame==468 and s.city.distance-s.city.along<575: break
			if frame==906 and s.leg==1 and s.city.b==s.goal() and s.city.distance-s.city.along<620: break
			if frame==1284 and s.leg==2 and s.sync>0: break
			if frame==1710 and s.leg==2 and s.stage==4 and s.city.b==s.goal() and s.city.distance-s.city.along<640: break
			drive(dt)
		print("TAKE ",frame," ",game.s.elapsed," ",game.s.leg," ",game.s.stage," ",game.s.bike.p)
	drive(dt)
	if frame in [24,212,700,1064,1430,2036]:
		RenderingServer.frame_post_draw.connect(snap.bind(frame),CONNECT_ONE_SHOT)
	if frame==2110:
		for voice in game.audio.get_children(): voice.stop()
	frame+=1
	return false

func snap(index):
	var img = root.get_texture().get_image()
	img.resize(640,360)
	print("STILL",index," ",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.83)))
