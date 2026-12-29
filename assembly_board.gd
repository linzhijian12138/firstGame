extends Control

# 机箱底图为 360 × 200 像素，界面放大三倍。装好的零件和落点共用这组边界。
const SCALE := 3.0
const SLOTS := {
	"board": Rect2(31, 51, 106, 94),
	"cpu": Rect2(63, 65, 24, 24),
	"ram": Rect2(102, 56, 23, 42),
	"cooler": Rect2(56, 58, 38, 38),
	"ssd": Rect2(52, 100, 48, 12),
	"gpu": Rect2(25, 115, 105, 30),
	"psu": Rect2(24, 150, 64, 26),
}
const BOARD = preload("res://assets/workbench/board.png")
const CHIP = preload("res://assets/workbench/chip.png")
const MOUNTED = preload("res://assets/workbench/mounted.png")
const FANS = preload("res://assets/workbench/rotors.png")
const SPARK = preload("res://assets/backpack/shine.png")
const Build = preload("res://computer_build.gd")

var build: Build
var hover := ""
var hint := ""
var holding := ""
var last_part := ""
var flash := 0.0
var elapsed := 0.0


func available(id: String) -> bool:
	return id not in build.installed and build.missing_support(id).is_empty()


func slot_at(point: Vector2) -> String:
	for id in SLOTS:
		if available(id) and SLOTS[id].grow(1.5).has_point(point):
			return id
	return ""


func snap(id: String) -> void:
	last_part = id
	flash = 0.45
	hint = ""


func _process(delta: float) -> void:
	if not is_visible_in_tree() or build == null:
		return
	elapsed += delta
	flash = maxf(0.0, flash - delta)
	queue_redraw()


func _draw() -> void:
	if build == null:
		return
	for id in SLOTS:
		var rect: Rect2 = SLOTS[id]
		var target := Rect2(rect.position * SCALE, rect.size * SCALE)
		if id in build.installed:
			_draw_part(id, target)
		elif available(id):
			var tint := Color("7398a2")
			if hint == id:
				tint = Color("ffda60")
				draw_rect(target, Color(tint, 0.18 + 0.07 * sin(elapsed * 8.0)))
			if hover == id and holding != "":
				tint = Color("61ffd0") if holding == id else Color("ff7d64")
				draw_rect(target, Color(tint, 0.27))
			_outline(target, tint)
	if build.complete():
		_spin_fans()
	if flash > 0:
		_draw_sparks()


func _draw_part(id: String, target: Rect2) -> void:
	var source := MOUNTED
	if id == "board":
		source = BOARD
	elif id == "cpu":
		source = CHIP
	draw_texture_rect_region(source, target, SLOTS[id])


func _outline(rect: Rect2, color: Color) -> void:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		var start: Vector2 = corners[i]
		var end: Vector2 = corners[(i + 1) % 4]
		draw_dashed_line(start, end, color, 3, 7)
		var step := (end - start).normalized() * 10.0
		draw_line(start, start + step, color, 4)
		draw_line(end, end - step, color, 4)


func _spin_fans() -> void:
	var frame := int(elapsed * 24.0)
	var centers := [Vector2(165, 70), Vector2(165, 110), Vector2(165, 150), Vector2(75, 77), Vector2(48, 130), Vector2(79, 130)]
	for i in centers.size():
		var dest := Rect2(centers[i] * SCALE - Vector2(48, 48), Vector2(96, 96))
		var region := Rect2(((frame + i) % 8) * 32, 32 if i >= 4 else 0, 32, 32)
		draw_texture_rect_region(FANS, dest, region)


func _draw_sparks() -> void:
	var center: Vector2 = SLOTS[last_part].get_center() * SCALE
	var strength := flash / 0.45
	for i in 6:
		var point := center + Vector2.from_angle(i * TAU / 6.0) * (76.0 - strength * 51.0)
		var extent := Vector2.ONE * (9.0 + 14.0 * strength)
		draw_texture_rect(SPARK, Rect2(point - extent * 0.5, extent), false, Color(1, 1, 1, strength))
