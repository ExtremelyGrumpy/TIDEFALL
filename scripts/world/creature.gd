extends Node2D
## One sea creature = faithful port of enemy sprite 583 (template duplicated per spawn).
## Origin sits at the torso; the whole node scales like the original's
## _width/_height math (size factor x distance shrink), so creatures rise huge
## out of the surf and dwindle as they close on the boathouse.

# rig-local hit rects — generous like the original's button hit areas, no dead zones
# (priority order matters on overlap: head > body > arms > legs > tail)
const HIT_RECTS := {
	"head": Rect2(-26, -104, 52, 48),
	"body": Rect2(-30, -58, 60, 60),
	"arm_left": Rect2(-52, -62, 26, 56),
	"arm_right": Rect2(26, -62, 26, 56),
	"leg_left": Rect2(-30, 0, 27, 52),
	"leg_right": Rect2(3, 0, 27, 52),
	"tail": Rect2(16, -14, 44, 64),
}
const PART_ORDER := ["head", "body", "arm_left", "arm_right", "leg_left", "leg_right", "tail"]
const FEET_LOCAL := 42.0   # zone-test point (mid-legs), like step_test

# per-type silhouette parameters (9 skins on one rig, as in the original symbols)
const SKINS := [
	{"main": Color("b3592c"), "dark": Color("7a3a1a"), "acc": Color("e08a4e"), "bw": 44, "bh": 44, "hr": 15, "claws": 1.6, "eyestalk": true},
	{"main": Color("5a6b3a"), "dark": Color("3c4a24"), "acc": Color("8aa054"), "bw": 34, "bh": 52, "hr": 13, "lanky": true},
	{"main": Color("3f7d6b"), "dark": Color("285648"), "acc": Color("6fc0a8"), "bw": 26, "bh": 56, "hr": 11, "crest": true, "lanky": true},
	{"main": Color("46586e"), "dark": Color("2e3b4c"), "acc": Color("bde3ff"), "bw": 36, "bh": 46, "hr": 14, "lure": true},
	{"main": Color("6a4d8f"), "dark": Color("483264"), "acc": Color("b49ae0"), "bw": 34, "bh": 46, "hr": 13, "tentacle": true},
	{"main": Color("5d7285"), "dark": Color("3d4d5c"), "acc": Color("93aabe"), "bw": 38, "bh": 48, "hr": 14, "fin": true, "jaws": true},
	{"main": Color("2f5f57"), "dark": Color("1e403a"), "acc": Color("5aa393"), "bw": 40, "bh": 50, "hr": 15, "jaws": true},
	{"main": Color("7d8aa6"), "dark": Color("525d78"), "acc": Color("a5f2ff"), "bw": 42, "bh": 52, "hr": 16, "spots": true, "crest": true},
	{"main": Color("1f2630"), "dark": Color("10141a"), "acc": Color("ff5a4e"), "bw": 50, "bh": 60, "hr": 19, "jaws": true, "fin": true, "spots": true},
]

var enemy_type := 0
var health := 0.0
var total_health := 0.0
var health_old := 0.0
var attack := 0
var alpha := 1.0
var ya := 0.0
var xa := 0.0
var max_y := 430.0
var size_factor := 1.0
var speak_timer := 0
var wound_stage := {}           # part -> 0..2
var game: Node = null           # set by spawner

# rig drawn ~194 local px tall; the ORIGINAL assembled zombie is 28x42 px at
# scale 1 (from the SWF), so on-screen height = 42 * size * vis.
# 42 / 194 = 0.216 reproduces that exactly.
const RIG_SCALE := 0.216

func setup(type: int, g: Node) -> void:
	enemy_type = type
	game = g
	var e: Array = Globals.ENEMIES[type]
	health = e[1]
	total_health = e[1]
	health_old = health
	attack = 0
	alpha = 1.0
	wound_stage.clear()
	speak_timer = int(ceil(randf() * 60))
	# spawn point: original frame 2 of sprite 583
	position = Vector2(randf() * 460.0 + 20.0, 430.0)
	ya = 0.4 + e[3] * randf() / 2.0 + e[3] * randf() / 2.0
	xa = ya * 0.8
	max_y = position.y
	size_factor = e[4]
	_apply_scale()

