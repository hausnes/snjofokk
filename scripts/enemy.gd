class_name Enemy
extends CharacterBody2D
## Det alle vanlege fiendar har felles: helse, treff og poeng.
## Kvar fiendetype arvar herifrå og lagar si eiga _act().

signal flyer_thrown(start_position: Vector2, direction: Vector2)
signal bomb_thrown(from: Vector2, to: Vector2, flight_time: float)
signal minion_released(symbol: String, at: Vector2)
signal defeated(points: int)

@export var health := 1
@export var points := 100

var target: Player  # den fienden jaktar på, sett av main.gd

var belt_push := Vector2.ZERO  # sett av samlebandet fienden står på

var _walk_time := 0.0
var _defeated := false

@onready var _sprite: Sprite2D = $Sprite2D


func _physics_process(delta: float) -> void:
	if not _defeated and target != null:
		_act(delta)


## Overstyrt av underklassane.
func _act(_delta: float) -> void:
	pass


## Gå nedover, og sidelengs mot nissen.
func _walk_towards_target(speed: float, delta: float) -> void:
	var side := clampf((target.global_position.x - global_position.x) / 20.0, -1.0, 1.0)
	velocity = Vector2(side, 0.7) * speed + belt_push
	belt_push = Vector2.ZERO
	move_and_slide()
	_walk_time += delta
	_sprite.frame = 1 + int(_walk_time * 6.0) % 2


func take_hit(damage := 1) -> void:
	if _defeated:
		return  # to snøballar kan treffe i same augneblink
	health -= damage
	if health > 0:
		Sound.play("boss_hit")
		# Verdiar over 1 gjer biletet lysare enn originalen.
		modulate = Color(1.8, 1.8, 1.8)
		create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
		return

	_defeated = true
	Sound.play("hit")
	# Fysikken er midt i ei utrekning no, så endringa må vente litt.
	$CollisionShape2D.set_deferred("disabled", true)
	defeated.emit(points)

	# Ein tween endrar verdiar over tid, som ein CSS-transition.
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", Vector2(1.3, 0.2), 0.15)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)
