class_name HighscorePanel
extends ColorRect
## Viser rekordlista, og lèt spelaren skrive tre initialar på gamlemåten:
## opp og ned byter bokstav, kast rett fram går vidare.

signal entered(rank: int)  # initialane er lagra

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZÆØÅ"
const FONT := preload("res://assets/font.fnt")
const YELLOW := Color(0.925, 0.729, 0.298)
const INPUT_DELAY := 0.8  # så eit siste kast ikkje vel ein bokstav
const REPEAT_DELAY := 0.35  # hald inne for å bla fort
const REPEAT_TIME := 0.09

static var _last_initials := "NIS"  # hugsar kven som spelte sist

var _entering := false
var _world := false  # viser den globale lista
var _highlight := -1  # plassen som lyser i den lokale lista
var _score := 0
var _level := 1
var _initials: Array[int] = [0, 0, 0]  # plassar i LETTERS
var _position := 0
var _wait_left := 0.0
var _repeat_left := 0.0

@onready var _title: Label = $Title
@onready var _hint: Label = $Hint
@onready var _rows: Control = $Rows
@onready var _entry: Control = $Entry


func _ready() -> void:
	Online.changed.connect(_on_online_changed)


## Spør etter initialar. Sender signalet entered når dei er lagra.
func ask(title: String, score: int, level: int) -> void:
	_score = score
	_level = level
	_position = 0
	for i in 3:
		_initials[i] = maxi(LETTERS.find(_last_initials[i]), 0)
	_title.text = title
	$Entry/Place.text = tr("SCORES_NEW") % (Highscores.rank_for(score) + 1)
	$Entry/Score.text = "%05d" % score
	_hint.text = tr("SCORES_LETTER_HINT") + "\n" + tr("SCORES_NEXT_HINT")
	$Entry/Shared.visible = Online.active
	$Tabs.hide()
	_rows.hide()
	_entry.show()
	show()
	_wait_left = INPUT_DELAY
	_entering = true
	_update_letters()


## Vis lista. highlight er plassen som skal lyse, eller -1. Med world byrjar ho
## på den globale lista. Venstre og høgre byter.
func show_list(hint: String, highlight := -1, world := true) -> void:
	_highlight = highlight
	_entering = false
	_title.text = tr("MENU_HIGHSCORES")
	_hint.text = hint
	_entry.hide()
	_rows.show()
	$Tabs.visible = Online.active
	_world = world and Online.active
	_update_rows()
	Online.refresh()
	show()


func _on_online_changed() -> void:
	if visible and _world and not _entering:
		_update_rows()


func _update_rows() -> void:
	$Tabs.text = tr("SCORES_WORLD" if _world else "SCORES_LOCAL")
	for child in _rows.get_children():
		child.queue_free()
	var list := Online.top if _world else Highscores.entries()
	if _world and list.is_empty() and Online.status != Online.Status.READY:
		var failed := Online.status == Online.Status.FAILED
		_add_cell(tr("SCORES_OFFLINE" if failed else "SCORES_LOADING"), 36, 3, Color.WHITE)
		return
	for i in Highscores.MAX_ENTRIES:
		var filled := i < list.size()
		var mine: bool = i == _highlight
		if _world:
			mine = filled and list[i].id == Online.last_id
		var color := YELLOW if mine else Color.WHITE if filled else Color(1, 1, 1, 0.35)
		_add_cell(str(i + 1), 14, i, color)
		_add_cell(list[i].name if filled else ". . .", 34, i, color)
		_add_cell("%05d" % list[i].score if filled else "00000", 72, i, color)
		_add_cell(tr("SCORES_LEVEL") % list[i].level if filled else "", 112, i, color)


func _add_cell(text: String, x: float, row: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(x, row * 10)
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	_rows.add_child(label)


func _process(delta: float) -> void:
	if not visible:
		return
	if not _entering:
		if Online.active and (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right")):
			_world = not _world
			Sound.play("menu_move")
			_update_rows()
		return
	# Den valde bokstaven blinkar.
	var blink := int(Time.get_ticks_msec() / 200.0) % 2 == 0
	for i in 3:
		_letter(i).modulate = YELLOW if i == _position and blink else Color.WHITE
	_wait_left -= delta
	if _wait_left > 0.0:
		return

	_scroll_letter(delta)
	if Input.is_action_just_pressed("throw_center") or Input.is_action_just_pressed("ui_accept"):
		_next()
	elif Input.is_action_just_pressed("move_right"):
		_move_to(_position + 1)
	elif (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("back")
			or Input.is_action_just_pressed("ui_cancel")):
		_move_to(_position - 1)


func _scroll_letter(delta: float) -> void:
	# Ned går framover i alfabetet, som i ei liste.
	var step := int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up"))
	if step == 0:
		_repeat_left = 0.0
		return
	var fresh := Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("move_up")
	_repeat_left -= delta
	if not fresh and _repeat_left > 0.0:
		return
	_repeat_left = REPEAT_DELAY if fresh else REPEAT_TIME
	# posmod går rundt i ring òg for negative tal, som % i Python.
	_initials[_position] = posmod(_initials[_position] + step, LETTERS.length())
	Sound.play("menu_move")
	_update_letters()


func _move_to(place: int) -> void:
	_position = clampi(place, 0, 2)
	Sound.play("menu_move")


func _next() -> void:
	Sound.play("menu_select")
	if _position < 2:
		_position += 1
		return
	_entering = false
	_last_initials = ""
	for index in _initials:
		_last_initials += LETTERS[index]
	var rank := Highscores.add(_last_initials, _score, _level)
	Online.submit(_last_initials, _score, _level)
	entered.emit(rank)


func _update_letters() -> void:
	for i in 3:
		_letter(i).text = LETTERS[_initials[i]]


func _letter(index: int) -> Label:
	return $Entry/Letters.get_child(index)