func _apply_scale() -> void:
	scale = Vector2.ONE * size_factor * _vis() * RIG_SCALE

func _vis() -> float:
	return 1.0 - (max_y - position.y) / max_y if max_y > 0.0 else 1.0

func feet_global() -> Vector2:
	return to_global(Vector2(0, FEET_LOCAL))

# ---------------- per-tick AI (original frame-4 loop, 30 Hz) ----------------
func tick() -> void:
	if Globals.gbl_game_over == 1 or Globals.gbl_game_mode != "game":
		queue_free()
		return
	if health > 0:
		var top_y := 185.0
		var defense_damage := 0.0
		var p: Array = Globals.ar_player
		if p[Globals.PD0 + 3] > 0: top_y = 195.0
		if p[Globals.PD0 + 4] > 0: top_y = 210.0; defense_damage = 0.1
		if p[Globals.PD0 + 5] > 0: top_y = 220.0; defense_damage = 0.3
		if p[Globals.PD0 + 6] > 0: top_y = 230.0; defense_damage = 0.0
		if position.y > top_y:
			position.y -= ya
			if position.x < 240:
				position.x += xa / 2.0
				if position.x < 200: position.x += xa / 2.0
			if position.x > 260:
				position.x -= xa / 2.0
				if position.x > 300: position.x -= xa / 2.0
			# barbed-wire line zones (original defense7/defense8 hitTests)
			game.check_zone_weapons(self)
		else:
			attack = 1
			health -= defense_damage
			_damage_outermost_defense()
			game.ichor_at(feet_global() + Vector2(0, -10), 0.5)
		_apply_scale()
		# creature voice cadence (original speak_timer)
		if Globals.gbl_sound_effects == 1:
			if speak_timer > 0:
				speak_timer -= 1
			else:
				Audio.sfx("groan_%d" % enemy_type, -4.0, 0.12)
				speak_timer = int(ceil(randf() * 90)) + 60
		# seafire pools & explosion zones
		game.check_area_effects(self)
	# death fade: original alpha -= 2 per frame, removeMovieClip on removal
	if health <= 0 or Globals.gbl_game_over == 1:
		alpha -= 2.0 / 30.0
		if alpha <= 0:
			if Globals.gbl_game_over != 1:
				Globals.ar_player[Globals.PLKL] += 1
				Globals.ar_player[Globals.PPTS] += Globals.ENEMIES[enemy_type][0]
				Globals.ar_player[Globals.PMON] += Globals.ENEMIES[enemy_type][1] * (4 - Globals.opt_difficulty)
			get_parent().remove_child(self)  # immediate, like removeMovieClip
			queue_free()
			return
	modulate.a = alpha
	health_old = health
	queue_redraw()

func _damage_outermost_defense() -> void:
	var p: Array = Globals.ar_player
	var q := 6
	while q >= 0:
		if p[Globals.PD0 + q] > 0:
			p[Globals.PD0 + q] -= Globals.ENEMIES[enemy_type][2]
			if p[Globals.PD0 + q] <= 0:
				p[Globals.PD0 + q] = -1
				if q == 0:
					Globals.gbl_game_over = 1
				Audio.sfx("defense_break")
			break
		q -= 1

# ---------------- combat ----------------
func part_at(global_pos: Vector2) -> String:
	if health <= 0:
		return ""
	var local := to_local(global_pos)
	for part in PART_ORDER:
		if HIT_RECTS[part].has_point(local):
			return part
	return ""

