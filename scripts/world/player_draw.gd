extends Node2D
## The fisherman — wait, no: this is the ORIGINAL player sprite (char 319),
## 3 poses: frame 1 = left, frame 2 = aim, frame 3 = right (gotoAndStop poses).
## Movement logic lives in game_screen (verbatim move_player).

const ART := "res://original/art/"

var facing := 0        # -1 left, 1 right, 0 aim
var weapon_index := 0
var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = load(ART + "player_2.png")
	add_child(sprite)
	_update()

func _update() -> void:
	# frame 1 left, 2 aim, 3 right
	var frame := 2 if facing == 0 else (1 if facing < 0 else 3)
	sprite.texture = load(ART + "player_%d.png" % frame)
