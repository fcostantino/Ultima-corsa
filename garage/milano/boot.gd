extends Node

# Save only local startup milestones. If a native crash interrupts the first
# frames, start the next session with the simpler material path.
const FLAG := "user://initializing"
const SAFE := "user://light_mode"

func mark(path:String):
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_line("0.1.0")
		file.close()

func _ready():
	var simple:=FileAccess.file_exists(FLAG) or FileAccess.file_exists(SAFE)
	if simple: mark(SAFE)
	mark(FLAG)
	var driver:=RenderingServer.get_current_rendering_driver_name()
	print("MILANO_BOOT 0.1.0 ",driver," light=",simple)
	var title:=Label.new()
	title.text="ULTIMA CORSA   /   MILANO\n"+("Avvio leggero" if simple else "Preparazione del quartiere")
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",28)
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	var packed:=load("res://milano/milano.tscn") as PackedScene
	if not packed:
		title.text="Scena non disponibile"
		return
	var ride:=packed.instantiate()
	ride.set("simple",simple)
	add_child(ride)
	title.queue_free()
	if DisplayServer.get_name()=="headless":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG))
		return
	var start:=Time.get_ticks_msec()
	var frames:=0
	while frames<6 or Time.get_ticks_msec()-start<1800:
		await RenderingServer.frame_post_draw
		frames+=1
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FLAG))
	print("MILANO_DRAWN ",driver)
