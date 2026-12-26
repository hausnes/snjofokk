extends SceneTree
## Test av snøsprut og fotspor:
##   godot --headless --fixed-fps 60 --script tests/test_effects.gd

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


func _splashes(main: Node) -> Array:
	return main._world.get_children().filter(func(node): return node is CPUParticles2D)


func _run() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0
	root.add_child(main)
	await _wait(3)
	var player: Node2D = main._player
	var prints: Node2D = main.get_node("Footprints")

	# Snøball mot tre: sprut attende mot nissen, og så er alt rydda.
	main.spawn("T", Vector2(112, 150))
	Input.action_press("throw_center")
	await _wait(3)
	Input.action_release("throw_center")
	var seen: Array = []
	for i in 30:
		await physics_frame
		if seen.is_empty():
			seen = _splashes(main)
			if not seen.is_empty():
				_check(seen[0].direction.y > 0.0 and seen[0].emitting, "spruten går attende")
	_check(seen.size() == 1, "eitt treff gir éin sprut")
	await _wait(60)
	_check(_splashes(main).is_empty(), "spruten ryddar opp etter seg")
	main._explode(Vector2(40, 60), true)
	_check(_splashes(main).size() == 1 and _splashes(main)[0].amount > 20, "eksplosjonar sprutar meir")

	_check(prints._prints.is_empty(), "ingen spor når nissen står")
	Input.action_press("move_right")
	await _wait(40)
	Input.action_release("move_right")
	var count: int = prints._prints.size()
	_check(count >= 5 and count <= 9, "gåing set spor (%d)" % count)
	var heights := {}
	for step in prints._prints:
		heights[roundi(step.at.y)] = true
	_check(heights.size() == 2, "venstre og høgre fot")
	player.position = Vector2(30, 100)
	await _wait(3)
	_check(prints._prints.size() == count, "nytt liv ein annan stad set ikkje spor")

	# Fiendar som går set spor, dronen gjer det ikkje.
	main.lives = 99
	await _wait(310)
	_check(prints._prints.is_empty(), "spora forsvinn")
	main.spawn("D", Vector2(180, 60))
	await _wait(60)
	_check(prints._prints.is_empty(), "dronen set ikkje spor")
	var seller: Node2D = main.spawn("S", Vector2(180, 40))
	await _wait(60)
	_check(not prints._prints.is_empty(), "seljaren set spor")
	seller.free()
	await _wait(3)
	_check(prints._last_step.size() == 1, "sletta fiendar blir gløymde")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
