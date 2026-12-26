class_name Director
extends Boss
## Direktør Rabatt i pansra handlevogn. Boss på brett 1.

## Rekkjefølgja på angrepa. Ho er fast, så spelaren kan lære seg mønsteret.
const CALM_ATTACKS: Array[StringName] = [&"_attack_fan", &"_attack_bombs", &"_attack_charge"]
const ANGRY_ATTACKS: Array[StringName] = [
	&"_attack_bombs", &"_attack_charge", &"_attack_fan", &"_attack_bombs", &"_attack_fan", &"_attack_charge",
]
const SIDE_MARGIN := 34.0
const SMASH_DISTANCE := 34.0

@onready var _sprite: Sprite2D = $Sprite2D


func _physics_process(delta: float) -> void:
	super(delta)
	_sprite.offset.x = randi_range(-1, 1) if _shaking else 0
	# Vedstablar i vegen for stormløpet blir knuste.
	for obstacle: Node2D in get_tree().get_nodes_in_group("breakable"):
		if obstacle.global_position.distance_to(global_position) < SMASH_DISTANCE:
			obstacle.queue_free()


func _attacks(angry: bool) -> Array[StringName]:
	return ANGRY_ATTACKS if angry else CALM_ATTACKS


func _reposition(angry: bool) -> void:
	var x := randf_range(arena.position.x + SIDE_MARGIN, arena.end.x - SIDE_MARGIN)
	await _move_to(Vector2(x, arena.position.y + HOME_Y), 0.6 if angry else 0.9)


## Kolonnen i biletarket er andletet, og rada er kor pjusk han er.
func _update_look() -> void:
	var column := 2 if _is_hurting() else 1 if _open else 0
	var wear := 0 if _health_ratio() > 0.66 else 1 if _health_ratio() > 0.33 else 2
	_sprite.frame_coords = Vector2i(column, wear)


func _on_angry() -> void:
	_sprite.self_modulate = Color(1.0, 0.72, 0.68)  # blir raud av sinne


# --- Angrepa ---

## Bølgjer av lappar i vifte. Annakvar bølgje er forskyvd, så opningane flyttar seg.
func _attack_fan() -> void:
	var count := 11 if _is_angry() else 9
	var spread := deg_to_rad(130.0)
	var gap := spread / (count - 1)
	for wave in (4 if _is_angry() else 3):
		var shift := gap / 2.0 if wave % 2 == 1 else 0.0
		for i in count:
			var angle := -spread / 2.0 + gap * i + shift
			flyer_thrown.emit(global_position + Vector2(0, 12), Vector2.DOWN.rotated(angle))
		await _wait(0.45)


## Kjempesnøballar. Dei siktar dit nissen er på veg, ikkje der han er.
func _attack_bombs() -> void:
	for i in (3 if _is_angry() else 2):
		var aim := target.global_position + target.velocity * 0.35
		aim = aim.clamp(arena.position + Vector2(16, 80), arena.end - Vector2(16, 16))
		bomb_thrown.emit(global_position + Vector2(0, -16), aim, 0.85 if _is_angry() else 1.05)
		await _wait(0.4 if _is_angry() else 0.6)


## Still seg over nissen, rist som åtvaring, og køyr rett ned.
func _attack_charge() -> void:
	var x := clampf(target.global_position.x, arena.position.x + SIDE_MARGIN, arena.end.x - SIDE_MARGIN)
	await _move_to(Vector2(x, position.y), 0.35)
	_shaking = true
	Sound.play("warning")
	await _wait(0.3 if _is_angry() else 0.45)
	_shaking = false
	await _move_to(Vector2(x, arena.end.y - 30.0), 0.5, Tween.EASE_IN)
	await _wait(0.25)
	await _move_to(Vector2(x, arena.position.y + HOME_Y), 0.9)
