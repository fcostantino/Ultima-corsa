extends SceneTree
# Fixed input, fixed camera. Capture the actual race renderer with HUD.
var game
func _initialize():
	call_deferred("run")

func capture(id:int):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var frame:=root.get_texture().get_image()
	frame.save_png("user://vista%d.png"%id)
	frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
	var data:=Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.87))
	for i in range(0,data.length(),3000):
		print("VIEW%d_"%id,data.substr(i,3000))

func run():
	game=load("res://milano/milano.tscn").instantiate()
	root.add_child(game)
	game.save_records=false
	game.set_physics_process(false)
	await capture(0)
	for id in 3:
		game.select_race(id)
		game.action("start")
		for n in 170:game._physics_process(1./60)
		game.pad.fingers[0]="gas"
		for n in [104,318,388][id]:game._physics_process(1./60)
		await capture(id+1)
		if id==0:
			game.high=true
			for n in 69:game._physics_process(1./60)
			await capture(4)
			game.high=false
	game.free()
	print("VISTE_OK")
	quit()
