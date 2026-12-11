extends Node2D

const MAP_SIZE := Vector2(960, 540)
const STREETS_X := [160.0, 480.0, 800.0]
const STREETS_Y := [100.0, 270.0, 440.0]
const ROAD_W := 92.0
const PLAYER_RADIUS := 13.0
const BASE_SPEED := 190.0
const SHIFT_SPEED := 330.0
const TURN_SECONDS := 90.0

const BLOCKS := [
	Rect2(18, 18, 96, 45), Rect2(216, 18, 214, 45), Rect2(536, 18, 214, 45), Rect2(846, 18, 96, 45),
	Rect2(18, 145, 96, 77), Rect2(216, 145, 214, 77), Rect2(536, 145, 214, 77), Rect2(846, 145, 96, 77),
	Rect2(18, 315, 96, 77), Rect2(216, 315, 214, 77), Rect2(536, 315, 214, 77), Rect2(846, 315, 96, 77),
	Rect2(18, 487, 96, 38), Rect2(216, 487, 214, 38), Rect2(536, 487, 214, 38), Rect2(846, 487, 96, 38)
]

const STOPS := [
	{"name":"Giulia R.", "address":"VIA LECCO, 14 · TERZO PIANO", "note":"«Il citofono è rotto. Se senti la radio, sono a casa.»", "reply":"GIULIA: La radio era di mio padre. Grazie per aver aspettato.", "pos":Vector2(800, 270), "color":Color("#ff8b70"), "avatar":"G"},
	{"name":"Mimmo", "address":"VIA MELZO, 8 · FORNO ALL’ANGOLO", "note":"«Sto chiudendo. Se arrivi in tempo c’è ancora pane caldo.»", "reply":"MIMMO: Prendi un cornetto. Questo giro lo offro io.", "pos":Vector2(160, 270), "color":Color("#f4c76d"), "avatar":"M"},
	{"name":"Signor Neri", "address":"PIAZZA RISORGIMENTO · PANCHINA", "note":"«Ho lasciato la luce accesa. La strada è scivolosa, vai piano.»", "reply":"NERI: Non conta quanto ci metti. Conta che sei arrivato.", "pos":Vector2(480, 440), "color":Color("#82d2c2"), "avatar":"N"}
]

var player := Vector2(480, 270)
var velocity := Vector2.ZERO
var held := {"up": false, "down": false, "left": false, "right": false, "boost": false}
var cars: Array[Dictionary] = []
var rain: Array[Vector2] = []
var game_state := "menu"
var stop_index := 0
var delivered := 0
var score := 0
var seconds_left := TURN_SECONDS
var boost_energy := 1.0
var hit_cooldown := 0.0
var pulse := 0.0
var sound_enabled := true
var audio_phase := 0.0
var tone_frequency := 0.0
var tone_seconds := 0.0
var audio_player: AudioStreamPlayer
var audio_playback: AudioStreamGeneratorPlayback

var hud: CanvasLayer
var touch_controls: Control
var time_label: Label
var score_label: Label
var delivered_label: Label
var distance_label: Label
var mission_label: Label
var address_label: Label
var note_label: Label
var speed_label: Label
var boost_bar: ProgressBar
var prompt_label: Label
var toast_label: Label
var sound_button: Button
var start_overlay: Control
var end_overlay: Control


func _ready() -> void:
	randomize()
	for i in range(75):
		rain.append(Vector2(randf_range(0, MAP_SIZE.x), randf_range(0, MAP_SIZE.y)))
	_spawn_traffic()
	_build_audio()
	_build_hud()
	_update_mission_ui()
	queue_redraw()


func _process(delta: float) -> void:
	pulse += delta
	if game_state == "playing":
		seconds_left = maxf(0.0, seconds_left - delta)
		boost_energy = minf(1.0, boost_energy + delta * 0.13)
		hit_cooldown = maxf(0.0, hit_cooldown - delta)
		_move_player(delta)
		_move_traffic(delta)
		_check_delivery()
		if seconds_left <= 0.0:
			_finish_game(false)
		_update_game_ui()
	_fill_audio(delta)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			if key.keycode == KEY_E or key.keycode == KEY_SPACE:
				_try_delivery()
			elif key.keycode == KEY_ESCAPE and game_state == "playing":
				_show_toast("Il turno non aspetta. Continua!")
		if key.keycode in [KEY_W, KEY_UP]: held.up = key.pressed
		if key.keycode in [KEY_S, KEY_DOWN]: held.down = key.pressed
		if key.keycode in [KEY_A, KEY_LEFT]: held.left = key.pressed
		if key.keycode in [KEY_D, KEY_RIGHT]: held.right = key.pressed
		if key.keycode == KEY_SHIFT: held.boost = key.pressed


