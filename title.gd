extends Node2D

const UI = preload("res://ui.gd")
const HOME = preload("res://assets/cottage/cottage.png")
const WOOD = preload("res://assets/tiles/woodland.png")
const TREES = preload("res://assets/tiles/decorations.png")
const HERO = preload("res://assets/player.png")
var elapsed := 0.0
var saved := false
var question: Control
var buttons := []
var index := 0
var loading := false
var pointer: Label
var status: Label
var machine
var screen: CanvasLayer

func _ready() -> void:
	saved = FileAccess.file_exists(Travel.SAVE_PATH)
	Travel.indoors = false
	Settings.air.stream_paused = false
	Settings._mix()
	UI.panel(self,Rect2(99,105,401,422),"183843")
	UI.fill(self,Rect2(123,228,353,3),"ad915d")
	UI.label(self,Rect2(100,120,400,86),"松风小筑",62,"a45334",true)
	UI.label(self,Rect2(100,115,400,86),"松风小筑",62,"ffe4a2",true)
	UI.label(self,Rect2(103,193,395,29),"M Y    F I R S T    G A M E",14,UI.MINT,true)
	var choices := ["继续游戏","新游戏","设置","退出游戏"] if saved else ["新游戏","继续游戏","设置","退出游戏"]
	for i in 4:
		var caption: String = choices[i]
		var btn := UI.button(self,Rect2(161,250+61*i,280,52),caption,choose.bind(caption),i==0)
		btn.add_theme_font_size_override("font_size",22)
		btn.mouse_entered.connect(_select.bind(i))
		if not saved and caption == "继续游戏":
			btn.disabled = true
			btn.modulate.a = 0.44
		buttons.append(btn)
	pointer = UI.label(self,Rect2(120,248,36,51),"▶",19,UI.GOLD,true)
	status = UI.label(self,Rect2(73,552,456,42),"↑  ↓  选择      ·      回车确认",18,UI.PAPER,true)
	UI.button(self,Rect2(765,572,222,54),"街机对战     F2",arcade)
	UI.label(self,Rect2(1006,590,118,42),"v" + str(ProjectSettings.get_setting("application/config/version")),17,"9dcabb",true)

func _select(i: int) -> void:
	if not buttons[i].disabled:
		index = i
		pointer.position.y = 248 + index*61

func arcade() -> void:
	if loading or is_instance_valid(screen) or is_instance_valid(question) or Settings.visible: return
	screen=CanvasLayer.new()
	screen.layer=22
	add_child(screen)
	var shade:=UI.fill(screen,Rect2(0,0,1152,648),"151321")
	shade.mouse_filter=Control.MOUSE_FILTER_STOP
	machine=preload("res://arcade/cabinet.gd").new()
	screen.add_child(machine)
	machine.setup(null)
	machine.exit_requested.connect(func():
		screen.queue_free()
		machine=null
	)

func _input(event: InputEvent) -> void:
	if machine:
		if event is InputEventKey and not event.echo:
			machine.key(event)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_F2:
		arcade()
		return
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
	pointer.position.x = 120 + roundf(sin(elapsed*4)*4)
	if int(elapsed*20)!=int((elapsed-delta)*20):
		queue_redraw()

func _tree(at: Vector2, s: int, type: int) -> void:
	var size_px := Vector2(48,60)*s
	var tex := TREES if type==3 else WOOD
	draw_texture_rect_region(tex,Rect2(at-Vector2(size_px.x/2,size_px.y),size_px),Rect2(48*(type%3),0,48,60))

func _draw() -> void:
	# 从远山到近景分层绘制，所有运动都落在整数像素。
	for y in range(0,648,4):
		var tint := Color("669bbc").lerp(Color("ffd288"),smoothstep(0,264,y))
		draw_rect(Rect2(0,y,1152,4),tint)
	for k in 4:
		var x := int(fposmod(75+k*331+elapsed*(3+k),1420))-150
		var y := 44+((k*79)%128)
		for cloud in [[0,20,208,12],[25,12,116,12],[53,0,64,16],[137,14,49,12]]:
			draw_rect(Rect2(x+cloud[0],y+cloud[1],cloud[2],cloud[3]),Color("fff4c99c"))
	for y in range(-66,70,4):
		var w := floorf(sqrt(maxi(0,4356-y*y))/4)*4
		draw_rect(Rect2(665-w,169+y,2*w,4),Color("fff0b1"))
	for i in 3:
		for x in range(0,1152,6):
			var y := 188+i*63+roundf((39*sin(x*0.013+i)+26*cos(x*0.0077+i*2)+9*cos(x*0.04))/4)*4
			draw_rect(Rect2(x,y,6,400),Color(["879ca3","4e8989","356869"][i]))
	draw_rect(Rect2(0,330,1152,257),Color("529699"))
	for i in 74:
		var x := int(i*83+sin(elapsed+i)*16)%1152
		draw_rect(Rect2(x,341+(i*57)%139,14+i%45,3),Color("fee399a0" if x>527 and x<703 else "a8dbbd73"))
	for l in 3:
		for x in range(0,1152,6):
			var y := 424+l*51+roundf((48*cos(x*0.011+l*0.5)+16*sin(0.004*x))/3)*3
			draw_rect(Rect2(x,y,6,660-y),Color(["9abb62","609454","2b674b"][l]))
	for i in 58:
		draw_rect(Rect2((i*199)%1152,461+(i*31)%86,12,4),Color("e8d453"))
	_tree(Vector2(1089,421),6,0)
	_tree(Vector2(687,427),4,3)
	_tree(Vector2(86,430),7,0)
	draw_texture_rect(HOME,Rect2(654,75,HOME.get_size().x*4,HOME.get_size().y*4),false)
	draw_texture_rect_region(WOOD, Rect2(965,434,168,117),Rect2(144,24,46,34))
	_tree(Vector2(16,564),6,2)
	_tree(Vector2(1164,566),6,1)
	draw_texture_rect(HERO,Rect2(638,407+roundf(sin(elapsed*3)*2),120,120),false)
	for x in range(0,1152,6):
		draw_rect(Rect2(x,564+roundf(24*sin(x*0.01)+12*sin(x*0.03)),6,155),Color("193b42"))
	for i in 44:
		var p := Vector2(fposmod(i*113+elapsed*6,1152),334+(71*i)%274+sin(0.5*i+elapsed)*17).round()
		draw_rect(Rect2(p,Vector2(5,5)), Color(1,0.91,0.43,0.5+0.45*sin(i+elapsed*2)))
