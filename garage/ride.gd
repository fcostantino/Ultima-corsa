extends "res://studio.gd"

var vehicle := Node3D.new()
var speed := 0.0
var steer := 0.0
var fingers := {}
var meter := Label.new()
var wheels: Array[Node3D] = []
var keys := ["◀","▶","FRENO","GAS","SPINTA"]

func _ready():
	super()
	add_child(vehicle)
	for i in 2:
		get_child(0).reparent(vehicle)
	for wheel in ["RuotaForcella","RuotaBraccio"]:
		wheels.append(vehicle.find_child(wheel,true,false))
	for i in range(-10,11):
		for side in [-1,1]:
			marker(Vector3(i*5,0.008,side*4),Vector3(3.5,0.01,0.12),Color("e9dbc1"))
		if i%2==0:
			marker(Vector3(i*5,0.008,0),Vector3(0.18,0.01,7.8),Color("d79944"))
	for i in range(-4,5):
		marker(Vector3(i*10+5,0.34,1.15 if i%2 else -1.15),Vector3(0.26,0.68,0.26),Color("ed582b"))
	add_child(meter)
	meter.position = Vector2(30,24)
	meter.add_theme_font_size_override("font_size",28)
	for i in 5:
		var label := Label.new()
		label.text = keys[i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",22)
		var style := StyleBoxFlat.new()
		style.bg_color = Color("10192aca")
		style.set_corner_radius_all(20)
		label.add_theme_stylebox_override("normal",style)
		add_child(label)
		label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		label.anchor_left = i*0.2+0.01
		label.anchor_right = i*0.2+0.19
		label.anchor_top = 0.79
		label.anchor_bottom = 0.97
	reset_run()

func marker(pos:Vector3, dimensions:Vector3, color:Color):
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dimensions
	obj.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	obj.material_override = material
	add_child(obj)
	obj.position = pos

func reset_run():
	vehicle.position = Vector3(-50,0,0)
	vehicle.rotation = Vector3.ZERO
	speed = 0
	steer = 0
	camera.position = vehicle.position + Vector3(-4,2.4,0)

func _unhandled_input(_event):
	pass

func _input(e):
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		if (e is InputEventScreenTouch and not e.pressed) or e.position.y < get_viewport().size.y*0.76:
			fingers.erase(e.index)
		else:
			fingers[e.index] = clampi(int(e.position.x*5/get_viewport().size.x),0,4)
	if e is InputEventKey and e.pressed and e.keycode==KEY_R:
		reset_run()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()

func _physics_process(dt):
	var held := fingers.values()
	var boost := held.has(4) or Input.is_key_pressed(KEY_SPACE)
	var gas := boost or held.has(3) or Input.is_action_pressed("ui_up")
	var brake := held.has(2) or Input.is_action_pressed("ui_down")
	var turn := float(held.has(0) or Input.is_action_pressed("ui_left"))-float(held.has(1) or Input.is_action_pressed("ui_right"))
	steer = move_toward(steer,turn,dt*5.5)
	var target := (12.0 if boost else 8.0) if gas and not brake else 0.0
	speed = move_toward(speed,target,dt*(10 if brake else (7 if boost else (4 if gas else 1.7))))
	vehicle.rotation.y += steer*dt*minf(1.7,speed*0.55)*9/(9+speed*0.5)
	vehicle.rotation.x = steer*speed*0.026
	var forward := vehicle.basis.x
	vehicle.position += forward*speed*dt
	for i in range(-4,5):
		var offset := vehicle.position-Vector3(i*10+5,0,1.15 if i%2 else -1.15)
		var local := vehicle.basis.inverse()*offset
		if abs(local.x)<0.78 and abs(local.z)<0.34:
			vehicle.position += vehicle.basis.z*(0.36*signf(local.z+0.00001)-local.z)
			vehicle.position.y = 0
			speed *= 0.35
	for wheel in wheels:
		wheel.rotate_z(-speed*dt/0.158)
	camera.position = camera.position.lerp(vehicle.position-forward*4+Vector3.UP*2.35,1-exp(-8*dt))
	camera.look_at(vehicle.position+forward*1.6+Vector3.UP*0.83)
	camera.fov = 49+speed*0.65
	meter.text = "%02d km/h    ·    %d / 100 m" % [roundi(speed*3.6),clampi(int(vehicle.position.x+50),0,100)]
	if vehicle.position.x>50 or vehicle.position.x < -57 or abs(vehicle.position.z)>11:
		reset_run()

func capture():
	set_physics_process(false)
	fingers[0] = 4
	for step in 92:
		_physics_process(1.0/60)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://view5.png")
	var data := Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.94))
	for j in range(0,data.length(),36000):
		print("FRAME5_",j," ",data.substr(j,36000))
	get_tree().quit()