func _move_player(delta: float) -> void:
	var direction := Vector2.ZERO
	direction.x = float(held.right) - float(held.left)
	direction.y = float(held.down) - float(held.up)
	if direction.length_squared() > 0.0:
		direction = direction.normalized()
	var boosting := bool(held.boost) and boost_energy > 0.04 and direction.length_squared() > 0.0
	var target_speed := SHIFT_SPEED if boosting else BASE_SPEED
	if boosting:
		boost_energy = maxf(0.0, boost_energy - delta * 0.34)
	velocity = velocity.move_toward(direction * target_speed, delta * 720.0)
	if direction == Vector2.ZERO:
		velocity = velocity.move_toward(Vector2.ZERO, delta * 620.0)
	var next_x := Vector2(player.x + velocity.x * delta, player.y)
	if not _hits_building(next_x): player.x = clampf(next_x.x, 16.0, MAP_SIZE.x - 16.0)
	else: velocity.x = 0.0
	var next_y := Vector2(player.x, player.y + velocity.y * delta)
	if not _hits_building(next_y): player.y = clampf(next_y.y, 16.0, MAP_SIZE.y - 16.0)
	else: velocity.y = 0.0
	if hit_cooldown <= 0.0:
		for car in cars:
			if player.distance_to(car.pos) < 27.0:
				hit_cooldown = 1.0
				seconds_left = maxf(0.0, seconds_left - 4.0)
				velocity *= -0.25
				_play_tone(120.0, 0.16)
				_show_toast("BOTTA! -4 SECONDI · OCCHIO AL TRAFFICO")
				break


func _hits_building(pos: Vector2) -> bool:
	for block in BLOCKS:
		var expanded: Rect2 = block.grow(PLAYER_RADIUS - 2.0)
		if expanded.has_point(pos): return true
	return false


func _move_traffic(delta: float) -> void:
	for car in cars:
		if car.axis == "x":
			car.pos.x += car.speed * car.direction * delta
			if car.pos.x < -50.0: car.pos.x = MAP_SIZE.x + 45.0
			if car.pos.x > MAP_SIZE.x + 50.0: car.pos.x = -45.0
		else:
			car.pos.y += car.speed * car.direction * delta
			if car.pos.y < -50.0: car.pos.y = MAP_SIZE.y + 45.0
			if car.pos.y > MAP_SIZE.y + 50.0: car.pos.y = -45.0


func _check_delivery() -> void:
	if stop_index < STOPS.size() and player.distance_to(STOPS[stop_index].pos) < 34.0:
		prompt_label.text = "E   CONSEGNA"
		prompt_label.visible = true
	else:
		prompt_label.visible = false


func _try_delivery() -> void:
	if game_state != "playing" or stop_index >= STOPS.size(): return
	var stop: Dictionary = STOPS[stop_index]
	if player.distance_to(stop.pos) > 42.0:
		_show_toast("AVVICINATI AL PUNTO LUMINOSO")
		return
	var bonus := 20 if seconds_left > 45.0 else 0
	score += 60 + bonus
	delivered += 1
	stop_index += 1
	_play_tone(740.0, 0.22)
	_show_toast("PACCO CONSEGNATO  +€%d" % (60 + bonus))
	if stop_index >= STOPS.size():
		_finish_game(true)
	else:
		_update_mission_ui()
		note_label.text = stop.reply
	_update_game_ui()


func _finish_game(won: bool) -> void:
	if game_state != "playing": return
	game_state = "over"
	touch_controls.hide()
	start_overlay.visible = false
	end_overlay.visible = true
	var title: Label = end_overlay.get_node("Card/Content/Title")
	var copy: Label = end_overlay.get_node("Card/Content/Copy")
	var kicker: Label = end_overlay.get_node("Card/Content/Kicker")
	var final: Label = end_overlay.get_node("Card/Content/Final")
	kicker.text = "TURNO COMPLETATO" if won else "TURNO FINITO"
	title.text = "La notte\nè tua." if won else "La città\nnon aspetta."
	copy.text = "Tre storie consegnate. Il quartiere si ricorderà di te." if won else "%d consegne fatte. La prossima volta, taglia per le vie laterali." % delivered
	final.text = "€ %03d" % score
	_play_tone(880.0 if won else 180.0, 0.35)


