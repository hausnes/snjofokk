class_name Main
extends Node2D
## Spelscena. Skrollar kameraet, byggjer brettet og held styr på liv og poeng.

## preload lastar scena når skriptet blir lasta. Ei scene er ei oppskrift,
## og instantiate() lagar eit nytt eksemplar, som «new» i JS.
const SNOWBALL_SCENE := preload("res://scenes/snowball.tscn")
const FLYER_SCENE := preload("res://scenes/flyer.tscn")
const SHARD_SCENE := preload("res://scenes/shard.tscn")
const GIANT_SNOWBALL_SCENE := preload("res://scenes/giant_snowball.tscn")
const BLAST_SCENE := preload("res://scenes/blast.tscn")
const BOSS_SCENE := preload("res://scenes/boss.tscn")
## Teikna i brettfila. Ein Dictionary er som dict i Python.
const LEVEL_SCENES := {
	"T": preload("res://scenes/tree.tscn"),
	"V": preload("res://scenes/logs.tscn"),
	"S": preload("res://scenes/seller.tscn"),
	"D": preload("res://scenes/drone.tscn"),
	"R": preload("res://scenes/robot.tscn"),
}
const PICKUP_SCENE := preload("res://scenes/pickup.tscn")
const PICKUPS := {
	"U": Pickup.Kind.SOCKS,
	"M": Pickup.Kind.MITTENS,
	"P": Pickup.Kind.KICKSLED,
	"K": Pickup.Kind.COCOA,
	"B": Pickup.Kind.GIANT,
}
const TILE := 16
const GROUND_TILE := 64
const SCREEN := Vector2(224, 256)
const START_Y := 208.0
const BOSS_SHARDS := 8  # isbitar frå kvar eksplosjon
const DRONE_SHARDS := 4

@export var scroll_speed := 30.0  # pikslar per sekund
## Hopp rett til bossen når du køyrer denne scena direkte i editoren.
@export var start_at_boss := false

## Sett av menyen. static overlever at scena blir lasta på nytt.
static var practice_boss := false

## «set» køyrer kvar gong verdien blir endra, som ein setter i JS.
var lives := 3:
	set(value):
		lives = value
		_hud.show_lives(lives)
var score := 0:
	set(value):
		score = value
		_hud.show_score(score)

var _scroll_rest := 0.0  # brøkdelen av ein piksel me har til gode
var _next_row := 0
var _boss: Boss  # null til kampen startar

@onready var _player: Player = $World/Player
@onready var _world: Node2D = $World
@onready var _camera: Camera2D = $Camera2D
@onready var _ground: TextureRect = $Ground
@onready var _snowballs: Node2D = $Camera2D/Snowballs
@onready var _flyers: Node2D = $Camera2D/Flyers
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_player.snowball_thrown.connect(_launch.bind(SNOWBALL_SCENE, _snowballs))
	_player.died.connect(_on_player_died)
	_player.giants_changed.connect(_hud.show_giants)
	_player.giant_thrown.connect(_on_bomb_thrown.bind(0, true))
	_hud.restart_requested.connect(_restart)
	_hud.menu_requested.connect(_go_to_menu)
	_hud.show_lives(lives)
	_hud.show_score(score)

	Sound.play_music("level")
	if start_at_boss or practice_boss:
		_camera.position.y = _level_end()
		_player.position.y += _level_end()


## Foreldre køyrer før barna sine, så kameraet er flytta før nissen går.
func _physics_process(delta: float) -> void:
	_scroll(delta)
	_spawn_rows()
	_remove_passed()
	if _boss == null and _camera.position.y <= _level_end():
		_start_boss()


## Kameraposisjonen der skrollinga stoppar.
func _level_end() -> float:
	return -float(Level1.LENGTH * TILE)


func _scroll(delta: float) -> void:
	# Flytt berre heile pikslar og spar resten. Halve pikslar får grafikken til å dirre.
	_scroll_rest += scroll_speed * delta
	var step := int(_scroll_rest)
	_scroll_rest -= step
	# Frys skjermen ved enden av brettet.
	step = mini(step, int(_camera.position.y - _level_end()))
	_camera.position.y -= step

	_player.scroll_step = step
	_player.screen_rect = Rect2(_camera.position, SCREEN)
	# Bakken er éi flis høgare enn skjermen og hoppar ei heil flis om gongen,
	# så han ser uendeleg ut.
	_ground.position.y = floorf(_camera.position.y / GROUND_TILE) * GROUND_TILE


## Lag radene like før dei kjem inn på toppen av skjermen.
func _spawn_rows() -> void:
	while _next_row < Level1.ROWS.size():
		var row: Array = Level1.ROWS[_next_row]
		var y := -float(row[0] * TILE)
		if y < _camera.position.y - TILE:
			return
		for column in row[1].length():
			if row[1][column] != ".":
				spawn(row[1][column], Vector2(column * TILE + TILE / 2.0, y))
		_next_row += 1


func spawn(symbol: String, at: Vector2) -> Node2D:
	var is_pickup := PICKUPS.has(symbol)
	var scene: PackedScene = PICKUP_SCENE if is_pickup else LEVEL_SCENES[symbol]
	var node: Node2D = scene.instantiate()
	node.position = at
	if node is Pickup:
		node.kind = PICKUPS[symbol]
		node.collected.connect(_on_pickup_collected)
	if node is Enemy:
		node.target = _player
		node.flyer_thrown.connect(_launch.bind(FLYER_SCENE, _flyers))
		node.bomb_thrown.connect(_on_bomb_thrown.bind(DRONE_SHARDS, false))
		node.defeated.connect(func(points: int) -> void: score += points)
	_world.add_child(node)
	return node


