extends "res://ride.gd"

const Track=preload("res://milano/strada.gd")
const RACES=[
	["Ascanio di notte","Via Ascanio Sforza","Batti Zeta sul Naviglio.","Raccogli corone per ricaricare il turbo.","Chi perde offre il kebab."],
	["Flex in Darsena","Viale Gorizia","Prendi 9 corone su 13 in 70 secondi.","Schiva le transenne e tieni il ritmo.","Fra, fammi vedere lo stile."],
	["Ultimo tram","Corso San Gottardo","Arriva in 62 secondi con al massimo un urto.","Le corone ricaricano il turbo. Occhio al 3!","Il tram non ti aspetta."]
]
var road:Track
var race:=0
var mode:="menu"
var high:=false
var countdown:=0.
var turbo:=62.
var hits:=0
var rival_s:=1.55
var rival_speed:=0.
var result:=""
var win:=false
var save_records:=true
var records:=ConfigFile.new()
var district:=Node3D.new()
var opponent:=Node3D.new()
var objects:=[]
var matte:=ShaderMaterial.new()
var glow:=ShaderMaterial.new()
var shadow:Node3D
var second_shadow:Node3D
var window_light:=OmniLight3D.new()

func _ready():
	pad.free()
	pad=preload("res://milano/hud.gd").new()
	add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://milano/cielo.gdshader")
	sky.set_shader_parameter("panorama",preload("res://milano/cielo.png"))
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b6caff")
	env.ambient_light_energy=.46
	camera.environment=env
	camera.far=124.
	light_at(Vector3(-5,5,4),Color("fcab66"),.92,not simple)
	light_at(Vector3(3,3,-4),Color("bbd9ff"),.82,false)
	if not simple:
		add_child(window_light)
		window_light.light_color=Color("ffad63")
		window_light.omni_range=9.
		window_light.omni_attenuation=1.38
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
	add_child(district)
	matte.shader=preload("res://milano/citta.gdshader")
	glow.shader=preload("res://milano/luci.gdshader")
	matte.set_shader_parameter("atlas",preload("res://milano/a.webp"))
	matte.set_shader_parameter("facades",preload("res://milano/case.png"))
	matte.set_shader_parameter("granite",preload("res://milano/pave.png"))
	matte.set_shader_parameter("foliage",preload("res://milano/alberi.png"))
	matte.set_shader_parameter("street",preload("res://milano/folla.png"))
	matte.set_shader_parameter("trolley",preload("res://milano/tram.png"))
	matte.set_shader_parameter("skyline",preload("res://milano/cielo.png"))
	add_child(opponent)
	opponent.add_child(preload("res://scooter.glb").instantiate())
	var other:=preload("res://kinki.glb").instantiate()
	opponent.add_child(other)
	var rival_body=other.get_node("Kinki")
	var suit:=ShaderMaterial.new()
	suit.shader=preload("res://milano/zeta.gdshader")
	suit.set_shader_parameter("skin",rival_body.mesh.surface_get_material(0).albedo_texture)
	rival_body.material_override=suit
	records.load("user://sfide.cfg")
	select_race(0)
	print("MILANO_READY ",pad.size)

func piece(key:String)->Node3D:
	var node:Node3D=load("res://milano/"+key+".scn").instantiate()
	for child in node.get_children():
		child.material_override=glow if key.begins_with("G") or key=="shade" else matte
	district.add_child(node)
	return node

func select_race(n:int):
	race=posmod(n,3)
	road=Track.new(race)
	objects.clear()
	for child in district.get_children():child.free()
	piece("A%d"%race)
	if not simple:piece("G%d"%race)
	shadow=piece("shade")
	second_shadow=piece("shade")
	var lanes=[0,-2.36,2.36,-2.36,0,2.36,0,-2.36,2.36,0,-2.36,2.36,0]
	for j in 13:
		var s:=21.+j*(road.length-51.)/12.
		var x:float=lanes[j]
		spawn("prize",s,x)
		if race==2:
			if j%3==1:spawn("tram",s+34.,-1.74)
			if j%3==0:spawn("barrier",s+8.,2.48)
		elif j>0:
			spawn("barrier",s,(2.45 if j%2 else -2.45) if x==0 else 0.)
			if race==1 and j%3==1:spawn("barrier",s,2.45 if x==0 else -x)
	mode="menu"
	reset_run()
	pad.queue_redraw()

