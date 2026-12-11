extends SceneTree
var game
var frame = 0
var pilot = preload("res://tests/pilot.gd").new()

func _initialize():
	game = load("res://main.tscn").instantiate()
	game.manual = true
	root.add_child(game)

func _physics_process(dt):
	if frame==48: game.start()
	if frame>=48:
		var a = pilot.next(game.s)
		game.aim=a[0]
		game.gas=a[1]
		game.brake=a[2]
		game.turbo=frame>93 and frame<264
		game.advance(dt)
	if frame in [24,212,700,1430]:
		RenderingServer.frame_post_draw.connect(snap.bind(frame),CONNECT_ONE_SHOT)
	frame+=1
	return false

func snap(index):
	var img = root.get_texture().get_image()
	img.resize(640,360)
	print("STILL",index," ",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.83)))