func _start_game() -> void:
	player = Vector2(480, 270)
	velocity = Vector2.ZERO
	stop_index = 0
	delivered = 0
	score = 0
	seconds_left = TURN_SECONDS
	boost_energy = 1.0
	hit_cooldown = 0.0
	game_state = "playing"
	for direction in held:
		held[direction] = false
	touch_controls.visible = OS.has_feature("mobile")
	start_overlay.visible = false
	end_overlay.visible = false
	_update_mission_ui()
	_update_game_ui()
	_play_tone(440.0, 0.12)
	_show_toast("TURNO PARTITO · TROVA GIULIA")


func _spawn_traffic() -> void:
	cars.clear()
	var palettes := [Color("#ff735f"), Color("#f5c36a"), Color("#72c6c7"), Color("#d0a4ff"), Color("#dfe6d0")]
	for i in range(9):
		var horizontal := i < 6
		var road_y: float = [247.0, 293.0, 77.0, 123.0, 417.0, 463.0][i % 6]
		var road_x: float = [137.0, 183.0, 457.0, 503.0, 777.0, 823.0][i % 6]
		var p := Vector2(randf_range(0, MAP_SIZE.x), road_y) if horizontal else Vector2(road_x, randf_range(0, MAP_SIZE.y))
		cars.append({"pos":p, "axis":"x" if horizontal else "y", "direction":1.0 if i % 2 == 0 else -1.0, "speed":randf_range(65.0, 112.0), "color":palettes[i % palettes.size()], "length":randf_range(28.0, 38.0)})


func _build_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050
	generator.buffer_length = 0.25
	audio_player.stream = generator
	add_child(audio_player)


func _play_tone(frequency: float, duration: float) -> void:
	if not sound_enabled: return
	if not audio_player.playing:
		audio_player.play()
		audio_playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	tone_frequency = frequency
	tone_seconds = duration


func _fill_audio(delta: float) -> void:
	if not sound_enabled or not audio_player.playing or audio_playback == null: return
	var frames := audio_playback.get_frames_available()
	for i in range(frames):
		var sample := 0.0
		if tone_seconds > 0.0:
			sample = sin(audio_phase) * 0.08 * minf(1.0, tone_seconds * 12.0)
			tone_seconds -= 1.0 / 22050.0
			audio_phase += TAU * tone_frequency / 22050.0
		audio_playback.push_frame(Vector2(sample, sample))


func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	sound_button.text = "♫  AUDIO ON" if sound_enabled else "♫  AUDIO OFF"
	sound_button.add_theme_color_override("font_color", Color("#c7ff70") if sound_enabled else Color("#879096"))
	if not sound_enabled and audio_player.playing: audio_player.stop()
	elif sound_enabled: _play_tone(660.0, 0.08)


func _show_toast(message: String) -> void:
	toast_label.text = message
	toast_label.visible = true
	var timer := get_tree().create_timer(1.7)
	timer.timeout.connect(_hide_toast)


func _hide_toast() -> void:
	if is_instance_valid(toast_label): toast_label.visible = false


func _update_mission_ui() -> void:
	if stop_index >= STOPS.size(): return
	var stop: Dictionary = STOPS[stop_index]
	mission_label.text = stop.name.to_upper()
	address_label.text = stop.address
	note_label.text = stop.note
	for i in range(3):
		var node: Label = hud.get_node("HUD/Route/Node%d" % i)
		node.add_theme_color_override("font_color", Color("#c7ff70") if i == stop_index else Color("#7f8a8b"))
		node.text = "✓" if i < stop_index else "%02d" % (i + 1)
	_update_distance()


func _update_game_ui() -> void:
	time_label.text = "%02d:%02d" % [int(seconds_left) / 60, int(seconds_left) % 60]
	time_label.add_theme_color_override("font_color", Color("#ff735f") if seconds_left < 15.0 else Color("#f3f5ed"))
	score_label.text = "€ %03d" % score
	delivered_label.text = "%02d / 03" % delivered
	speed_label.text = "%02d" % int(velocity.length() * 0.48)
	boost_bar.value = boost_energy * 100.0
	_update_distance()


