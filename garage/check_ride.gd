extends SceneTree
func _initialize():
	call_deferred("test")
func tap(node,id,col,down):
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = Vector2(root.size)*Vector2((col+0.5)/5,0.87)
	e.pressed = down
	node._input(e)
func test():
	var ride = load("res://ride.tscn").instantiate()
	root.add_child(ride)
	ride.set_physics_process(false)
	tap(ride,0,4,true)
	for i in 90: ride._physics_process(1./60)
	assert(ride.speed>10)
	tap(ride,1,0,true)
	for i in 12: ride._physics_process(1./60)
	assert(ride.vehicle.rotation.y>0.08 and ride.speed>11)
	tap(ride,2,3,true)
	tap(ride,0,4,false)
	assert(ride.fingers.size()==2)
	tap(ride,1,0,false)
	tap(ride,2,3,false)
	tap(ride,3,2,true)
	for i in 90: ride._physics_process(1./60)
	assert(ride.speed==0)
	ride.reset_run()
	ride.fingers.clear()
	tap(ride,0,3,true)
	for i in 825: ride._physics_process(1./60)
	assert(ride.vehicle.position.x < -44)
	print("RIDE_OK")
	quit()
