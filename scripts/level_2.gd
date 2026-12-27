class_name Level2
## Brett 2: Gåvelageret om natta. Same format som level_1.gd.
##   T = lagerhylle, V = pappesker (to ruter breie), . = golv
##   > og < = samleband, to ruter høgt. Set av plass på båe sider av rada.
##   S = reklameseljar, D = pakkedrone, R = robotnisse
##   O = teiprull, L = skannar
##   U = ullsokkar, M = vottar, P = spark, K = kakao, B = kjempesnøball

## Her stoppar skjermen og bossen kjem. Dei 16 siste rutene er arenaen.
const LENGTH := 130

const NAME := "LEVEL_2_NAME"
const GROUND := preload("res://assets/floor.png")
const NOTICE_COLOR := Color(1, 1, 1)
const FOOTPRINT_COLOR := Color(0.86, 0.92, 1.0, 0.45)  # snø frå støvlane, som smeltar fort
const FOOTPRINT_TIME := 2.5
const MUSIC := "level2"
const BOSS_MUSIC := "boss2"
const BOSS := preload("res://scenes/packer.tscn")
const OBSTACLES := {
	"T": preload("res://scenes/shelf.tscn"),
	"V": preload("res://scenes/boxes.tscn"),
}

const ROWS := [
	[2, "T............T"],
	[5, "T.....V......T"],
	[8, ">>>>>>>>>>>>>>"],
	[10, ".....S........"],
	[13, "T...T....T...T"],
	[16, "......B.....S."],
	[19, "<<<<<<<<<<<<<<"],
	[21, "..O..........."],
	[24, "T.V........V.."],
	[27, "......L......."],
	[30, "..U.......S..."],
	[33, ">>>>>>><<<<<<<"],
	[37, "T.....V......T"],
	[40, "...S.....S...."],
	[43, "..M.....O....."],
	[46, "<<<<<<<<<<<<<<"],
	[49, "TTT....L...TTT"],
	[53, "......R......."],
	[56, "..D......B...."],
	[59, ">>>>>>>>>>>>>>"],
	[62, "T...V....V...T"],
	[65, "..S...O...S..."],
	[68, "......P......."],
	[71, "<<<<<<<>>>>>>>"],
	[74, "L.....T......L"],
	[78, "....R....R...."],
	[82, "T..V......V..T"],
	[85, "..D....K......"],
	[88, ">>>>>>>>>>>>>>"],
	[90, ".........S...."],
	[92, "<<<<<<<<<<<<<<"],
	[95, "TTTT.....TTTTT"],
	[98, "...O......O..."],
	[101, "U.....L.....B."],
	[105, "..S..R..S....."],
	[108, "T...V..V.....T"],
	[110, "D............."],
	[112, "M...........B."],
	# Arenaen: to band som går kvar sin veg.
	[118, "<<<<<<<<<<<<<<"],
	[121, ">>>>>>>>>>>>>>"],
]
