extends Node2D
## The 10 defenses as ORIGINAL sprites at the extracted placements:
## each has 2 frames — intact / damaged (original advances a frame below half
## power in show_defenses). Defbars (char 300) in the original arc + power text.

const ART := "res://original/art/"

const POS := [
	Vector2(260.4, 101.3), Vector2(249.2, 148.5), Vector2(247.4, 177.0),
	Vector2(248.7, 196.4), Vector2(256.1, 198.2), Vector2(256.1, 212.2),
	Vector2(264.9, 212.1), Vector2(270.0, 237.3), Vector2(258.6, 268.7),
]
const NAMES := ["mansion", "defense1", "defense2", "defense3", "defense4",
	"defense5", "defense6", "defense7", "defense8"]
const BAR_POS := [
	Vector2(163, 118), Vector2(190, 148), Vector2(243, 163), Vector2(277, 184),
	Vector2(321, 188), Vector2(348, 199), Vector2(380, 212), Vector2(409, 225),
	Vector2(427, 259),
]

var game: Node = null
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var p: Array = Globals.ar_player
	# structures (frame 2 = damaged, as in show_defenses' nextFrame below half)
	for i in range(1, 7):
		var hp: float = p[Globals.PD0 + i]
		if hp > 0:
			var frame := 2 if hp < Globals.DEFENSES[i][2] / 2.0 else 1
			var tex: Texture2D = load(ART + "%s_%d.png" % [NAMES[i], frame])
			var size := tex.get_size()
			draw_texture(tex, POS[i] - size / 2.0)
	# urchin bed (7) and sea mines (8) drawn as sprites + live counters
	if p[Globals.PD0 + 7] > 0:
		var tex7: Texture2D = load(ART + "defense7_1.png")
		draw_texture(tex7, POS[7] - tex7.get_size() / 2.0)
		_urchins(int(p[Globals.PD0 + 7]))
	if p[Globals.PD0 + 8] > 0:
		var tex8: Texture2D = load(ART + "defense8_1.png")
		draw_texture(tex8, POS[8] - tex8.get_size() / 2.0)
		_mines(int(p[Globals.PD0 + 8]))
	# repair crabs (9) — scuttling markers when the crew is owned
	if p[Globals.PDAR] > 0:
		_crabs(p[Globals.PDAR])
	# power bars in the original arc
	for i in 7:
		if p[Globals.PD0 + i] > 0:
			_draw_bar(i, p[Globals.PD0 + i], Globals.DEFENSES[i][2])

func _draw_bar(i: int, hp: float, maxhp: float) -> void:
	var pos: Vector2 = BAR_POS[i]
	var pct: float = clampf(hp / maxhp, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, pos + Vector2(0, 7), str(int(ceil(hp))), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e6f2ee"))
	draw_rect(Rect2(pos.x, pos.y + 9, 21, 4), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(pos.x, pos.y + 9, 21 * pct, 4), Color("7df2c0").lerp(Color("d84a3a"), 1.0 - pct))

func _urchins(count: int) -> void:
	var c: Vector2 = POS[7]
	for u in mini(count, 10):
		var ux := c.x - 120 + (u % 5) * 60.0 + (u / 5) * 30.0
		var uy := c.y - 12 + (u / 5) * 24.0
		for sp in 7:
			var ang := TAU * sp / 7.0 + _t * 0.4
			draw_line(Vector2(ux, uy), Vector2(ux, uy) + Vector2(cos(ang), sin(ang) * 0.5) * 7.0, Color("2b2438"), 1.4)
		draw_circle(Vector2(ux, uy), 3.4, Color("3a3152"))

func _mines(count: int) -> void:
	var c: Vector2 = POS[8]
	for m in mini(count, 10):
		var mx := c.x - 110 + m * 24.0
		var my := c.y + sin(_t * 2.0 + m * 1.3) * 3.0
		draw_circle(Vector2(mx, my), 7.0, Color("37414e"))
		draw_circle(Vector2(mx - 2, my - 2), 2.0, Color("6a7684"))

func _crabs(rate: float) -> void:
	var n := 2 + int(rate / 2.0)
	for cr in mini(n, 6):
		var t := _t * (2.0 + rate * 0.05) + cr * 2.1
		var cx := POS[1].x + sin(t) * 70.0
		var cy := 224.0 + (cr % 3) * 22.0
		var scuttle := sin(t * 8.0) * 1.5
		var pts := PackedVector2Array()
		for i in 14:
			pts.append(Vector2(cx, cy) + Vector2(cos(TAU * i / 14.0) * 6, sin(TAU * i / 14.0) * 3.5))
		draw_colored_polygon(pts, Color("c96b3a"))
		for sd in [-1.0, 1.0]:
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy - 2 + scuttle), Color("a34e26"), 1.4)
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy + 2 - scuttle), Color("a34e26"), 1.4)