func _update_distance() -> void:
	if stop_index >= STOPS.size(): return
	var d := int(player.distance_to(STOPS[stop_index].pos) / 8.0)
	distance_label.text = "%d m" % d


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.name = "HUD"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

	var top := PanelContainer.new()
	top.name = "Top"
	top.position = Vector2(20, 16)
	top.size = Vector2(920, 48)
	top.add_theme_stylebox_override("panel", _box(Color("#101820ee"), Color("#ffffff20"), 14))
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	top.add_child(row)
	var brand := _new_label("UC   /   MILANO NOTTURNA", 13, Color("#c7ff70"), 0.0, 0.5)
	brand.custom_minimum_size = Vector2(330, 42)
	row.add_child(brand)
	time_label = _new_label("01:30", 22, Color("#f3f5ed"), 0.5, 0.5)
	time_label.custom_minimum_size = Vector2(115, 42)
	row.add_child(time_label)
	score_label = _new_label("€ 000", 16, Color("#f3f5ed"), 1.0, 0.5)
	score_label.custom_minimum_size = Vector2(115, 42)
	row.add_child(score_label)
	delivered_label = _new_label("00 / 03", 14, Color("#f3f5ed"), 1.0, 0.5)
	delivered_label.custom_minimum_size = Vector2(105, 42)
	row.add_child(delivered_label)
	sound_button = _make_button("♫  AUDIO ON", Vector2(105, 35), Color("#c7ff70"))
	sound_button.pressed.connect(_toggle_sound)
	row.add_child(sound_button)

	var mission := PanelContainer.new()
	mission.name = "Mission"
	mission.position = Vector2(20, 77)
	mission.size = Vector2(250, 75)
	mission.add_theme_stylebox_override("panel", _box(Color("#101820dd"), Color("#c7ff7045"), 14))
	root.add_child(mission)
	var mission_v := VBoxContainer.new()
	mission_v.add_theme_constant_override("separation", 2)
	mission.add_child(mission_v)
	mission_v.add_child(_new_label("PROSSIMA FERMATA", 10, Color("#8b9899"), 0, 0.5))
	var mission_row := HBoxContainer.new()
	mission_row.add_theme_constant_override("separation", 8)
	mission_v.add_child(mission_row)
	mission_label = _new_label("GIULIA R.", 19, Color("#f3f5ed"), 0, 0.5)
	mission_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mission_row.add_child(mission_label)
	distance_label = _new_label("—", 12, Color("#c7ff70"), 1, 0.5)
	mission_row.add_child(distance_label)
	address_label = _new_label("VIA LECCO", 9, Color("#c0c6c2"), 0, 0.5)
	mission_v.add_child(address_label)

	var note := PanelContainer.new()
	note.position = Vector2(20, 164)
	note.size = Vector2(250, 100)
	note.add_theme_stylebox_override("panel", _box(Color("#151e23dc"), Color("#ffffff17"), 14))
	root.add_child(note)
	var note_v := VBoxContainer.new()
	note_v.add_child(_new_label("VOCALE CLIENTE", 9, Color("#f4c76d"), 0, 0.5))
	note_label = _new_label("", 12, Color("#e9ece5"), 0, 0.0)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.custom_minimum_size = Vector2(220, 48)
	note_v.add_child(note_label)
	note.add_child(note_v)

	var route := HBoxContainer.new()
	route.name = "Route"
	route.position = Vector2(20, 276)
	route.size = Vector2(250, 26)
	route.add_theme_constant_override("separation", 18)
	root.add_child(route)
	for i in range(3):
		var n := _new_label("0%d" % (i + 1), 12, Color("#879094"), 0.5, 0.5)
		n.name = "Node%d" % i
		route.add_child(n)
		if i < 2:
			var line := _new_label("──────", 10, Color("#566064"), 0.5, 0.5)
			route.add_child(line)

	speed_label = _new_label("00", 24, Color("#f3f5ed"), 0.5, 0.5)
	speed_label.position = Vector2(858, 83)
	speed_label.size = Vector2(66, 34)
	root.add_child(speed_label)
	var kmh := _new_label("KM/H", 9, Color("#aeb9b6"), 0.5, 0.5)
	kmh.position = Vector2(858, 112)
	kmh.size = Vector2(66, 16)
	root.add_child(kmh)
	boost_bar = ProgressBar.new()
	boost_bar.position = Vector2(814, 141)
	boost_bar.size = Vector2(110, 8)
	boost_bar.show_percentage = false
	boost_bar.value = 100
	boost_bar.add_theme_stylebox_override("background", _box(Color("#ffffff22"), Color.TRANSPARENT, 4))
	boost_bar.add_theme_stylebox_override("fill", _box(Color("#c7ff70"), Color.TRANSPARENT, 4))
	root.add_child(boost_bar)
	var turbo := _new_label("TURBO", 8, Color("#aeb9b6"), 0.5, 0.5)
	turbo.position = Vector2(814, 152)
	turbo.size = Vector2(110, 15)
	root.add_child(turbo)

	prompt_label = _new_label("E   CONSEGNA", 14, Color("#101820"), 0.5, 0.5)
	prompt_label.position = Vector2(388, 415)
	prompt_label.size = Vector2(184, 38)
	prompt_label.add_theme_stylebox_override("normal", _box(Color("#c7ff70"), Color("#ffffff90"), 14))
	prompt_label.visible = false
	root.add_child(prompt_label)
	toast_label = _new_label("", 13, Color("#f3f5ed"), 0.5, 0.5)
	toast_label.position = Vector2(250, 352)
	toast_label.size = Vector2(460, 32)
	toast_label.add_theme_stylebox_override("normal", _box(Color("#101820ee"), Color("#ffffff2b"), 12))
	toast_label.visible = false
	root.add_child(toast_label)

	_build_touch_controls(root)
	start_overlay = _build_overlay(root, false)
	end_overlay = _build_overlay(root, true)
	end_overlay.visible = false


