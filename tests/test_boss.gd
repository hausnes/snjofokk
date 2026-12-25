extends SceneTree
## Test av bosskampen. Køyr frå prosjektmappa:
##   godot --headless --fixed-fps 60 --script tests/test_boss.gd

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


func _run() -> void:
	# Heile brettet i vanleg fart, med nok liv til å kome fram.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(2)  # vent til _ready() er køyrd
	main.lives = 999
	var frames := 0
	while main._boss == null and frames < 6000:
		await physics_frame
		frames += 1
	var end: float = main._level_end()
	_check(main._boss != null, "bossen kjem etter %d sekund" % (frames / 60))
	await _wait(200)
	_check(main.get_node("Camera2D").position.y == end, "skjermen er frosen")
	main.queue_free()
	await _wait(5)

	# Rett til bossen.
	main = load("res://scenes/main.tscn").instantiate()
	main.start_at_boss = true
	root.add_child(main)
	await _wait(5)
	# Utan typane Boss og Player: testen blir kompilert før autoloaden Sound finst.
	var boss: Node2D = main._boss
	var player: Node2D = main.get_node("World/Player")
	boss.take_hit()
	_check(boss._health == boss.max_health, "lokket vernar bossen")

	# Eksplosjonen treffer innanfor ringen, ikkje utanfor.
	main.lives = 3
	player.position = Vector2(112, end + 208)
	main._explode(player.position + Vector2(60, 0), true)
	await _wait(20)
	_check(main.lives == 3, "trygt utanfor eksplosjonen")
	main._explode(player.position + Vector2(20, 0), true)
	await _wait(20)
	_check(main.lives == 2, "eksplosjonen tek eitt liv")
	var logs := get_nodes_in_group("breakable").size()
	main._explode(get_first_node_in_group("breakable").global_position, true)
	await _wait(20)
	_check(get_nodes_in_group("breakable").size() == logs - 1, "eksplosjonen knuser vedstabelen")

	# Tel angrep gjennom ein roleg og ein sint runde.
	main.lives = 999
	var seen := {"flyers": 0, "bombs": 0, "lowest": -INF}
	boss.flyer_thrown.connect(func(_a, _b): seen.flyers += 1)
	boss.bomb_thrown.connect(func(_a, _b, _c): seen.bombs += 1)
	for phase in ["roleg", "sint"]:
		if phase == "sint":
			boss._health = boss.max_health / 2
		seen.flyers = 0
		seen.bombs = 0
		seen.lowest = -INF
		for i in 1300:
			await physics_frame
			seen.lowest = maxf(seen.lowest, boss.position.y)
		_check(seen.flyers > 0 and seen.bombs > 0 and seen.lowest > end + 200, "alle tre angrepa, " + phase)

	# Eit ekte kast skal skade den opne bossen.
	while not boss._open:
		await physics_frame
	var before: int = boss._health
	main._launch(boss.global_position + Vector2(0, 40), Vector2.UP, main.SNOWBALL_SCENE, main._snowballs)
	await _wait(12)
	_check(boss._health == before - 1, "snøball skadar open boss")

	# Siger.
	while not boss._open:
		await physics_frame
	var score: int = main.score
	while boss._health > 0:
		boss.take_hit()
	boss.take_hit()
	_check(main.score == score + boss.points, "bosspoeng éin gong")
	await _wait(5)
	var lives: int = main.lives
	await _wait(200)
	_check(main.lives == lives, "nissen er trygg etter sigeren")
	_check(paused and main.get_node("Hud/Message").visible, "sigersmelding")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
