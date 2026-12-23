extends Node2D
## The fisherman - reskinned player character. Movement logic lives in game_screen
## (verbatim 1px/frame window-follow from the original move_player()).

var facing := 0        # -1 left, 1 right, 0 aim
var weapon_index := 0
var attacking_glow := 0.0

func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var bob := sin(t * 3.0) * 1.2
	var flip := 1.0 if facing >= 0 else -1.0
	# reflection puddle
	draw_ellipse(Vector2(0, 4), Vector2(26, 5), Color(0, 0, 0, 0.25))
	# boots
	draw_rect(Rect2(-13, -8 + bob * 0.3, 10, 9), Color("2b2119"))
	draw_rect(Rect2(3, -8 + bob * 0.3, 10, 9), Color("2b2119"))
	# yellow slicker body
	draw_colored_polygon(PackedVector2Array([
		Vector2(-14, -8), Vector2(-17, -46 + bob), Vector2(0, -52 + bob),
		Vector2(17, -46 + bob), Vector2(14, -8)]), Color("e8b23a"))
	draw_line(Vector2(0, -46 + bob), Vector2(0, -10), Color("c2922a"), 2.0)
	# arms toward weapon
	var aim := facing == 0
	var arm_tips := Vector2(20 * flip, -38 + bob)
	draw_line(Vector2(-10 * flip, -40 + bob), arm_tips, Color("e8b23a"), 6.0)
	draw_line(Vector2(8 * flip, -36 + bob), arm_tips, Color("e8b23a"), 6.0)
	# weapon
	draw_weapon(arm_tips, flip, t)
	# head + beard + sou'wester hat
	draw_circle(Vector2(0, -58 + bob), 10, Color("d9a878"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11, -62 + bob), Vector2(11, -62 + bob), Vector2(0, -74 + bob)]), Color("e8b23a"))
	draw_rect(Rect2(-13, -63 + bob, 26, 4), Color("c2922a"))
	draw_circle(Vector2(-3 * flip, -54 + bob), 2.2, Color(0.1, 0.1, 0.1))
	# beard
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7, -56 + bob), Vector2(7, -56 + bob), Vector2(2 * flip, -44 + bob)]), Color("8a8378"))
	if aim:
		# aim glint
		var g := 0.4 + 0.3 * sin(t * 6.0)
		draw_circle(Vector2(24 * flip, -44 + bob), 2.0, Color(1, 1, 1, g))

func draw_weapon(origin: Vector2, flip: float, t: float) -> void:
	match weapon_index:
		0:  # slingshot
			draw_line(origin + Vector2(-2 * flip, 0), origin + Vector2(8 * flip, -8), Color("6b4a2a"), 2.5)
			draw_line(origin + Vector2(-2 * flip, 0), origin + Vector2(8 * flip, 4), Color("6b4a2a"), 2.5)
			draw_line(origin + Vector2(8 * flip, -8), origin + Vector2(8 * flip, 4), Color("3a2c1a"), 1.2)
		1, 2, 3:  # pistols
			draw_rect(Rect2(origin.x - 3 * flip, origin.y - 5, 16 * flip, 5), Color("4a4f57"))
			draw_rect(Rect2(origin.x - 4 * flip, origin.y - 2, 5 * flip, 8), Color("6b4a2a"))
		4:  # whaling gun
			draw_rect(Rect2(origin.x - 4 * flip, origin.y - 6, 26 * flip, 6), Color("50565e"))
			draw_line(origin + Vector2(20 * flip, -3), origin + Vector2(32 * flip, -3), Color("9aa3ad"), 2.0)
		5:  # long rifle
			draw_rect(Rect2(origin.x - 6 * flip, origin.y - 5, 34 * flip, 4), Color("3d4249"))
			draw_rect(Rect2(origin.x - 8 * flip, origin.y - 3, 8 * flip, 7), Color("6b4a2a"))
		6:  # gatling harpoon
			draw_rect(Rect2(origin.x - 4 * flip, origin.y - 7, 18 * flip, 9), Color("43484f"))
			for i in 3:
				draw_line(origin + Vector2(14 * flip, -6 + i * 3), origin + Vector2(30 * flip, -6 + i * 3), Color("7d868f"), 1.6)
		7:  # seafire jug in hand
			draw_circle(origin + Vector2(14 * flip, -2), 6, Color("3f7d6b"))
			draw_circle(origin + Vector2(14 * flip, -2), 3, Color("7df2c0", 0.5 + 0.3 * sin(t * 9)))
		8:  # depth charge
			draw_circle(origin + Vector2(14 * flip, -2), 7, Color("2f3540"))
			draw_line(origin + Vector2(14 * flip, -9), origin + Vector2(16 * flip, -14), Color("c8b26a"), 1.5)
		_:
			pass

func draw_ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2(cos(TAU * i / 20.0) * r.x, sin(TAU * i / 20.0) * r.y))
	draw_colored_polygon(pts, col)
