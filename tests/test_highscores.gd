extends SceneTree
## Test av rekordlista. Brukar ei eiga fil, så den ekte lista er trygg:
##   godot --headless --fixed-fps 60 --script tests/test_highscores.gd

const TEST_PATH := "user://test_highscores.json"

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


func _run() -> void:
	await process_frame
	var scores = load("res://scripts/highscores.gd")
	var real_path: String = scores.path
	var real_before := FileAccess.get_file_as_string(real_path) if FileAccess.file_exists(real_path) else ""
	scores.path = TEST_PATH
	DirAccess.remove_absolute(TEST_PATH)

	_check(scores.entries().is_empty(), "tom liste utan fil")
	_check(scores.rank_for(0) == -1 and scores.rank_for(100) == 0, "null poeng tel ikkje")
	for i in 8:
		scores.add("AAA", (i + 1) * 100, 1)
	_check(scores.entries()[0].score == 800 and scores.entries()[7].score == 100, "sortert, best fyrst")
	_check(scores.rank_for(100) == -1 and scores.rank_for(800) == 1, "ved likt vinn den eldste")
	_check(scores.add("ÆØÅ", 450, 2) == 4 and scores.entries().size() == 8, "ny rekord skuvar ut den siste")
	_check(scores.entries()[4].name == "ÆØÅ", "norske bokstavar overlever lagring")
	var file := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	file.store_string("{øydelagt")
	file.close()
	_check(scores.entries().is_empty(), "øydelagd fil gir tom liste")
	DirAccess.remove_absolute(TEST_PATH)

	# Heile vegen: tap, skriv initialar, sjå lista, start på nytt.
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(5)
	current_scene.score = 4200
	current_scene.lives = 1
	current_scene._player.died.emit()
	var panel: Control = current_scene.get_node("Hud/Highscores")
	await _tap(KEY_X)
	_check(panel.visible and panel._position == 0, "eit tidleg trykk vel ingen bokstav")
	await _wait(60)
	# Startar på NIS. Gjer det om til JBH.
	for i in 4:
		await _tap(KEY_UP)
	await _tap(KEY_X)
	for i in 7:
		await _tap(KEY_UP)
	await _tap(KEY_X)
	await _tap(KEY_ESCAPE)
	_check(panel._position == 1 and paused and panel.visible, "Esc går eitt steg attende")
	await _tap(KEY_ENTER)
	for i in 11:
		await _tap(KEY_UP)
	await _tap(KEY_X)
	var list: Array = scores.entries()
	_check(list.size() == 1 and list[0].name == "JBH" and list[0].score == 4200, "initialane er lagra")
	_check(panel._rows.visible and paused, "lista kjem etterpå")
	await _wait(60)
	await _tap(KEY_X)
	await _wait(5)
	_check(not paused and current_scene.score == 0, "nytt forsøk frå lista")

	# Menyen
	change_scene_to_file("res://scenes/menu.tscn")
	await _wait(5)
	for i in 2:
		await _tap(KEY_DOWN)
	await _tap(KEY_X)
	await _wait(20)
	_check(current_scene._panel.visible, "lista opnar frå menyen")
	await _tap(KEY_X)
	_check(current_scene.name == "Menu" and not current_scene._panel.visible, "lista lukkar att")
	await _tap(KEY_ENTER)
	await _wait(20)
	await _tap(KEY_ESCAPE)
	_check(not current_scene._panel.visible, "Esc lukkar òg")

	# Øving gir ingen rekord.
	var main_script = load("res://scripts/main.gd")
	main_script.practice_boss = true
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(5)
	current_scene.score = 9000
	current_scene.lives = 1
	current_scene._player.died.emit()
	_check(not current_scene.get_node("Hud/Highscores").visible, "øving tel ikkje")

	DirAccess.remove_absolute(TEST_PATH)
	var real_after := FileAccess.get_file_as_string(real_path) if FileAccess.file_exists(real_path) else ""
	_check(real_before == real_after, "den ekte lista er urørt")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
