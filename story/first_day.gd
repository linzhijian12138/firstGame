extends Node2D
# 公司复用玩家、交互区和镜头。楼内的坐标独立于住宅，进出只在这里切换。
const UI=preload("res://ui.gd")
const People=preload("res://story/people.gd")
const Point=preload("res://use_point.tscn")
const StreetMap=preload("res://story/directory.gd")
const HALL=Vector2(-6000,0)
const DOOR=Vector2(1000,-31)
const SPAWN=Vector2(987,31)
const BOOT=preload("res://assets/town/edit_desk.png")
const EMPTY=preload("res://assets/town/empty_desk.png")
const PLAN=preload("res://floor_plan.gd")
const SIGN_IN=[
	["小乔","来面试的吧？"],
	["罐头","上礼拜面过了。今天来上班的。"],
	["小乔","哦，罐头！等下啊，工牌刚还在我手上。"],
]
const DESK=[
	["罐头","小乔，七号是这儿吧？"],
	["小乔","对啊，靠窗那个。"],
	["罐头","这儿就一显示器啊。"],
	["小乔","你看看桌子底下。"],
	["罐头","我就在桌子底下。"],
	["小乔","……你等我问问啊。"],
	["小乔","前天晚上让人偷了。报案了，新买的话得下礼拜。"],
	["主管","素材发你了，下午给我看一版"],
	["罐头","我这没电脑啊"],
	["主管","？"],
	["主管","你手机有剪映吗"],
	["小乔","你看群里这张图。锦鲤池边上那白机箱，是不是贴着个 07？"],
	["资产标签","剪辑部　07 号机\n显卡编号　LY-07-426"],
	["罐头","我去看看。有人找我就说我领电脑去了。"],
]
const STAFF=[
	["人事 · 小乔","明早九点，到前台找我就行"],
	["罐头","对了，电脑不用自己带吧"],
	["人事 · 小乔","不用呀，给你配的白色海景房"],
	["罐头","兄弟们，真给我配了个海景房"],
	["干医生","不会真给罐头找到良心企业了吧"],
	["驴踢","▶   [ 视频 ]    00:13"]
]
const LAST_CHAT=[
	["主管","招聘片开头加行字"],
	["主管","入职就配高性能电脑"],
	["罐头","那我满大街捡电脑那段也剪进去？"],
	["主管","……"],
	["主管","算了，你自己写吧"],
]
@onready var main=get_parent()
@onready var hero=main.get_node("Player")
@onready var house=main.get_node("House")
@onready var hub=main.get_node("Errands")
@onready var q=main.get_node("CaseQuest")
@onready var life=main.get_node("Life")
var inside:=false
var shift:=0
var receipt:=false
var places:={}
var desk
var directory
var hover:Node2D
var phase:=0.0

static func xy(u:float,v:float) -> Vector2:
	return HALL + Vector2(u-v,(u+v)*0.5-72)*4

func _ready():
	y_sort_enabled=true
	process_mode=Node.PROCESS_MODE_PAUSABLE
	_make_street()
	_make_floor()
	q.progress_changed.connect(refresh)
	directory=StreetMap.new()
	add_child(directory)
	directory.job=self
	hover=Node2D.new()
	hover.z_index=9
	add_child(hover)
	UI.prompt(hover)
	hover.draw.connect(func():
		for j in 4:
			hover.draw_rect(Rect2(-16+4*j,4*j,32-8*j,4),Color("ffe275" if j>0 else "5b3540"))
	)
	Travel.location_changed.connect(_home)
	begin.call_deferred()

func begin():
	if not main.get_node("SaveGame").unreadable and shift==0 and q.stage==q.Stage.OFFER and not get_tree().paused:
		house.set_room(true)
		var candidate:Vector2=house.room.global_position+PLAN.project(Vector2(327,477))
		hero.stand_at(house.safe_position(candidate),"down_right",false)
		life.remaining=0
		hub.open_messages()

func snapshot()->Dictionary:
	return {"office":inside,"shift":shift,"receipt":receipt}

func valid(d,stage:String,home:bool)->bool:
	if not d is Dictionary or not d.get("office") is bool or not d.get("receipt") is bool:return false
	if d.office and home:return false
	var s=d.get("shift")
	if typeof(s) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(s) or s!=int(s) or s<0 or s>3:return false
	return (s==3)==(stage!="OFFER")

func restore(d):
	shift=int(d.shift)
	receipt=d.receipt
	inside=d.office
	hero.get_node("Camera2D").studio(inside)
	refresh()

func safe(pt:Vector2)->Vector2:
	var offset=(pt-HALL)/4
	var u=offset.y+72+offset.x*.5
	var v=offset.y+72-offset.x*.5
	if not pt.is_finite() or minf(u,v)<2 or maxf(u,v)>198:return xy(155,149)
	return pt

