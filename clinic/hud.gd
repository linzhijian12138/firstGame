extends Control

const UI = preload("res://ui.gd")
const Route = preload("res://clinic/route.gd")

signal chosen(index: int)

var meter: ColorRect
var meter_text: Label
var banner: Control
var message: Label
var digging: ColorRect
var marker: ColorRect
var flags: Array[ColorRect] = []

func _badge(title: String, color := UI.GOLD) -> void:
	var top := UI.panel(self,Rect2(24,21,206,54))
	UI.label(top,Rect2(12,4,182,44),title,18,color,true)

func intro() -> void:
	UI.clear(self)
	_badge("问个路   /   诊所")

func dialogue(who: String, line: String, options: Array, done: bool) -> void:
	UI.clear(self)
	if done:
		_badge("问个路   ✓  已完成",UI.MINT)
	else:
		_badge("问个路   /   诊所")
	var plate := UI.panel(self,Rect2(74,480,1004,142))
	UI.fill(plate,Rect2(26,21,5,24),UI.GOLD if who=="干医生" else UI.MINT)
	UI.label(plate,Rect2(43,13,200,38),who,21,UI.GOLD if who=="干医生" else UI.MINT)
	UI.label(plate,Rect2(29,55,719,60),line,22)
	if options.size() == 2:
		for i in 2:
			UI.button(plate,Rect2(734,18+i*55,246,49),str(i+1)+"    "+options[i],chosen.emit.bind(i),i==0)
	else:
		UI.button(plate,Rect2(783,71,194,47),"E   "+options[0],chosen.emit.bind(0))

func trail(route: Route) -> void:
	UI.clear(self)
	var status := UI.panel(self,Rect2(22,20,340,78))
	UI.label(status,Rect2(20,9,305,35),"问个路     抬到后山的金圈里",19)
	UI.fill(status,Rect2(23,51,290,6),UI.INK)
	flags.clear()
	for i in 3:
		flags.append(UI.fill(status,Rect2(20+i*98,47,13,14),UI.GOLD))
	marker = UI.fill(status,Rect2(0,45,9,18),UI.PAPER)
	var alert := UI.panel(self,Rect2(745,20,238,78))
	meter_text = UI.label(alert,Rect2(20,9,202,35),"",19,"ffffff")
	UI.fill(alert,Rect2(20,47,198,14),UI.INK)
	meter = UI.fill(alert,Rect2(23,50,0,8),UI.MINT)
	UI.button(self,Rect2(996,34,131,49),"Esc   暂停",chosen.emit.bind(1))
	banner = UI.panel(self,Rect2(207,552,738,71))
	message = UI.label(banner,Rect2(13,6,712,54),"",19,UI.PAPER,true)
	digging = UI.fill(banner,Rect2(173,53,0,6),UI.MINT)
	update_trail(route)

func update_trail(route: Route) -> void:
	for i in flags.size():
		flags[i].color = Color(UI.MINT if i<=route.checkpoint else UI.GOLD)
	marker.position.x = 20+roundf(clampf(inverse_lerp(Route.REST[0],Route.GOAL.x,route.position.x),0,1)*287)
	meter.size.x = roundf(192*route.exposure)
	meter.color = Color("ff7768" if route.exposure>=0.55 else UI.GOLD)
	meter_text.text = "被拍到了！" if route.caught>0 else ("被照到了！" if route.lit else "探头警戒")
	meter_text.modulate = Color("ff8474" if route.lit else UI.MINT)
	digging.size.x = roundf(392*route.digging)
	message.text = ""
	if route.caught>0:
		message.text = "被拍到了！  回到这段路的起点"
	elif route.release_keys:
		message.text = "松开方向键，准备好了再走"
	elif route.at_goal():
		message.text = "长按 E   把箱子埋了" if route.digging==0 else "再搭把手……"
	elif route.position.x>755:
		message.text = "往金圈里挪一点   ·   WASD 微调位置"
	elif route.lit:
		message.text = "快出光圈！  警戒条满了就得重来这一段"
	elif route.saved_flash>0:
		message.text = "到了木桥   ·   从这里继续" if route.checkpoint==1 else "还有最后一段路了"
	elif route.time<6 or route.position.x<114:
		message.text = "WASD 抬箱子往右走    ·    避开黄光    ·    经过小旗就能从那里接着走"
	banner.visible = not message.text.is_empty()

func pause_trail() -> void:
	UI.clear(self)
	UI.fill(self,Rect2(0,0,1152,648),"110e28b2")
	var panel := UI.panel(self,Rect2(310,212,532,225))
	UI.label(panel,Rect2(16,17,500,52),"歇会儿",27,UI.GOLD,true)
	UI.label(panel,Rect2(16,72,500,49),"回村后再去诊所，能从这一段接着走。",19,UI.PAPER,true)
	UI.button(panel,Rect2(40,141,218,55),"1    接着走",chosen.emit.bind(0),true)
	UI.button(panel,Rect2(273,141,218,55),"2    先回村",chosen.emit.bind(1))
