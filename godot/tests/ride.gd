extends SceneTree

const Pilot = preload("res://tests/pilot.gd")
var game
var frame = 0
var pilot = Pilot.new()

func _initialize():
	game = load("res://main.tscn").instantiate()
	game.manual = true
	root.add_child(game)

# The camera cuts between moments of the same shift. Between cuts the pilot
# drives off camera using the identical fixed timestep, without teleportation.
func drive(dt):
	var pulse=game.s.ribbon_gap()<=100 and game.s.ribbon_action()=="Premi SPINTA"
	pilot.drive(game,dt,pulse or (game.s.elapsed > 1 and game.s.elapsed < 2.6))

func seek(take,dt):
	for i in Pilot.MAX_STEPS:
		if game.mode != "ride": break
		var s = game.s
		var near = s.city.b == s.goal() and s.city.distance - s.city.along < 440
		if take == "TRAM" and s.elapsed > 19: break
		if take == "TEO" and s.leg == 1 and near: break
		if take == "BAR" and s.leg == 1 and s.choice == 0 and near: break
		if take == "LEA" and s.leg == 2 and s.stage == 0 and near: break
		drive(dt)
	if take == "CHOICE" and game.mode != "choice":
		push_error("Missing filmed choice")
		return
	if take == "END" and game.mode != "end":
		push_error("Missing filmed ending")
		return
	print("TAKE ",take," ",game.mode," ",pilot.describe(game.s))

# Movie output is 30 fps. Godot physics and this frame counter run at 60 Hz.
func _physics_process(dt):
	match frame:
		90: game.start()
		300: game.pause_game()
		426: game.pause_game()
		448: seek("TRAM",dt)
		590: seek("TEO",dt)
		894: seek("CHOICE",dt)
		1152:
			game.choose(0)
			seek("BAR",dt)
		1434: seek("LEA",dt)
		1824: seek("END",dt)
	drive(dt)
	if frame in [24,212,289,357,532,762,981,1292,1584,1904,2050]:
		RenderingServer.frame_post_draw.connect(snap.bind(frame),CONNECT_ONE_SHOT)
	if frame == 2110:
		for voice in game.audio.get_children():
			if voice is AudioStreamPlayer: voice.stop()
	frame += 1
	return false

func snap(index):
	var img = root.get_texture().get_image()
	img.resize(640,360)
	print("STILL",index," ",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.83)))
