extends SceneTree
## Test av språkvalet og ordlista:
##   godot --headless --fixed-fps 60 --script tests/test_language.gd

const CHOICE := "user://test_language.cfg"
## Kor breie tekstane kan vere, i pikslar. Den lengste starten som passar, gjeld.
const WIDTHS := {
	"MENU_": 142, "PRACTICE_": 142, "SETTINGS_": 142, "LANGUAGE_": 78, "MENU_HIGHSCORES": 80,
	"HUD_": 105, "HUD_PAUSE": 60, "LEVEL_": 224, "LEVEL_CLEAR": 80, "BOSS_": 184, "BOSS_BEATEN": 80,
	"BOSS_3_ROUND": 112, "RESULT_": 80, "HINT_": 160, "PICKUP_": 224, "SCORES_": 160, "SCORES_LEVEL": 48,
	"BUTTON_": 90, "HELP_": 106, "HELP_TIP_": 224, "HELP_PAD_": 224, "HELP_TOGETHER": 224,
	"HELP_NEXT": 224, "HELP_DONE": 224, "HELP_SOCKS": 187, "HELP_MITTENS": 187, "HELP_KICKSLED": 187,
	"HELP_COCOA": 187, "HELP_GIANT": 187, "STORY_HINT": 204, "STORY_SIGN": 54,
}
const CAPTION := Vector2(196, 36)  # teksten i historia går over fleire linjer

var _failures := 0
var _font: Font = load("res://assets/font.fnt")


func _initialize() -> void:
	_run()


func _check(ok: bool, label: String) -> void:
	print("OK    " if ok else "FEIL  ", label)
	if not ok:
		_failures += 1


func _tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		for i in 4:
			await process_frame


## Ordlista som {nøkkel: [norsk, engelsk]}
func _read_table() -> Dictionary:
	var table := {}
	var file := FileAccess.open("res://assets/tekstar.csv", FileAccess.READ)
	file.get_csv_line()  # overskriftene
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() == 3:
			table[row[0]] = [row[1], row[2]]
	return table


func _max_width(key: String) -> int:
	var best := ""
	for start: String in WIDTHS:
		if key.begins_with(start) and start.length() > best.length():
			best = start
	return WIDTHS.get(best, 0)


func _test_table() -> void:
	var table := _read_table()
	_check(table.size() > 90, "ordlista har %d tekstar" % table.size())
	var empty := []
	var formats := []
	var glyphs := []
	var too_wide := []
	var pattern := RegEx.create_from_string("%0?\\d*[ds]")
	for key: String in table:
		var found := []
		for column in 2:
			var text: String = table[key][column]
			if text.strip_edges() == "":
				empty.append(key)
			found.append(pattern.search_all(text).map(func(m): return m.get_string()))
			for character in text:
				if not _font.has_char(character.unicode_at(0)):
					glyphs.append(key + " " + character)
			# Byt ut %d og %s med noko av det lengste som kan stå der.
			text = text.replace("%05d", "00000").replace("%d", "8")
			text = text.replace("%s", table.LEVEL_2_NAME[column] if key == "LEVEL_START" else
				table.SETTINGS_OFF[column] if key.begins_with("SETTINGS_") else
				"LB" if key == "LANGUAGE_SWITCH" else table.BUTTON_TRIANGLE[column])
			if key.begins_with("STORY_") and not key in WIDTHS:
				if _font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, CAPTION.x, 8).y > CAPTION.y:
					too_wide.append(key)
			else:
				var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
				if width > _max_width(key):
					too_wide.append("%s (%s): %d av %d" % [key, ["nn", "en"][column], width, _max_width(key)])
		if found[0] != found[1]:
			formats.append(key)
	_check(empty.is_empty(), "alle tekstane finst på begge språka %s" % [empty])
	_check(formats.is_empty(), "same %%d og %%s på begge språka %s" % [formats])
	_check(glyphs.is_empty(), "pikselfonten har alle teikna %s" % [glyphs])
	_check(too_wide.is_empty(), "alle tekstane får plass %s" % [too_wide])
	_test_usage(table)


