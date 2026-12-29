extends CanvasLayer

signal opened
signal reset_requested

const BUTTONS = preload("res://assets/save/buttons.png")
const WARNING_ICON = preload("res://assets/case_quest/request.png")
enum Style { GREEN, GOLD, RED }

@onready var shortcut: TextureButton = $Shortcut
@onready var notice: Timer = $Notice
@onready var overlay: ColorRect = $Overlay
@onready var page: TextureRect = $Overlay/Page
@onready var left_button: TextureButton = $Overlay/Page/Left
@onready var right_button: TextureButton = $Overlay/Page/Right
@onready var case_icon: Texture2D = $Overlay/Page/Icon.texture
var settings_key: Button
var home_key: Button
var confirming := false
var status_text := ""
var objective_text := ""
var has_error := false


func _ready() -> void:
	settings_key = preload("res://ui.gd").button(page,Rect2(115,377,140,48),"设置",Settings.open)
	home_key = preload("res://ui.gd").button(page,Rect2(280,377,145,48),"主菜单",_home)
	shortcut.pressed.connect(_open)
	notice.timeout.connect(_clear_notice)
	left_button.pressed.connect(_on_left_pressed)
	right_button.pressed.connect(_on_right_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if Settings.visible or (get_tree().paused and not overlay.visible):
		return
	if not shortcut.visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if not overlay.visible:
		_open()
	elif confirming:
		show_progress(status_text, objective_text)
	else:
		resume_game()


func notify_player(message: String, error := false) -> void:
	has_error = error
	$Shortcut/Text.text = message
	$Shortcut/Text.modulate = Color("ff947e") if error else Color.WHITE
	notice.stop()
	if not error:
		notice.start()


func clear_error() -> void:
	if has_error:
		_clear_notice()


func _clear_notice() -> void:
	has_error = false
	$Shortcut/Text.modulate = Color.WHITE
	$Shortcut/Text.text = "存档"


func _home() -> void:
	if Settings.visible:
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://title.tscn")

func _open() -> void:
	if get_tree().paused:
		return
	Settings.fx("ui")
	overlay.show()
	get_tree().paused = true
	opened.emit()


func resume_game() -> void:
	overlay.hide()
	get_tree().paused = false


func show_progress(status: String, objective: String) -> void:
	confirming = false
	settings_key.show()
	home_key.show()
	status_text = status
	objective_text = objective
	page.get_node("Title").text = "游戏暂停"
	page.get_node("Status").text = status
	page.get_node("Icon").texture = case_icon
	page.get_node("Quest").text = "罐神的海景房"
	page.get_node("Detail").text = objective
	_set_button(left_button, "继续游戏", Style.GREEN)
	_set_button(right_button, "重置存档", Style.GOLD)
	left_button.grab_focus()


func _on_left_pressed() -> void:
	if confirming:
		reset_requested.emit()
	else:
		resume_game()


func _on_right_pressed() -> void:
	if confirming:
		show_progress(status_text, objective_text)
		return
	# 取消放在原来的重置按钮位置，避免双击或连按时误删进度。
	confirming = true
	settings_key.hide()
	home_key.hide()
	page.get_node("Title").text = "重置存档？"
	page.get_node("Status").text = "重置前会备份旧存档"
	page.get_node("Icon").texture = WARNING_ICON
	page.get_node("Quest").text = "回到最初的路口"
	page.get_node("Detail").text = "背包、位置和任务进度都会重置。"
	_set_button(left_button, "确认重置", Style.RED)
	_set_button(right_button, "取消", Style.GREEN)
	right_button.grab_focus()


func _set_button(button: TextureButton, caption: String, style: Style) -> void:
	var label: Label = button.get_node("Text")
	label.text = caption
	label.add_theme_color_override("font_color", Color("562c2c") if style == Style.GOLD else Color("fff7d5"))
	button.texture_normal = _button_frame(style, 0)
	button.texture_hover = _button_frame(style, 1)
	button.texture_pressed = button.texture_hover
	button.texture_focused = _button_frame(0, 2)


# 按钮图集每格 78 × 22，前两行是普通和悬停，最后一行是选中箭头。
func _button_frame(column: int, row: int) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = BUTTONS
	frame.region = Rect2(column * 78, row * 22, 78, 22)
	return frame
