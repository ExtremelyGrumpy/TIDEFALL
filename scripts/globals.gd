extends Node
## Globals — verbatim port of the All Hallow's Eve data tables, state and economy.
## All frame-based timing runs at a fixed 30 Hz logic tick (see game.gd).

const FPS := 30
const STAGE := Vector2(500, 400)  # exact All Hallow's Eve stage size

# --- ar_player indices (exact) ---
const PPTS := 0   # points
const PMON := 1   # money
const PWP1 := 2   # main weapon index
const PRW1 := 3   # main reload timer
const PWP2 := 4   # alt weapon index (-1 = none)
const PRW2 := 5   # alt reload timer
const PGKL := 6   # game kills
const PLKL := 7   # level kills
const PW0 := 8    # ammo slots 8..16
const PD0 := 17   # defense slots 17..25 (-1 = not owned)
const PDAR := 26  # auto-repair rate
const AR_LEN := 27

# --- weapon table: [name, cost, clip, reload_frames, damage] ---
const WEAPONS := [
	["Slingshot",       0,  900,  30, 100],
	["Flintlock",       1,  900,  60, 100],
	["Blunderbuss",     1,  900,  90, 100],
	["Harpoon Pistol",  1,  900, 120, 100],
	["Whaling Gun",     1,  900, 150, 100],
	["Long Rifle",      1,  900, 180, 100],
	["Gatling Harpoon", 1, 9000, 120, 100],
	["Seafire Jug",     1,  900, 180, 100],
	["Depth Charge",    1,  900, 150, 100],
]

# --- defense table: [name, cost, power] ---
const DEFENSES := [
	["Boathouse",           0, 100000],
	["Plank Shutters",      1,  10000],
	["Sandbags",            1,  10000],
	["Driftwood Barricade", 1,  10000],
	["Fisher's Net",        1,  10000],
	["Razor Kelp",          1,  10000],
	["Iron Tidal Gate",     1,  10000],
	["Urchin Bed",          1,     10],
	["Sea Mines",           1,     10],
	["Repair Crabs",        1,      0],
]

# --- enemy table: [points, hp_and_base_money, defense_damage, speed, size] ---
const ENEMIES := [
	[10,  3, 0.3, 0.8, 1.5],
	[15,  5, 0.4, 0.9, 2.0],
	[25,  8, 0.5, 1.0, 1.9],
	[40, 12, 0.6, 1.1, 2.2],
	[50, 18, 0.7, 1.2, 2.3],
	[75, 24, 0.8, 1.3, 2.2],
	[150, 32, 0.9, 1.4, 2.3],
	[250, 40, 1.0, 1.5, 2.4],
	[400, 50, 1.1, 1.6, 2.4],
]
const ENEMY_NAMES := [
	"Shore Skitter", "Mud Lurker", "Moray Stalker", "Angler Warden", "Ink Fiend",
	"Mako Brute", "Deep One", "Leviathan Spawn", "Abyssal Titan",
]

# body-part damage multipliers (button hitzone table from the original)
const PART_MULT := {
	"head": 1.5, "body": 1.0, "leg_left": 0.75, "leg_right": 0.75,
	"arm_left": 0.4, "arm_right": 0.4, "tail": 0.3,
}

const DIFF_NAMES := ["", "Easy", "Normal", "Hard"]
const LEVEL_WIN := 35

# --- state ---
var ar_player: Array = []
var gbl_level := 0
var gbl_level_win := LEVEL_WIN
var gbl_level_timer := 0
var gbl_level_timer_max := 0
var gbl_enemy_birth_timer := 0
var gbl_enemy_type_limit := 1
var gbl_enemy_total := 0
var gbl_game_over := 0
var gbl_suicide := 0
var gbl_game_mode := "title"

# options (persisted)
var opt_difficulty := 2
var opt_detail := 1
var opt_quality := 1  # 0 LOW / 1 MEDIUM / 2 HIGH (original opt_quality)
var gbl_sound_music := 1
var gbl_sound_effects := 1

# hall-of-fame tallies
var gbl_level_max := 0
var gbl_kills_max := 0
var gbl_points_max := 0
var gbl_money_max := 0

var saved_game := 0

const SAVE_PATH := "user://all_hallows_eve_save_game.json"

