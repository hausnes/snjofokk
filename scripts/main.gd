class_name Main
extends Node2D
## Spelscena. Skrollar kameraet, byggjer brettet og held styr på liv og poeng.

## preload lastar scena når skriptet blir lasta. Ei scene er ei oppskrift,
## og instantiate() lagar eit nytt eksemplar, som «new» i JS.
const SNOWBALL_SCENE := preload("res://scenes/snowball.tscn")
const FLYER_SCENE := preload("res://scenes/flyer.tscn")
const SHARD_SCENE := preload("res://scenes/shard.tscn")
const GIANT_SNOWBALL_SCENE := preload("res://scenes/giant_snowball.tscn")
const SPLASH_SCENE := preload("res://scenes/splash.tscn")
const BLAST_SCENE := preload("res://scenes/blast.tscn")
const GIFT_SCENE := preload("res://scenes/gift.tscn")
const BELT_SCENE := preload("res://scenes/belt.tscn")
const LEVELS := {
	1: preload("res://scripts/level_1.gd"),
	2: preload("res://scripts/level_2.gd"),
	3: preload("res://scripts/level_3.gd"),
}
## Dei vanlege fiendane. Eit brett kan byte dei ut med eigne i ENEMIES.
## Hindringane står i brettfila.
## Ein Dictionary er som dict i Python.
const ENEMY_SCENES := {
	"S": preload("res://scenes/seller.tscn"),
	"D": preload("res://scenes/drone.tscn"),
	"R": preload("res://scenes/robot.tscn"),
	"O": preload("res://scenes/tape_roll.tscn"),
	"L": preload("res://scenes/scanner.tscn"),
}
const PUDDLE_SCENE := preload("res://scenes/puddle.tscn")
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
const DANCE_SPOT := Vector2(112, 216)  # på skjermen, under sluttmeldinga
const BOSS_SHARDS := 8  # isbitar frå kvar eksplosjon
const DRONE_SHARDS := 4
const PUDDLE_TIME := 5.0

@export var scroll_speed := 30.0  # pikslar per sekund
## Hopp rett til bossen når du køyrer denne scena direkte i editoren.
@export var start_at_boss := false

## Sett av menyen. static overlever at scena blir lasta på nytt.
static var level_number := 1
static var practice_boss := false
## Det nissen har med seg frå brettet før. Tom når spelet startar på nytt.
static var carried := {}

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
var _won := false
var _level: GDScript  # brettfila, til dømes level_1.gd
var _scenes := {}  # teikn -> scene for dette brettet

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
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.menu_requested.connect(_go_to_menu)
	_hud.show_lives(lives)
	_hud.show_score(score)

	_level = LEVELS[level_number]
	_scenes = ENEMY_SCENES.merged(_level.OBSTACLES)
	_scenes.merge(_style("ENEMIES", {}), true)  # true: byt ut dei som finst
	_ground.material = _style("GROUND_MATERIAL", null)
	_ground.texture = _level.GROUND
	$Footprints.color = _level.FOOTPRINT_COLOR
	$Footprints.lifetime = _level.FOOTPRINT_TIME
	_hud.set_notice_color(_level.NOTICE_COLOR)
	_hud.show_notice("BRETT %d: %s" % [level_number, _level.NAME])
	_restore_carried()

	Sound.play_music(_level.MUSIC)
	if start_at_boss or practice_boss:
		_camera.position.y = _level_end()
		_player.position.y += _level_end()


## Eit valfritt utsjånadsval frå brettfila, eller standarden om ho ikkje har det.
func _style(option: String, standard: Variant) -> Variant:
	return _level.get_script_constant_map().get(option, standard)


## Foreldre køyrer før barna sine, så kameraet er flytta før nissen går.
func _physics_process(delta: float) -> void:
	_scroll(delta)
	_spawn_rows()
	_remove_passed()
	if _boss == null and _camera.position.y <= _level_end():
		_start_boss()


## Kameraposisjonen der skrollinga stoppar.
func _level_end() -> float:
	return -float(_level.LENGTH * TILE)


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
	while _next_row < _level.ROWS.size():
		var row: Array = _level.ROWS[_next_row]
		var y := -float(row[0] * TILE)
		if y < _camera.position.y - TILE:
			return
		_spawn_row(row[1], y)
		_next_row += 1


