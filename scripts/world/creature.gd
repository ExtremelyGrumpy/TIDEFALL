extends Node2D
## One sea creature = the ORIGINAL enemy rig (char 583), rebuilt from the
## extracted SWF placements: 7 part sprites (9 skins each) at the original
## matrices, original z-order, blood clip (char 582), original assembled
## size 28x42 at scale 1 — only the ocean theme text differs.

const ART := "res://original/art/"

# part placements in enemy-583 space, from the SWF (net of the 560/559 chain),
# in the original depth order (later = drawn on top)
const PARTS := [
	{"name": "leg_left", "pos": Vector2(-1.0, 10.2), "scale": Vector2(0.159, 0.107), "off": Vector2(-24, -8)},
	{"name": "leg_right", "pos": Vector2(3.2, 9.7), "scale": Vector2(0.159, 0.159), "off": Vector2(-23, -8)},
	{"name": "arm_right", "pos": Vector2(4.5, -1.5), "scale": Vector2(0.207, 0.141), "off": Vector2(-10, -49)},
	{"name": "arm_left", "pos": Vector2(-4.3, -1.8), "scale": Vector2(0.211, 0.136), "off": Vector2(-11, -49)},
	{"name": "head", "pos": Vector2(0.1, -7.8), "scale": Vector2(0.107, 0.113), "off": Vector2(-45, -52)},
	{"name": "body", "pos": Vector2(0.3, 4.6), "scale": Vector2(0.138, 0.138), "off": Vector2(-59, -72)},
	{"name": "tail", "pos": Vector2(0.9, 10.8), "scale": Vector2(0.49, 0.49), "off": Vector2(-4, -37)},
]

# generous hit zones over the assembled 28x42 body (button-style, no dead zones)
const HIT_RECTS := {
	"head": Rect2(-11, -14, 22, 14),
	"body": Rect2(-12, -1, 24, 15),
	"arm_left": Rect2(-14, -4, 8, 14),
	"arm_right": Rect2(6, -4, 8, 14),
	"leg_left": Rect2(-10, 13, 10, 15),
	"leg_right": Rect2(1, 13, 10, 15),
	"tail": Rect2(6, 4, 14, 22),
}
const PART_ORDER := ["head", "body", "arm_left", "arm_right", "leg_left", "leg_right", "tail"]
const FEET_LOCAL := 24.0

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
var wound_stage := {}
var blood: Sprite2D
var blood_frame := 0.0
var blood_playing := false
var game: Node = null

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
	# original frame 2 of sprite 583
	position = Vector2(randf() * 460.0 + 20.0, 430.0)
	ya = 0.4 + e[3] * randf() / 2.0 + e[3] * randf() / 2.0
	xa = ya * 0.8
	max_y = position.y
	size_factor = e[4]
	_build_rig()
	_apply_scale()

var part_sprites := {}

func _build_rig() -> void:
	for part in PARTS:
		var s := Sprite2D.new()
		s.texture = load(ART + "%s_%d.png" % [part["name"], enemy_type + 1])
		s.centered = false
		s.offset = part["off"]
		s.position = part["pos"]
		s.scale = part["scale"]
		add_child(s)
		part_sprites[part["name"]] = s
	blood = Sprite2D.new()
	blood.texture = load(ART + "blood_1.png")
	blood.centered = false
	blood.offset = Vector2(-7, -5)
	blood.position = Vector2(0, 10)
	blood.scale = Vector2(1.351, 1.471)
	blood.visible = false
	add_child(blood)

func _apply_scale() -> void:
	scale = Vector2.ONE * size_factor * _vis()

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
			game.check_zone_weapons(self)
		else:
			attack = 1
			health -= defense_damage
			_damage_outermost_defense()
			game.ichor_at(feet_global() + Vector2(0, -10), 0.5)
		_apply_scale()
		if Globals.gbl_sound_effects == 1:
			if speak_timer > 0:
				speak_timer -= 1
			else:
				Audio.sfx_random("voice_%d_" % enemy_type, -4.0, 0.12)
				speak_timer = int(ceil(randf() * 90)) + 60
		game.check_area_effects(self)
	if health <= 0 or Globals.gbl_game_over == 1:
		alpha -= 2.0 / 30.0
		if alpha <= 0:
			if Globals.gbl_game_over != 1:
				Globals.ar_player[Globals.PLKL] += 1
				Globals.ar_player[Globals.PPTS] += Globals.ENEMIES[enemy_type][0]
				Globals.ar_player[Globals.PMON] += Globals.ENEMIES[enemy_type][1] * (4 - Globals.opt_difficulty)
			get_parent().remove_child(self)
			queue_free()
			return
	modulate.a = alpha
	health_old = health
	# blood animation (original blood.play(): 25 frames at 30 fps)
	if blood_playing:
		blood_frame += 1.0
		if blood_frame >= 25.0:
			blood_playing = false
			blood.visible = false
		else:
			blood.texture = load(ART + "blood_%d.png" % (int(blood_frame) + 1))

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
				Audio.sfx_random("defense_break_", -2.0)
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
	# blood at the hit point, exactly like the original (blood._x = mouse - X)
	blood.position = to_local(hit_global)
	blood.visible = true
	blood_frame = 0.0
	blood_playing = true
	# wound darkening stands in for the original's wound-overlay clips
	for wpart in wound_stage:
		if part_sprites.has(wpart):
			var sp: Sprite2D = part_sprites[wpart]
			sp.modulate = Color(0.75, 0.68, 0.68) if wound_stage[wpart] == 1 else Color(0.5, 0.4, 0.4)
	if Globals.gbl_sound_effects == 1:
		Audio.sfx_random("hit_", -3.0, 0.2)

func _process(_d: float) -> void:
	pass
