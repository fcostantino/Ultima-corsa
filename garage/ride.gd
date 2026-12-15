extends "res://studio.gd"
const P=preload("res://circuit.gd")
var pad=preload("res://pad.gd").new()
var audio=preload("res://foley.gd").new()
var vehicle:=Node3D.new()
var scooter=preload("res://scooter.glb").instantiate()
var rider=preload("res://kinki.glb").instantiate()
var legs=preload("res://leg_motion.gd").new()
var pose:=ShaderMaterial.new()
var front:Node3D
var rear:Node3D
var bar:Node3D
var muted:=false
var simple:=false
var stats:=false
var speed:=0.
var steer:=0.
var lateral:=0.
var offset:=0.
var distance_run:=0.
var progress:=0.
var clock:=0.
var score:=0
var impact:=0.
var lift:=0.
var spring_speed:=0.
var kick_time:=1.
var hint_time:=0.
var notice:=""
var best:=0.
var aim:=0.
var moving:=false
var paused_input:=false

func _ready():
	add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("473e71")
	sky.sky_horizon_color=Color("ffb278")
	sky.sky_curve=.24
	sky.ground_horizon_color=sky.sky_horizon_color
	env.sky.sky_material=sky
	if not simple:
		env.fog_enabled=true
		env.fog_light_color=Color("ebafa0")
		env.fog_density=.009
		env.fog_sky_affect=.07
	if simple:
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("dfaf91")
		env.sky=null
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ccd9ff")
	env.ambient_light_energy=.55
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	camera.environment=env
	camera.far=160
	light_at(Vector3(-5,5,4),Color("ffcca2"),.97,not simple)
	light_at(Vector3(3,3,-4),Color("ffd3ae"),.55,false)
	var floor_mesh:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(350,350)
	floor_mesh.mesh=plane
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://road.gdshader")
	if simple:
		var asphalt:=StandardMaterial3D.new()
		asphalt.albedo_color=Color("4a4b50")
		floor_mesh.material_override=asphalt
	else:
		floor_mesh.material_override=mat
	add_child(floor_mesh)
	var circuit=P.new()
	add_child(circuit)
	circuit.build()
	add_child(vehicle)
	vehicle.add_child(scooter)
	vehicle.add_child(rider)
	front=scooter.find_child("RuotaForcella",true,false)
	rear=scooter.find_child("RuotaBraccio",true,false)
	bar=scooter.find_child("Sterzo",true,false)
	var body=rider.get_node("Kinki")
	pose.shader=preload("res://pose.gdshader")
	pose.set_shader_parameter("skin",body.mesh.surface_get_material(0).albedo_texture)
	if not simple:body.material_override=pose
	add_child(audio)
	pad.game=self
	add_child(pad)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if FileAccess.file_exists("user://record.dat"):
		best=FileAccess.open("user://record.dat",FileAccess.READ).get_float()
	reset_run()
	print("PISTA_READY light=",simple)
	if simple:say("Modalità leggera",4.)
	if "--capture" in OS.get_cmdline_user_args(): call_deferred("capture")

func reset_run():
	pad.release()
	speed=0
	offset=0
	lateral=0
	steer=0
	distance_run=0
	progress=0
	clock=0
	score=0
	hint_time=0
	kick_time=1
	spring_speed=0
	lift=0
	impact=0
	aim=0
	moving=false
	animate(0,0,0)

func _unhandled_input(_e): pass
func _input(e):
	if e is InputEventScreenTouch or e is InputEventScreenDrag: pad.touch(e)
	if e is InputEventKey and e.pressed and e.keycode==KEY_R: reset_run()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if is_instance_valid(pad): pad.release()
		paused_input=true
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		paused_input=false

func held(key:String)->bool:
	return pad.fingers.values().has(key) or Input.is_key_pressed({"brake":KEY_DOWN,"gas":KEY_UP,"boost":KEY_SPACE}[key])

func say(msg:String,duration:=1.1):
	notice=msg
	hint_time=duration

