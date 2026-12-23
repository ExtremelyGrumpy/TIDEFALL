extends Node2D
## The 10 defenses at the ORIGINAL's exact placements and art footprints
## (extracted from the SWF PlaceObject2 records):
##   0 Boathouse/tower (260,101) 200x182   1 Plank Shutters (249,148) 132x47
##   2 Sandbags (247,177) 92x32 s0.71      3 Driftwood Barricade (249,196) 97x33
##   4 Fisher's Net (256,198) 163x42       5 Razor Kelp (256,212) 231x75
##   6 Iron Tidal Gate (265,212) 313x101   7 Urchin Bed (270,237) 271x49
##   8 Sea Mines (259,269) 251x17          9 Repair Crabs
## Power bars (defbar char 300 = 21x16) sit in the original's arc positions.

# exact original placements
const POS := [
	Vector2(260.4, 101.3), Vector2(249.2, 148.5), Vector2(247.4, 177.0),
	Vector2(248.7, 196.4), Vector2(256.1, 198.2), Vector2(256.1, 212.2),
	Vector2(264.9, 212.1), Vector2(270.0, 237.3), Vector2(258.6, 268.7),
]
const ART := [
	Vector2(200, 182), Vector2(132, 47), Vector2(92, 32), Vector2(97, 33),
	Vector2(163, 42), Vector2(231, 75), Vector2(313, 101), Vector2(271, 49),
	Vector2(251, 17),
]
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
	for i in 7:
		var hp: float = p[Globals.PD0 + i]
		if hp > 0:
			_draw_defense(i, hp)
	for i in 7:
		if p[Globals.PD0 + i] > 0:
			_draw_bar(i, p[Globals.PD0 + i], Globals.DEFENSES[i][2])
	if p[Globals.PD0 + 7] > 0:
		_urchins(int(p[Globals.PD0 + 7]))
	if p[Globals.PD0 + 8] > 0:
		_mines(int(p[Globals.PD0 + 8]))
	if p[Globals.PDAR] > 0:
		_crabs(p[Globals.PDAR])

func _draw_bar(i: int, hp: float, maxhp: float) -> void:
	# defbar char 300: 21x16 box (label above a small bar) at the original arc spots
	var pos: Vector2 = BAR_POS[i]
	var pct: float = clampf(hp / maxhp, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, pos + Vector2(0, 7), str(int(ceil(hp))), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e6f2ee"))
	draw_rect(Rect2(pos.x, pos.y + 9, 21, 4), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(pos.x, pos.y + 9, 21 * pct, 4), Color("7df2c0").lerp(Color("d84a3a"), 1.0 - pct))

func _draw_defense(i: int, hp: float) -> void:
	var c: Vector2 = POS[i]
	var a: Vector2 = ART[i]
	var worn: float = clampf(1.0 - hp / Globals.DEFENSES[i][2], 0.0, 1.0)
	var x0 := c.x - a.x / 2
	var y0 := c.y - a.y / 2
	match i:
		0:
			pass  # the tower itself is drawn by the background
		1:  # plank shutters 132x47
			for b in 4:
				var yy := y0 + 6 + b * 11
				draw_line(Vector2(x0 + 8, yy), Vector2(x0 + a.x - 8, yy + 3), Color("7a5c36").darkened(worn * 0.3), 7.0)
			for n in 6:
				draw_circle(Vector2(x0 + 20 + n * 18, y0 + 12 + (n % 2) * 18), 1.8, Color("2b2119"))
		2:  # sandbags 92x32 at 0.71
			for row in 3:
				for cc in (5 - row):
					var bx := x0 + 10 + row * 9 + cc * 16
					var by := y0 + 7 + row * 9
					_ellipse(Vector2(bx, by), Vector2(9, 5), Color("8a7a58").darkened(worn * 0.3))
		3:  # driftwood barricade 97x33
			for b in 5:
				draw_line(Vector2(x0 + 8 + b * 20, y0 + a.y - 2), Vector2(x0 + 12 + b * 20, y0 + 2 + (b % 2) * 5), Color("6b5738").darkened(worn * 0.35), 4.5)
			draw_line(Vector2(x0 + 2, y0 + a.y / 2), Vector2(x0 + a.x - 2, y0 + a.y / 2 - 3), Color("54452c"), 3.5)
		4:  # fisher's net 163x42
			draw_line(Vector2(x0 + 6, y0 + 4), Vector2(x0 + 6, y0 + a.y - 2), Color("54452c"), 3.0)
			draw_line(Vector2(x0 + a.x - 6, y0 + 4), Vector2(x0 + a.x - 6, y0 + a.y - 2), Color("54452c"), 3.0)
			for r in 3:
				draw_line(Vector2(x0 + 4, y0 + 8 + r * 11), Vector2(x0 + a.x - 4, y0 + 8 + r * 11), Color("cfd8cc", 0.65), 1.2)
			for cc in 9:
				draw_line(Vector2(x0 + 8 + cc * 18, y0 + 4), Vector2(x0 + 8 + cc * 18, y0 + a.y - 3), Color("cfd8cc", 0.5), 1.0)
		5:  # razor kelp 231x75
			for f2 in 16:
				var fx := x0 + 8 + f2 * 13.5
				var sway := sin(_t * 2.0 + f2) * 3.0
				var fh := 26.0 + (f2 % 4) * 10.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(fx - 3.5, y0 + a.y - 2), Vector2(fx - 1 + sway, y0 + a.y - fh),
					Vector2(fx + 1 + sway, y0 + a.y - fh), Vector2(fx + 3.5, y0 + a.y - 2)]),
					Color("3f8f4f").darkened(worn * 0.3))
				draw_line(Vector2(fx - 1 + sway, y0 + a.y - fh + 6), Vector2(fx + 1 + sway, y0 + a.y - 8), Color("d7ffe8"), 1.0)
		6:  # iron tidal gate 313x101
			for b in 12:
				draw_line(Vector2(x0 + 10 + b * 25, y0 + 6), Vector2(x0 + 10 + b * 25, y0 + a.y - 6), Color("5b6570").lightened(0.05), 5.0)
			draw_line(Vector2(x0 + 4, y0 + 4), Vector2(x0 + a.x - 4, y0 + 4), Color("47505a"), 6.0)
			draw_line(Vector2(x0 + 4, y0 + a.y - 4), Vector2(x0 + a.x - 4, y0 + a.y - 4), Color("47505a"), 6.0)

