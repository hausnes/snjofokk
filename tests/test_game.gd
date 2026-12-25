extends SceneTree
## Enkel test utan vindauge. Køyr frå prosjektmappa:
##   godot --headless --fixed-fps 60 --script tests/test_game.gd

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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0  # stå i ro medan me testar styringa
	root.add_child(main)
	await _wait(2)
	var player: Node2D = main.get_node("World/Player")
	var balls: Node = main.get_node("Camera2D/Snowballs")

	# Alle handlingane må ha både tastatur og handkontroll.
	for action in ["move_left", "move_right", "move_up", "move_down",
			"throw_left", "throw_center", "throw_right"]:
		var events := InputMap.action_get_events(action)
		_check(events.any(func(e): return e is InputEventKey)
			and events.any(func(e): return e is InputEventJoypadButton), action + " har tast og knapp")

	var start := player.position
	Input.action_press("move_left")
	Input.action_press("move_up")
	await _wait(20)
	_check(player.position.x < start.x and player.position.y < start.y, "går på skrå")
	await _wait(300)
	_check(player.position.is_equal_approx(Vector2(8, 10)), "stoppar ved skjermkanten")
	Input.action_release("move_left")
	Input.action_release("move_up")
	player.position = Vector2(112, 208)

	# [venstre, midten, høgre] -> forventa retningar
	var a := Vector2(-1, -1).normalized()
	var b := Vector2(1, -1).normalized()
	var cases := [
		[[true, false, false], [a]], [[false, true, false], [Vector2.UP]],
		[[false, false, true], [b]], [[true, true, false], [Vector2.LEFT]],
		[[false, true, true], [Vector2.RIGHT]], [[true, false, true], [a, b]],
		[[true, true, true], [a, Vector2.UP, b]],
	]
	var names := ["throw_left", "throw_center", "throw_right"]
	for case in cases:
		for i in 3:
			if case[0][i]:
				Input.action_press(names[i])
		await _wait(5)
		var got := balls.get_children().map(func(ball): return ball.direction)
		_check(got == case[1], "kast %s" % [case[0]])
		for action in names:
			Input.action_release(action)
		for ball in balls.get_children():
			ball.queue_free()
		await _wait(20)

	# Held X og trykkjer Z eller C seinare: skal gje skråkast, ikkje sidekast.
	for case in [["throw_left", a], ["throw_right", b]]:
		Input.action_press("throw_center")
		await _wait(20)
		Input.action_press(case[0])
		await _wait(1)
		for ball in balls.get_children():
			ball.queue_free()
		await _wait(20)
		var got := balls.get_children().map(func(ball): return ball.direction)
		_check(not got.is_empty() and got.all(func(d): return d == case[1]),
			"byte frå midten til " + case[0])
		Input.action_release(case[0])
		await _wait(20)
		_check(balls.get_children().back().direction == Vector2.UP, "attende til midten")
		Input.action_release("throw_center")
		for ball in balls.get_children():
			ball.queue_free()
		await _wait(20)

	# To bilete mellom trykka er framleis ein kombinasjon.
	Input.action_press("throw_center")
	await _wait(2)
	Input.action_press("throw_left")
	await _wait(18)
	_check(balls.get_children().back().direction == Vector2.LEFT, "nesten samtidig gir sidekast")

	Input.action_release("throw_center")
	Input.action_release("throw_left")
	await _test_world(main, player)

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)


func _test_world(main: Node, player: Node2D) -> void:
	var camera: Camera2D = main.get_node("Camera2D")

	# Ein snøball rett fram skal ta seljaren og gje poeng.
	player.position = Vector2(112, 208)
	var enemy: Node2D = main.spawn("S", Vector2(112, 120))
	Input.action_press("throw_center")
	await _wait(40)
	Input.action_release("throw_center")
	_check(not is_instance_valid(enemy) or enemy.is_queued_for_deletion() or enemy._defeated, "snøball tek fienden")
	_check(main.score == 100, "poeng for fienden")

	# Eit tre skal stoppe snøballen, så fienden bak er trygg.
	await _wait(60)
	var tree: Node2D = main.spawn("T", Vector2(112, 150))
	enemy = main.spawn("S", Vector2(112, 60))
	enemy.walk_speed = 0.0
	Input.action_press("throw_center")
	await _wait(40)
	Input.action_release("throw_center")
	_check(is_instance_valid(enemy) and not enemy._defeated, "tre stoppar snøballen")
	enemy.queue_free()

	# Skrolling: nissen følgjer med, og blir klemd når treet er i vegen.
	await _wait(60)
	main.lives = 3
	tree.position = Vector2(30, 0)
	player.position = Vector2(112, 208)
	main.scroll_speed = 60.0
	await _wait(60)
	_check(camera.position.y < -50.0, "kameraet skrollar")
	_check(is_equal_approx(player.position.y - camera.position.y, 208.0), "nissen følgjer kameraet")
	tree.position = player.position + Vector2(0, -20)
	await _wait(80)
	_check(main.lives == 2, "klemd nissen mistar nøyaktig eitt liv")
	_check(player.position.y < camera.position.y + 256.0, "nissen er attende på skjermen")
	main.scroll_speed = 0.0

	# Tre treff gir spelet slutt.
	main.lives = 1
	await _wait(130)  # vent til nissen ikkje lenger er usårbar
	if not paused:
		main.spawn("S", player.position)
		await _wait(5)
	_check(main.lives == 0 and paused, "siste treff gir spelet slutt")
