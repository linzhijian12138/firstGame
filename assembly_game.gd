extends Control

signal leave(to_map: bool)

const Build = preload("res://computer_build.gd")
const Inventory = preload("res://inventory.gd")
const Quest = preload("res://case_quest.gd")
const Board = preload("res://assembly_board.gd")
const BENCH = preload("res://assets/workbench/bench.png")
const TILE = preload("res://assets/backpack/slots.png")
const BULB = preload("res://assets/workbench/hint.png")
const BUTTONS = preload("res://assets/save/buttons.png")
const BACK := Rect2(312, 6, 39, 21)
const FINISH := Rect2(236, 163, 78, 22)
const MAT := Rect2(8, 34, 186, 158)
const TIPS := {
	"board": "对准机箱背板上的四角螺丝孔。",
	"cpu": "找到主板上带金色针脚的方形插座。",
	"ram": "内存条要竖着插在处理器右边。",
	"cooler": "让散热器紧贴处理器的表面。",
	"ssd": "找到处理器下方带固定螺丝的短槽。",
	"gpu": "对准主板下半部最长的横向扩展槽。",
	"psu": "电源装在机箱底部，开关朝外。",
}

@onready var board: Board = $Board
@onready var piece: TextureRect = $Piece

var quest: Quest
var practice := false
var service=preload("res://story/bench.gd").new()
var focus := 0
var cursor := Vector2.ZERO
var press_at := Vector2.ZERO
var dragging := false
var keyboard := false
var title := ""
var message := ""
var warning := false
var bounce: Tween
var icons: Dictionary = {}


func _ready() -> void:
	service.init(self)
	for id in Build.PARTS:
		icons[id] = Inventory.icon(id)


func start(task: Quest, rehearsal: bool) -> void:
	quest = task
	practice = rehearsal
	board.build = Build.new() if practice else quest.inventory.build
	board.flash = 0.0
	board.hint = ""
	_clear_piece()
	focus = _next_part()
	_describe()
	show()
	service.opened()


func _next_part() -> int:
	for i in Build.PARTS.size():
		if board.available(Build.PARTS[i]):
			return i
	return 0


func _clear_piece() -> void:
	if bounce:
		bounce.kill()
		bounce = null
	piece.hide()
	board.holding = ""
	board.hover = ""
	dragging = false
	keyboard = false


func _exit_game(to_map: bool) -> void:
	_clear_piece()
	hide()
	leave.emit(to_map)


func _process(delta: float) -> void:
	if not visible or not keyboard or board.holding.is_empty():
		return
	var motion := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if motion != Vector2.ZERO:
		_move((cursor + motion * 80.0 * delta).clamp(MAT.position, MAT.end))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if service.visible:
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				if service.mode=="wire" and (event.keycode==KEY_H or (event.keycode==KEY_ESCAPE and service.guide)):service.book()
				elif event.keycode==KEY_ESCAPE:service.leave()
				elif event.keycode in [KEY_E,KEY_ENTER] and service.mode=="desktop":service.finish()
		return
	if event is InputEventMouse:
		# 按控件的本地坐标判定，窗口缩放、黑边和全屏都用同一套插槽。
		var point: Vector2 = make_input_local(event).position / Board.SCALE
		if event is InputEventMouseMotion:
			_mouse_moved(point)
		elif event is InputEventMouseButton:
			_mouse_button(event, point)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key_pressed(event)
	else:
		return
	get_viewport().set_input_as_handled()


func _key_pressed(event: InputEventKey) -> void:
	if event.is_action_pressed("backpack"):
		_exit_game(true)
	elif event.is_action_pressed("ui_cancel"):
		if board.holding != "":
			_cancel()
		else:
			_exit_game(false)
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if board.build.complete():
			service.show_view("wire")
		elif board.holding != "":
			_drop()
		elif focus == 7:
			_toggle_hint()
		else:
			_take(focus, MAT.get_center(), true)
	elif not board.build.complete():
		if event.keycode == KEY_H or event.physical_keycode == KEY_H:
			_toggle_hint()
		elif board.holding == "":
			if event.is_action_pressed("move_left"):
				focus = wrapi(focus - 1, 0, 8)
			elif event.is_action_pressed("move_right"):
				focus = (focus + 1) % 8
			elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
				focus = (focus + 4) % 8
			else:
				return
			board.hint = ""
			_describe()
		else:
			keyboard = true
			_move(cursor.clamp(MAT.position, MAT.end))


