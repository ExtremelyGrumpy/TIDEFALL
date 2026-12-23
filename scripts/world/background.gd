extends Node2D
## Reskinned world at the ORIGINAL's exact geometry (stage 500x400):
## the tower occupies the mansion's footprint (200x182 art box centred at 260,101),
## defenses cascade down its base, ocean surf runs along the bottom edge.
## All vector art drawn procedurally - nothing survives from the original.

var detail := 1
var _t := 0.0

# anchor lines (match original logic coordinates)
const SHORE_Y0 := 215.0     # wet sand begins (below the defense ladder)
const SURF_Y := 372.0       # wave line
const TOWER_X := 260.0      # original defense0 (mansion) centre

func _process(delta: float) -> void:
	_t += delta
	# original sprite 84: complex mode rotates the moon and drifts clouds
	if detail >= 1:
		queue_redraw()

func _draw() -> void:
	var W := 500.0
	# --- sky gradient (dusk teal -> deep) ---
	var sky_cols := [Color("1a2f4a"), Color("25445e"), Color("31556e"), Color("3d6678")]
	for i in sky_cols.size():
		draw_rect(Rect2(0, i * 80.0, W, 82), sky_cols[i])
	# stars
	var st := SEED_POS
	for i in 26:
		var p := Vector2(fposmod(st[i * 2] + i * 37.0, W), st[i * 2 + 1])
		var tw: float = 0.5 + 0.5 * sin(_t * 1.7 + i * 2.1) if detail == 1 else 0.8
		draw_circle(p, 1.2, Color(1, 1, 1, 0.55 * tw))
	# moon (slow rotation, like the original's moon._rotation += 0.01)
	var moon_ang := _t * 0.3 if detail >= 1 else 0.0
	var mv := Vector2(428, 56)
	draw_circle(mv, 24, Color("e8ecf2"))
	draw_circle(mv, 20, Color("f5f7fa"))
	draw_circle(mv + Vector2(cos(moon_ang), sin(moon_ang)) * 7.0, 4.5, Color("d8dde6"))
	draw_circle(mv + Vector2(cos(moon_ang + 2.1), sin(moon_ang + 2.1)) * 10.0, 3.2, Color("d8dde6"))
	# drifting clouds
	if detail == 1:
		for c in 3:
			var cx := fposmod(560 - _t * (10 + c * 6) + c * 240.0, 720.0) - 120.0
			var cy := 36.0 + c * 30.0
			_cloud(Vector2(cx, cy), 1.0 - c * 0.18)

	# --- the great ocean cliff (behind the tower) ---
	_cliff()

	# --- lighthouse tower: the defended structure, fisherman on its gallery ---
	_tower()

	# --- beach / wet sand ---
	draw_rect(Rect2(0, SHORE_Y0, W, SURF_Y - SHORE_Y0), Color("6d6152"))
	draw_rect(Rect2(0, SHORE_Y0, W, 6), Color("7d7060"))
	for i in 5:
		var y := SHORE_Y0 + 16.0 + i * 28.0
		var pts := PackedVector2Array()
		for x in range(0, 510, 20):
			pts.append(Vector2(x, y + sin(x * 0.05 + i * 2.4) * 2.0))
		draw_polyline(pts, Color(0, 0, 0, 0.08), 1.5)

	# --- open ocean + surf ---
	draw_rect(Rect2(0, SURF_Y, W, 400 - SURF_Y), Color("1d4a5e"))
	for w in 2:
		var wy := SURF_Y + 7.0 + w * 12.0
		var pts2 := PackedVector2Array()
		var sp := _t * (14.0 + w * 9.0) if detail == 1 else 0.0
		for x in range(-20, 520, 14):
			pts2.append(Vector2(x, wy + sin((x + sp) * 0.045 + w * 1.9) * (2.4 + w)))
		draw_polyline(pts2, Color("cfe6ec", 0.75 - w * 0.18), 2.2 - w * 0.5)
	var foam := PackedVector2Array()
	for x in range(-20, 520, 12):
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
	# towering rock mass behind the tower (fills the original background box)
	var rock := PackedVector2Array([
		Vector2(40, 240), Vector2(60, 150), Vector2(45, 90), Vector2(85, 30),
		Vector2(150, 55), Vector2(195, 8), Vector2(280, 0), Vector2(370, 16),
		Vector2(410, 58), Vector2(455, 38), Vector2(480, 110), Vector2(465, 170),
		Vector2(495, 240), Vector2(495, 252), Vector2(40, 252)])
	draw_colored_polygon(rock, Color("232a33"))
	for i in 6:
		var y := 40.0 + i * 32.0
		var pts := PackedVector2Array()
		for x in range(35, 500, 25):
			var yy := y + sin(x * 0.03 + i * 1.7) * 6.0
			if yy < 250: pts.append(Vector2(x, yy))
		if pts.size() > 2:
			draw_polyline(pts, Color(0, 0, 0, 0.18), 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(280, 0), Vector2(370, 16), Vector2(410, 58), Vector2(455, 38),
		Vector2(480, 110), Vector2(465, 170), Vector2(495, 240), Vector2(360, 244),
		Vector2(310, 120), Vector2(280, 40)]), Color(0, 0, 0, 0.25))
	draw_circle(Vector2(100, 190), 16, Color(0, 0, 0, 0.55))
	draw_circle(Vector2(440, 150), 12, Color(0, 0, 0, 0.5))

