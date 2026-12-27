extends SceneTree
## Test av historia før og etter spelet:
##   godot --headless --fixed-fps 60 --script tests/test_story.gd

const SEEN := "user://test_story.cfg"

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


func _tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(4)


func _open_menu() -> Control:
	change_scene_to_file("res://scenes/menu.tscn")
	await _wait(5)
	return current_scene.get_node("Story")


func _run() -> void:
	await process_frame
	load("res://scripts/story.gd").path = SEEN
	DirAccess.remove_absolute(SEEN)

	# Fyrste gong, og hopp over
	var story := await _open_menu()
	await _tap(KEY_X)
	_check(story.visible and story._page == 0, "historia kjem fyrste gong")
	_check("ESC: HOPP OVER" in story._hint.text and "X: NESTE" in story._hint.text, "hjørnet fortel korleis ein hoppar over")
	await _wait(30)
	await _tap(KEY_X)
	_check(story._page == 1, "X går til neste side")
	await _wait(30)
	await _tap(KEY_ESCAPE)
	await _wait(5)
	_check(current_scene.name == "Main" and current_scene.level_number == 1, "Esc hoppar rett til brett 1")
	_check(not paused, "og Esc gir ikkje pause der")

	# Andre gong, og sjå på nytt
	story = await _open_menu()
	await _tap(KEY_X)
	await _wait(5)
	_check(current_scene.name == "Main", "andre gong startar spelet direkte")
	story = await _open_menu()
	for i in 4:
		await _tap(KEY_DOWN)
	await _tap(KEY_ENTER)
	_check(story.visible, "Historia i menyen")
	await _wait(30)
	await _tap(KEY_ESCAPE)
	_check(current_scene.name == "Menu" and root.gui_get_focus_owner().name == "Story", "attende til same val")

	# Heile vegen utan trykk
	DirAccess.remove_absolute(SEEN)
	story = await _open_menu()
	await _tap(KEY_X)
	var pages := {}
	for i in 1500:
		await process_frame
		if current_scene == null or current_scene.name == "Main":
			break
		pages[story._page] = true
	await _wait(3)
	_check(pages.size() == 4 and current_scene.name == "Main", "går av seg sjølv til brett 1")
	_check(current_scene.get_node("Hud").get_child(-1) is ColorRect, "brettet tonar fram av det kvite")
	await _wait(60)
	_check(current_scene.get_node("Hud").get_child(-1).name == "Story", "det kvite er borte etterpå")

	# Avslutninga, og så rekorden
	load("res://scripts/highscores.gd").path = "user://test_story_scores.json"
	load("res://scripts/main.gd").level_number = 3
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(5)
	var main := current_scene
	main.lives = 99
	main.score = 9000
	main._on_boss_gone()
	story = main.get_node("Hud/Story")
	for i in 400:
		await process_frame
		if story.visible:
			break
	_check(story.visible and paused, "avslutning etter siste boss")
	await _wait(400)
	_check(story._page == 1, "går vidare sjølv om spelet er i pause")
	await _tap(KEY_ESCAPE)
	_check(not story.visible and main.get_node("Hud/Highscores")._entering, "så kjem initialane")
	_check(not main._hud._pause.visible, "utan pausemeny oppå")

	DirAccess.remove_absolute(SEEN)
	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
