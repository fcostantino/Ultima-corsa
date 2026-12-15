extends SceneTree
var ride
func _initialize():
	call_deferred("test")
func tap(id,x,y,down=true):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=Vector2(x,y)
	e.pressed=down
	ride._input(e)
func drag(id,x,y):
	var e:=InputEventScreenDrag.new()
	e.index=id
	e.position=Vector2(x,y)
	ride._input(e)
func step(n):
	for i in n:ride._physics_process(1./60)
func test():
	root.size=Vector2i(2400,1080)
	ride=load("res://ride.tscn").instantiate()
	root.add_child(ride)
	ride.set_physics_process(false)
	var mesh=ride.rider.get_node("Kinki").mesh
	var arrays=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var weights:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	assert(positions.size()==weights.size())
	var soles:=[0,0]
	for i in positions.size():
		if positions[i].y<.245:
			var rear:=positions[i].x<-.10
			assert((weights[i].x>.5)==rear)
			soles[int(rear)]+=1
	assert(soles[0]>50 and soles[1]>50)
	for i in 48:
		ride.kick_time=float(i)/60.
		ride.animate(0,0,0)
		var shoe:Transform3D=ride.legs.foot
		assert(shoe.is_finite() and is_equal_approx(shoe.basis.determinant(),1.))
		if i in [18,20,23]:
			var contact:=shoe*Vector3(-.228,.224,.009)
			assert(contact.y>0 and contact.y<.01 and contact.z<-.21)
	ride.reset_run()
	var w=ride.pad.size.x
	var h=ride.pad.size.y
	print("HUD ",ride.pad.size)
	tap(0,w-150,h-112)
	step(50)
	assert(ride.speed>4)
	drag(0,w-150,h-265)
	tap(1,170,h-140)
	drag(1,255,h-140)
	step(26)
	assert(ride.steer>.5 and ride.offset>.6 and ride.speed>7 and ride.held("boost"))
	tap(1,255,h-140,false)
	step(50)
	assert(ride.speed>12 and absf(ride.steer)<.01)
	tap(2,w-320,h-124)
	step(80)
	assert(ride.speed==0)
	ride.reset_run()
	assert(ride.pad.fingers.is_empty() and ride.distance_run==0)
	tap(3,w-140,h-265)
	step(65)
	assert(ride.speed>7 and not ride.held("gas"))
	ride.distance_run=21.95
	ride.offset=-.25
	step(1)
	assert(ride.impact>0 and ride.speed<5)
	ride.distance_run=44.99
	ride.offset=1.7
	step(1)
	assert(ride.score==1)
	ride.distance_run=80
	step(10)
	assert(ride.front.get_parent().rotation.z!=0)
	ride.distance_run=ride.P.LENGTH-.01
	step(1)
	assert(ride.score==0 and ride.best>0 and ride.distance_run<1)
	ride.reset_run()
	tap(0,w-140,h-265)
	step(1920)
	assert(ride.distance_run>0 and ride.best>0)
	var light=load("res://ride.tscn").instantiate()
	light.simple=true
	root.add_child(light)
	light.set_physics_process(false)
	light.pad.fingers[0]="gas"
	for i in 40:light._physics_process(1./60)
	assert(light.speed>0 and light.rider.get_node("Kinki").material_override==null)
	print("RIDE_OK")
	quit()
