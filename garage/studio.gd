extends Node3D

const VIEWS = [
	[Vector3(-0.05,1.04,0), 0.79, 0.15, 4.8],
	[Vector3(-0.05,1.04,0), 0., 0.05, 4.8],
	[Vector3(-0.05,1.04,0), -0.85, 0.14, 4.8],
	[Vector3(0.397,0.29,0), 0.76, 0.16, 1.65],
	[Vector3(-0.10,1.68,0), 1.94, 0.10, 1.8]
]
var camera := Camera3D.new()
var index := 0
var yaw := 0.0
var pitch := 0.0
var distance := 4.8
var travel := 0.0

func light_at(pos: Vector3, color: Color, power: float, shadow: bool):
	var light := DirectionalLight3D.new()
	add_child(light)
	light.look_at_from_position(pos, Vector3.ZERO)
	light.light_color = color
	light.light_energy = power
	light.shadow_enabled = shadow
	light.directional_shadow_max_distance = 10
	light.shadow_bias = 0.025

func _ready():
	add_child(preload("res://scooter.glb").instantiate())
	add_child(preload("res://kinki.glb").instantiate())
	add_child(camera)
	camera.fov = 29
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("535f74")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d3defa")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	camera.environment = env
	light_at(Vector3(4,6,3),Color("ffdfbc"),0.85,true)
	light_at(Vector3(-3,2,-4),Color("ffd19a"),0.86,false)
	light_at(Vector3(-2,1,3),Color("acd7ff"),0.24,false)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180,180)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("313b51")
	mat.roughness = 1
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	select_view(0)
	if "--capture" in OS.get_cmdline_user_args():
		call_deferred("capture")

func select_view(i: int):
	index = wrapi(i,0,VIEWS.size())
	yaw = VIEWS[index][1]
	pitch = VIEWS[index][2]
	distance = VIEWS[index][3]
	update_camera()

func update_camera():
	var center: Vector3 = VIEWS[index][0]
	var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw))*distance
	offset.y = maxf(offset.y,0.05-center.y)
	camera.look_at_from_position(center+offset,center)

func _unhandled_input(event):
	if event.is_action_pressed("ui_right"):
		select_view(index+1)
	elif event.is_action_pressed("ui_left"):
		select_view(index-1)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				travel = 0
			elif travel < 8:
				select_view(index+1)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distance = clampf(distance * (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1),0.8,7.)
			update_camera()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		travel += event.relative.length()
		yaw -= event.relative.x*0.009
		pitch = clampf(pitch+event.relative.y*0.005,-0.2,1.25)
		update_camera()

func capture():
	for i in VIEWS.size():
		select_view(i)
		for frame in 3:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img.save_png("res://view%d.png" % i) != OK:
			get_tree().quit(1)
			return
		var data := Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.94))
		for j in range(0,data.length(),36000):
			print("FRAME",i,"_",j," ",data.substr(j,36000))
	print("STUDIO_OK")
	get_tree().quit()