func _on_pickup_collected(kind: Pickup.Kind) -> void:
	Sound.play("pickup")
	match kind:  # som match i Python
		Pickup.Kind.SOCKS:
			_player.sock_level = mini(_player.sock_level + 1, Player.MAX_LEVEL)
			_hud.show_notice("ULLSOKKAR: RASKARE")
		Pickup.Kind.MITTENS:
			_player.mitten_level = mini(_player.mitten_level + 1, Player.MAX_LEVEL)
			_hud.show_notice("VOTTAR: KASTAR RASKARE")
		Pickup.Kind.KICKSLED:
			_player.has_kicksled = true
			_hud.show_notice("SPARK: TOLER EITT TREFF")
		Pickup.Kind.COCOA:
			lives += 1
			_hud.show_notice("KAKAO: EKSTRA LIV")
		Pickup.Kind.GIANT:
			_player.giants += 1
			_hud.show_notice("KJEMPESNØBALL: MELLOMROM ELLER Y")


func _remove_passed() -> void:
	for node: Node2D in _world.get_children():
		if node != _player and node.position.y > _camera.position.y + SCREEN.y + 40.0:
			node.queue_free()


## Felles for snøballar og lappar. bind() over fyller inn dei to siste
## argumenta på førehand, som functools.partial i Python.
func _launch(start: Vector2, direction: Vector2, scene: PackedScene, parent: Node2D) -> void:
	Sound.play("throw" if scene == SNOWBALL_SCENE else "flyer")
	var projectile: Projectile = scene.instantiate()
	projectile.direction = direction
	projectile.position = parent.to_local(start)
	parent.add_child(projectile)


func _on_player_died() -> void:
	lives -= 1
	Sound.play("hurt")
	if lives > 0:
		_player.lose_upgrades()
		_player.respawn(_find_free_spot())
		return
	get_tree().paused = true  # alt stoppar, bortsett frå Hud
	Sound.stop_music()
	Sound.play("game_over")
	_hud.show_message("SPELET ER SLUTT")


## Finn ein stad utan tre, så nissen ikkje kjem att inni ei hindring.
func _find_free_spot() -> Vector2:
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 48)  # litt ekstra plass framfor nissen
	query.shape = shape
	query.collision_mask = 1  # berre hindringar
	for offset in [0, -24, 24, -48, 48, -72, 72, -96, 96]:
		var spot := Vector2(SCREEN.x / 2.0 + offset, _camera.position.y + START_Y)
		query.transform = Transform2D(0.0, spot + Vector2(0, -12))
		if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return Vector2(SCREEN.x / 2.0, _camera.position.y + START_Y)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- Bosskampen ---

func _start_boss() -> void:
	Sound.play_music("boss")
	_boss = BOSS_SCENE.instantiate()
	_boss.arena = Rect2(_camera.position, SCREEN)
	_boss.target = _player
	_boss.position = _camera.position + Vector2(SCREEN.x / 2.0, -40)
	_boss.flyer_thrown.connect(_launch.bind(FLYER_SCENE, _flyers))
	_boss.bomb_thrown.connect(_on_bomb_thrown.bind(BOSS_SHARDS, false))
	_boss.health_changed.connect(_hud.show_boss_health)
	_boss.defeated.connect(_on_boss_defeated)
	_boss.burst.connect(_explode.bind(false))
	_boss.gone.connect(_on_boss_gone)
	_world.add_child(_boss)


## Brukt av bossen, dronane og nissen. friendly er sann når nissen kastar.
func _on_bomb_thrown(from: Vector2, to: Vector2, flight_time: float, shards: int, friendly: bool) -> void:
	Sound.play("bomb")
	var bomb: GiantSnowball = GIANT_SNOWBALL_SCENE.instantiate()
	var parent := _snowballs if friendly else _flyers
	bomb.position = parent.to_local(to)
	bomb.friendly = friendly
	bomb.start_offset = from - to
	bomb.flight_time = flight_time
	bomb.landed.connect(_on_bomb_landed.bind(shards, friendly))
	parent.add_child(bomb)


func _on_bomb_landed(at: Vector2, shards: int, friendly: bool) -> void:
	_explode(at, true, friendly)
	for i in shards:
		# TAU er 2 * PI, altså ein heil runde.
		_launch(at, Vector2.from_angle(TAU * i / shards), SHARD_SCENE, _flyers)


func _explode(at: Vector2, dangerous: bool, friendly := false) -> void:
	Sound.play("explosion")
	var blast: Blast = BLAST_SCENE.instantiate()
	blast.dangerous = dangerous
	blast.friendly = friendly
	blast.position = at
	_world.add_child(blast)

	# Rist kameraet. offset flyttar biletet utan å flytte noden.
	var shake := create_tween()
	for i in 6:
		shake.tween_property(_camera, "offset", Vector2(randi_range(-2, 2), randi_range(-2, 2)), 0.03)
	shake.tween_property(_camera, "offset", Vector2.ZERO, 0.03)


func _on_boss_defeated(points: int) -> void:
	Sound.stop_music()
	score += points
	_player.invincible = true
	for projectile in _flyers.get_children():
		projectile.queue_free()


func _on_boss_gone() -> void:
	get_tree().paused = true
	Sound.play("win")
	_hud.show_message("JULA ER REDDA!")