func _tower() -> void:
	# footprint matches the original mansion art box (200x182 centred 260,101)
	# rocky footing at the shore end
	draw_colored_polygon(PackedVector2Array([
		Vector2(206, 212), Vector2(224, 196), Vector2(296, 196), Vector2(314, 212),
		Vector2(304, 220), Vector2(216, 220)]), Color("2a323c"))
	# trunk: tapering 90 -> 56 wide, base y 198 up to gallery y 88
	draw_colored_polygon(PackedVector2Array([
		Vector2(215, 198), Vector2(305, 198), Vector2(288, 88), Vector2(232, 88)]), Color("d8dde4"))
	# red bands
	for i in 4:
		var y0 := 184.0 - i * 28.0
		var w_bot := 90.0 - i * 9.0
		var w_top := 90.0 - (i + 1) * 9.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(TOWER_X - w_bot / 2, y0), Vector2(TOWER_X + w_bot / 2, y0),
			Vector2(TOWER_X + w_top / 2, y0 - 14), Vector2(TOWER_X - w_top / 2, y0 - 14)]), Color("b8433c"))
	# shading edge
	draw_line(Vector2(292, 194), Vector2(284, 92), Color(0, 0, 0, 0.25), 4.0)
	# door at the base (defense ladder stacks in front of it)
	draw_rect(Rect2(244, 152, 32, 46), Color("241b12"))
	draw_rect(Rect2(246, 154, 28, 44), Color("5c4a33"))
	draw_line(Vector2(260, 154), Vector2(260, 198), Color(0, 0, 0, 0.35), 2)
	var glow := 0.75 + 0.25 * sin(_t * 2.2) if detail == 1 else 0.8
	# windows up the trunk
	for wy in [138.0, 108.0]:
		draw_rect(Rect2(255, wy, 10, 12), Color(1, 0.85, 0.5, glow * 0.9))
		draw_rect(Rect2(255, wy, 10, 12), Color("3a2c1a"), false, 1.2)
	# gallery deck (fisherman stands here, feet at y ~84)
	draw_rect(Rect2(224, 84, 72, 9), Color("3d4750"))
	draw_rect(Rect2(224, 84, 72, 3), Color("556270"))
	for px in 8:  # railing
		draw_line(Vector2(227 + px * 9, 84), Vector2(227 + px * 9, 70), Color("556270"), 1.6)
	draw_line(Vector2(224, 70), Vector2(296, 70), Color("556270"), 2.0)
	# watch room
	draw_rect(Rect2(236, 58, 48, 26), Color("c8ccd2"))
	draw_rect(Rect2(241, 62, 38, 13), Color("2e3f46"))
	# lamp room
	draw_rect(Rect2(241, 34, 38, 24), Color(1, 0.9, 0.55, glow))
	draw_rect(Rect2(239, 32, 42, 4), Color("2b2f36"))
	draw_rect(Rect2(239, 58, 42, 4), Color("2b2f36"))
	# roof cone + finial
	draw_colored_polygon(PackedVector2Array([
		Vector2(237, 32), Vector2(283, 32), Vector2(260, 14)]), Color("2b2f36"))
	draw_line(Vector2(260, 14), Vector2(260, 5), Color("2b2f36"), 2.5)
	draw_circle(Vector2(260, 4), 2.5, Color("b8433c"))
	# sweeping beam from the lamp
	if detail == 1:
		var ang := _t * 0.7
		var dir := Vector2(cos(ang), abs(sin(ang)) * 0.25 + 0.08)
		if dir.x < 0: dir.x = -dir.x
		var tip := Vector2(260, 46) + dir.normalized() * 900.0
		draw_line(Vector2(260, 46), tip, Color(1, 0.95, 0.75, 0.06), 40.0)
		draw_line(Vector2(260, 46), tip, Color(1, 0.95, 0.75, 0.09), 16.0)
