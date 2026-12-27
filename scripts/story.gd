class_name Story
extends Control
## Historia: korte scener med tekst, før fyrste brett og etter siste boss.
##
##   await story.play(Story.INTRO)
##
## Kvar side er [tekst, funksjon]. Funksjonen byggjer biletet under _stage, og
## alle rørsler er tweens bundne til _stage. Då stoppar dei når sida blir bytt.

signal finished

const INTRO := [
	["DET VAR STILT I SNØSKOGEN. NISSEN HADDE ENDELEG FÅTT SEG EIN KVIL.", "_page_quiet"],
	["MEN SÅ BYRJA DET Å SNØ... REKLAME.", "_page_flyers"],
	["DIREKTØR RABATT VILLE SELJE HEILE JULA. PÅ TILBOD!", "_page_villains"],
	["NISSEN HADDE INGEN PLAN. MEN HAN HADDE SNØ. MYKJE SNØ.", "_page_enough"],
]
## Mellom brett 2 og 3
const FEVER := [
	["ENDELEG FERIE. DET VAR DETTE KROPPEN HADDE VENTA PÅ.", "_page_sick"],
	["NISSEN SOVNA MED 40 I FEBER, OG DÅ BYRJA DRAUMEN.", "_page_fever"],
]
const ENDING := [
	["SNØSKOGEN VART STILLE ATT, OG KAKAOEN VAR VARM.", "_page_peace"],
	["GOD JOL! (TILBODET GJELD UT VEKA)", "_page_last_flyer"],
]

const PAGE_TIME := 5.5
const INPUT_DELAY := 0.3  # trykket som opna historia, skal ikkje bla vidare
const TEXT_TIME := 1.4

const NISSE := preload("res://assets/story_nisse.png")
const STUMP := preload("res://assets/stump.png")
const TREE := preload("res://assets/tree.png")
const FLYER := preload("res://assets/flyer.png")
const DIRECTOR := preload("res://assets/boss.png")
const SELLER := preload("res://assets/seller.png")
const ROBOT := preload("res://assets/robot.png")
const SNOWBALL := preload("res://assets/giant_snowball.png")
const GERM := preload("res://assets/germ.png")
const VIRUS := preload("res://assets/virus.png")
const FONT := preload("res://assets/font.fnt")

## Bileta i story_nisse.png
enum Pose { SLEEP, AWAKE, ANGRY, LIFT, THROW, HAPPY, SICK }

const SEAT := Vector2(112, 128)  # midten av nissen når han sit
const NOSE := SEAT + Vector2(0, -3)

## Testane byter denne.
static var path := "user://story.cfg"

var ended_white := false  # sann når siste side fekk tona heilt ut i kvitt

var _pages := []
var _page := 0
var _time := 0.0
var _stage: Node2D
var _nisse: Sprite2D

@onready var _caption: Label = $Caption
@onready var _hint: Label = $Hint
@onready var _white: ColorRect = $Picture/White


static func is_seen() -> bool:
	return FileAccess.file_exists(path)


static func mark_seen() -> void:
	var settings := ConfigFile.new()
	settings.set_value("story", "seen", true)
	settings.save(path)


func _ready() -> void:
	Device.changed.connect(_update_hint)


## Spel alle sidene. Kjem attende når dei er ferdige eller hoppa over.
func play(pages: Array) -> void:
	if pages == INTRO:
		mark_seen()
	_pages = pages
	show()
	_show_page(0)
	await finished


func skip() -> void:
	_finish(false)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _time >= PAGE_TIME:
		_next(true)
	elif _time < INPUT_DELAY:
		return
	elif Input.is_action_just_pressed("back") or Input.is_action_just_pressed("ui_cancel"):
		skip()
	elif Input.is_action_just_pressed("throw_center") or Input.is_action_just_pressed("ui_accept"):
		Sound.play("menu_move")
		_next(false)


func _next(timed_out: bool) -> void:
	if _page + 1 < _pages.size():
		_show_page(_page + 1)
	else:
		_finish(timed_out and _white.color.a >= 1.0)


func _finish(white: bool) -> void:
	ended_white = white
	hide()
	_stage.queue_free()
	_stage = null
	finished.emit()


