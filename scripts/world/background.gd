extends Node2D
## Reskinned world: dusk sky, moon, towering ocean cliff with lighthouse,
## boathouse at its base (the defended structure), shore, surf and open ocean.
## All vector art drawn procedurally - nothing survives from the original.

var detail := 1
var _t := 0.0

# anchor lines (match original logic coordinates)
const DEF_LINE_Y := 230.0   # outermost defense line (iron gate)
const SHORE_Y0 := 330.0     # wet sand begins
const SURF_Y := 395.0       # wave line
const HOUSE := Rect2(195, 118, 110, 112)  # boathouse footprint

func _process(delta: float) -> void:
	_t += delta
	if detail == 1:
		queue_redraw()

func _draw() -> void:
	var W := 550.0
	# --- sky gradient (dusk teal -> deep) ---
	var sky_cols := [Color("1a2f4a"), Color("25445e"), Color("31556e"), Color("3d6678")]
	for i in sky_cols.size():
		var y0 := i * 80.0
		draw_rect(Rect2(0, y0, W, 82), sky_cols[i])
	# stars
	var st := SEED_POS
	for i in 26:
		var p := Vector2(fposmod(st[i * 2] + i * 37.0, W), st[i * 2 + 1])
		var tw: float = 0.5 + 0.5 * sin(_t * 1.7 + i * 2.1) if detail == 1 else 0.8
		draw_circle(p, 1.2, Color(1, 1, 1, 0.55 * tw))
	# moon
	draw_circle(Vector2(452, 62), 26, Color("e8ecf2"))
	draw_circle(Vector2(444, 56), 22, Color("f5f7fa"))
	draw_circle(Vector2(447, 58), 5, Color("d8dde6"))
	draw_circle(Vector2(455, 66), 3.5, Color("d8dde6"))
	# drifting clouds
	if detail == 1:
		for c in 3:
			var cx := fposmod(600 - _t * (10 + c * 6) + c * 260.0, 780.0) - 130.0
			var cy := 40.0 + c * 34.0
			_cloud(Vector2(cx, cy), 1.0 - c * 0.18)

	# --- the great ocean cliff (behind boathouse) ---
	_cliff()
	_lighthouse()

	# --- boathouse at the cliff base (defended structure) ---
	_boathouse()

	# --- beach / wet sand ---
	draw_rect(Rect2(0, SHORE_Y0, W, 70), Color("6d6152"))
	draw_rect(Rect2(0, SHORE_Y0, W, 6), Color("7d7060"))
	# ripple marks on sand
	for i in 5:
		var y := SHORE_Y0 + 14.0 + i * 11.0
		var pts := PackedVector2Array()
		for x in range(0, 560, 20):
			pts.append(Vector2(x, y + sin(x * 0.05 + i * 2.4) * 2.0))
		draw_polyline(pts, Color(0, 0, 0, 0.08), 1.5)

	# --- open ocean + surf ---
	draw_rect(Rect2(0, SURF_Y, W, 60), Color("1d4a5e"))
	for w in 3:
		var wy := SURF_Y + 6.0 + w * 15.0
		var pts2 := PackedVector2Array()
		var sp := _t * (14.0 + w * 9.0) if detail == 1 else 0.0
		for x in range(-20, 570, 14):
			pts2.append(Vector2(x, wy + sin((x + sp) * 0.045 + w * 1.9) * (2.4 + w)))
		draw_polyline(pts2, Color("cfe6ec", 0.75 - w * 0.18), 2.2 - w * 0.5)
	# foam edge where surf meets sand
	var foam := PackedVector2Array()
	for x in range(-20, 570, 12):
		foam.append(Vector2(x, SURF_Y + sin(x * 0.06 + _t * 20.0) * 3.0 if detail == 1 else SURF_Y))
	draw_polyline(foam, Color(1, 1, 1, 0.55), 3.0)

const SEED_POS := [
	23,5, 71,12, 118,3, 155,17, 190,8, 240,14, 286,4, 318,19, 361,9, 402,15,
	445,6, 480,13, 515,10, 90,28, 210,31, 335,26, 60,44, 175,47, 300,41, 420,49,
	500,37, 130,55, 260,58, 380,52, 34,36, 480,30]

func _cloud(pos: Vector2, s: float) -> void:
	for b in [[0, 0, 26], [22, -8, 20], [44, 2, 24], [64, 6, 16], [20, 8, 18]]:
		draw_circle(pos + Vector2(b[0], b[1]) * s, b[2] * s, Color(0.85, 0.9, 0.95, 0.16))

