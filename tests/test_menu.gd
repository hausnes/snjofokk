extends SceneTree
## Test av meny, scenebyte og lydinnstillingar. Køyr frå prosjektmappa:
##   godot --headless --fixed-fps 60 --script tests/test_menu.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, label: String) -> void:
	print("OK    " if ok else "FEIL  ", label)
	if not ok:
		_failures += 1


## Send eit ekte tastetrykk gjennom heile inndatasystemet.
func _tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		for i in 4:
			await process_frame


func _run() -> void:
	await process_frame
	# Historia har si eiga testfil, så den ekte er urørt.
	var story = load("res://scripts/story.gd")
	story.path = "user://test_story_seen.cfg"
	story.mark_seen()
	var sound := root.get_node("Sound")
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 4:
		await process_frame
	_check(sound._music.stream == sound._songs["menu"], "menymusikk")

	# Slå musikken av og på att, så innstillingane til brukaren er uendra.
	for i in 5:
		await _tap(KEY_DOWN)
	var before: bool = sound.is_enabled("Music")
	await _tap(KEY_ENTER)
	_check(current_scene.get_node("SettingsButtons").visible and not current_scene.get_node("Buttons").visible,
		"innstillingar er ein undermeny")
	await _tap(KEY_ENTER)
	_check(sound.is_enabled("Music") != before, "musikkvalet verkar")
	await _tap(KEY_ENTER)
	_check(sound.is_enabled("Music") == before, "musikkvalet er sett attende")

	await _tap(KEY_ESCAPE)
	_check(root.gui_get_focus_owner().name == "Settings", "Esc går attende til same val")
	await _tap(KEY_ENTER)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check(current_scene.get_node("Buttons").visible, "Attende lukkar undermenyen")
	for i in 5:
		await _tap(KEY_UP)
	await _tap(KEY_X)
	_check(current_scene.name == "Main" and current_scene._boss == null, "X startar nytt spel")
	_check(sound._music.stream == sound._songs["level"], "brettmusikk")

	await _tap(KEY_ESCAPE)
	_check(paused and current_scene.name == "Main", "Esc gir pause")
	var camera_y: float = current_scene._camera.position.y
	for i in 30:
		await process_frame
	_check(current_scene._camera.position.y == camera_y, "alt står stille i pause")
	await _tap(KEY_P)
	_check(not paused, "P held fram")
	await _tap(KEY_P)
	await _tap(KEY_X)
	_check(not paused and not current_scene._hud._pause.visible, "X på Hald fram")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check(current_scene.name == "Menu" and not paused, "frå pause til menyen")

	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _tap(KEY_ENTER)
	_check(current_scene._ground.texture == load("res://assets/floor.png"), "start på brett 2")
	await _tap(KEY_ESCAPE)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)

	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	await _tap(KEY_DOWN)
	await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check(current_scene.name == "Main" and current_scene._boss != null, "øving startar hos bossen")
	_check(sound._music.stream == sound._songs["boss"], "bossmusikk")

	current_scene.lives = 1
	current_scene._player.died.emit()
	_check(paused and not sound._music.playing, "musikken stoppar når spelet er slutt")
	await _tap(KEY_ESCAPE)
	_check(current_scene.name == "Menu" and not paused, "frå sluttmelding til meny")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
