extends SceneTree
## Test av at fiendar og bossar viser kva som skjer:
##   godot --headless --fixed-fps 60 --script tests/test_reactions.gd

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


func _start_boss(level: int) -> Node:
	load("res://scripts/main.gd").level_number = level
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.start_at_boss = true
	root.add_child(main)
	await _wait(5)
	main.lives = 999
	while not main._boss._open:
		await physics_frame
	return main


func _smoking(boss: Node) -> bool:
	return boss.get_children().any(func(c): return c.is_in_group("smoke") and c.emitting)


func _run() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0
	root.add_child(main)
	await _wait(3)
	main.lives = 99

	# Seljaren løftar lappen før kastet, kvar gong.
	var seller: Node2D = main.spawn("S", Vector2(60, 40))
	var state := {"windup": 0, "thrown": 0, "warned": 0}
	seller.flyer_thrown.connect(func(_a, _b):
		state.thrown += 1
		if state.windup >= 20:
			state.warned += 1
		state.windup = 0)
	var released := false
	for i in 300:
		await physics_frame
		if seller._sprite.frame == 3:
			state.windup += 1
		released = released or seller._sprite.frame == 4
	_check(state.thrown >= 2 and state.warned == state.thrown, "lappen er i vêret før kvart kast")
	_check(released, "armen går fram i kastet")
	main.free()

	# Direktør Rabatt
	main = await _start_boss(1)
	var boss: Node2D = main._boss
	await _wait(2)
	_check(boss._sprite.frame_coords == Vector2i(1, 0), "open og velstelt")
	boss.take_hit()
	await _wait(3)
	_check(boss._sprite.frame_coords.x == 2, "skrik når han blir treft")
	await _wait(15)
	_check(boss._sprite.frame_coords.x != 2, "roar seg ned att")
	_check(not _smoking(boss), "ryk ikkje med god helse")
	boss._open = true
	boss.take_hit(14)
	await _wait(2)
	_check(boss._sprite.frame_coords.y == 1, "pjusk etter ein tredel")
	boss._open = true
	boss.take_hit(12)
	await _wait(2)
	_check(boss._sprite.frame_coords.y == 2 and _smoking(boss), "heilt pjusk og ryk mot slutten")
	main.free()

	# Overpakkaren
	main = await _start_boss(2)
	boss = main._boss
	boss.take_hit()
	await _wait(2)
	_check(boss._sprite.frame == 0, "treff utanfor luka gjer ikkje vondt")
	boss._open = true
	boss.hit_hatch(1)
	await _wait(2)
	_check(boss._sprite.frame == 1, "knip auga saman ved treff i luka")
	boss._open = true
	boss.hit_hatch(20)
	await _wait(15)
	_check(boss._sprite.frame == 2 and not _smoking(boss), "sprekker under halv helse")
	boss._open = true
	boss.hit_hatch(8)
	await _wait(2)
	_check(_smoking(boss), "ryk mot slutten")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