func _ready() -> void:
	reset_run()

func win_levels() -> int:
	return gbl_level_win - 5 * opt_difficulty

func new_player_array() -> Array:
	var a := []
	a.resize(AR_LEN)
	for i in AR_LEN:
		a[i] = -1
	a[PPTS] = 0
	a[PMON] = 0
	a[PGKL] = 0
	a[PLKL] = 0
	a[PD0] = DEFENSES[0][2]          # house full
	a[PWP1] = 0                      # slingshot
	a[PW0 + 0] = WEAPONS[0][2]       # full clip
	a[PRW1] = WEAPONS[0][3]
	a[PWP2] = -1
	a[PRW2] = -1
	return a

func reset_run() -> void:
	ar_player = new_player_array()
	gbl_level = 0
	gbl_game_over = 0
	gbl_suicide = 0
	gbl_enemy_total = 0
	recall_max_scores_reset()

func recall_max_scores_reset() -> void:
	gbl_level_max = 0
	gbl_kills_max = 0
	gbl_points_max = 0
	gbl_money_max = 0

func recall_max_scores() -> void:
	gbl_money_max = max(gbl_money_max, ar_player[PMON])
	gbl_points_max = max(gbl_points_max, ar_player[PPTS])
	gbl_kills_max = max(gbl_kills_max, ar_player[PGKL])
	gbl_level_max = max(gbl_level_max, gbl_level)

func level_setup() -> void:
	gbl_level += 1
	gbl_level_timer_max = 1000 + gbl_level * (20 * opt_difficulty)
	gbl_level_timer = gbl_level_timer_max
	gbl_enemy_birth_timer = get_enemy_birth_rate()
	gbl_enemy_type_limit = mini(int(ceil(float(gbl_level) / (5.0 - opt_difficulty))), 9)
	gbl_enemy_total = 0
	ar_player[PLKL] = 0
	gbl_game_over = 0
	gbl_suicide = 0
	gbl_game_mode = "game"

func get_enemy_birth_rate() -> int:
	var t: int = maxi(5 - opt_difficulty, 40 - gbl_level * opt_difficulty + roundi(randf() * (90.0 - 2.0 * gbl_level)))
	return t

func create_enemy_type() -> int:
	return clampi(int(ceil(randf() * gbl_enemy_type_limit)) - 1, 0, 8)

func repair_cost(num: int) -> int:
	return int(ceil(float(DEFENSES[num][2] - ar_player[PD0 + num]) / 2.0))

# ---------- save / load (SharedObject equivalent) ----------
func save_game() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({
		"gbl_level": gbl_level,
		"opt_difficulty": opt_difficulty,
		"ar_player": ar_player,
	}))
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY or not data.has("ar_player"):
		return false
	gbl_level = int(data["gbl_level"])
	opt_difficulty = int(data["opt_difficulty"])
	var pa = data["ar_player"]
	ar_player = new_player_array()
	for i in mini(pa.size(), AR_LEN):
		var v = pa[i]
		ar_player[i] = int(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else -1
	return true

func save_options() -> void:
	var f := FileAccess.open("user://tidefall_options.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"opt_difficulty": opt_difficulty, "opt_detail": opt_detail,
			"opt_quality": opt_quality,
			"gbl_sound_music": gbl_sound_music, "gbl_sound_effects": gbl_sound_effects,
		}))

func load_options() -> void:
	if not FileAccess.file_exists("user://tidefall_options.json"):
		return
	var f := FileAccess.open("user://tidefall_options.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) == TYPE_DICTIONARY:
		opt_difficulty = int(d.get("opt_difficulty", 2))
		opt_detail = int(d.get("opt_detail", 1))
		opt_quality = int(d.get("opt_quality", 1))
		gbl_sound_music = int(d.get("gbl_sound_music", 1))
		gbl_sound_effects = int(d.get("gbl_sound_effects", 1))
	apply_quality()

# original opt_quality (LOW/MEDIUM/HIGH) mapped to viewport MSAA
func apply_quality() -> void:
	var msaa := Viewport.MSAA_DISABLED if opt_quality == 0 else (Viewport.MSAA_2X if opt_quality == 1 else Viewport.MSAA_4X)
	get_viewport().msaa_2d = msaa