func _spawn_row(symbols: String, y: float) -> void:
	var column := 0
	while column < symbols.length():
		var symbol := symbols[column]
		if symbol == "<" or symbol == ">":
			# Like teikn etter kvarandre blir eitt langt samleband.
			var start := column
			while column < symbols.length() and symbols[column] == symbol:
				column += 1
			var belt: Belt = BELT_SCENE.instantiate()
			belt.tiles = column - start
			belt.direction = 1.0 if symbol == ">" else -1.0
			belt.position = Vector2(start * TILE, y)
			_world.add_child(belt)
			continue
		if symbol != ".":
			spawn(symbol, Vector2(column * TILE + TILE / 2.0, y))
		column += 1


func spawn(symbol: String, at: Vector2) -> Node2D:
	var is_pickup := PICKUPS.has(symbol)
	var scene: PackedScene = PICKUP_SCENE if is_pickup else _scenes[symbol]
	var node: Node2D = scene.instantiate()
	node.position = at
	if node is Pickup:
		node.kind = PICKUPS[symbol]
		node.collected.connect(_on_pickup_collected)
	if node is Enemy:
		node.target = _player
		node.flyer_thrown.connect(_launch.bind(_style("FLYER", FLYER_SCENE), _flyers))
		node.minion_released.connect(_on_minion_released)
		node.bomb_thrown.connect(_on_bomb_thrown.bind(DRONE_SHARDS, false))
		node.defeated.connect(func(points: int) -> void: score += points)
	_world.add_child(node)
	return node


func _on_pickup_collected(kind: Pickup.Kind) -> void:
	Sound.play("pickup")
	_player.cheer()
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
			_hud.show_notice("KJEMPESNØBALL: " + Device.label("throw_giant"))


func _remove_passed() -> void:
	for node: Node2D in _world.get_children():
		if node != _player and node.position.y > _camera.position.y + SCREEN.y + 40.0:
			node.queue_free()


## Felles for snøballar og lappar. bind() over fyller inn dei to siste
## argumenta på førehand, som functools.partial i Python.
func _launch(start: Vector2, direction: Vector2, scene: PackedScene, parent: Node2D) -> void:
	var projectile: Projectile = scene.instantiate()
	Sound.play(projectile.sound)
	projectile.direction = direction
	projectile.splashed.connect(_splash)
	projectile.position = parent.to_local(start)
	parent.add_child(projectile)


func _on_player_died() -> void:
	lives -= 1
	Sound.play("hurt")
	Device.rumble("hurt")
	if lives > 0:
		_player.lose_upgrades()
		_player.respawn(_find_free_spot())
		return
	_player.collapse()
	get_tree().paused = true  # alt stoppar, bortsett frå Hud og nissen som sett seg
	Sound.stop_music()
	Sound.play("game_over")
	_show_result("SPELET ER SLUTT", "KAST RETT FRAM FOR NYTT FORSØK")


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


## Spelaren vil vidare. Har neste brett ein prolog, kjem han fyrst.
func _on_restart_requested() -> void:
	if _won and not practice_boss and LEVELS.has(level_number + 1):
		var prologue: Array = LEVELS[level_number + 1].get_script_constant_map().get("PROLOGUE", [])
		if not prologue.is_empty():
			await _hud.play_story(prologue)
	_restart()


## Etter eit tap startar same brett på nytt. Etter siger ventar neste brett.
func _restart() -> void:
	if _won and not practice_boss:
		if LEVELS.has(level_number + 1):
			level_number += 1
			carried = {
				"score": score, "lives": lives, "socks": _player.sock_level,
				"mittens": _player.mitten_level, "giants": _player.giants,
				"kicksled": _player.has_kicksled,
			}
		else:
			level_number = 1
			carried = {}
	get_tree().paused = false
	get_tree().reload_current_scene()


func _go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# --- Bosskampen ---

func _start_boss() -> void:
	Sound.play_music(_level.BOSS_MUSIC)
	_boss = _level.BOSS.instantiate()
	_hud.set_boss_name(_boss.display_name)
	_boss.arena = Rect2(_camera.position, SCREEN)
	_boss.target = _player
	_boss.position = _camera.position + Vector2(SCREEN.x / 2.0, -40)
	_boss.flyer_thrown.connect(_launch.bind(_style("BOSS_FLYER", FLYER_SCENE), _flyers))
	_boss.bomb_thrown.connect(_on_bomb_thrown.bind(_style("BOSS_SHARDS", BOSS_SHARDS), false))
	_boss.announced.connect(_hud.announce)
	_boss.gift_dropped.connect(_launch.bind(Vector2.DOWN, GIFT_SCENE, _flyers))
	_boss.minion_released.connect(_on_minion_released)
	_boss.health_changed.connect(_hud.show_boss_health)
	_boss.defeated.connect(_on_boss_defeated)
	_boss.burst.connect(_explode.bind(false))
	_boss.gone.connect(_on_boss_gone)
	_world.add_child(_boss)


