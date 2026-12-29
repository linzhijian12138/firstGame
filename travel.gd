extends CanvasLayer

## 当前版本独立进度。标题、自动保存、重置和新游戏共用这个入口。
const SAVE_PATH := "user://save_arcade.json"

## 常驻的转场层。换房间的那一刻才通知场景和存档。
signal location_changed

var indoors := false
var busy := false
var curtain := ColorRect.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color("141428")
	curtain.hide()
	set_process_input(false)


func _input(_event: InputEvent) -> void:
	# 只在淡入淡出时截住按键，避免连按 E 穿门或打开暂停菜单。
	get_viewport().set_input_as_handled()


func through_door() -> void:
	if busy or get_tree().paused:
		return
	busy = true
	set_process_input(true)
	get_tree().paused = true
	curtain.modulate.a = 0.0
	curtain.show()
	await _fade_to(1.0, 0.18)
	indoors = not indoors
	location_changed.emit()
	# 给新相机一帧时间对准房间，再把画面打开。
	await get_tree().process_frame
	await _fade_to(0.0, 0.24)
	curtain.hide()
	get_tree().paused = false
	set_process_input(false)
	busy = false


func _fade_to(alpha: float, duration: float) -> void:
	var fade := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	fade.tween_property(curtain, "modulate:a", alpha, duration)
	await fade.finished
