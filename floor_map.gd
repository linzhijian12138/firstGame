extends Control

const Plan = preload("res://floor_plan.gd")
const PAPER := Color("fff1c8")
const INK := Color("422836")
const GOLD := Color("ffcc64")
const GREEN := Color("174445")
const PALETTE := {
	"deck": Color("b3d6a1"), "oak": Color("ffe5a7"), "wood": Color("f6bf77"),
	"stone": Color("ffe3ae"), "aqua": Color("9fdfde"), "tile": Color("efdac2"),
}
const LABEL_AT := {
	"卧室 A": Vector2(350, 808), "卧室 B": Vector2(715, 664), "卧室 D": Vector2(721, 461),
	"阳台 A": Vector2(279, 961), "阳台 E": Vector2(1304, 470), "厨房": Vector2(919, 362),
	"卫生间 A": Vector2(652, 837), "门厅": Vector2(759, 123),
}

var location := ""
var here := Vector2.ZERO
var expanded := false


func _process(_delta: float) -> void:
	visible = not get_tree().paused


func update_player(point: Vector2) -> void:
	var name_now := Plan.room_at(point)
	var show_plan := Input.is_action_pressed("floor_map")
	if name_now != location or expanded != show_plan or (expanded and here != point):
		expanded = show_plan
		location = name_now
		here = point
		queue_redraw()


func _point(x: float, y: float) -> Vector2:
	return (Vector2(42, 42) + (Vector2(x, y) - Vector2(100, 76)) * 0.61).round()


func _text(caption: String, at: Vector2, size_px: int, tint: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var baseline := (font.get_ascent(size_px) - font.get_descent(size_px)) * 0.5
	draw_string(font, (at + Vector2(-width / 2, baseline)).round(), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, tint)


func _draw() -> void:
	if not expanded:
		draw_rect(Rect2(20, 577, 216, 52), INK)
		draw_rect(Rect2(23, 580, 210, 46), GOLD)
		draw_rect(Rect2(26, 583, 204, 40), GREEN)
		draw_rect(Rect2(34, 589, 28, 28), PAPER)
		_text("M", Vector2(48, 603), 18, INK)
		_text("户型", Vector2(89, 602), 17, GOLD)
		_text(location, Vector2(170, 602), 18, PAPER)
		return

	draw_rect(Rect2(Vector2.ZERO, size), Color("161b2afa"))
	draw_rect(Rect2(25, 25, 791, 598), INK)
	draw_rect(Rect2(28, 28, 785, 592), Color("fff6d8"))
	var places := {}
	for room: Array in Plan.ROOMS:
		var a := _point(room[1], room[2])
		var b := _point(room[3], room[4])
		var fill: Color = PALETTE[room[5]]
		draw_rect(Rect2(a, b - a), fill if room[0] != location else Color("ffb447"))
		if not places.has(room[0]):
			places[room[0]] = (a + b) * 0.5
	for wall: Array in Plan.WALLS:
		draw_line(_point(wall[0], wall[1]), _point(wall[2], wall[3]), INK, 3.0)
	var mark := _point(here.x, here.y)
	for room: String in places:
		var center: Vector2 = places[room]
		if LABEL_AT.has(room):
			var xy: Vector2 = LABEL_AT[room]
			center = _point(xy.x, xy.y)
		var compact := room.begins_with("卫生间") or room.begins_with("储物间") or room.begins_with("衣帽间")
		var caption := room.replace("卫生间 ", "卫").replace("储物间 ", "储物").replace("衣帽间 ", "衣帽")
		if room == "过道 B" or room == "阳台 E":
			caption = room.replace(" ", "")
			compact = true
		if room == location and absf(mark.y - center.y) < 16.0 and absf(mark.x - center.x) < 38.0:
			center.y += 13 if mark.y < center.y else -13
		var small := compact or room in ["洗衣房", "过道 A", "保姆间"]
		_text(caption, center, 13 if small else 15, INK)
	draw_circle(mark, 9, PAPER)
	draw_circle(mark, 7, INK)
	draw_circle(mark, 5, Color("e94438"))
	_text("罐神的家", Vector2(979, 99), 31, GOLD)
	_text("北 ↑", Vector2(977, 153), 18, PAPER)
	draw_rect(Rect2(851, 205, 253, 85), GREEN)
	_text("你在这里", Vector2(977, 227), 16, PAPER)
	_text(location, Vector2(977, 261), 24, GOLD)
	_text("出门   ·   门厅 / 厨房", Vector2(977, 355), 19, PAPER)
	_text("电脑   ·   卧室 A", Vector2(977, 398), 19, PAPER)
	_text("电视   ·   客厅", Vector2(977, 441), 19, PAPER)
	_text("墙上的缺口可以通行", Vector2(977, 494), 17, GOLD)
	_text("滚轮切换远近视野", Vector2(977, 531), 17, GOLD)
	_text("松开 M 收起", Vector2(977, 589), 19, PAPER)
