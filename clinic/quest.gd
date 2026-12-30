extends CanvasLayer

const UI = preload("res://ui.gd")
const CaseQuest = preload("res://case_quest.gd")
const Route = preload("res://clinic/route.gd")
const Stage = preload("res://clinic/stage.gd")
const HUD = preload("res://clinic/hud.gd")

enum Mode { CLOSED, ENTER, TALK, WAIT, REPLY, QUESTION, ASK, TRAIL, PAUSE, FINISH }
const TALK := [
	["干医生","卧槽！"],
	["干医生","你进来怎么没声的？"],
	["罐头","我敲了半天门。哎，你早上是不是看见根内存条？"],
	["干医生","啊，骑车上班那会儿。"],
	["罐头","在哪儿啊？"],
	["干医生","……你急着走吗？"],
	["罐头","急啊，我还得回去上班。"],
	["干医生","那正好，来搭把手。"],
	["罐头","这箱子？抬哪儿去？"],
	["干医生","你帮我把这人抬到后山埋了，我就告诉你在哪。"]
]
const END := [
	["干医生","累死了，下班下班。"],
	["罐头","哎！内存条！"],
	["干医生","哦对。你从井边往我诊所走。"],
	["干医生","第二盏路灯，右手边那丛红果子底下。"],
	["罐头","……我刚才还蹲那儿系鞋带呢。"]
]

@onready var quest: CaseQuest = $"../CaseQuest"
@onready var door := $"../ClinicDoor"
@onready var life := $"../Life"
var route := Route.new()
var stage := Stage.new()
var hud := HUD.new()
var mode := Mode.CLOSED
var line := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	door.activated.connect(_enter)
	_sign()
	UI.fill(self,Rect2(0,0,1152,648),"17172c").mouse_filter = Control.MOUSE_FILTER_STOP
	stage.route = route
	add_child(stage)
	UI.attach(hud,self,Rect2(0,0,1152,648))
	hud.chosen.connect(_choose)
	set_physics_process(false)
	hide()

func _sign() -> void:
	var sign := UI.panel(door,Rect2(-23,-225,67,67))
	sign.z_index = 3
	UI.fill(sign,Rect2(26,15,15,37),UI.PAPER)
	UI.fill(sign,Rect2(15,26,37,15),UI.PAPER)
	UI.prompt(sign)

func _enter() -> void:
	if get_tree().paused or Travel.busy or Travel.indoors:
		return
	if quest.stage == CaseQuest.Stage.OFFER:
		life.say("还没开门。先去公司把工牌领了。",3)
		return
	if quest.stage != CaseQuest.Stage.SEARCH or "ram" in quest.inventory.items:
		life.say("门上贴着张纸。  「下班了，牙疼明天再来」")
		return
	if quest.clinic_step == CaseQuest.BURIED:
		life.say("从井边往这儿走，第二盏灯右边的红果丛。",4)
		return
	Settings.fx("door")
	get_tree().paused = true
	show()
	set_physics_process(true)
	stage.elapsed = 0
	stage.completed = false
	stage.hesitation = false
	if quest.clinic_step>0:
		_begin_trail()
		return
	stage.outside = false
	stage.entering = true
	stage.follow()
	stage.queue_redraw()
	mode = Mode.ENTER
	hud.intro()

func _leave() -> void:
	mode = Mode.CLOSED
	hide()
	set_physics_process(false)
	UI.clear(hud)
	get_tree().paused = false
	Settings.fx("door",0.91)
	if quest.clinic_step == CaseQuest.BURIED:
		life.say("井边往诊所走，第二盏灯右边。靠近红果丛按 E。",4)
	elif quest.clinic_step>0:
		life.say("再进诊所，就从刚才那段路接着走。")

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	if event.is_action_pressed("ui_cancel"):
		if mode == Mode.TRAIL:
			_choose(1)
		elif mode == Mode.PAUSE:
			_choose(0)
		else:
			_leave()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.keycode==KEY_1:
		if mode!=Mode.TRAIL:
			_choose(0)
	elif event.keycode==KEY_2 and mode in [Mode.ASK,Mode.PAUSE,Mode.TALK]:
		if mode!=Mode.TALK or line==TALK.size()-1:
			_choose(1)