func _point(id:String,where:Vector2,caption:String,h:=142):
	var spot=Point.instantiate()
	spot.name="Site_"+id
	spot.position=where
	spot.hint_offset=Vector2(0,-h)
	spot.action=caption
	spot.activated.connect(use.bind(id))
	add_child(spot)
	places[id]=spot
	return spot

func _tag(where:Vector2,title:String,background:String):
	var base:=Node2D.new()
	base.position=where
	base.z_index=4
	add_child(base)
	var w:=title.length()*24+28
	UI.fill(base,Rect2(-w/2-3,-20,w+6,40),"35253c")
	UI.fill(base,Rect2(-w/2,-17,w,34),background)
	UI.label(base,Rect2(-w/2,-18,w,35),title,21,"fff3bd",true)
	UI.prompt(base)

func _solid(where:Vector2,points:Array,wall:=false):
	var body:=StaticBody2D.new()
	var collision:=CollisionPolygon2D.new()
	collision.build_mode=1 if wall else 0
	collision.polygon=PackedVector2Array(points)
	body.position=where
	body.add_child(collision)
	add_child(body)

func _art(where:Vector2,tex:Texture2D,y:float,fade:=true):
	var obj:=AnimatedSprite2D.new()
	obj.sprite_frames=SpriteFrames.new()
	obj.sprite_frames.add_frame("default",tex)
	obj.scale=Vector2(4,4)
	obj.position=where
	var carrier=Node2D.new()
	carrier.position=where
	obj.position=Vector2(0,y)
	add_child(carrier)
	carrier.add_child(obj)
	if fade:obj.add_to_group("occluding_sprites")
	return obj

func _make_street():
	var center:=Vector2(1080,-127)
	_art(center,preload("res://assets/town/studio.png"),-140)
	_solid(center,[Vector2(-193,-9),Vector2(8,-99),Vector2(205,-18),Vector2(0,79)])
	_point("door",DOOR,"公司",128).front_only=true
	_tag(Vector2(1080,-262),"流影传媒","a94531")
	_art(Vector2(1354,-176),preload("res://assets/town/returns.png"),-92)
	_tag(Vector2(1332,-216),"回收","386057")

func _make_floor():
	var base:=Sprite2D.new()
	base.texture=preload("res://assets/town/floor.png")
	base.z_index=-2
	base.position=HALL
	base.scale=Vector2(4,4)
	add_child(base)
	_solid(HALL,[xy(0,0)-HALL,xy(200,0)-HALL,xy(200,200)-HALL,xy(0,200)-HALL],true)
	_solid(HALL,[xy(70,120)-HALL,xy(98,120)-HALL,xy(98,125)-HALL,xy(70,125)-HALL])
	_solid(HALL,[xy(180,87)-HALL,xy(195,87)-HALL,xy(195,130)-HALL,xy(180,130)-HALL])
	_point("out",xy(180,176),"出门",102)
	_tag(xy(185,183)+Vector2(0,20),"电梯","2b5866")
	for row in [["hr",54,145,"报到","前台",preload("res://assets/town/counter.png")],["desk",151,57,"工位","剪辑 07",EMPTY],["file",38,43,"查单","器材架",preload("res://assets/town/shelf.png")],["box",89,27,"翻找","返修件",preload("res://assets/town/returns.png")]]:
		var pt:=xy(row[1],row[2])
		var art=_art(pt,row[5],-100 if row[0]!="file" else -136)
		if row[0]=="desk":desk=art
		var w=65 if row[0] in ["file","box"] else 116
		_solid(pt,[Vector2(-w,-52),Vector2(5,-102),Vector2(w,-53),Vector2(0,4)])
		_point(row[0],pt+Vector2(0,22),row[3],123)
		_tag(pt+Vector2(-4,-199 if row[0]!="file" else -237),row[4],"335b65")
	places.hr.position=xy(50,164)
	var staff=People.new()
	staff.who=7
	staff.direction=Vector2(1,1)
	staff.position=xy(38,173)
	staff.scale=Vector2(4,4)
	staff.name="Staff"
	add_child(staff)

func refresh():
	desk.sprite_frames.set_frame("default",0,BOOT if q.stage==q.Stage.DONE else EMPTY)
	places.desk.action="装机" if q.stage==q.Stage.READY else ("开工" if q.stage==q.Stage.DONE else "工位")
	places.hr.action="询问" if shift>=2 else "报到"
	q._update_journal()

func destination():
	if house.room:return house.room.exit
	var id:String=q.tracked
	if inside:
		if shift<2:return places.hr
		if shift==2 or q.stage==q.Stage.READY:return places.desk
		if id=="board":return places.box if hub.box_seen else places.file
		if id=="gpu" and not receipt:return places.desk
		return places.out
	if q.stage in [q.Stage.READY,q.Stage.OFFER] or id=="board" or (id=="gpu" and not receipt): return places.door
	if id in ["cpu","gpu","psu"]:return hub.target(id)
	if id=="ram" and q.clinic_step!=q.BURIED:return q.clinic_door
	if id=="ssd":return q.lvti
	return q.pickups.get(id)