func _build_touch_controls(root: Control) -> void:
	touch_controls = Control.new()
	touch_controls.name = "TouchControls"
	touch_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(touch_controls)
	touch_controls.hide()
	var dirs := [["↑", "up", Vector2(88, 374)], ["←", "left", Vector2(36, 426)], ["↓", "down", Vector2(88, 426)], ["→", "right", Vector2(140, 426)]]
	for item in dirs:
		var button := _make_button(item[0], Vector2(48, 48), Color("#f3f5ed"))
		button.position = item[2]
		var direction_key: String = item[1]
		_add_touch_button(button, _set_control.bind(direction_key, true), _set_control.bind(direction_key, false))
	var boost_button := _make_button("TURBO  »", Vector2(102, 43), Color("#c7ff70"))
	boost_button.position = Vector2(730, 432)
	_add_touch_button(boost_button, _set_control.bind("boost", true), _set_control.bind("boost", false))
	var deliver_button := _make_button("E  CONSEGNA", Vector2(130, 48), Color("#101820"))
	deliver_button.position = Vector2(822, 372)
	_add_touch_button(deliver_button, _try_delivery)


func _add_touch_button(visual: Button, on_pressed: Callable, on_released := Callable()) -> void:
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.focus_mode = Control.FOCUS_NONE
	touch_controls.add_child(visual)
	var button := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = visual.custom_minimum_size
	button.shape = shape
	button.position = visual.position + shape.size * 0.5
	button.pressed.connect(on_pressed)
	if on_released.is_valid():
		button.released.connect(on_released)
	touch_controls.add_child(button)


func _set_control(control: String, pressed: bool) -> void:
	held[control] = pressed


func _build_overlay(root: Control, is_end: bool) -> Control:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#05090bd8")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)
	var card := PanelContainer.new()
	card.name = "Card"
	card.position = Vector2(292, 92)
	card.size = Vector2(376, 354)
	card.add_theme_stylebox_override("panel", _box(Color("#111b20"), Color("#c7ff7066"), 22))
	shade.add_child(card)
	var content := VBoxContainer.new()
	content.name = "Content"
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 11)
	card.add_child(content)
	var kicker := _new_label("TURNO 07  ·  PORTA VENEZIA", 10, Color("#c7ff70"), 0.5, 0.5)
	kicker.name = "Kicker" if is_end else "Kicker"
	content.add_child(kicker)
	var title := _new_label("La notte\nè tua." if is_end else "Milano non\naspetta.", 34, Color("#f3f5ed"), 0.5, 0.5)
	title.name = "Title"
	content.add_child(title)
	var copy := _new_label("Tre storie, tre fermate." if is_end else "Tre pacchi. Novanta secondi.\nIl quartiere ti guarda passare.", 13, Color("#aeb9b6"), 0.5, 0.5)
	copy.name = "Copy"
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(copy)
	var final := _new_label("€ 000", 24, Color("#f4c76d"), 0.5, 0.5)
	final.name = "Final"
	final.visible = is_end
	content.add_child(final)
	var action := _make_button("ACCENDI IL MOTORINO   ↗" if not is_end else "RIFAI IL GIRO   ↻", Vector2(300, 48), Color("#c7ff70"))
	content.add_child(action)
	if is_end: action.pressed.connect(_start_game)
	else: action.pressed.connect(_start_game)
	var controls := _new_label("WASD / FRECCE  ·  SHIFT TURBO  ·  E CONSEGNA", 8, Color("#7f8c8d"), 0.5, 0.5)
	controls.name = "Controls"
	controls.visible = not is_end
	content.add_child(controls)
	return shade