func _urchins(count: int) -> void:
	var c: Vector2 = POS[7]
	var a: Vector2 = ART[7]
	for u in mini(count, 10):
		var ux := c.x - a.x / 2 + 14 + (u % 5) * 60.0 + (u / 5) * 30.0
		var uy := c.y - a.y / 2 + 12 + (u / 5) * 24.0
		for sp in 7:
			var ang := TAU * sp / 7.0 + _t * 0.4
			draw_line(Vector2(ux, uy), Vector2(ux, uy) + Vector2(cos(ang), sin(ang) * 0.5) * 7.0, Color("2b2438"), 1.4)
		draw_circle(Vector2(ux, uy), 3.4, Color("3a3152"))

func _mines(count: int) -> void:
	var c: Vector2 = POS[8]
	var a: Vector2 = ART[8]
	for m in mini(count, 10):
		var mx := c.x - a.x / 2 + 14 + m * 24.0
		var my := c.y + sin(_t * 2.0 + m * 1.3) * 3.0
		draw_circle(Vector2(mx, my), 7.0, Color("37414e"))
		draw_circle(Vector2(mx - 2, my - 2), 2.0, Color("6a7684"))
		for sp in 4:
			var ang := TAU * sp / 4.0 + 0.6
			draw_circle(Vector2(mx, my) + Vector2(cos(ang), sin(ang)) * 7.5, 1.6, Color("2b333d"))

func _crabs(rate: float) -> void:
	var n := 2 + int(rate / 2.0)
	for cr in mini(n, 6):
		var t := _t * (2.0 + rate * 0.05) + cr * 2.1
		var cx := POS[1].x + sin(t) * 70.0
		var cy := 224.0 + (cr % 3) * 22.0
		var scuttle := sin(t * 8.0) * 1.5
		_ellipse(Vector2(cx, cy), Vector2(6, 3.5), Color("c96b3a"))
		for sd in [-1.0, 1.0]:
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy - 2 + scuttle), Color("a34e26"), 1.4)
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy + 2 - scuttle), Color("a34e26"), 1.4)
		draw_circle(Vector2(cx + 3, cy - 4), 1.2, Color(0.1, 0.1, 0.1))
		draw_circle(Vector2(cx - 3, cy - 4), 1.2, Color(0.1, 0.1, 0.1))

func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(c + Vector2(cos(TAU * i / 14.0) * r.x, sin(TAU * i / 14.0) * r.y))
	draw_colored_polygon(pts, col)