func _process(dt):
	phase+=dt
	$Staff.step=phase*3
	$Staff.blink=fmod(phase,4.2)<.15
	$Staff.queue_redraw()
	var show_map:bool=Input.is_action_pressed("floor_map") and not house.room and not hub.talk.box.visible
	directory.visible=show_map
	if show_map:directory.draw_map()
	var goal=destination()
	hover.visible=goal!=null and not show_map and not house.room and q.stage!=q.Stage.DONE and not (q.tracked=="ram" and q.clinic_step==q.BURIED and not inside)
	if hover.visible:
		hover.global_position=goal.global_position+Vector2(0,-174+roundf(6*sin(phase*5)))
		hover.visible=hero.global_position.distance_to(goal.global_position)<680 and hub.talk.speaker!=goal

func travel(entering:bool):
	if Travel.busy or get_tree().paused:return
	Travel.busy=true
	Travel.set_process_input(true)
	get_tree().paused=true
	Travel.curtain.modulate.a=0
	Travel.curtain.show()
	Settings.fx("door")
	await Travel._fade_to(1,.13)
	hero.get_node("TalkRange").clear_target()
	inside=entering
	life.remaining=0
	hero.get_node("Camera2D").studio(inside)
	hero.stand_at(xy(146,137) if inside else SPAWN,"up" if inside else "down",false)
	life.clock.refresh()
	q.progress_changed.emit()
	await Travel._fade_to(0,.18)
	Travel.curtain.hide()
	get_tree().paused=false
	Travel.set_process_input(false)
	Travel.busy=false
	if inside:
		if shift<2:life.say("左边是前台。找小乔领工牌。",3.5)
		elif shift==2 or q.stage==q.Stage.READY:life.say("07 号工位在右边，靠窗。",3.5)

func intro_done():
	shift=1
	hub.close()
	q.progress_changed.emit()
	life.say("按住 M 看户型　·　去玄关按 E 出门",6)

func signed():
	shift=2
	hub.close()
	q.progress_changed.emit()
	life.say("07 号，右边靠窗。",4)

func theft():
	shift=3
	receipt=true
	hub.close()
	q.restore_progress(q.Stage.SEARCH,-1,"case")
	q.progress_changed.emit()
	q.accepted.emit()
	hub.chapter(1)

func use(id):
	match id:
		"door":travel(true)
		"out":travel(false)
		"hr":
			if shift<2:hub.say(SIGN_IN,hub.badge)
			elif shift==2:hub.say([["小乔","右边靠窗，七号。你包先放那儿。"]])
			elif q.stage==q.Stage.DONE:hub.say([["小乔","能用了？那我把采购申请撤了啊。"]])
			else:
				var tips := []
				if hub.missing("board"):
					tips.append(["小乔","主板昨儿才修好寄回来。你翻翻器材架上的单子。"])
				if hub.missing("gpu"):
					tips.append(["小乔","显卡我在二手平台刷到了。桌上有编号，你去对一下，我找客服。"])
				if tips.is_empty():
					tips.append(["小乔","主管刚问你去哪儿了。"])
					tips.append(["罐头","领电脑啊。"])
					tips.append(["小乔","我也这么说的。他问怎么还没领完。"])
				hub.say(tips)
		"file":
			if q.stage!=q.Stage.SEARCH or not hub.missing("board"):hub.say([["罐头","这一摞全是修鼠标的？"]])
			else:
				hub.box_seen=true
				q.progress_changed.emit()
				hub.say([["器材登记","剪辑部 07 号主板，昨天签收。\n放在架子旁。箱号照老规矩，工位号倒着写。"],["罐头","合着这块板子是送修才没丢。"]])
		"box":
			if not hub.missing("board"):hub.say([["罐头","这俩鼠标线谁给编了个辫子？"]])
			elif not hub.box_seen:hub.say([["罐头","仨箱子都没写名。左边架子上有张单子，先看看。"]])
			else:hub.evidence("board")
		"desk":
			if shift<2:hub.say([["小乔","哎，先过来拿工牌！"]])
			elif shift==2:hub.say(DESK,theft)
			elif q.stage==q.Stage.READY:main.get_node("Backpack").work()
			elif q.stage==q.Stage.DONE:hub.epilogue()
			else:
				receipt=true
				q.progress_changed.emit()
				hub.say([["资产标签","07 号工位　/　显卡 LY-07-426\n编号拍下来了。按 B 翻看。"],["罐头","这儿倒是有根网线。剪这个他要吗？"]])


func _home():
	if not Travel.indoors:
		life.remaining=0
		if shift<2:life.say("东北边，挂场记板的楼。按住 M 看地图。",4)
