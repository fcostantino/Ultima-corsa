extends SceneTree
# Automated demo driver. Only touches the same pedals/steering as the player.
var game
var count:=0
var race:=-1
func _initialize():
	call_deferred("start")

func start():
	game=load("res://milano/milano.tscn").instantiate()
	root.add_child(game)
	game.save_records=false
	game.records.clear()
	game.set_physics_process(false)

func drive():
	var goal:=0.
	if race==2:
		goal=1.6
		for o in game.objects:
			if o.kind=="barrier" and absf(o.s-game.distance_run)<10:goal=.18
	else:
		for o in game.objects:
			if o.kind=="prize" and o.s>game.distance_run-.05:
				goal=o.x
				break
	game.pad.analog=clampf((goal-game.offset-game.lateral*.06)*1.6,-1.,1.)
	game.pad.fingers[0]="boost" if game.turbo>2 and (race!=0 or game.clock>2.6) else "gas"
	game._physics_process(1./60)

func _physics_process(_dt):
	if not game or not game.is_node_ready():return false
	count+=1
	if count==75:
		race=0
		game.action("start")
	if count==840 or count==1440:
		race+=1
		game.select_race(race)
		game.action("start")
		game.high=race==1
		for i in (2010 if race==1 else 185):drive()
		print("SEGMENT ",race," at ",game.distance_run)
	if count==1170:game.action("camera")
	if race>=0:drive()
	if count==2040:
		print("MILANO_MOVIE_OK ",game.distance_run," m, ", game.hits," hits")
		return true
	return false
