extends Node2D

const UI = preload("res://ui.gd")
const COVER = preload("res://assets/town/first_day.png")
var elapsed := 0.0
var saved := false
var question: Control
var buttons := []
var index := 0
var loading := false
var pointer: Label
var status: Label

func _ready() -> void:
	saved = FileAccess.file_exists(Travel.SAVE_PATH)
	Travel.indoors = false
	Settings.air.stream_paused = false
	Settings._mix()
	UI.panel(self,Rect2(59,105,401,422),"183843")
	UI.fill(self,Rect2(83,228,353,3),"ad915d")
	UI.label(self,Rect2(60,120,400,86),"罐头历险记",54,"a45334",true)
	UI.label(self,Rect2(60,115,400,86),"罐头历险记",54,"ffe4a2",true)
	UI.label(self,Rect2(63,193,395,29),"松 风 镇     /     剪 辑 部 的 新 人",14,UI.MINT,true)
	var choices := ["继续游戏","新游戏","设置","退出游戏"] if saved else ["新游戏","继续游戏","设置","退出游戏"]
	for i in 4:
		var caption: String = choices[i]
		var btn := UI.button(self,Rect2(121,250+61*i,280,52),caption,choose.bind(caption),i==0)
		btn.add_theme_font_size_override("font_size",22)
		btn.mouse_entered.connect(_select.bind(i))
		if not saved and caption == "继续游戏":
			btn.disabled = true
			btn.modulate.a = 0.44
		buttons.append(btn)
	pointer = UI.label(self,Rect2(80,248,36,51),"▶",19,UI.GOLD,true)
	status = UI.label(self,Rect2(33,552,456,42),"↑  ↓  选择      ·      回车确认",18,UI.PAPER,true)
	UI.label(self,Rect2(1006,590,118,42),"v" + str(ProjectSettings.get_setting("application/config/version")),17,"9dcabb",true)

func _select(i: int) -> void:
	if not buttons[i].disabled:
		index = i
		pointer.position.y = 248 + index*61

func _input(event: InputEvent) -> void:
	if Settings.visible or loading or event is not InputEventKey or not event.pressed or event.echo:
		return
	if is_instance_valid(question):
		if event.is_action_pressed("ui_cancel"):
			_cancel()
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		var dir := 1 if event.is_action_pressed("move_down") else -1
		var next := wrapi(index+dir,0,4)
		if buttons[next].disabled:
			next = wrapi(next+dir,0,4)
		_select(next)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		choose(buttons[index].text)

func choose(caption: String) -> void:
	if loading or is_instance_valid(question) or Settings.visible:
		return
	Settings.fx("ui")
	match caption:
		"继续游戏":
			if saved:
				_start()
		"新游戏":
			if not saved:
				_start()
				return
			question = UI.fill(self,Rect2(0,0,1152,648),"100f28c5")
			question.mouse_filter = Control.MOUSE_FILTER_STOP
			var box := UI.panel(question,Rect2(313,185,526,278))
			UI.label(box,Rect2(30,18,466,64),"从头开始？",27,UI.GOLD,true)
			UI.label(box,Rect2(28,76,470,85),"会先备份当前存档，再开始新的一天。\n选择继续游戏可以回到现在的进度。",19,UI.PAPER,true)
			UI.button(box,Rect2(38,186,212,56),"取消",_cancel)
			UI.button(box,Rect2(276,186,212,56),"备份并开始",_new_game,true)
		"设置": Settings.open()
		"退出游戏": Settings.finish()

func _cancel() -> void:
	if is_instance_valid(question):
		question.queue_free()

func _new_game() -> void:
	# 只有玩家在游戏里明确点了第二次确认，才将存档归档。
	if not Settings.archive_save():
		_cancel()
		status.text = "备份失败，已保留当前存档。"
		return
	_start()

func _start() -> void:
	loading = true
	get_tree().change_scene_to_file("res://main.tscn")

func _process(delta: float) -> void:
	elapsed += delta
	pointer.position.x = 80 + roundf(sin(elapsed*4)*4)
	if int(elapsed*20)!=int((elapsed-delta)*20):
		queue_redraw()

func _draw() -> void:
	draw_texture_rect(COVER,Rect2(0,0,1152,648),false)
	for i in 23:
		var x:=540+fposmod(91*i+elapsed*5,604)
		var y:=104+fposmod(37*i-elapsed*6,486)
		draw_rect(Rect2(roundf(x),roundf(y),3,3),Color(1,.92,.52,.36+.3*sin(i+elapsed)))
	draw_rect(Rect2(1017,594,99,33),Color("172436df"))
