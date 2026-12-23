extends Node2D
## The 10 defenses, reskinned. Slots/port order exactly like the original:
## 0 Boathouse, 1 Plank Shutters, 2 Sandbags, 3 Driftwood Barricade,
## 4 Fisher's Net, 5 Razor Kelp, 6 Iron Tidal Gate, 7 Urchin Bed,
## 8 Sea Mines, 9 Repair Crabs.

const CENTRE_X := 240.0
# visual anchor for each blocking defense (matches original top_y ladder)
const ANCHOR_Y := [170.0, 240.0, 258.0, 274.0, 290.0, 306.0, 322.0]
const SURF_Y := 395.0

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
			_draw_bar(i, hp, Globals.DEFENSES[i][2])
	# urchin bed (7) - spiky patches across the approach
	if p[Globals.PD0 + 7] > 0:
		_urchins(int(p[Globals.PD0 + 7]))
	# sea mines (8) - floating spheres in the surf
	if p[Globals.PD0 + 8] > 0:
		_mines(int(p[Globals.PD0 + 8]))
	# repair crabs (9) - scuttle when repairing
	if p[Globals.PDAR] > 0:
		_crabs(p[Globals.PDAR])

func _draw_bar(i: int, hp: float, maxhp: float) -> void:
	var y: float = ANCHOR_Y[i] - (25.0 if i == 0 else 18.0)
	var w := 54.0
	var pct: float = clampf(hp / maxhp, 0.0, 1.0)
	draw_rect(Rect2(CENTRE_X - w / 2 - 1, y - 1, w + 2, 6), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(CENTRE_X - w / 2, y, w * pct, 4), Color("7df2c0").lerp(Color("d84a3a"), 1.0 - pct))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(CENTRE_X - w / 2, y - 3), str(int(ceil(hp))), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e6f2ee"))

func _draw_defense(i: int, hp: float) -> void:
	var y: float = ANCHOR_Y[i]
	var worn: float = clampf(1.0 - hp / Globals.DEFENSES[i][2], 0.0, 1.0)
	match i:
		0:  # boathouse door reinforcement
			pass  # structure itself is drawn by the background
		1:  # plank shutters nailed across the door
			for b in 4:
				var yy: float = y - 14.0 + b * 8.0
				draw_line(Vector2(CENTRE_X - 24, yy), Vector2(CENTRE_X + 24, yy + 2), Color("7a5c36"), 5.0)
			for n in 5:
				draw_circle(Vector2(CENTRE_X - 20 + n * 10, y - 10 + (n % 2) * 8), 1.5, Color("2b2119"))
		2:  # sandbag wall
			for row in 3:
				for c in (5 - row):
					var bx := CENTRE_X - 30 + row * 7 + c * 13
					var by: float = y + row * 6.0 - 6.0
					draw_ellipse2(Vector2(bx, by), Vector2(8, 4.5), Color("8a7a58").darkened(worn * 0.3))
		3:  # driftwood barricade
			for b in 5:
				var ang := -0.4 + b * 0.2
				var seg := Vector2(cos(ang) * 26, sin(ang) * 26)
				draw_line(Vector2(CENTRE_X - 26 + b * 12, y + 8), Vector2(CENTRE_X - 26 + b * 12, y - 14 + b % 2 * 4), Color("6b5738").darkened(worn * 0.35), 4.0)
			draw_line(Vector2(CENTRE_X - 32, y - 2), Vector2(CENTRE_X + 32, y - 6), Color("54452c"), 3.5)
		4:  # fisher's net
			draw_line(Vector2(CENTRE_X - 70, y - 12), Vector2(CENTRE_X - 70, y + 8), Color("54452c"), 3.0)
			draw_line(Vector2(CENTRE_X + 70, y - 12), Vector2(CENTRE_X + 70, y + 8), Color("54452c"), 3.0)
			for r in 3:
				draw_line(Vector2(CENTRE_X - 70, y - 10 + r * 7), Vector2(CENTRE_X + 70, y - 10 + r * 7), Color("cfd8cc", 0.65), 1.2)
			for c in 9:
				draw_line(Vector2(CENTRE_X - 70 + c * 17.5, y - 12), Vector2(CENTRE_X - 70 + c * 17.5, y + 10), Color("cfd8cc", 0.5), 1.0)
		5:  # razor kelp
			for f in 14:
				var fx := CENTRE_X - 88 + f * 13
				var sway := sin(_t * 2.0 + f) * 3.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(fx - 3, y + 10), Vector2(fx - 1 + sway, y - 16 - (f % 3) * 4),
					Vector2(fx + 1 + sway, y - 16 - (f % 3) * 4), Vector2(fx + 3, y + 10)]),
					Color("3f8f4f").darkened(worn * 0.3))
				draw_line(Vector2(fx - 1 + sway, y - 12 - (f % 3) * 4), Vector2(fx + 1 + sway, y - 4), Color("d7ffe8"), 1.0)
		6:  # iron tidal gate
			for b in 8:
				draw_line(Vector2(CENTRE_X - 49 + b * 14, y - 20), Vector2(CENTRE_X - 49 + b * 14, y + 12), Color("5b6570").lightened(0.05), 4.0)
			draw_line(Vector2(CENTRE_X - 52, y - 22), Vector2(CENTRE_X + 52, y - 22), Color("47505a"), 5.0)
			draw_line(Vector2(CENTRE_X - 52, y + 12), Vector2(CENTRE_X + 52, y + 12), Color("47505a"), 5.0)

