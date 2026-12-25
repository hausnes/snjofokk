class_name GiantSnowball
extends Node2D
## Kjempesnøballen. Noden ligg der ballen skal lande, og ballen flyg i boge dit.
## Han gjer ingen skade i lufta, det er eksplosjonen som er farleg.

signal landed(at: Vector2)

const ARC_HEIGHT := 60.0

var start_offset := Vector2.ZERO  # kvar kastet startar, målt frå landingspunktet
var flight_time := 1.0
var friendly := false

@onready var _ball: Sprite2D = $Ball
@onready var _marker: Sprite2D = $Marker


func _ready() -> void:
	if friendly:
		_marker.modulate = Color(0.2, 0.5, 1.0)
		_marker.self_modulate = Color(3, 3, 3)
	_fly(0.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	# Kallar _fly med tal frå 0 til 1 gjennom heile flyginga.
	tween.tween_method(_fly, 0.0, 1.0, flight_time)
	tween.tween_callback(func() -> void:
		landed.emit(global_position)
		queue_free())


func _fly(progress: float) -> void:
	# Rett linje mot målet, pluss ein boge som er høgast midtvegs.
	var height := sin(progress * PI) * ARC_HEIGHT
	_ball.position = start_offset * (1.0 - progress) + Vector2.UP * height
	# Ringen blinkar raskare mot slutten.
	_marker.visible = int(progress * progress * 14.0) % 2 == 0