func _cliff() -> void:
	# towering rock mass behind the boathouse
	var rock := PackedVector2Array([
		Vector2(60, 235), Vector2(80, 150), Vector2(65, 90), Vector2(105, 30),
		Vector2(170, 55), Vector2(215, 10), Vector2(300, 0), Vector2(390, 18),
		Vector2(430, 60), Vector2(475, 40), Vector2(505, 110), Vector2(490, 170),
		Vector2(520, 235), Vector2(520, 250), Vector2(60, 250)])
	draw_colored_polygon(rock, Color("232a33"))
	# strata bands
	for i in 6:
		var y := 40.0 + i * 32.0
		var pts := PackedVector2Array()
		for x in range(55, 525, 25):
			var yy := y + sin(x * 0.03 + i * 1.7) * 6.0
			if yy < 250: pts.append(Vector2(x, yy))
		if pts.size() > 2:
			draw_polyline(pts, Color(0, 0, 0, 0.18), 3.0)
	# rock face shading
	draw_colored_polygon(PackedVector2Array([
		Vector2(300, 0), Vector2(390, 18), Vector2(430, 60), Vector2(475, 40),
		Vector2(505, 110), Vector2(490, 170), Vector2(520, 235), Vector2(380, 240),
		Vector2(330, 120), Vector2(300, 40)]), Color(0, 0, 0, 0.25))
	# cave mouths
	draw_circle(Vector2(120, 190), 16, Color(0, 0, 0, 0.55))
	draw_circle(Vector2(460, 150), 12, Color(0, 0, 0, 0.5))

func _lighthouse() -> void:
	var base := Vector2(348, 60)
	# tower
	draw_colored_polygon(PackedVector2Array([
		Vector2(base.x - 10, base.y), Vector2(base.x + 10, base.y),
		Vector2(base.x + 6, base.y - 42), Vector2(base.x - 6, base.y - 42)]), Color("c8ccd2"))
	for i in 3:
		draw_rect(Rect2(base.x - 9 + i * 6.5, base.y - 40 + i * 12, 4, 10), Color("8b2f2f"))
	# lamp room
	draw_rect(Rect2(base.x - 7, base.y - 56, 14, 14), Color("ffe9a8"))
	draw_rect(Rect2(base.x - 8, base.y - 58, 16, 3), Color("2b2f36"))
	draw_polygon(PackedVector2Array([Vector2(base.x - 8, base.y - 58), Vector2(base.x + 8, base.y - 58),
		Vector2(base.x, base.y - 68)]), PackedColorArray([Color("2b2f36")]))
	# sweeping beam
	if detail == 1:
		var ang := _t * 0.7
		var dir := Vector2(cos(ang), -abs(sin(ang)) * 0.35 - 0.05)
		if dir.x < 0: dir.x = -dir.x
		var tip := base + dir.normalized() * 900.0
		draw_line(Vector2(base.x, base.y - 49), tip, Color(1, 0.95, 0.75, 0.05), 34.0)
		draw_line(Vector2(base.x, base.y - 49), tip, Color(1, 0.95, 0.75, 0.08), 14.0)

func _boathouse() -> void:
	var r := HOUSE
	# walls (weathered timber)
	draw_rect(Rect2(r.position.x, r.position.y + 26, r.size.x, r.size.y - 26), Color("4a3b2d"))
	draw_rect(Rect2(r.position.x, r.position.y + 26, r.size.x, r.size.y - 26), Color(0, 0, 0, 0.12), false, 2)
	for i in 7:  # planks
		draw_line(Vector2(r.position.x, r.position.y + 34 + i * 12), Vector2(r.position.x + r.size.x, r.position.y + 34 + i * 12), Color(0, 0, 0, 0.2), 1.5)
	# pitched roof
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x - 12, r.position.y + 28), Vector2(r.position.x + r.size.x / 2, r.position.y - 8),
		Vector2(r.position.x + r.size.x + 12, r.position.y + 28)]), Color("2e3f46"))
	# big boathouse door (defenses stack in front of this)
	draw_rect(Rect2(r.position.x + 33, r.position.y + 52, 44, 60), Color("241b12"))
	draw_rect(Rect2(r.position.x + 35, r.position.y + 54, 40, 58), Color("5c4a33"))
	draw_line(Vector2(r.position.x + 55, r.position.y + 54), Vector2(r.position.x + 55, r.position.y + 112), Color(0, 0, 0, 0.35), 2)
	# glowing window
	var glow := 0.75 + 0.25 * sin(_t * 2.2) if detail == 1 else 0.8
	draw_rect(Rect2(r.position.x + 10, r.position.y + 40, 15, 13), Color(1, 0.85, 0.5, glow))
	draw_rect(Rect2(r.position.x + 10, r.position.y + 40, 15, 13), Color("3a2c1a"), false, 1.5)
	draw_rect(Rect2(r.position.x + 84, r.position.y + 40, 15, 13), Color(1, 0.85, 0.5, glow * 0.9))
	draw_rect(Rect2(r.position.x + 84, r.position.y + 40, 15, 13), Color("3a2c1a"), false, 1.5)
	# stilts
	for i in 4:
		draw_rect(Rect2(r.position.x + 6 + i * 32, r.position.y + 92, 5, 20), Color("33281c"))