## Brukt av bossen, dronane og nissen. friendly er sann når nissen kastar.
func _on_bomb_thrown(from: Vector2, to: Vector2, flight_time: float, shards: int, friendly: bool) -> void:
	Sound.play("bomb")
	var scene: PackedScene = GIANT_SNOWBALL_SCENE if friendly else _style("BOMB", GIANT_SNOWBALL_SCENE)
	var bomb: GiantSnowball = scene.instantiate()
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
		_launch(at, Vector2.from_angle(TAU * i / shards), _style("SHARD", SHARD_SCENE), _flyers)
	if not friendly and _style("PUDDLES", false):
		var puddle: Puddle = PUDDLE_SCENE.instantiate()
		puddle.position = at
		puddle.lifetime = PUDDLE_TIME
		_world.add_child(puddle)


func _explode(at: Vector2, dangerous: bool, friendly := false) -> void:
	Sound.play("explosion")
	Device.rumble("blast" if dangerous else "burst")
	var blast: Blast = BLAST_SCENE.instantiate()
	blast.dangerous = dangerous
	blast.friendly = friendly
	blast.position = at
	var color := Color(0.62, 0.77, 0.9)
	if not friendly:
		color = _style("SPLASH_COLOR", color)
		blast.modulate = _style("BLAST_TINT", Color.WHITE)
	_world.add_child(blast)
	_splash(at, Vector2.ZERO, color, 28)

	# Rist kameraet. offset flyttar biletet utan å flytte noden.
	var shake := create_tween()
	for i in 6:
		shake.tween_property(_camera, "offset", Vector2(randi_range(-2, 2), randi_range(-2, 2)), 0.03)
	shake.tween_property(_camera, "offset", Vector2.ZERO, 0.03)


## Spruten står i verda og ikkje på kastet, for kastet blir sletta med ein gong.
func _splash(at: Vector2, direction: Vector2, color: Color, amount := 9) -> void:
	var splash: Splash = SPLASH_SCENE.instantiate()
	splash.position = at
	splash.setup(direction, color, amount)
	_world.add_child(splash)


func _on_boss_defeated(points: int) -> void:
	Sound.stop_music()
	score += points
	_player.invincible = true
	for projectile in _flyers.get_children():
		projectile.queue_free()
	for node in _world.get_children():
		if node is Enemy:
			node.take_hit(99)


func _on_boss_gone() -> void:
	Sound.play("win")
	# await gir slepp på resten av spelet medan nissen dansar.
	await _player.celebrate(_camera.position + DANCE_SPOT)
	get_tree().paused = true
	_won = true
	if practice_boss:
		_hud.show_message("BOSSEN ER SLÅTT!", "KAST RETT FRAM FOR Å ØVE MEIR")
	elif LEVELS.has(level_number + 1):
		_hud.show_message("BRETT %d KLART!" % level_number, "KAST RETT FRAM FOR NESTE BRETT")
	else:
		await _hud.play_story(Story.ENDING)
		_show_result("JULA ER REDDA!", "KAST RETT FRAM FOR NYTT SPEL")


## Øving på bossen tel ikkje på rekordlista.
func _show_result(title: String, hint: String) -> void:
	if practice_boss or start_at_boss:
		_hud.show_message(title, hint)
	else:
		_hud.show_result(title, hint, score, level_number)


## Hjelparar frå bossen, og små virus, gir ikkje poeng. Elles kunne ein samle i
## det uendelege.
func _on_minion_released(symbol: String, at: Vector2) -> void:
	if _player.invincible:
		return  # bossen er slått, så ingen nye fiendar
	var minion: Enemy = spawn(symbol, at)
	minion.points = 0


func _restore_carried() -> void:
	if carried.is_empty():
		return
	score = carried.score
	lives = maxi(carried.lives, 3)  # eit nytt brett skal vere mogleg å klare
	_player.sock_level = carried.socks
	_player.mitten_level = carried.mittens
	_player.giants = carried.giants
	_player.has_kicksled = carried.kicksled