## Finn skrivefeil: nøklar i koden som ikkje finst, og tekstar ingen brukar.
func _test_usage(table: Dictionary) -> void:
	var starts := {}
	for key: String in table:
		starts[key.get_slice("_", 0)] = true
	var used := {}
	var unknown := []
	var pattern := RegEx.create_from_string("\"([A-Z]+_[A-Z0-9_]+)\"")
	for folder in ["res://scripts", "res://scenes"]:
		for file in DirAccess.get_files_at(folder):
			if not file.get_extension() in ["gd", "tscn"]:
				continue
			for hit in pattern.search_all(FileAccess.get_file_as_string(folder + "/" + file)):
				var key := hit.get_string(1)
				used[key] = true
				if starts.has(key.get_slice("_", 0)) and not table.has(key):
					unknown.append(file + " " + key)
	# main.gd spør etter desse konstantane i brettfilene. Dei er ikkje tekstar.
	unknown = unknown.filter(func(u: String): return not u.get_slice(" ", 1) in ["BOSS_FLYER", "BOSS_SHARDS"])
	_check(unknown.is_empty(), "alle nøklane i koden finst %s" % [unknown])
	var unused := table.keys().filter(func(key): return not used.has(key))
	_check(unused.is_empty(), "alle tekstane er i bruk %s" % [unused])


func _run() -> void:
	await process_frame
	var language := root.get_node("Language")
	language.path = CHOICE
	DirAccess.remove_absolute(CHOICE)
	_test_table()

	# Gjettinga
	_check(language.guess(["nb-NO", "en"], "") == "nn", "bokmål gir norsk")
	_check(language.guess(["en-US", "nn"], "") == "nn", "norsk lenger nede i lista er nok")
	_check(language.guess(["en-US"], "Europe/Oslo") == "nn", "engelsk nettlesar i Noreg gir norsk")
	_check(language.guess(["en_NO"], "") == "nn", "engelsk med region Noreg gir norsk")
	_check(language.guess(["en-US", "de"], "Europe/Berlin") == "en", "andre får engelsk")
	_check(language.guess([], "") == "en", "ingen teikn gir engelsk")
	_check(language.guess(["en-US"], "America/New_York", "no") == "nn", "?lang=no gir norsk kvar som helst")
	_check(language.guess(["nb-NO"], "Europe/Oslo", "en") == "en", "?lang=en gir engelsk")

	# Knappen på framsida
	change_scene_to_file("res://scenes/menu.tscn")
	for i in 5:
		await process_frame
	var corner: Button = current_scene.get_node("LanguageButton")
	var start: Button = current_scene.get_node("Buttons/Start")
	_check(corner.text == "L: ENGLISH" and start.atr(start.text) == "NYTT SPEL", "norsk meny med engelsk knapp")
	await _tap(KEY_L)
	_check(corner.text == "L: NORSK" and start.atr(start.text) == "NEW GAME", "L byter til engelsk med ein gong")
	_check(current_scene.get_node("SettingsButtons/Music").text.begins_with("MUSIC"), "òg tekstane som er sette i kode")
	_check(language._load_choice() == "en", "valet blir hugsa")
	corner.pressed.emit()
	_check(corner.text == "L: ENGLISH" and language._load_choice() == "nn", "musa byter attende")
	current_scene.get_node("SettingsButtons/Language").pressed.emit()
	_check(corner.text == "L: NORSK", "valet under Innstillingar verkar")

	# Spelet på engelsk
	current_scene._start(1, false)
	for i in 5:
		await process_frame
	_check(current_scene.get_node("Hud/Notice").text == "LEVEL 1: SNOWY WOODS", "brettnamnet på engelsk")
	_check(current_scene.get_node("Hud/Score").text == "SCORE 00000", "poenga på engelsk")

	DirAccess.remove_absolute(CHOICE)
	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(1 if _failures else 0)