func spawn(kind:String,s:float,x:float):
	var thing:=piece(kind)
	objects.append({"node":thing,"kind":kind,"start":s,"s":s,"x":x,"done":false})

func reset_run():
	hits=0
	turbo=62.
	rival_s=1.55
	rival_speed=0.
	win=false
	result=""
	for o in objects:
		o.s=o.start
		o.done=false
	super.reset_run()
	update_objects()

func action(a:String):
	match a:
		"start":
			mode="count"
			print("MILANO_COUNT ",race," paused=",paused_input)
			countdown=2.8
			reset_run()
		"next": select_race(race+1)
		"prev": select_race(race-1)
		"home": select_race(race)
		"map": mode="map"
		"close": mode="menu"
		"camera": high=not high
		"pause":
			pad.release()
			mode="pause" if mode=="play" else "play"
		"sound": muted=not muted
	pad.queue_redraw()

func _input(e):
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		pad.touch(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R:action("start")
			KEY_ENTER,KEY_KP_ENTER:
				action("pause" if mode=="pause" else "start")
			KEY_ESCAPE,KEY_P:
				if mode in ["play","pause"]:action("pause")
				else:action("home")
			KEY_C:action("camera")
			KEY_M:action("sound")
			KEY_TAB:
				if mode in ["map","menu"]:action("close" if mode=="map" else "map")
			KEY_LEFT,KEY_RIGHT:
				if mode=="menu":action("prev" if e.keycode==KEY_LEFT else "next")

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if mode=="play":action("pause")

func finish(success:bool,reason:String):
	win=success
	result=reason
	mode="over"
	pad.release()
	if win:
		var current:float=records.get_value("best",str(race),999.)
		if clock<current:
			records.set_value("best",str(race),clock)
			if save_records:records.save("user://sfide.cfg")
			result+="   •   Nuovo record"

func _physics_process(dt):
	if paused_input:return
	if mode=="count":
		countdown-=dt
		if countdown<=0:
			mode="play"
			print("MILANO_RACE ",race)
			say("Vai!",.55)
	if mode=="play":advance_race(dt)
	else:
		audio.drive(0,0,0,0,true)
		if mode=="count":animate(0,0,0)
	pad.queue_redraw()

func advance_race(dt:float):
	var brake:=held("brake")
	var boost:=held("boost") and turbo>0 and not brake
	var gas:=held("gas") or held("boost")
	var target:=0. if brake or not gas else (15. if boost else 10.9)
	var before:=speed
	speed=move_toward(speed,target,dt*(15. if brake else (3. if speed>target else 7.)))
	if boost:turbo=maxf(0,turbo-24*dt)
	if before==0 and speed>0:
		kick_time=0
		if not moving:print("MILANO_MOVING ",race)
		moving=true
	kick_time+=dt
	clock+=dt
	hint_time-=dt
	impact=move_toward(impact,0,dt*3.)
	var turn:=clampf(float(pad.analog)+Input.get_axis("ui_left","ui_right"),-1,1)
	steer=lerpf(steer,turn,1-exp(-dt*13))
	lateral=steer*minf(6,speed*.85)
	offset=clampf(offset+lateral*dt,-3.23,3.23)
	distance_run+=speed*dt
	progress=clampf(distance_run/road.length,0.,1.)
	if race==0:
		rival_speed=minf(11.37+sin(clock*.55)*.76,rival_speed+6.6*dt)
		rival_s+=rival_speed*dt
	for o in objects:
		var tram:bool=o.kind=="tram"
		var prize:bool=o.kind=="prize"
		if tram:o.s-=dt*2.45
		if o.done:continue
		var delta:float=o.s-distance_run
		var width:=1.57 if tram else (1.03 if prize else 1.22)
		if delta<.61 and delta>(-10.4 if tram else -.65) and absf(o.x-offset)<width:
			if prize:
				score+=1
				turbo=minf(100.,turbo+23.)
				say("%d / 9 corone"%score if race==1 else "Corona   +23 turbo",.82)
			else:
				hits+=1
				speed*=.19
				impact=1.
				say("Occhio al tram!" if tram else "Transenna!")
				if tram:
					offset=.12
					steer=.55
			o.done=true
	update_objects()
	animate(dt,(speed-before)/maxf(dt,.001),float(brake))
	if race==0 and rival_s>=road.length:finish(false,"Zeta è arrivato prima. Usa il turbo!")
	elif race==2 and hits>1:finish(false,"Due urti. Tieni la destra all’arrivo del tram.")
	elif (race==1 and clock>70) or (race==2 and clock>62):finish(false,"Tempo scaduto.")
	elif distance_run>=road.length:
		if race==1 and score<9:finish(false,"Servono almeno 9 corone.")
		else:finish(true,["Zeta offre il kebab.","La Darsena è tua.","Hai seminato il 3."][race])

func update_objects():
	for o in objects:
		var n:Node3D=o.node
		n.visible=(not o.done or o.kind=="tram") and o.s>distance_run-16. and o.s<distance_run+110.
		if not n.visible:continue
		var t:=road.frame(o.s,o.x)
		n.transform=Transform3D(Basis(t.basis.z,Vector3.UP,-t.basis.x),t.origin)
		if o.kind=="prize":n.position.y+=.11*sin(clock*3.+o.s)
	opponent.visible=race==0 and mode not in ["menu","map"] and rival_s-distance_run>-3.
	opponent.transform=road.frame(rival_s,1.98+.46*sin(clock*1.3))
	second_shadow.visible=opponent.visible
	var f:=opponent.transform
	second_shadow.transform=Transform3D(Basis(f.basis.z,Vector3.UP,-f.basis.x),f.origin)
	opponent.rotate_object_local(Vector3.RIGHT,.056*sin(clock))

func animate(dt:float,accel:float,brake:float):
	if road==null:return
	var s:=distance_run
	var r:=speed/15.
	var track:=road.frame(s,offset)
	var bend:=clampf(track.basis.x.signed_angle_to(road.frame(s+9).basis.x,Vector3.UP)*-1.4,-1,1)
	var fh:=0.
	var rh:=0.
	var target:=0.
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
	shadow.transform=Transform3D(Basis(track.basis.z,Vector3.UP,-track.basis.x),track.origin)
	var menu:=mode in ["menu","map"]
	var tall:=not menu and high
	var angle:=-.71 if menu else -.075-steer*.064
	var forward:=track.basis.x*cos(angle)+track.basis.z*sin(angle)
	var dist:=3.65 if menu else (6.6 if tall else 3.99+speed*.029)
	var height:=1.69 if menu else (6.8 if tall else 2.21)
	var slope:=.23 if menu else (.635 if tall else .168)
	matte.set_shader_parameter("rider",Vector2(offset,s))
	matte.set_shader_parameter("eye",Vector3(offset-dist*sin(angle),s-dist*cos(angle),height))
	matte.set_shader_parameter("braking",brake)
	if not simple:
		var lamp_s:=roundf(s/14.)*14.
		window_light.position=road.frame(lamp_s,4.14).origin+Vector3.UP*3.44
		window_light.light_energy=2.1*(1.-smoothstep(4.,7.,absf(s-lamp_s)))
	camera.position=track.origin-forward*dist+Vector3.UP*height
	camera.fov=46. if menu else (54. if tall else 52.+r*7.)
	camera.look_at(camera.position+forward*cos(slope)-Vector3.UP*sin(slope))
	if menu:camera.h_offset=-1.24
	else:camera.h_offset=0.
	camera.rotate_object_local(Vector3.BACK,-lean*.05)
	audio.drive(r,float(held("gas") or held("boost")),brake*r,impact,muted or mode!="play")