func _make_button(text: String, min_size: Vector2, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", Color("#101820"))
	button.add_theme_stylebox_override("normal", _box(Color("#192329"), Color("#ffffff30"), 12))
	button.add_theme_stylebox_override("hover", _box(Color("#c7ff70"), Color("#c7ff70"), 12))
	button.add_theme_stylebox_override("pressed", _box(Color("#f4c76d"), Color("#f4c76d"), 12))
	button.add_theme_stylebox_override("focus", _box(Color("#192329"), Color("#c7ff70"), 12))
	return button


func _new_label(text: String, font_size: int, color: Color, horizontal: float, vertical: float) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = int(horizontal * 2.0)
	label.vertical_alignment = int(vertical * 2.0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	return label


func _box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style


func _draw() -> void:
	var scale := get_viewport_rect().size / MAP_SIZE
	draw_set_transform(Vector2.ZERO, 0.0, scale)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("#111a1e"), true)
	_draw_city()
	_draw_traffic()
	_draw_stops()
	_draw_player()
	_draw_weather()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_city() -> void:
	for x in STREETS_X:
		draw_rect(Rect2(x - ROAD_W / 2.0, 0, ROAD_W, MAP_SIZE.y), Color("#2b3639"), true)
		draw_rect(Rect2(x - ROAD_W / 2.0, 0, 5, MAP_SIZE.y), Color("#d7e4c91c"), true)
		draw_rect(Rect2(x + ROAD_W / 2.0 - 5, 0, 5, MAP_SIZE.y), Color("#d7e4c91c"), true)
	for y in STREETS_Y:
		draw_rect(Rect2(0, y - ROAD_W / 2.0, MAP_SIZE.x, ROAD_W), Color("#2b3639"), true)
		draw_rect(Rect2(0, y - ROAD_W / 2.0, MAP_SIZE.x, 5), Color("#d7e4c91c"), true)
		draw_rect(Rect2(0, y + ROAD_W / 2.0 - 5, MAP_SIZE.x, 5), Color("#d7e4c91c"), true)
	for x in STREETS_X:
		for y in range(-20, 560, 35): draw_rect(Rect2(x - 2, y, 4, 17), Color("#d5d9c755"), true)
	for y in STREETS_Y:
		for x in range(-20, 980, 35): draw_rect(Rect2(x, y - 2, 17, 4), Color("#d5d9c755"), true)
	for i in range(BLOCKS.size()): _draw_building(BLOCKS[i], i)
	for x in [206.0, 526.0, 846.0]:
		for y in [100.0, 270.0, 440.0]:
			draw_circle(Vector2(x, y), 5, Color("#c7ff70"))
			draw_circle(Vector2(x, y), 14 + sin(pulse * 3.0) * 2.0, Color("#c7ff7018"))


func _draw_building(rect: Rect2, index: int) -> void:
	draw_rect(Rect2(rect.position + Vector2(6, 8), rect.size), Color("#05090b80"), true)
	var base: Color = [Color("#263238"), Color("#303238"), Color("#29343a"), Color("#343239")][index % 4]
	draw_rect(rect, base, true)
	draw_rect(Rect2(rect.position + Vector2(4, 4), rect.size - Vector2(8, 8)), base.lightened(0.10), true)
	draw_rect(Rect2(rect.position + Vector2(7, 7), Vector2(rect.size.x - 14, 3)), Color("#dce1cb30"), true)
	for row in range(2):
		for col in range(maxi(2, int(rect.size.x / 34.0))):
			var wx := rect.position.x + 12 + col * 27
			var wy := rect.position.y + 17 + row * 28
			var light := Color("#f4c76d") if (index * 7 + row * 3 + col * 5) % 4 == 0 else Color("#92a9ad")
			draw_rect(Rect2(wx, wy, 11, 8), light.darkened(0.48), true)
			draw_rect(Rect2(wx + 2, wy + 1, 7, 5), light, true)
	draw_rect(Rect2(rect.position + Vector2(9, rect.size.y - 9), Vector2(rect.size.x - 18, 3)), Color("#c7ff7030"), true)


func _draw_traffic() -> void:
	for car in cars:
		var p: Vector2 = car.pos
		var rect: Rect2
		if car.axis == "x": rect = Rect2(p - Vector2(float(car.length) / 2.0, 10), Vector2(float(car.length), 20))
		else: rect = Rect2(p - Vector2(10, float(car.length) / 2.0), Vector2(20, float(car.length)))
		draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color("#05090b88"), true)
		draw_rect(rect, car.color, true)
		draw_rect(rect.grow(-4), Color("#dbe4dd"), true)
		if car.axis == "x":
			draw_rect(Rect2(rect.position + Vector2(8, 3), Vector2(rect.size.x - 16, 5)), Color("#314348"), true)
			draw_rect(Rect2(Vector2(rect.position.x + 1, rect.position.y + 4), Vector2(3, 5)), Color("#fff0ad"), true)
			draw_rect(Rect2(Vector2(rect.end.x - 4, rect.position.y + 4), Vector2(3, 5)), Color("#ff615c"), true)
		else:
			draw_rect(Rect2(rect.position + Vector2(3, 8), Vector2(5, rect.size.y - 16)), Color("#314348"), true)
			draw_rect(Rect2(Vector2(rect.position.x + 4, rect.position.y + 1), Vector2(5, 3)), Color("#fff0ad"), true)
			draw_rect(Rect2(Vector2(rect.position.x + 4, rect.end.y - 4), Vector2(5, 3)), Color("#ff615c"), true)