func _physics_process(dt):
	if paused_input:return
	var brake:=held("brake")
	var boost:=held("boost") and not brake
	var gas:=held("gas") or boost
	var target:=0. if brake or not gas else (12.5 if boost else 8.6)
	var turn:=clampf(float(pad.analog)+Input.get_axis("ui_left","ui_right"),-1,1)
	var before:=speed
	speed=move_toward(speed,target,dt*(10.8 if brake else (1.95 if speed>target else (7.4 if boost else 5.7))))
	if before==0 and speed>0:
		kick_time=0
		if not moving:
			print("PISTA_MOVING")
			moving=true
	kick_time+=dt
	if moving:clock+=dt
	impact=move_toward(impact,0,dt*4)
	hint_time-=dt
	steer=lerpf(steer,turn,1-exp(-dt*(15 if turn==0 else 10)))
	lateral=move_toward(lateral,steer*minf(4.95,speed*.62),dt*23)
	lateral=clampf(lateral,-speed*.7,speed*.7)
	offset+=lateral*dt
	if absf(offset)>3.96:
		if absf(lateral)>1. and impact<.1:
			speed*=.74
			impact=.9
		offset=clampf(offset,-3.96,3.96)
		lateral=0
	var old:=distance_run
	var curve:=fmod(old,P.HALF)>100
	var arc_factor:=1.-offset/P.R if curve else 1.
	distance_run+=sqrt(maxf(0,speed*speed-lateral*lateral))*dt/arc_factor
	for gate in P.GATES:
		if old<gate[0] and distance_run>=gate[0]:
			var error:=absf(offset-gate[1])
			if error<1.09:
				score+=1
				say("Varco pulito  +1",.64)
			elif error<1.61:
				speed*=.52
				impact=1.
				say("Paletto  ·  velocità persa")
	if distance_run>=P.LENGTH:
		var result:=clock+(8-score)*1.5
		if best==0 or result<best:
			best=result
			var save:=FileAccess.open("user://record.dat",FileAccess.WRITE)
			if save: save.store_float(best)
		say("%.1f s  +  %.1f penalità    ·    Record %.1f s"%[clock,(8-score)*1.5,best],3.)
		distance_run-=P.LENGTH
		clock=0
		score=0
	progress=distance_run/P.LENGTH
	animate(dt,(speed-before)/maxf(dt,.001),float(brake))
	pad.queue_redraw()

func animate(dt:float,accel:float,brake:float):
	var s:=distance_run
	var r:=speed/12.5
	var track:=P.frame(s,offset)
	var bend:=clampf((fmod(s,P.HALF)-96)/8,0,1)*clampf((P.HALF-fmod(s,P.HALF))/5,0,1)
	var fh:=P.rise(s+.566)
	var rh:=P.rise(s-.566)
	var target:=(fh+rh)*.5
	spring_speed+=((target-lift)*340-spring_speed*22)*dt
	lift+=spring_speed*dt
	var lean:=steer*r*.34+bend*r*r*.29
	var slip:=atan2(lateral,maxf(3,speed))*.72
	vehicle.transform=track
	vehicle.position.y+=lift
	vehicle.rotate_object_local(Vector3.UP,-slip)
	vehicle.rotate_object_local(Vector3.RIGHT,lean)
	vehicle.rotate_object_local(Vector3.BACK,(fh-rh)*.25+clampf(accel,-10,8)*.001)
	front.get_parent().rotation.z=(fh-lift)*4.
	rear.get_parent().rotation.z=(lift-rh)*4.
	for wheel in [front,rear]:wheel.rotate_z(-speed*dt/.158)
	bar.rotation.y=-steer*.105-bend*.045
	var crouch:=.012+.033*r+.042*brake*r+minf(.04,absf(lift-target)*1.3)+.004*sin(clock*4)
	var shift:=clampf(accel*.006,-.047,.042)+.021*r
	if not simple:
		var torso:Vector3=legs.update(pose,kick_time,crouch,shift)
		for i in [1,2]:
			var arm:Node3D=rider.get_child(i)
			var grip:=Vector3(.16,1.304,.275 if i==1 else -.275)
			var upper:=Vector3(-.166,1.54,.20 if i==1 else -.20)
			var anchor:=bar.transform*(grip-bar.position)
			var rest:=upper-grip
			var goal:=upper+torso-anchor
			var basis:=Basis(Quaternion(rest.normalized(),goal.normalized()))
			var correction:Vector3=(goal-basis*rest)/rest.length_squared()
			basis=Basis(basis.x+correction*rest.x,basis.y+correction*rest.y,basis.z+correction*rest.z)
			arm.transform=Transform3D(basis,anchor-basis*grip)
	var trail:=3.38+.44*r
	aim=lerpf(aim,lateral*.105,1-exp(-dt*5))
	var back:=P.frame(s-trail,offset-aim)
	camera.position=back.origin+Vector3.UP*(1.93-.21*r+lift*.28)
	camera.fov=49.+r*13.
	camera.look_at(P.frame(s+2.25+r,offset+aim).origin+Vector3.UP*(.79+.15*r))
	camera.rotate_object_local(Vector3.BACK,-lean*.085)
	audio.drive(r,float(held("gas") or held("boost")),brake*r,maxf(impact,absf(spring_speed)),muted)

func capture():
	set_physics_process(false)
	pad.fingers[0]="boost"
	for i in 115:
		pad.analog=-.52 if i>74 else 0.
		_physics_process(1./60)
		if i in [0,8,17,23,30,37,44]:
			var pos:=vehicle.global_position
			camera.fov=33
			camera.look_at_from_position(pos+Vector3(-1.26,.68,-2.62),pos+Vector3(-.14,.72,0))
			await snapshot(i+10)
	await snapshot(5)
	get_tree().quit()

func snapshot(number:int):
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	img.save_png("res://view%d.png"%number)
	if number!=5:img.resize(640,360,Image.INTERPOLATE_LANCZOS)
	var data:=Marshalls.raw_to_base64(img.save_jpg_to_buffer(.91))
	for j in range(0,data.length(),36000): print("FRAME",number,"_",j," ",data.substr(j,36000))
