extends SceneTree
func _initialize():
	load("res://tools/portraits.gd").new().paint()
	load("res://tools/scenery.gd").new().paint()
	load("res://tools/office_art.gd").new().paint()
	print("Art ready")
	quit()
