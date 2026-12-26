extends SceneTree
## Test av at nissen reagerer på det som skjer:
##   godot --headless --fixed-fps 60 --script tests/test_figure.gd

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


## Trykk kastknappane og gje attende animasjonen som starta.
func _throw(body: AnimatedSprite2D, actions: Array) -> StringName:
	for action in actions:
		Input.action_press(action)
	await _wait(3)
	var animation := body.animation
	for action in actions:
		Input.action_release(action)
	await _wait(30)
	return animation


func _run() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0
	root.add_child(main)
	await _wait(3)
	var player: Node2D = main._player
	var body: AnimatedSprite2D = player.get_node("Figure/Body")
	var legs: AnimatedSprite2D = player.get_node("Figure/Legs")

	_check(body.animation == &"idle" and legs.animation == &"legs_idle", "står i ro")
	Input.action_press("move_right")
	await _wait(5)
	_check(body.animation == &"walk" and legs.animation == &"legs_walk", "går")
	Input.action_press("throw_left")
	await _wait(3)
	_check(body.animation == &"throw_left" and legs.animation == &"legs_walk", "kastar medan beina går")
	Input.action_release("throw_left")
	Input.action_release("move_right")
	await _wait(30)
	_check(body.animation == &"idle", "attende til kvile etter kastet")

	_check(await _throw(body, ["throw_right"]) == &"throw_right", "kast mot høgre")
	_check(await _throw(body, ["throw_left", "throw_center"]) == &"throw_side_left", "sidekast")
	_check(await _throw(body, ["throw_left", "throw_right"]) == &"throw_both", "kast med begge armane")
	var first: StringName = await _throw(body, ["throw_center"])
	var second: StringName = await _throw(body, ["throw_center"])
	_check(first != second and first.begins_with("throw_up") and second.begins_with("throw_up"), "byter arm rett fram")

	player.giants = 1
	_check(await _throw(body, ["throw_giant"]) == &"throw_giant", "kjempekast")
	main.spawn("K", player.position)
	await _wait(5)
	_check(body.animation == &"cheer", "jublar når han plukkar opp noko")

	await _wait(60)
	player.died.emit()
	Input.action_press("throw_center")
	await _wait(5)
	_check(body.animation == &"hurt", "treffet blir vist sjølv om han kastar")
	Input.action_release("throw_center")
	await _wait(60)

	# Dansen: sparken blir med vidare, og dansen held fram i pause.
	player.has_kicksled = true
	main._on_boss_gone()
	await _wait(200)
	_check(body.animation == &"dance" and not legs.visible, "dansar etter bossen")
	await _wait(120)
	var frame := body.frame
	for i in 12:
		await process_frame
	_check(paused and body.frame != frame, "dansen held fram bak meldinga")
	_check(player.has_kicksled, "sparken er ikkje mista")
	paused = false
	main.free()

	main = load("res://scenes/main.tscn").instantiate()
	main.scroll_speed = 0.0
	root.add_child(main)
	await _wait(3)
	main.lives = 1
	main._player.died.emit()
	for i in 60:
		await process_frame
	body = main._player.get_node("Figure/Body")
	_check(paused and body.animation == &"defeat" and body.frame == 2, "sett seg ned når spelet er tapt")

	print("Alt i orden" if _failures == 0 else "%d feil" % _failures)
	quit(_failures)
