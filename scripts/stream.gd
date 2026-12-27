class_name Stream
extends Area2D
## Den breie strålen til Omgangssjuka. Bossen svingar han ved å endre rotation.

const LENGTH := 236.0
const WIDTH := 20.0
const GREEN := Color(0.49, 0.75, 0.26)
const DARK := Color(0.3, 0.53, 0.2)
const LIGHT := Color(0.77, 0.91, 0.45)

var _time := 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	# Klumpar som flyt utover gjer kanten ujamn og viser retninga.
	for i in 24:
		var x := fposmod(i * 10.0 + _time * 190.0, LENGTH)
		var side := 1.0 if i % 2 == 0 else -1.0
		draw_circle(Vector2(x, side * WIDTH * 0.35), 5.0 + i % 3, DARK)
	draw_line(Vector2.ZERO, Vector2(LENGTH, 0), GREEN, WIDTH - 4.0)
	for i in 10:
		var x := fposmod(i * 24.0 + _time * 230.0, LENGTH)
		draw_line(Vector2(x, i % 3 * 4 - 4), Vector2(minf(x + 9.0, LENGTH), i % 3 * 4 - 4), LIGHT, 2.0)