func apply_damage(amount: float, part: String, hit_global: Vector2) -> void:
	if health <= 0:
		return
	health -= amount
	var stage: int = wound_stage.get(part, 0)
	wound_stage[part] = mini(stage + 1, 2)
	if total_health > 0 and total_health - health >= total_health / 2.0:
		wound_stage[part] = 2
	game.ichor_at(hit_global, 1.0)
	if Globals.gbl_sound_effects == 1:
		Audio.sfx("hit", -3.0, 0.2)

# ---------------- visuals ----------------
func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	if health <= 0:
		return
	var s: Dictionary = SKINS[enemy_type]
	var t := Time.get_ticks_msec() / 1000.0
	var walking := attack == 0 and position.y > 185.0
	var swing: float = sin(t * 7.0) if walking else 0.0
	var lean: float = 0.28 * sin(minf(t * 5.0, PI)) if attack == 1 else 0.0
	var bob: float = abs(swing) * 2.0
	_draw_tail(s, swing)
	_draw_leg(Vector2(-12, 0), s, swing * 0.5, true)
	_draw_leg(Vector2(12, 0), s, -swing * 0.5, false)
	# body
	var body := PackedVector2Array([
		Vector2(-s.bw / 2, 2), Vector2(-s.bw / 2 - 3, -s.bh + 2 + lean * 10),
		Vector2(0, -s.bh - 4 + lean * 14), Vector2(s.bw / 2 + 3, -s.bh + 2 + lean * 10),
		Vector2(s.bw / 2, 2)])
	draw_colored_polygon(body, s.main)
	draw_colored_polygon(PackedVector2Array([body[2], body[3], body[4], Vector2(s.bw / 2, 2)]), s.dark)
	draw_line(Vector2(-s.bw / 4, -s.bh * 0.45), Vector2(s.bw / 4, -s.bh * 0.45), s.acc.darkened(0.2), 3.0)
	_draw_arm(Vector2(-s.bw / 2, -s.bh * 0.5), s, -swing, true)
	_draw_arm(Vector2(s.bw / 2, -s.bh * 0.5), s, swing, false)
	_draw_head(Vector2(0, -s.bh - 6 + lean * 16), s)
	if s.get("spots", false):
		for i in 5:
			var a := i * TAU / 5.0 + t * 0.5
			var c := Vector2(cos(a) * s.bw * 0.3, -s.bh * (0.2 + 0.12 * i) + sin(a) * 8)
			draw_circle(c, 2.6, Color(s.acc, 0.5 + 0.3 * sin(t * 3 + i)))
	# wound overlays
	for part in wound_stage:
		if wound_stage[part] >= 1:
			var r: Rect2 = HIT_RECTS[part].grow(-4)
			var wc := Color(0.5, 0.1, 0.15, 0.55) if wound_stage[part] == 1 else Color(0.25, 0.02, 0.08, 0.8)
			draw_rect(r, wc)

func _draw_tail(s: Dictionary, swing: float) -> void:
	var pts := PackedVector2Array([
		Vector2(16, -4), Vector2(34, 8 + swing * 3), Vector2(48, 26 + swing * 5),
		Vector2(30, 20 + swing * 4), Vector2(20, 8 + swing * 2)])
	draw_colored_polygon(pts, s.dark)
	draw_colored_polygon(PackedVector2Array([
		Vector2(48, 26 + swing * 5), Vector2(60, 18 + swing * 6), Vector2(58, 36 + swing * 5),
		Vector2(44, 32 + swing * 4)]), s.dark.darkened(0.15))

func _draw_leg(origin: Vector2, s: Dictionary, sw: float, is_left: bool) -> void:
	var dx := -6.0 if is_left else 6.0
	var pts := PackedVector2Array([
		origin + Vector2(dx - 5, 0), origin + Vector2(dx + 5, 0),
		origin + Vector2(dx + 8 + sw * 6, 46), origin + Vector2(dx - 8 + sw * 6, 46)])
	draw_colored_polygon(pts, s.dark)
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(dx - 10 + sw * 6, 46), origin + Vector2(dx + 10 + sw * 6, 46),
		origin + Vector2(dx + sw * 6, 54)]), s.dark.darkened(0.2))

