class_name TapeRoll
extends Enemy
## Teiprullen: rullar på skrå og sprett i veggar og hindringar.

@export var roll_speed := 88.0
@export var active_time := 7.0  # etterpå rullar han ut av skjermen

var _rolling := false


func _act(delta: float) -> void:
	var screen := target.screen_rect
	if not _rolling:
		if not screen.has_point(global_position):
			return  # vent til han er synleg
		_rolling = true
		var side := 1.0 if target.global_position.x > global_position.x else -1.0
		velocity = Vector2(side, 1.0).normalized() * roll_speed

	active_time -= delta
	# move_and_collide stoppar ved treff og fortel kva veg flata vender.
	var collision := move_and_collide(velocity * delta)
	if collision:
		velocity = velocity.bounce(collision.get_normal())

	# Skjermkantane er ikkje fysiske, så dei må sjekkast for seg. absf() sørgjer
	# for at rullen alltid vender innover, òg om han er komen litt for langt.
	if global_position.x < screen.position.x + 8.0:
		velocity.x = absf(velocity.x)
	elif global_position.x > screen.end.x - 8.0:
		velocity.x = -absf(velocity.x)
	if global_position.y < screen.position.y + 24.0:
		velocity.y = absf(velocity.y)
	elif global_position.y > screen.end.y - 8.0 and active_time > 0.0:
		velocity.y = -absf(velocity.y)

	_walk_time += delta
	_sprite.frame = int(_walk_time * 12.0) % 4
