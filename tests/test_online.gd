extends SceneTree
## Test av den globale rekordlista, mot ein falsk Firestore på eiga maskin:
##   godot --headless --fixed-fps 60 --script tests/test_online.gd

const PORT := 18473
const PENDING := "user://test_pending.json"
const LOCAL := "user://test_online_highscores.json"

var _failures := 0
var _online: Node

# Den falske tenaren
var _server := TCPServer.new()
var _peers := []  # [samband, mottekne bytes]
var _documents := {}
var _fail_code := 0
var _lose_answer := false  # lagre, men svar med feil


func _initialize() -> void:
	_run()


func _check(ok: bool, label: String) -> void:
	print("OK    " if ok else "FEIL  ", label)
	if not ok:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _settle() -> void:
	await process_frame
	while _online._busy:
		await process_frame


func _tap(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _wait(4)


# --- Falsk Firestore ---

func _process(_delta: float) -> bool:
	while _server.is_connection_available():
		_peers.append([_server.take_connection(), PackedByteArray()])
	for peer in _peers.duplicate():
		var stream: StreamPeerTCP = peer[0]
		stream.poll()
		var count := stream.get_available_bytes()
		if count > 0:
			peer[1].append_array(stream.get_data(count)[1])
		var text: String = peer[1].get_string_from_utf8()
		var split := text.find("\r\n\r\n")
		if split == -1:
			continue
		var length := 0
		for line in text.left(split).split("\r\n"):
			if line.to_lower().begins_with("content-length:"):
				length = int(line.get_slice(":", 1))
		if peer[1].size() < split + 4 + length:
			continue
		var answer := _answer(text.get_slice(" ", 1), JSON.parse_string(text.substr(split + 4)))
		var body := JSON.stringify(answer[1]).to_utf8_buffer()
		stream.put_data(("HTTP/1.1 %d X\r\nContent-Type: application/json\r\nContent-Length: %d\r\nConnection: close\r\n\r\n"
			% [answer[0], body.size()]).to_utf8_buffer() + body)
		_peers.erase(peer)
		_closing.append(stream)
	return false


var _closing := []  # hald sambanda i live til svaret er framme


func _answer(url: String, body: Dictionary) -> Array:
	if _fail_code:
		return [_fail_code, {}]
	if ":commit" in url:
		var write: Dictionary = body.writes[0]
		var id: String = write.update.name.get_file()
		if _documents.has(id):
			return [409, {}]
		var fields: Dictionary = write.update.fields
		fields[write.updateTransforms[0].fieldPath] = {"timestampValue": "2026-12-26T12:00:%02dZ" % _documents.size()}
		_documents[id] = {"name": write.update.name, "fields": fields}
		return [503 if _lose_answer else 200, {}]
	var rows := _documents.values()
	rows.sort_custom(func(a, b): return int(a.fields.score.integerValue) > int(b.fields.score.integerValue))
	if rows.is_empty():
		return [200, [{"readTime": "x"}]]
	return [200, rows.slice(0, body.structuredQuery.limit).map(func(row): return {"document": row})]


# --- Testane ---

func _run() -> void:
	await process_frame
	_online = root.get_node("Online")
	_check(not _online.active, "avslått under testing, så den ekte lista er trygg")
	_check(_server.listen(PORT, "127.0.0.1") == OK, "falsk tenar er oppe")
	_online.base_url = "http://127.0.0.1:%d" % PORT
	_online.project = "test"
	_online.pending_path = PENDING
	_online._http.timeout = 0.0  # klokka går for fort med --fixed-fps
	_online.active = true
	DirAccess.remove_absolute(PENDING)

	_online.refresh()
	await _settle()
	_check(_online.status == _online.Status.READY and _online.top.is_empty(), "tom liste")

	_online.submit("ÆØÅ", 4200, 2)
	await _settle()
	var row: Dictionary = _online.top[0]
	_check(row.name == "ÆØÅ" and row.score == 4200 and row.level == 2 and row.id == _online.last_id, "send og hent")
	_check(_online._read_pending().is_empty(), "køen er tom etterpå")
	_online.submit("NYE", 4200, 1)
	_online.submit("TOP", 9000, 2)  # medan den fyrste er på veg
	await _settle()
	_check(_online.top.map(func(r): return r.name) == ["TOP", "ÆØÅ", "NYE"], "sortert, og eldst fyrst ved likt")

	_fail_code = 503
	_online.submit("NED", 5000, 1)
	await _settle()
	_check(_online.status == _online.Status.FAILED and _online._read_pending().size() == 1, "tenar nede: rekorden ventar")
	_check(_online.top.size() == 3, "den gamle lista står medan nettet er nede")
	_fail_code = 0
	_online.refresh()
	await _settle()
	_check(_online.top[1].name == "NED" and _online._read_pending().is_empty(), "sendt når tenaren er oppe att")

	_lose_answer = true
	_online.submit("DOB", 6000, 1)
	await _settle()
	_lose_answer = false
	_online.refresh()
	await _settle()
	_check(_documents.size() == 5 and _online._read_pending().is_empty(), "tapt svar gir ikkje dobbel rekord")

	_fail_code = 403
	_online.submit("NEI", 100, 1)
	await _settle()
	_check(_online._read_pending().is_empty(), "avvist rekord blir ikkje send i det uendelege")
	_fail_code = 0

	_online.base_url = "http://127.0.0.1:1"
	_online.submit("AVK", 7000, 1)
	await _settle()
	_check(_online.status == _online.Status.FAILED and _online._read_pending().size() == 1, "utan nett: rekorden ventar")
	_online.base_url = "http://127.0.0.1:%d" % PORT

	# Heile vegen: tap, initialar, lokal liste, så den globale.
	var scores = load("res://scripts/highscores.gd")
	scores.path = LOCAL
	DirAccess.remove_absolute(LOCAL)
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(5)
	current_scene.score = 8000
	current_scene.lives = 1
	current_scene._player.died.emit()
	await _wait(60)
	for i in 3:
		await _tap(KEY_X)
	await _settle()
	var panel: Control = current_scene.get_node("Hud/Highscores")
	_check(panel.get_node("Tabs").text == "< DENNE MASKINA >", "eiga liste fyrst etter spelet")
	await _tap(KEY_RIGHT)
	_check(panel.get_node("Tabs").text == "< HEILE VERDA >", "høgre byter til den globale")
	_check(_online.top[1].score == 8000 and _online.top[1].id == _online.last_id, "rekorden kom fram")
	_check(_online.top[2].name == "AVK", "og den som venta, kom med")
	paused = false

	# Taket i reglane må halde for det beste som er mogleg.
	var best := 0
	var main_script = load("res://scripts/main.gd")
	for level in main_script.LEVELS.values():
		var enemies: Dictionary = main_script.ENEMY_SCENES.duplicate()
		enemies.merge(level.get_script_constant_map().get("ENEMIES", {}), true)
		for line in level.ROWS:
			for symbol in line[1]:
				if enemies.has(symbol):
					var enemy: Node = enemies[symbol].instantiate()
					best += enemy.points
					enemy.free()
		var boss: Node = level.BOSS.instantiate()
		best += boss.points
		boss.free()
	var rules := FileAccess.get_file_as_string("res://firestore.rules")
	var max_level := RegEx.create_from_string("level <= (\\d+)").search(rules)
	_check(int(max_level.get_string(1)) == main_script.LEVELS.size(), "reglane kjenner alle bretta")
	var rule := RegEx.create_from_string("score <= (\\d+)").search(rules)
	print("      beste moglege: ", best)
	_check(best <= int(rule.get_string(1)), "taket i firestore.rules er høgt nok")

	DirAccess.remove_absolute(LOCAL)
	DirAccess.remove_absolute(PENDING)
	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
