extends RefCounted

# 固定 1152 × 648 逻辑画布。三层切角边框和原来的像素按钮共用一套颜色。
const FONT = preload("res://assets/dialogue/dialogue_theme.tres")
const INK := "392136"
const GREEN := "1c4949"
const PAPER := "fff0bd"
const GOLD := "ffcf75"
const MINT := "83e4be"

static func attach(node: Control, parent: Node, rect: Rect2) -> void:
	node.theme = FONT
	node.position = rect.position
	node.size = rect.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(node)

static func fill(parent: Node, rect: Rect2, color: String) -> ColorRect:
	var block := ColorRect.new()
	block.color = Color(color)
	attach(block, parent, rect)
	return block

static func panel(parent: Node, rect: Rect2, base := GREEN) -> Control:
	var plate := Control.new()
	attach(plate, parent, rect)
	var w := rect.size.x
	var h := rect.size.y
	var i := 0
	for c in [INK, "ae6545", GOLD, base]:
		var cut := 9 if i < 6 else 6
		fill(plate, Rect2(i + cut, i, w - i * 2 - cut * 2, h - i * 2), c)
		fill(plate, Rect2(i, i + cut, w - i * 2, h - i * 2 - cut * 2), c)
		fill(plate, Rect2(i + 3, i + 3, w - i * 2 - 6, h - i * 2 - 6), c)
		i += 3
	return plate

static func label(parent: Node, rect: Rect2, title: String, px := 19, color := PAPER, center := false) -> Label:
	var line := Label.new()
	line.add_theme_color_override("font_color", Color(color))
	line.add_theme_font_size_override("font_size", px)
	line.text = title
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	attach(line, parent, rect)
	return line

static func button(parent: Node, rect: Rect2, title: String, run: Callable, warm := false) -> Button:
	var key := Button.new()
	attach(key, parent, rect)
	key.mouse_filter = Control.MOUSE_FILTER_STOP
	key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	key.add_theme_font_size_override("font_size", 18)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var bright: bool = state in ["hover", "pressed"]
		box.bg_color = Color(("ffe39a" if bright else "ffbd68") if warm else ("398479" if bright else "28615e"))
		box.set_border_width_all(2)
		box.border_width_bottom = 4
		box.border_color = Color("fee2a3" if bright else ("c07146" if warm else "12353f"))
		box.set_corner_radius_all(4)
		box.anti_aliasing = false
		key.add_theme_stylebox_override(state, box)
		key.add_theme_color_override("font_" + ("" if state == "normal" else state + "_") + "color", Color(INK if warm else PAPER))
	key.add_theme_color_override("font_focus_color", Color(INK if warm else PAPER))
	key.text = title
	key.focus_mode = Control.FOCUS_NONE
	key.pressed.connect(run)
	return key

static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

# 场景里的按键提示也使用原色，夜晚仍然看得清。
static func prompt(node: CanvasItem) -> void:
	var clear := CanvasItemMaterial.new()
	clear.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	node.material = clear
	for child in node.get_children():
		if child is CanvasItem:
			child.use_parent_material = true
