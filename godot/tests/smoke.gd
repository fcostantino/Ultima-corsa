extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _require(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	root.push_input(event, true)


func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		push_error("Game scene could not be loaded")
		quit(1)
		return

	var game = scene.instantiate()
	root.add_child(game)
	await process_frame
	_require(game.game_state == "menu" and game.start_overlay.visible, "Menu did not start")

	game.sound_enabled = false
	game._start_game()
	game.set_process(false)
	game.cars.clear()
	game.touch_controls.show()
	await process_frame

	_touch(0, Vector2(164, 450), true)
	_touch(1, Vector2(775, 451), true)
	await process_frame
	_require(game.held.right and game.held.boost, "Steering and turbo did not register together")
	game._move_player(0.1)
	_require(game.player.x > 480.0 and game.boost_energy < 1.0, "Vehicle or turbo did not respond")
	_touch(0, Vector2(164, 450), false)
	_touch(1, Vector2(775, 451), false)
	await process_frame
	_require(not game.held.right and not game.held.boost, "Touch release did not reset controls")

	_touch(2, Vector2(880, 389), true)
	_touch(2, Vector2(880, 389), false)
	await process_frame
	_require(game.delivered == 0, "Accepted a delivery outside its stop")

	for stop in game.STOPS:
		game.player = stop.pos
		_touch(2, Vector2(880, 389), true)
		_touch(2, Vector2(880, 389), false)
		await process_frame
	_require(game.delivered == 3 and game.score == 240, "The three deliveries did not score")
	_require(game.game_state == "over" and game.end_overlay.visible, "Victory overlay did not appear")
	_require(game.delivered_label.text == "03 / 03", "Delivery counter did not update")

	game._start_game()
	_require(game.delivered == 0 and not game.end_overlay.visible, "A new run did not reset")
	_require(game.hud.get_node("HUD/Route/Node0").text == "01", "Route markers did not reset")
	game.seconds_left = 0.01
	game._process(0.1)
	_require(game.game_state == "over" and game.end_overlay.visible, "Timeout did not end the run")
	if failures == 0:
		print("PASS: menu, multitouch, turbo, three deliveries, reset, timeout")
	quit(0 if failures == 0 else 1)