func _draw_arm(origin: Vector2, s: Dictionary, sw: float, is_left: bool) -> void:
	var side := -1.0 if is_left else 1.0
	var arm_len: float = 34.0 * s.get("claws", 1.0)
	var tip := origin + Vector2(side * (18.0 + sw * 5.0), 22.0)
	if s.get("tentacle", false):
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(origin.lerp(tip, i / 5.0) + Vector2(sin(i * 1.2 + t() * 6.0 + side) * 5, 0))
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], s.main, 7.0 - i)
		draw_circle(pts[pts.size() - 1], 3.5, s.acc)
		return
	draw_line(origin, tip, s.main, 9.0)
	var cw: float = 9.0 * s.get("claws", 1.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(side * cw, -6), tip + Vector2(side * cw * 1.7, 1)]), s.acc.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(side * cw, 8), tip + Vector2(side * cw * 1.5, 4)]), s.dark)

func _draw_head(origin: Vector2, s: Dictionary) -> void:
	var r: float = s.hr
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(-r, r * 0.6), origin + Vector2(-r * 0.8, -r * 0.7),
		origin + Vector2(0, -r * 1.15), origin + Vector2(r * 0.8, -r * 0.7),
		origin + Vector2(r, r * 0.6), origin + Vector2(0, r * 1.1)]), s.main)
	if s.get("jaws", false):
		var open := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
		draw_colored_polygon(PackedVector2Array([
			origin + Vector2(-r * 0.7, r * 0.5), origin + Vector2(r * 0.7, r * 0.5),
			origin + Vector2(0, r * (0.9 + open * 0.7))]), s.dark)
		draw_line(origin + Vector2(-r * 0.5, r * 0.62), origin + Vector2(r * 0.5, r * 0.62), Color(1, 1, 1, 0.75), 1.6)
	else:
		draw_line(origin + Vector2(-r * 0.5, r * 0.55), origin + Vector2(r * 0.5, r * 0.55), s.dark, 2.0)
	if s.get("eyestalk", false):
		for sd in [-1.0, 1.0]:
			var e := origin + Vector2(sd * r * 0.55, -r * 0.5)
			draw_line(origin + Vector2(sd * r * 0.3, -r * 0.3), e, s.dark, 2.2)
			draw_circle(e, 3.4, Color.WHITE)
			draw_circle(e, 1.7, Color.BLACK)
	else:
		for sd in [-1.0, 1.0]:
			draw_circle(origin + Vector2(sd * r * 0.45, -r * 0.25), 3.2, s.acc if enemy_type == 8 else Color("ffd94a"))
			draw_circle(origin + Vector2(sd * r * 0.45, -r * 0.25), 1.5, Color.BLACK)
	if s.get("lure", false):
		var tip := origin + Vector2(0, -r * 2.6)
		draw_line(origin + Vector2(0, -r * 0.9), tip, s.dark, 2.4)
		var glow := 0.7 + 0.3 * sin(Time.get_ticks_msec() / 130.0)
		draw_circle(tip, 5.0, Color(s.acc, glow))
		draw_circle(tip, 9.0, Color(s.acc, 0.15 * glow))
	if s.get("fin", false):
		draw_colored_polygon(PackedVector2Array([
			origin + Vector2(-2, -r * 1.0), origin + Vector2(10, -r * 2.4), origin + Vector2(8, -r * 0.9)]), s.dark)
	if s.get("crest", false):
		for i in 4:
			var hx := -r * 0.6 + i * r * 0.4
			draw_colored_polygon(PackedVector2Array([
				origin + Vector2(hx, -r * 0.9), origin + Vector2(hx + 3, -r * 1.9 - (i % 2) * 3), origin + Vector2(hx + 5, -r * 0.85)]), s.acc)

func t() -> float:
	return Time.get_ticks_msec() / 1000.0