func _urchins(count: int) -> void:
	for u in mini(count, 10):
		var ux := 170.0 + (u % 5) * 35.0 + (u / 5) * 18.0
		var uy := 300.0 + (u / 5) * 26.0
		for sp in 7:
			var a := TAU * sp / 7.0 + _t * 0.4
			draw_line(Vector2(ux, uy), Vector2(ux, uy) + Vector2(cos(a), sin(a) * 0.5) * 7.0, Color("2b2438"), 1.4)
		draw_circle(Vector2(ux, uy), 3.4, Color("3a3152"))

func _mines(count: int) -> void:
	for m in mini(count, 10):
		var mx := 80.0 + m * 40.0
		var my: float = SURF_Y + 8.0 + sin(_t * 2.0 + m * 1.3) * 3.0
		draw_circle(Vector2(mx, my), 7.0, Color("37414e"))
		draw_circle(Vector2(mx - 2, my - 2), 2.0, Color("6a7684"))
		for sp in 4:
			var a := TAU * sp / 4.0 + 0.6
			draw_circle(Vector2(mx, my) + Vector2(cos(a), sin(a)) * 7.5, 1.6, Color("2b333d"))

func _crabs(rate: float) -> void:
	var n := 2 + int(rate / 2.0)
	for c in mini(n, 6):
		var t := _t * (2.0 + rate * 0.05) + c * 2.1
		var cx := CENTRE_X + sin(t) * 60.0
		var cy := 250.0 + (c % 3) * 24.0
		var scuttle := sin(t * 8.0) * 1.5
		draw_ellipse2(Vector2(cx, cy), Vector2(6, 3.5), Color("c96b3a"))
		for sd in [-1.0, 1.0]:
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy - 2 + scuttle), Color("a34e26"), 1.4)
			draw_line(Vector2(cx, cy), Vector2(cx + sd * 8, cy + 2 - scuttle), Color("a34e26"), 1.4)
		draw_circle(Vector2(cx + 3, cy - 4), 1.2, Color(0.1, 0.1, 0.1))
		draw_circle(Vector2(cx - 3, cy - 4), 1.2, Color(0.1, 0.1, 0.1))

func draw_ellipse2(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		pts.append(c + Vector2(cos(TAU * i / 14.0) * r.x, sin(TAU * i / 14.0) * r.y))
	draw_colored_polygon(pts, col)

