extends SceneTree
## Test av brett 2: samleband, nye fiendar, Overpakkaren og overgangen mellom brett.
##   godot --headless --fixed-fps 60 --script tests/test_level2.gd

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


func _start(practice: bool, scroll := 30.0) -> Node:
	if current_scene:
		current_scene.free()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.practice_boss = practice
	main.scroll_speed = scroll
	root.add_child(main)
	current_scene = main
	await _wait(3)
	return main


func _run() -> void:
	await process_frame
	var main_script = load("res://scripts/main.gd")
	main_script.level_number = 2
	var main: Node = await _start(false, 0.0)
	var player: Node2D = main._player

	var valid := true
	var last := 0
	for row in main._level.ROWS:
		valid = valid and row[1].length() == 14 and row[0] > last
		last = row[0]
		for symbol in row[1]:
			valid = valid and (symbol in ".<>" or main._scenes.has(symbol) or main.PICKUPS.has(symbol))
	_check(valid, "brettfila er gyldig")

	# Samlebandet dreg nissen, men ikkje gjennom ei hylle.
	player.position = Vector2(60, 200)
	main._spawn_row(">>>>>>>>>>>>>>", 200.0)
	await _wait(60)
	_check(absf(player.position.x - 102.0) < 4.0, "bandet dreg nissen mot høgre")
	var shelf: Node2D = main.spawn("T", Vector2(140, 203))
	await _wait(90)
	_check(player.position.x < 126.0, "hylla held att nissen på bandet")
	get_nodes_in_group("belts")[0].reverse()
	await _wait(30)
	_check(player.position.x < 112.0, "bandet kan snu")
	shelf.queue_free()
	for belt in get_nodes_in_group("belts"):
		belt.queue_free()

	# Skannaren: hylla stoppar strålen, utan hylle treffer han.
	player.position = Vector2(112, 200)
	main.lives = 9
	shelf = main.spawn("T", Vector2(112, 140))
	var scanner: Node2D = main.spawn("L", Vector2(112, 60))
	await _wait(120)
	_check(main.lives == 9, "hylla stoppar laseren")
	shelf.queue_free()
	await _wait(140)
	_check(main.lives == 8, "laseren treffer utan dekning")
	scanner.take_hit()
	scanner.take_hit()
	_check(scanner._defeated and main.score == 200, "skannaren toler to treff")

	# Teiprullen sprett og blir verande på skjermen, før han gir seg.
	main.lives = 99
	var roll: Node2D = main.spawn("O", Vector2(40, 60))
	var inside := true
	for i in 360:
		await physics_frame
		inside = inside and Rect2(-4, 0, 232, 260).has_point(roll.position)
	_check(inside, "teiprullen held seg på skjermen")
	await _wait(500)
	_check(not is_instance_valid(roll), "teiprullen forsvinn etterpå")

	# Heile brettet i vanleg fart.
	main = await _start(false)
	main.lives = 999
	var frames := 0
	while main._boss == null and frames < 7000:
		await physics_frame
		frames += 1
	_check(main._boss != null and main._boss.display_name == "OVERPAKKAREN", "bossen kjem etter %d sekund" % (frames / 60))

	# Overpakkaren: berre den opne luka tek skade.
	main = await _start(true)
	main.lives = 999
	var boss: Node2D = main._boss
	var seen := {"gifts": 0, "rolls": 0, "lasers": 0}
	boss.gift_dropped.connect(func(_a): seen.gifts += 1)
	boss.minion_released.connect(func(_a, _b): seen.rolls += 1)
	boss.child_entered_tree.connect(func(node): if node.name.contains("Laser"): seen.lasers += 1)
	while not boss._open:
		await physics_frame
	boss.take_hit(5)
	_check(boss._health == boss.max_health, "maskina toler alt utanfor luka")
	main._launch(boss._hatch.global_position + Vector2(0, 40), Vector2.UP, main.SNOWBALL_SCENE, main._snowballs)
	await _wait(12)
	_check(boss._health == boss.max_health - 1, "snøball i open luke skadar")
	for phase in ["roleg", "sint"]:
		if phase == "sint":
			boss._health = boss.max_health / 2
		seen.gifts = 0
		seen.rolls = 0
		seen.lasers = 0
		await _wait(1500)
		_check(seen.gifts > 0 and seen.rolls > 0 and seen.lasers > 0, "alle tre angrepa, %s %s" % [phase, seen])
	_check(get_nodes_in_group("belts").all(func(b): return b.speed > 50.0), "sint boss set opp farten på banda")
	while not boss._open:
		await physics_frame
	boss.hit_hatch(99)
	await _wait(460)
	_check(paused and get_nodes_in_group("tape_rolls").is_empty(), "siger ryddar opp")

	# Frå brett 1 til 2 med poeng og utstyr.
	paused = false
	main_script.level_number = 1
	main = await _start(false, 0.0)
	main.score = 4200
	main.lives = 5
	main._player.sock_level = 2
	main._player.giants = 3
	main._on_boss_gone()
	await _wait(300)
	_check(main.get_node("Hud/Message/Title").text == "BRETT 1 KLART!", "melding mellom bretta")
	main._restart()
	await _wait(5)
	main = current_scene
	_check(main.level_number == 2 and main.score == 4200 and main.lives == 5
		and main._player.sock_level == 2 and main._player.giants == 3, "poeng og utstyr følgjer med")
	main.score = 0  # utan rekord kjem meldinga rett etter dansen
	main._on_boss_gone()
	await _wait(300)
	_check(main.get_node("Hud/Story").visible, "avslutning etter siste boss")
	main.get_node("Hud/Story").skip()
	await _wait(5)
	_check(main.get_node("Hud/Message/Title").text == "JULA ER REDDA!", "slutten etter brett 2")
	main._restart()
	await _wait(5)
	_check(current_scene.level_number == 1 and current_scene.score == 0, "nytt spel frå brett 1")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