func _show_page(index: int) -> void:
	_page = index
	_time = 0.0
	if _stage:
		_stage.queue_free()
	_stage = Node2D.new()
	$Picture.add_child(_stage)
	_white.color.a = 0.0
	_caption.text = _pages[index][0]
	_caption.visible_ratio = 0.0
	_stage.create_tween().tween_property(_caption, "visible_ratio", 1.0, TEXT_TIME)
	_update_hint()
	call(_pages[index][1])


func _update_hint() -> void:
	_hint.text = "%s: NESTE   %s: HOPP OVER" % [Device.label("throw_center"), Device.label("back")]


# --- Sidene ---

func _page_quiet() -> void:
	_add_forest()
	_add_nisse(Pose.SLEEP)
	_breathe()
	for i in 4:
		_float_up("Z", SEAT + Vector2(20, -24), i * 1.1, Color.WHITE)


func _page_flyers() -> void:
	_add_forest()
	_add_nisse(Pose.SLEEP)
	# Den fyrste lappen landar midt på nasen ...
	_drop_flyer(NOSE, 0.2, 1.8)
	_at(2.0, func(): _nisse.frame = Pose.AWAKE)
	# ... og så kjem resten.
	for i in 14:
		var ground := Vector2(16 + (i * 61) % 196, 146 + (i * 17) % 32)
		_drop_flyer(ground, 2.4 + i * 0.13, 1.0)


