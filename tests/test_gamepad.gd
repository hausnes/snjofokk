extends SceneTree
## Spelar gjennom menyane og spelet med ein simulert handkontroll:
##   godot --headless --fixed-fps 60 --script tests/test_gamepad.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, label: String) -> void:
	print("OK    " if ok else "FEIL  ", label)
	if not ok:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _button(button: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)


func _tap(button: JoyButton) -> void:
	for down in [true, false]:
		_button(button, down)
		await _wait(4)


func _stick(x: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = x
	Input.parse_input_event(event)


func _run() -> void:
	await process_frame
	# Historia har si eiga testfil, så den ekte er urørt.
	var story = load("res://scripts/story.gd")
	story.path = "user://test_story_seen.cfg"
	story.mark_seen()
	var device := root.get_node("Device")
	var kinds: Dictionary = device.Kind
	_check(device.kind_from_name("DualSense Wireless Controller") == kinds.PLAYSTATION, "kjenner att PlayStation")
	_check(device.kind_from_name("Nintendo Switch Pro Controller") == kinds.NINTENDO, "kjenner att Nintendo")
	_check(device.kind_from_name("Xbox Series X Controller") == kinds.XBOX
		and device.kind_from_name("Ukjend") == kinds.XBOX, "Xbox-namn elles")

	change_scene_to_file("res://scenes/menu.tscn")
	await _wait(5)
	for i in 3:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	_check(device.kind == kinds.XBOX, "bytte til kontroll ved fyrste trykk")
	await _tap(JOY_BUTTON_A)
	var help: Control = current_scene.get_node("HelpPanel")
	_check(help.visible and help._page == 0, "A opnar hjelpa")
	await _wait(20)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	_check(help._page == 1, "bla med styrekrysset")
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_A)
	_check(not help.visible, "A på siste side lukkar")
	await _tap(JOY_BUTTON_A)
	await _wait(20)
	await _tap(JOY_BUTTON_B)
	_check(not help.visible and current_scene.name == "Menu", "B lukkar òg")
	for i in 3:
		await _tap(JOY_BUTTON_DPAD_UP)
	await _tap(JOY_BUTTON_A)
	await _wait(5)
	_check(current_scene.name == "Main", "A startar spelet")

	# I spelet
	var player: Node2D = current_scene._player
	var x := player.position.x
	_stick(1.0)
	await _wait(20)
	_stick(0.0)
	_check(player.position.x > x + 15.0, "stikka styrer nissen")
	var balls: Node = current_scene._snowballs
	for case in [[JOY_BUTTON_X, -1.0], [JOY_BUTTON_A, 0.0], [JOY_BUTTON_B, 1.0]]:
		for ball in balls.get_children():
			ball.free()
		await _wait(20)
		await _tap(case[0])
		var got: Array = balls.get_children()
		_check(got.size() > 0 and signf(got[0].direction.x) == case[1], "kast med knapp %d" % case[0])
	player.giants = 1
	await _tap(JOY_BUTTON_Y)
	_check(player.giants == 0, "Y kastar kjempesnøball")

	# Hjelp i pause, og attende til spelet
	await _tap(JOY_BUTTON_START)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	help = current_scene.get_node("Hud/HelpPanel")
	_check(paused and help.visible, "hjelp i pause")
	await _wait(20)
	await _tap(JOY_BUTTON_START)
	_check(paused and not help.visible and current_scene._hud._pause.visible, "Start lukkar berre hjelpa")
	await _tap(JOY_BUTTON_START)
	_check(not paused, "Start held fram")

	# Vibrasjon. Valet til brukaren blir sett attende til slutt.
	var wanted: bool = device.vibration
	device.vibration = true
	device._rumble_until = 0
	current_scene._explode(Vector2(-200, 0), true)
	var strong: float = device._rumble_strength
	_check(strong > 0.8, "eksplosjonar vibrerer")
	device.rumble("throw_giant")
	_check(device._rumble_strength == strong, "ei svak risting avbryt ikkje ei sterk")
	device.rumble("hurt")
	_check(device._rumble_strength > strong, "treff er kraftigast")
	device.vibration = false
	device._rumble_strength = 0.0
	device._rumble_until = 0
	device.rumble("hurt")
	_check(device._rumble_strength == 0.0, "vibrasjon kan slåast av")
	device.vibration = true
	var pad: int = device._pad
	device._pad = -1
	device.rumble("hurt")
	_check(device._rumble_strength == 0.0, "ingen vibrasjon med tastatur")
	device._pad = pad
	device.toggle_vibration()
	var saved := ConfigFile.new()
	saved.load(device.SETTINGS_PATH)
	_check(saved.get_value("pad", "vibration") == false, "valet blir lagra")
	if device.vibration != wanted:
		device.toggle_vibration()

	# Initialane, med ei eiga fil så den ekte lista er trygg
	var scores = load("res://scripts/highscores.gd")
	scores.path = "user://test_gamepad_highscores.json"
	DirAccess.remove_absolute(scores.path)
	current_scene.score = 500
	current_scene.lives = 1
	player.died.emit()
	await _wait(60)
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_B)
	_check(current_scene.get_node("Hud/Highscores")._position == 0, "B går attende i initialane")
	for i in 3:
		await _tap(JOY_BUTTON_A)
	_check(scores.entries().size() == 1 and scores.entries()[0].name == "OIS", "initialar med kontroll")
	DirAccess.remove_absolute(scores.path)
	await _wait(50)
	await _tap(JOY_BUTTON_A)
	await _wait(5)
	_check(not paused and current_scene.score == 0, "nytt forsøk med A")

	# Kontrollen fell ut
	Input.joy_connection_changed.emit(0, false)
	await _wait(3)
	_check(paused and device.kind == kinds.KEYBOARD, "pause når kontrollen fell ut")
	Input.joy_connection_changed.emit(0, true)
	await _wait(2)
	_check(current_scene.get_node("Hud/Notice").text == "HANDKONTROLL TILKOPLA", "melding når han kjem attende")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