func _mouse_moved(point: Vector2) -> void:
	if board.holding != "":
		keyboard = false
		_move(point)
	var clickable := BACK.has_point(point) or (board.build.complete() and FINISH.has_point(point))
	if not board.build.complete() and _tile_at(point) != -1:
		clickable = true
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if clickable else CURSOR_ARROW


func _mouse_button(event: InputEventMouseButton, point: Vector2) -> void:
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_cancel()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		if dragging:
			dragging = false
			_move(point)
			# 轻点选中后，也能再点一次插槽完成安装。
			if point.distance_to(press_at) > 3.0:
				_drop()
		return
	if BACK.has_point(point):
		_exit_game(false)
		return
	if board.build.complete():
		if FINISH.has_point(point):
			service.show_view("wire")
		return
	var index := _tile_at(point)
	if index == 7:
		_toggle_hint()
	elif index >= 0:
		_take(index, point, false)
	elif board.holding != "":
		_move(point)
		_drop()


func _take(index: int, point: Vector2, using_keys: bool) -> void:
	_clear_piece()
	focus = index
	var id: String = Build.PARTS[index]
	if board.hint != id:
		board.hint = ""
	_describe()
	if id in board.build.installed:
		if id in ["board","cpu","cooler","ssd","ram"]:service.show_view(id)
		return
	board.holding = id
	press_at = point
	dragging = not using_keys
	keyboard = using_keys
	piece.texture = icons[id]
	piece.show()
	_move(point)


func _move(point: Vector2) -> void:
	cursor = point
	board.hover = board.slot_at(point)
	piece.position = (point * Board.SCALE - piece.size * 0.5).round()
	piece.modulate.a = 0.75 if MAT.has_point(point) else 1.0
	queue_redraw()


func _drop() -> void:
	var id := board.holding
	var slot := board.slot_at(cursor)
	var missing := board.build.missing_support(id)
	var success := board.build.install(id, slot) if practice else quest.install_part(id, slot)
	if not success:
		var reason := "位置不对，再试试。"
		if missing != "":
			reason = "先装上" + Inventory.CATALOG[missing].name + "。"
		_return_piece(reason, TIPS[id])
		return
	_clear_piece()
	board.snap(id)
	if id in ["board","cpu","cooler","ssd","ram"]:service.show_view(id)
	elif board.build.complete():service.show_view("wire")
	if board.build.complete():
		_feedback("装好啦，去接电源和前面板。", "")
	else:
		focus = _next_part()
		_feedback(Inventory.CATALOG[id].name + "已装好", "还差 %d 件。可以接着装%s。" % [7 - board.build.installed.size(), Inventory.CATALOG[Build.PARTS[focus]].name])