func _show_line(index: int) -> void:
	line = index
	mode = Mode.TALK
	stage.entering = false
	stage.hesitation = false
	var options := ["箱子里是人？","我就来问个路"] if line == TALK.size()-1 else ["继续"]
	hud.dialogue(TALK[line][0],TALK[line][1],options,false)

func _end_line(index: int) -> void:
	mode = Mode.FINISH
	line = index
	hud.dialogue(END[line][0],END[line][1],["回村" if line==END.size()-1 else "继续"],true)

func _choose(index: int) -> void:
	Settings.fx("ui",1.12,-4)
	match mode:
		Mode.ENTER:
			_show_line(0)
		Mode.TALK:
			if line==4:
				mode = Mode.WAIT
				stage.hesitation = true
				stage.elapsed = 0
				hud.intro()
			elif line==TALK.size()-1:
				mode = Mode.REPLY
				hud.dialogue("干医生","嗯。" if index==0 else "我知道啊。",["继续"],false)
			else:
				_show_line(line+1)
		Mode.REPLY:
			mode = Mode.QUESTION
			hud.dialogue("罐头","啥情况啊？",["继续"],false)
		Mode.QUESTION:
			mode = Mode.ASK
			hud.dialogue("干医生","他来拔牙，被我不小心给拔死了。赶紧的吧。",["搭把手","我出去缓缓"],false)
		Mode.ASK:
			if index==0:
				quest.mark_clinic(1)
				_begin_trail()
			else:
				_leave()
		Mode.TRAIL:
			mode = Mode.PAUSE
			hud.pause_trail()
		Mode.PAUSE:
			if index==1:
				_leave()
			else:
				mode = Mode.TRAIL
				hud.trail(route)
		Mode.FINISH:
			if line==END.size()-1:
				_leave()
			else:
				_end_line(line+1)

func _begin_trail() -> void:
	mode = Mode.TRAIL
	stage.entering = false
	stage.outside = true
	route.start(quest.clinic_step-1)
	stage.follow()
	stage.queue_redraw()
	hud.trail(route)

func _physics_process(dt: float) -> void:
	if mode==Mode.PAUSE:
		return
	var before := stage.elapsed
	stage.elapsed += dt
	match mode:
		Mode.ENTER:
			if before<1.9 and stage.elapsed>=1.9:
				Settings.fx("step",0.62,6)
			if stage.elapsed>=3.12:
				_show_line(0)
		Mode.WAIT:
			if stage.elapsed>=1.42:
				_show_line(line+1)
		Mode.TRAIL:
			_trail_tick(dt)
	stage.follow()
	stage.queue_redraw()

# 只有玩家走到小旗才写入下一段。失败、暂停和回村都不回滚已经走完的路。
func _trail_tick(dt: float) -> void:
	var input := Input.get_vector("move_left","move_right","move_up","move_down")
	var was_lit := route.lit
	var failures := route.failures
	var footstep := int(route.motion/4)
	var digging := int(route.digging*4)
	route.advance(input,Input.is_action_pressed("interact"),dt)
	if route.failures>failures:
		Settings.fx("door",0.71)
	elif route.lit and not was_lit:
		Settings.fx("ui",1.7)
	elif int(route.digging*4)>digging:
		Settings.fx("step",0.67,5)
	elif route.moving and int(route.motion/4)>footstep:
		Settings.fx("step",0.9)
	if route.checkpoint+1>quest.clinic_step:
		quest.mark_clinic(route.checkpoint+1)
		Settings.fx("item",1.18,-3)
	if route.digging>=1:
		# 埋好就结算，后面的对话只提供线索。内存条仍要回到村里自己找。
		quest.mark_clinic(CaseQuest.BURIED)
		stage.completed = true
		Settings.fx("item",0.93)
		_end_line(0)
	else:
		hud.update_trail(route)
