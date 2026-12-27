extends SceneTree
## Test av brett 3: Feberdraumen, dei sjuke fiendane og Omgangssjuka.
##   godot --headless --fixed-fps 60 --script tests/test_level3.gd

var _failures := 0


func _initialize() -> void:
	_run()


func _check(ok: bool, label: String) -> void:
	print("OK    " if ok else "FEIL  ", label)
	if not ok:
		_failures += 1


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _start(level: int, practice: bool, scroll := 30.0) -> Node:
	paused = false
	if current_scene:
		current_scene.free()
	load("res://scripts/main.gd").level_number = level
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.practice_boss = practice
	main.scroll_speed = scroll
	root.add_child(main)
	current_scene = main
	await _wait(3)
	return main


## Kor langt nissen glir etter at knappen er sleppt.
func _slide(player: Node2D) -> float:
	player.position = Vector2(82, 200)  # spring inn i dammen utanfrå
	Input.action_press("move_right")
	await _wait(12)
	Input.action_release("move_right")
	var x := player.position.x
	await _wait(30)
	return player.position.x - x


func _run() -> void:
	await process_frame
	load("res://scripts/story.gd").path = "user://test_level3_story.cfg"
	load("res://scripts/highscores.gd").path = "user://test_level3_scores.json"
	var main: Node = await _start(3, false, 0.0)
	var player: Node2D = main._player
	main.lives = 99

	var valid := true
	var last := 0
	for row in main._level.ROWS:
		valid = valid and row[1].length() == 14 and row[0] > last
		last = row[0]
		for symbol in row[1]:
			valid = valid and (symbol == "." or main._scenes.has(symbol) or main.PICKUPS.has(symbol))
	_check(valid, "brettfila er gyldig")

	# Sleip dam
	var dry := await _slide(player)
	var puddle: Node2D = main.spawn("W", Vector2(112, 200))
	await _wait(3)
	var wet := await _slide(player)
	_check(dry < 1.0 and wet > 5.0, "dammen er sleip (%.1f mot %.1f pikslar)" % [wet, dry])
	puddle.free()

	# Basillen nys, og kasta er grøne
	player.position = Vector2(20, 230)
	var germ: Node2D = main.spawn("S", Vector2(180, 60))
	await _wait(110)
	_check(main._flyers.get_children().any(func(n): return n.name.contains("Snot")), "basillen nys snørr")
	germ.free()

	# Viruset smittar
	var score: int = main.score
	var virus: Node2D = main.spawn("R", Vector2(112, 60))
	virus.take_hit(3)
	await _wait(3)
	var small: Array = main._world.get_children().filter(func(n): return n.get("walk_speed") == 42.0)
	_check(small.size() == 2 and main.score == score + 350, "viruset deler seg i to")
	for part in small:
		part.take_hit()
	await _wait(30)
	small = main._world.get_children().filter(func(n): return n.get("walk_speed") == 42.0)
	_check(small.is_empty() and main.score == score + 350, "dei små deler seg ikkje, og gir ikkje poeng")

	# Spydrona legg att dammar som tørkar
	player.position = Vector2(112, 200)
	var drone: Node2D = main.spawn("D", Vector2(112, 40))
	for i in 400:
		await physics_frame
		if get_node_count_in_group("puddles") > 0:
			break
	_check(get_node_count_in_group("puddles") > 0, "gørra legg att ein dam")
	drone.free()
	await _wait(480)
	_check(get_node_count_in_group("puddles") == 0, "dammen tørkar")

	# Termometeret stig før det skyt
	var thermometer: Node2D = main.spawn("L", Vector2(30, 60))
	var frames := {}
	for i in 200:
		await physics_frame
		frames[thermometer._sprite.frame] = true
	_check(frames.size() == 4, "kvikksølvet stig")
	thermometer.free()

	# Heile brettet i vanleg fart
	main = await _start(3, false)
	main.lives = 999
	var steps := 0
	while main._boss == null and steps < 7000:
		await physics_frame
		steps += 1
	_check(main._boss != null and main._boss.display_name == "OMGANGSSJUKA", "bossen kjem etter %d sekund" % (steps / 60))

	# Omgangane
	main = await _start(3, true)
	main.lives = 999
	var boss: Node2D = main._boss
	var seen := {"flyers": 0, "bombs": 0, "rolls": 0, "streams": 0}
	var notices := []
	boss.flyer_thrown.connect(func(_a, _b): seen.flyers += 1)
	boss.bomb_thrown.connect(func(_a, _b, _c): seen.bombs += 1)
	boss.minion_released.connect(func(_a, _b): seen.rolls += 1)
	boss.child_entered_tree.connect(func(node): if node.name.contains("Stream"): seen.streams += 1)
	boss.announced.connect(func(text): notices.append(text))
	await _wait(900)
	_check(seen.flyers > 0 and seen.bombs > 0 and seen.rolls == 0, "omgang 1: kvalme")
	boss._health = int(boss.max_health * 0.6)
	var lowest := 0.0
	for i in 1300:
		await physics_frame
		lowest = maxf(lowest, boss.position.y - boss.arena.position.y)
	_check(seen.rolls > 0 and lowest > 200.0, "omgang 2: dorullar og køyring")
	boss._health = int(boss.max_health * 0.3)
	var pulled := false
	for i in 1500:
		await physics_frame
		pulled = pulled or boss._flushing
	_check(seen.streams >= 2 and pulled, "omgang 3: begge endar")
	_check(notices.size() == 3 and notices[2] == "OMGANG 3\nBEGGE ENDAR", "kvar omgang blir ropt opp")

	# Strålen skadar, men den andre sida er trygg
	main = await _start(3, true)
	boss = main._boss
	main.lives = 999
	while not boss._open:
		await physics_frame
	boss._tween.kill()  # stopp den vanlege kampen
	boss.position = main._camera.position + Vector2(112, 66)
	for safe in [false, true]:
		player = main._player
		player.position = main._camera.position + Vector2(60, 190)
		player._invulnerable_left = 0.0
		main.lives = 99
		var side := 1.0 if safe else -1.0
		var stream: Node2D = boss.STREAM_SCENE.instantiate()
		stream.position = boss.MOUTH
		boss.add_child(stream)
		for i in 60:
			stream.rotation = boss._stream_angle(lerpf(side * boss.WIDE, -side * boss.PAST, i / 60.0))
			await physics_frame
		stream.free()
		_check((main.lives == 99) == safe, "trygg på den andre sida" if safe else "strålen treffer")

	# Siger midt i strålen ryddar opp, og ingen virus deler seg etterpå
	boss._open = true
	main.spawn("R", main._camera.position + Vector2(40, 60))
	boss._stream = boss.STREAM_SCENE.instantiate()
	boss.add_child(boss._stream)
	boss._flushing = true
	boss.take_hit(99)
	await _wait(40)
	_check(not is_instance_valid(boss._stream) and not boss._flushing, "strålen stoppar når ho er slått")
	_check(not main._world.get_children().any(func(n): return n is CharacterBody2D and n != main._player and n != boss),
		"ingen fiendar att")

	# Frå brett 2 til 3, med mellomhistorie, og så avslutninga
	main = await _start(2, false, 0.0)
	main.score = 700
	main._on_boss_gone()
	await _wait(300)
	main._on_restart_requested()
	await _wait(5)
	_check(main.get_node("Hud/Story").visible, "mellomhistoria kjem før brett 3")
	main.get_node("Hud/Story").skip()
	await _wait(8)
	main = current_scene
	_check(main.level_number == 3 and main.score == 700 and not paused, "så startar brett 3")
	main.score = 0  # utan rekord kjem meldinga rett etter historia
	main._on_boss_gone()
	await _wait(300)
	_check(main.get_node("Hud/Story").visible, "avslutning etter siste boss")
	main.get_node("Hud/Story").skip()
	await _wait(5)
	_check(main.get_node("Hud/Message/Title").text == "JULA ER REDDA!", "slutten etter brett 3")
	main._on_restart_requested()
	await _wait(8)
	_check(current_scene.level_number == 1 and current_scene.score == 0, "nytt spel frå brett 1")

	DirAccess.remove_absolute("user://test_level3_story.cfg")
	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
