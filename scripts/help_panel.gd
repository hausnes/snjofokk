class_name HelpPanel
extends ColorRect
## Hjelpeskjermen, med tre sider. Alt er teikna i _draw(), så det er lett å
## leggje til ei rad utan å flytte på nodar.

signal closed

const FONT := preload("res://assets/font.fnt")
const ICONS := preload("res://assets/pickups.png")
const ICON_SIZE := Vector2(18, 16)
const YELLOW := Color(0.925, 0.729, 0.298)
const DIMMED := Color(0.72, 0.75, 0.88)
const DARK := Color(0.149, 0.133, 0.227)
const LEFT := 12.0
const TOP := 34.0
const INPUT_DELAY := 0.2  # trykket som opna hjelpa, skal ikkje bla vidare
const TITLES: Array[String] = ["STYRING", "KOMBINASJONAR", "TING PÅ VEGEN"]
const CONTROLS := [
	["GÅ", "move"],
	["KAST PÅ SKRÅ TIL VENSTRE", "throw_left"],
	["KAST RETT FRAM", "throw_center"],
	["KAST PÅ SKRÅ TIL HØGRE", "throw_right"],
	["KAST KJEMPESNØBALL", "throw_giant"],
	["PAUSE", "back"],
]
const THROWS: Array[String] = ["throw_left", "throw_center", "throw_right"]
## Kva kasteknappar som er nede: venstre, midten, høgre.
const COMBOS := [
	[true, false, false], [false, true, false], [false, false, true],
	[true, true, false], [false, true, true], [true, false, true], [true, true, true],
]
## Same rekkjefølgje som ikona i pickups.png.
const PICKUPS: Array[String] = [
	"ULLSOKKAR: DU GÅR RASKARE", "VOTTAR: DU KASTAR RASKARE", "SPARK: TOLER EITT TREFF",
	"KAKAO: EITT EKSTRA LIV", "KJEMPESNØBALL: DU KAN HA TRE",
]
const TIPS: Array[String] = [
	"TRE OG HYLLER GIR DEKNING.", "IKKJE BLI KLEMD MOT NEDSTE KANT!",
	"BOSSAR TEK BERRE SKADE NÅR DEI ER OPNE.",
]

var _page := 0
var _wait_left := 0.0


func _ready() -> void:
	Device.changed.connect(queue_redraw)


func open() -> void:
	_page = 0
	_wait_left = INPUT_DELAY
	Sound.play("menu_select")
	show()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_wait_left -= delta
	if _wait_left > 0.0:
		return
	if Input.is_action_just_pressed("back") or Input.is_action_just_pressed("ui_cancel"):
		_close()
	elif Input.is_action_just_pressed("throw_center") or Input.is_action_just_pressed("ui_accept"):
		if _page == TITLES.size() - 1:
			_close()
		else:
			_turn(1)
	elif Input.is_action_just_pressed("move_right"):
		_turn(1)
	elif Input.is_action_just_pressed("move_left"):
		_turn(-1)


func _turn(step: int) -> void:
	_page = clampi(_page + step, 0, TITLES.size() - 1)
	Sound.play("menu_move")
	queue_redraw()


func _close() -> void:
	Sound.play("menu_select")
	hide()
	closed.emit()


# --- Teikning ---

func _draw() -> void:
	# Tittelen i dobbel storleik: skaler, teikn, og set attende.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	_text(TITLES[_page], 0, 5, Color.WHITE, size.x / 2.0)
	draw_set_transform(Vector2.ZERO)

	match _page:
		0: _draw_controls()
		1: _draw_combos()
		2: _draw_pickups()

	for i in TITLES.size():  # prikkar som viser kva side du er på
		var dot := Vector2(size.x / 2.0 - 13 + i * 10, size.y - 25)
		draw_rect(Rect2(dot, Vector2(5, 5)), YELLOW if i == _page else Color(1, 1, 1, 0.3))
	var last := _page == TITLES.size() - 1
	_text("%s: %s     %s: LUKK" % [Device.label("throw_center"), "FERDIG" if last else "NESTE",
		Device.label("back")], 0, size.y - 13, DIMMED, size.x)


func _draw_controls() -> void:
	for i in CONTROLS.size():
		var y := TOP + i * 21
		_text(CONTROLS[i][0], LEFT, y + 2)
		_key(Device.label(CONTROLS[i][1]), 118, y)
	var status := "HANDKONTROLL FUNNEN" if Device.has_pad() else "HANDKONTROLL VERKAR OGSÅ"
	_text(status, 0, TOP + 130, YELLOW, size.x)


func _draw_combos() -> void:
	for i in COMBOS.size():
		var y := TOP + i * 18
		var x := LEFT
		for k in 3:
			if not COMBOS[i][k]:
				continue
			if x > LEFT:
				_text("+", x + 2, y + 2)
				x += 9
			x = _key(Device.label(THROWS[k]), x, y)
		# Pilene kjem frå same funksjon som styrer kasta, så dei stemmer alltid.
		var directions := Player.get_throw_directions(COMBOS[i][0], COMBOS[i][1], COMBOS[i][2])
		for direction in directions:
			# Éi pil står midt i rada, fleire spreier seg i vifte nedanfrå.
			var start := Vector2(178, y + 7) - direction * 7.0 if directions.size() == 1 else Vector2(178, y + 13)
			_arrow(start, start + direction * 14.0)
	_text("TRYKK KNAPPANE HEILT SAMTIDIG", 0, TOP + 130, YELLOW, size.x)


func _draw_pickups() -> void:
	for i in PICKUPS.size():
		var y := TOP + i * 19
		draw_texture_rect_region(ICONS, Rect2(Vector2(LEFT, y), ICON_SIZE), Rect2(Vector2(i * ICON_SIZE.x, 0), ICON_SIZE))
		_text(PICKUPS[i], LEFT + 25, y + 5)
	for i in TIPS.size():
		_text(TIPS[i], 0, TOP + 101 + i * 13, YELLOW, size.x)


## width over null gir midtstilt tekst.
func _text(text: String, x: float, y: float, color := Color.WHITE, width := -1.0) -> void:
	var alignment := HORIZONTAL_ALIGNMENT_CENTER if width > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	# draw_string måler frå grunnlinja, difor + 7.
	draw_string(FONT, Vector2(x, y + 7), text, alignment, width, 8, color)


## Teikn ein tast, og gje attende x-posisjonen rett etter han.
func _key(text: String, x: float, y: float) -> float:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 7
	draw_rect(Rect2(x, y, width, 14), Color(0.55, 0.6, 0.76))
	draw_rect(Rect2(x, y, width, 12), Color(0.87, 0.92, 0.97))
	_text(text, x + 4, y + 2, DARK)
	return x + width


func _arrow(start: Vector2, tip: Vector2) -> void:
	var direction := start.direction_to(tip)
	draw_line(start, tip - direction * 3.0, YELLOW, 2.0)
	var wing := direction.orthogonal() * 4.0
	var base := tip - direction * 5.0
	draw_colored_polygon(PackedVector2Array([tip, base + wing, base - wing]), YELLOW)