func _return_piece(reason: String, tip: String) -> void:
	var dest := _tile(focus).get_center() * Board.SCALE - piece.size * 0.5 - Vector2(0, 9)
	board.holding = ""
	board.hover = ""
	dragging = false
	keyboard = false
	piece.modulate.a = 1.0
	bounce = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	bounce.tween_property(piece, "position", dest, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_callback(piece.hide)
	_feedback(reason, tip, true)


func _cancel() -> void:
	if board.build.complete():
		return
	_clear_piece()
	board.hint = ""
	_describe()


func _toggle_hint() -> void:
	if board.hint != "":
		board.hint = ""
		_describe()
		return
	if focus == 7 or Build.PARTS[focus] in board.build.installed:
		focus = _next_part()
	var id: String = Build.PARTS[focus]
	while not board.available(id):
		id = board.build.missing_support(id)
	board.hint = id
	if board.holding == "":
		focus = Build.PARTS.find(id)
	_feedback("金框里放" + Inventory.CATALOG[id].name, TIPS[id])


func _describe() -> void:
	if focus == 7:
		_feedback("安装提示", "按 H 查看一个可用的安装位。")
		return
	var id: String = Build.PARTS[focus]
	var name_text: String = Inventory.CATALOG[id].name
	var missing := board.build.missing_support(id)
	if id in board.build.installed:
		_feedback(name_text + "已装好", "从配件盘再选一件吧。")
	elif missing != "":
		_feedback(name_text, "先装好" + Inventory.CATALOG[missing].name + "，再来装这件。")
	else:
		_feedback(name_text, TIPS[id])


func _feedback(heading: String, tip: String, error := false) -> void:
	title = heading
	message = tip
	warning = error
	queue_redraw()


func _tile(index: int) -> Rect2:
	return Rect2(201 + (index % 4) * 38, 51 + floori(index / 4.0) * 40, 35, 38)


func _tile_at(point: Vector2) -> int:
	for index in 8:
		if _tile(index).has_point(point):
			return index
	return -1

func _draw() -> void:
	if board == null or board.build == null:
		return
	draw_texture_rect(BENCH, Rect2(Vector2.ZERO, size), false)
	_text("装机练习" if practice else "海景房装机台", Rect2(38, 6, 93, 20), 31, Color("fff6d3"), HORIZONTAL_ALIGNMENT_LEFT)
	var count := board.build.installed.size()
	for i in Build.PARTS.size():
		var segment := Rect2(145 + 13 * i, 13, 11, 6)
		draw_rect(_scale_rect(segment.grow(0.5)), Color("112e34"))
		draw_rect(_scale_rect(segment), Color("83efae") if i < count else Color("36635e"))
	_text("%d / 7" % count, Rect2(239, 6, 30, 20), 23, Color("ffe08c"))
	_text("Esc", Rect2(315, 8, 33, 14), 21, Color("502b2b"))
	_text("配件盘", Rect2(202, 33, 44, 14), 24, Color("4a2d31"), HORIZONTAL_ALIGNMENT_LEFT)
	var instruction := "拖进机箱，松手安装" if not board.build.complete() else "七件配件安装完毕"
	_text(instruction, Rect2(240, 33, 109, 14), 19, Color("835332"), HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 8:
		_draw_tile(i)
	var title_color := Color("ffb598") if warning else Color("ffdf87")
	_text(title, Rect2(204, 137, 143, 14), 24, title_color)
	if board.build.complete():
		draw_texture_rect_region(BUTTONS, _scale_rect(FINISH), Rect2(0, 0, 78, 22))
		_text("E    前往接线", Rect2(236, 163, 78, 19), 22, Color("fff6da"))
	else:
		_text(message, Rect2(204, 151, 143, 15), 20, Color("fffae1"))
		var help := "方向键移动    E 放下    Esc 取消" if keyboard else "H 提示    ·    Esc 返回背包"
		if not keyboard and board.holding != "":
			help = "H 提示    ·    右键取消"
		_text(help, Rect2(204, 169, 143, 14), 18, Color("b0e1c7"))


func _draw_tile(index: int) -> void:
	var r := _tile(index)
	var tip := index == 7
	var id: String = "" if tip else Build.PARTS[index]
	var done := id in board.build.installed
	var active := index == focus and not board.build.complete()
	var variant := int(done) + 2 * int(active)
	draw_texture_rect_region(TILE, _scale_rect(r), Rect2(42 * variant, 0, 42, 46))
	var texture: Texture2D = BULB if tip else icons[id]
	var faint := done or (id != "" and board.holding == id)
	var art := Rect2(r.position + Vector2(7.5, 3), Vector2(20, 20))
	draw_texture_rect(texture, _scale_rect(art), false, Color(1, 1, 1, 0.36 if faint else 1.0))
	var caption: String = "提示 H" if tip else Inventory.CATALOG[id].name
	_text(caption, Rect2(r.position + Vector2(0, 25), Vector2(35, 11)), 19, Color("533333"))


func _scale_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position * Board.SCALE, rect.size * Board.SCALE)


func _text(text: String, box: Rect2, font_size: int, color: Color, alignment := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font := get_theme_default_font()
	var r := _scale_rect(box)
	var baseline := r.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(r.position.x, baseline).round(), text, alignment, r.size.x, font_size, color)
