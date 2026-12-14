extends SceneTree
var game
var frame:=0
func _initialize():
	call_deferred("start")
func start():
	game=load("res://ride.tscn").instantiate()
	root.add_child(game)
func _physics_process(_dt):
	if not game or not game.is_node_ready():return false
	frame+=1
	if frame==12:
		for id in 2:
			var ev:=InputEventScreenTouch.new()
			ev.index=id
			ev.pressed=true
			ev.position=Vector2(190,570) if id==0 else Vector2(game.pad.size.x-130,game.pad.size.y-125)
			game._input(ev)
	if frame>12:
		var s:float=game.distance_run
		var goal:=0.
		for gate in game.P.GATES:
			if gate[0]>s:
				goal=gate[1]
				break
		var t:=clampf((goal-game.offset-game.lateral*.12)*.76,-1,1)
		var slide:=InputEventScreenDrag.new()
		slide.index=0
		slide.position=Vector2(190+103*t,570)
		game._input(slide)
		if frame==82 or frame==228 or frame==264:
			slide.index=1
			slide.position=Vector2(game.pad.size.x-130,game.pad.size.y-125 if frame==228 else game.pad.size.y-270)
			game._input(slide)
	if frame==760:
		print("MOVIE ",game.score," ",game.distance_run)
		return true
	return false
