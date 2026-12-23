extends SceneTree
func _init():
	var bad = []
	var d = DirAccess.open("res://original/art")
	for f in d.get_files():
		var r = load("res://original/art/" + f)
		if r == null:
			bad.append(f)
	print("FAILED TO LOAD: ", bad)
	quit(0)
