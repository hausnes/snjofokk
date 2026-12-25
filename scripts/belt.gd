class_name Belt
extends Area2D
## Samleband. Seier frå til alle som står på det kor fort dei blir dregne.
##
## Bandet flyttar ingen sjølv. Då kunne det ha dytta nissen inn i ei hylle.
## I staden legg nissen og fiendane farten til si eiga rørsle.

const TILE := 16

@export var speed := 42.0

var tiles := 14  # lengd, sett av main.gd før noden kjem inn i treet
var direction := 1.0  # 1 er mot høgre, -1 mot venstre

@onready var _sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	var size := Vector2(tiles * TILE, 32)
	var shape := RectangleShape2D.new()
	shape.size = size - Vector2(0, 8)
	$CollisionShape2D.shape = shape
	$CollisionShape2D.position.x = size.x / 2.0
	_sprite.region_rect = Rect2(Vector2.ZERO, size)
	_sprite.flip_h = direction < 0


func _physics_process(delta: float) -> void:
	# Å skuve utsnittet av eit gjenteke bilete ser ut som rørsle.
	_sprite.region_rect.position.x = fposmod(_sprite.region_rect.position.x - speed * delta, TILE)
	for body in get_overlapping_bodies():
		if "belt_push" in body:
			body.belt_push = Vector2(direction * speed, 0)


func reverse() -> void:
	direction = -direction
	_sprite.flip_h = direction < 0