func _draw_stops() -> void:
	for i in range(STOPS.size()):
		var stop: Dictionary = STOPS[i]
		var pos: Vector2 = stop.pos
		var color: Color = stop.color
		if i == stop_index and game_state == "playing":
			draw_circle(pos, 24 + sin(pulse * 4.0) * 3.0, Color(color, 0.20))
			draw_arc(pos, 30, -pulse, TAU - pulse, 40, Color(color, 0.8), 2.0, true)
		draw_circle(pos, 14, Color("#101820"))
		draw_circle(pos, 10, color)
		draw_string(ThemeDB.fallback_font, pos + Vector2(-4, 5), str(stop.avatar), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#101820"))
		if i < delivered:
			draw_circle(pos + Vector2(11, -11), 7, Color("#c7ff70"))
			draw_string(ThemeDB.fallback_font, pos + Vector2(7, -8), "✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#101820"))


func _draw_player() -> void:
	if hit_cooldown > 0 and int(pulse * 16.0) % 2 == 0: return
	if velocity.length() > 30:
		var tail := player - velocity.normalized() * 20.0
		draw_line(tail, player, Color("#c7ff7040"), 7.0, true)
		draw_circle(tail, 4.0, Color("#f4c76d90"))
	draw_circle(player + Vector2(2, 7), 12, Color("#05090b90"))
	draw_circle(player, 12, Color("#c7ff70"))
	draw_circle(player, 7, Color("#202c2e"))
	draw_circle(player + Vector2(3, -2), 3, Color("#f4f4e8"))
	var facing := velocity.normalized() if velocity.length() > 1.0 else Vector2.UP
	draw_line(player + facing * 10, player + facing * 22, Color("#fff1ae"), 4.0, true)


func _draw_weather() -> void:
	for i in range(rain.size()):
		var p: Vector2 = rain[i]
		draw_line(p, p + Vector2(-5, 12), Color("#bfd2d344"), 1.0, true)
		rain[i].y += 170.0 / 60.0
		rain[i].x -= 55.0 / 60.0
		if rain[i].y > MAP_SIZE.y: rain[i] = Vector2(randf_range(0, MAP_SIZE.x), -5)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color("#08111720"), true)
