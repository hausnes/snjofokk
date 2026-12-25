extends SceneTree
## Test av oppgraderingar, kjempesnøball og dei vanskelege fiendane:
##   godot --headless --fixed-fps 60 --script tests/test_upgrades.gd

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
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0
	root.add_child(main)
	await _wait(2)
	var player: Node2D = main._player

	# Brettfila: rett lengd, kjende teikn og stigande avstand.
	var level = load("res://scripts/level_1.gd")
	var valid := true
	var last := 0
	for row in level.ROWS:
		valid = valid and row[1].length() == 14 and row[0] > last
		last = row[0]
		for symbol in row[1]:
			valid = valid and (symbol == "." or main.LEVEL_SCENES.has(symbol) or main.PICKUPS.has(symbol))
	_check(valid, "brettfila er gyldig")

	for symbol in ["U", "U", "U", "M", "P", "K", "B"]:
		main.spawn(symbol, player.position)
		await _wait(4)
	_check(player.sock_level == 2, "sokkar stoppar på to hakk")
	_check(player.mitten_level == 1 and player.has_kicksled, "vottar og spark")
	_check(main.lives == 4 and player.giants == 1, "kakao og kjempesnøball")

	# Sparken tek fyrste treffet, det neste kostar eit liv og eitt hakk.
	var seller: Node2D = main.spawn("S", player.position)
	seller.set_physics_process(false)  # stå i ro, så han framleis er borti nissen
	await _wait(5)
	_check(main.lives == 4 and not player.has_kicksled, "sparken tek støyten")
	await _wait(100)
	_check(main.lives == 3 and player.sock_level == 1, "neste treff kostar liv og hakk")
	for node in main._world.get_children():
		if node != player:
			node.queue_free()
	await _wait(140)

	# Kjempesnøballen tek alle i ringen, men ikkje nissen.
	player.position = Vector2(112, 200)
	var robots: Array = [main.spawn("R", Vector2(100, 90)), main.spawn("R", Vector2(124, 90))]
	for robot in robots:
		robot.set_physics_process(false)
	Input.action_press("throw_giant")
	await _wait(2)
	Input.action_release("throw_giant")
	await _wait(60)
	_check(robots.all(func(r): return not is_instance_valid(r)), "kjempesnøballen tek begge robotane")
	_check(player.giants == 0, "kjempesnøballen er brukt")
	var lives: int = main.lives
	main._explode(player.position, true, true)
	await _wait(20)
	_check(main.lives == lives, "nissen toler sin eigen eksplosjon")

	# Robotnissen toler to snøballar, og spring mot nissen.
	var robot: Node2D = main.spawn("R", Vector2(112, 60))
	robot.take_hit()
	robot.take_hit()
	_check(not robot._defeated, "robotnissen toler to treff")
	var dashed := false
	for i in 200:
		await physics_frame
		if is_instance_valid(robot):
			dashed = dashed or robot._state == robot.State.DASH
	_check(dashed, "robotnissen spring til")
	if is_instance_valid(robot):
		robot.queue_free()

	# Dronen slepp tre kjempesnøballar og flyg sin veg.
	main.lives = 99
	var bombs := [0]
	var drone: Node2D = main.spawn("D", Vector2(60, -16))
	drone.bomb_thrown.connect(func(_a, _b, _c): bombs[0] += 1)
	await _wait(800)
	_check(bombs[0] == 3 and not is_instance_valid(drone), "dronen slepp tre og flyg vekk")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