func _page_villains() -> void:
	_add_forest()
	var parade := Node2D.new()
	parade.position = Vector2(-130, 132)
	_stage.add_child(parade)
	for i in 4:
		var is_seller := i % 2 == 0
		var walker := _sprite(SELLER if is_seller else ROBOT, Vector2([-52, 52, -80, 80][i], [12, 14, 20, 20][i]),
			5 if is_seller else 3, 1, 1, parade)
		var steps := walker.create_tween().set_loops(20)
		steps.tween_callback(walker.set_frame.bind(1)).set_delay(0.14)
		steps.tween_callback(walker.set_frame.bind(2)).set_delay(0.14)
	_sprite(DIRECTOR, Vector2.ZERO, 3, 3, 1, parade)
	var roll := parade.create_tween()
	roll.tween_property(parade, "position:x", 112.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Skiltet fell ned når han er framme, og blinkar.
	var sign_board := ColorRect.new()
	sign_board.color = Color(0.886, 0.408, 0.204)
	sign_board.size = Vector2(108, 26)
	sign_board.position = Vector2(58, -30)
	_stage.add_child(sign_board)
	var text := _label("JUL -70 %", Vector2(0, 5), Color.WHITE, sign_board)
	text.scale = Vector2(2, 2)
	text.size = Vector2(54, 9)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fall := sign_board.create_tween()
	fall.tween_property(sign_board, "position:y", 44.0, 0.5).set_delay(2.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_at(2.4, Sound.play.bind("warning"))
	var blink := text.create_tween().set_loops(8)
	blink.tween_property(text, "modulate", Color(0.925, 0.729, 0.298), 0.0).set_delay(0.3)
	blink.tween_property(text, "modulate", Color.WHITE, 0.0).set_delay(0.3)


func _page_enough() -> void:
	_add_forest()
	for i in 14:
		_sprite(FLYER, Vector2(16 + (i * 61) % 196, 146 + (i * 17) % 32))
	_add_nisse(Pose.AWAKE)
	_at(1.0, func():
		_nisse.frame = Pose.ANGRY
		_nisse.position.y += 8
		Sound.play("hit"))
	_at(2.4, func():
		_nisse.frame = Pose.LIFT
		Sound.play("pickup"))
	_at(3.7, _throw_at_screen)


func _throw_at_screen() -> void:
	_nisse.frame = Pose.THROW
	Sound.play("throw")
	var ball := _sprite(SNOWBALL, _nisse.position + Vector2(18, -22))
	ball.scale = Vector2(0.4, 0.4)
	var tween := ball.create_tween().set_parallel()
	tween.tween_property(ball, "scale", Vector2(14, 14), 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.tween_property(_white, "color:a", 1.0, 0.15).set_delay(0.6)
	tween.tween_callback(Sound.play.bind("explosion")).set_delay(0.6)


func _page_sick() -> void:
	_add_forest()
	_add_nisse(Pose.HAPPY)
	_add_steam()
	_at(2.4, func():
		_nisse.frame = Pose.SICK
		Sound.play("burp"))
	_at(3.9, Sound.play.bind("sneeze"))


## Alt blir rosa, og bacillar og virus svever rundt den sovande nissen.
func _page_fever() -> void:
	_add_forest()
	_add_nisse(Pose.SICK)
	_breathe()
	var haze := ColorRect.new()
	haze.color = Color(0.89, 0.38, 0.59, 0.0)
	haze.size = Vector2(224, 188)
	_stage.add_child(haze)
	haze.create_tween().tween_property(haze, "color:a", 0.55, 2.5)
	for i in 6:
		var is_germ := i % 2 == 0
		var bug := _sprite(GERM if is_germ else VIRUS, SEAT, 5 if is_germ else 3)
		bug.scale = Vector2.ZERO
		var angle := TAU * i / 6
		var tween := bug.create_tween()
		tween.tween_interval(1.0 + i * 0.25)
		tween.tween_property(bug, "scale", Vector2.ONE, 0.3)
		tween.parallel().tween_method(func(t: float):
			bug.position = SEAT + Vector2(0, -10) + Vector2(cos(angle + t), sin(angle + t) * 0.6) * minf(t * 60.0, 66.0),
			0.0, 5.0, 5.0)


func _page_peace() -> void:
	_add_forest()
	_add_nisse(Pose.HAPPY)
	_breathe()
	_add_steam()


func _page_last_flyer() -> void:
	_add_forest()
	_add_nisse(Pose.HAPPY)
	_add_steam()
	_drop_flyer(NOSE, 0.8, 2.4)
	_at(3.2, func(): _nisse.frame = Pose.AWAKE)


# --- Byggjeklossar ---

func _add_forest() -> void:
	for at in [Vector2(22, 104), Vector2(50, 96), Vector2(176, 96), Vector2(204, 106)]:
		_sprite(TREE, at)


func _add_nisse(pose: Pose) -> void:
	_sprite(STUMP, SEAT + Vector2(0, 24))
	_nisse = _sprite(NISSE, SEAT, 7, 1, pose)


func _breathe() -> void:
	var tween := _nisse.create_tween().set_loops(10)
	tween.tween_property(_nisse, "position:y", SEAT.y + 1, 0.0).set_delay(0.8)
	tween.tween_property(_nisse, "position:y", SEAT.y, 0.0).set_delay(0.8)


func _add_steam() -> void:
	for i in 7:
		_float_up(".", SEAT + Vector2(-2 + i % 3 * 2, 0), i * 0.7, Color(1, 1, 1, 0.8))


## Ein lapp som vaggar ned til bakken og blir liggjande.
func _drop_flyer(target: Vector2, delay: float, time: float) -> void:
	var flyer := _sprite(FLYER, Vector2(target.x, -8))
	flyer.create_tween().tween_property(flyer, "position:y", target.y, time).set_delay(delay)
	var sway := flyer.create_tween()
	sway.tween_interval(delay)
	for offset in [10, -8, 5, 0]:
		sway.tween_property(flyer, "position:x", target.x + offset, time / 4).set_trans(Tween.TRANS_SINE)
	sway.tween_callback(Sound.play.bind("flyer"))


## Ein bokstav som stig og tonar ut.
func _float_up(text: String, from: Vector2, delay: float, color: Color) -> void:
	var label := _label(text, from, color, _stage)
	label.modulate.a = 0.0
	var tween := label.create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.1).set_delay(delay)
	tween.tween_property(label, "position", from + Vector2(10, -22), 1.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.4)


func _at(seconds: float, action: Callable) -> void:
	_stage.create_tween().tween_callback(action).set_delay(seconds)


func _sprite(texture: Texture2D, at: Vector2, hframes := 1, vframes := 1, frame := 0, parent: Node = _stage) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.hframes = hframes
	sprite.vframes = vframes
	sprite.frame = frame
	sprite.position = at
	parent.add_child(sprite)
	return sprite


func _label(text: String, at: Vector2, color: Color, parent: Node) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label
