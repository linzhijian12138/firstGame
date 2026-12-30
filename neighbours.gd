extends Node

const Roads = preload("res://paths.gd")
const UI = preload("res://ui.gd")
const Goods = preload("res://goods.gd")
# 室内坐标以住宅左上角为原点。到点后先走到门口，过门再在另一张图上规划。
const START := Vector2(4096,0)
const Floor = preload("res://floor_plan.gd")
const HOME := Floor.DESTINATIONS
const OUT := {
	"路口": Vector2(352,312), "巡林": Vector2(784,312),
	"水井": Vector2(824,988), "河边": Vector2(1380,354),
	"松林": Vector2(-358,526), "营地": Vector2(-498,300),
	"蜂箱": Vector2(206,-180), "帐篷": Vector2(-679,264)
}
const PLAN := [
	[[0,"睡觉"],[420,"吃饭"],[460,"路口"],[600,"水井"],[705,"吃饭"],[780,"起居室"],[855,"河边"],[960,"路口"],[1080,"吃饭"],[1155,"电脑"],[1350,"睡觉"]],
	[[0,"帐篷"],[360,"营地"],[455,"巡林"],[570,"蜂箱"],[690,"营地"],[795,"松林"],[930,"河边"],[1080,"巡林"],[1140,"营地"],[1290,"帐篷"]]
]
const HOME_NAME := preload("res://floor_plan.gd").HOME_NAME
const WHERE := {"吃饭":HOME_NAME+" · 餐厅","起居室":HOME_NAME+" · 客厅","电脑":HOME_NAME+" · 主卧","睡觉":HOME_NAME+" · 主卧","巡林":"村口东边","水井":"南边的水井","河边":"锦鲤池边","路口":HOME_NAME+"前","营地":"西边的篝火旁","帐篷":"西边的帐篷","蜂箱":"北边的蜂箱","松林":"松林路口"}
const FAVORS := [["soup","fried","juice"],["apple","flower","porridge"]]
# 同一件差事从开口、催问到送完都有后文，不把六种物品硬塞进同一句对白。
const FAVOR_LINES := {
	"soup":["我煮了一锅饭，忘了做菜。\n帮我煮碗番茄蛋汤呗，我泡饭吃。","番茄蛋汤有了没？饭都焖出锅巴了。","还真有汤啊。来，牛奶给你。","锅里还有锅巴，你吃不吃？"],
	"fried":["冰箱里昨儿那碗饭别扔啊。\n给我炒个葱花蛋炒饭呗。","蛋炒饭里给我多搁点葱。","闻着就知道是你炒的。牛奶，接着。","下次还用隔夜饭炒，粒粒都能分开。"],
	"juice":["想喝苹果奶昔。你会打吧？\n上回我没盖盖子，擦了半天墙。","苹果奶昔，别加冰啊，我牙疼。","这杯归我。喏，还你一盒牛奶。","上回溅到天花板那块我还没擦掉。"],
	"apple":["兜里有苹果没？\n我那个刚滚下坡了。","还惦记着你那苹果呢。","拿盒牛奶跟你换。这个我可揣好了。","刚才下坡，找着我那个苹果了。"],
	"flower":["捡了个小玻璃瓶，正好当花瓶。\n你家阳台的雏菊能剪一朵给我吗？","一朵雏菊就够了，瓶口就这么点儿。","哎，正好插得下。牛奶你拿着。","那朵雏菊我搁帐篷门口了。"],
	"porridge":["早上烤的面包硬得能钉钉子。\n有牛奶粥没？我想泡着吃。","面包还在兜里呢，就等你那碗牛奶粥了。","总算咬得动了。给，你的牛奶。","那半块面包泡粥里，全吃完了。"]
}
const BLANK := {"bond":0,"chat":-1,"favor":-1,"done":-1}
var friends := [BLANK.duplicate(),BLANK.duplicate()]
var people: Array = []
var routes: Array = []
var agenda: Array = []
var task := ""
var offered_day := -1
var page: Control
var info := CanvasLayer.new()
@onready var life := get_parent()
@onready var house := get_node("../../House")
@onready var hero := get_node("../../Player")
@onready var talk := get_node("../../Player/TalkRange")
@onready var quest := get_node("../../CaseQuest")

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	people = [quest.giver, quest.guide]
	routes = [Roads.new(false,people),Roads.new(true,people)]
	var lvti = quest.lvti
	routes[0].reserve_walk(lvti.home + lvti.WALK[0], lvti.home + lvti.WALK[1], 46.0)
	for index in 2:
		var npc = people[index]
		npc.dialogue_completed.connect(_complete.bind(index))
		npc.meeting.connect(_prepare.bind(index))
		agenda.append(_new_state())
	info.layer = 13
	add_child(info)
	page = UI.panel(info,Rect2(313,112,526,397))
	info.hide()
	life.clock.advanced.connect(_time_jump)
	quest.progress_changed.connect(_quest_updated)

func _new_state() -> Dictionary:
	return {"here":false, "goal":"", "route":PackedVector2Array(), "arrived":false, "retry":0.0, "snap":true, "visible":false}

func valid(data: Variant) -> bool:
	if not data is Array or data.size()!=2:
		return false
	for relation in data:
		if not relation is Dictionary:
			return false
		for key in BLANK:
			if typeof(relation.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(relation[key]) or relation[key] < -1 or relation[key] > 1e8:
				return false
	return true

func restore(data: Array) -> void:
	friends = data.duplicate(true)
	task = ""
	for i in 2:
		agenda[i] = _new_state()
		people[i].stop_pose()
		people[i].position = OUT["路口" if i==0 else "巡林"]
		people[i].show_prompt(false)

func _quest_updated() -> void:
	# 办公室点亮后，家里的备用机也可以使用。
	if house.room and quest.stage == quest.Stage.DONE:
		house.room.update_desk(true,house.computer_on)

func _time_jump(minutes: float, slept: bool) -> void:
	if slept or minutes >= 30.0:
		for i in 2:
			agenda[i].snap = true

func destination(i: int) -> String:
	var place := ""
	for entry in PLAN[i]:
		if life.clock.minute < entry[0]:
			break
		place = entry[1]
	if place == "电脑" and quest.stage != quest.Stage.DONE:
		place = "起居室"
	return place

func _physics_process(delta: float) -> void:
	var space: PhysicsDirectSpaceState2D = hero.get_world_2d().direct_space_state
	for road in routes:
		road.scan(space,house.room)
	for i in 2:
		if talk.box.visible and talk.speaker == people[i]:
			continue
		_walk(i,delta)
	if Input.is_action_pressed("friends") and not talk.box.visible:
		if not info.visible:
			show_friends()
	else:
		info.hide()

func _walk(i: int, delta: float) -> void:
	var npc = people[i]
	var state: Dictionary = agenda[i]
	var goal := destination(i)
	var inside := HOME.has(goal)
	var where: Vector2 = START + Floor.project(HOME[goal]) if inside else OUT[goal]
	if goal == "河边" and i == 1:
		where += Vector2(240, -80)
	var map = routes[int(inside)]
	if state.snap:
		state.here = inside
		state.goal = goal
		state.route = PackedVector2Array()
		state.arrived = true
		state.snap = false
		npc.position = where
		npc.stop_pose()
		state.visible = false
	if state.goal != goal:
		state.goal = goal
		state.arrived = false
		state.route = PackedVector2Array()
		state.retry = 0.0
		npc.stop_pose()
	var hidden: bool = state.here and not house.room
	if hidden and inside:
		npc.visible = false
		npc.collision_layer = 0
		npc.position = where
		state.visible = false
		state.arrived = true
		return
	if hidden:
		_enter(npc,state,false)
	if not state.visible:
		if not map.ready and (inside or goal not in ["路口","巡林"]):
			npc.hide()
			npc.collision_layer = 0
			return
		npc.show()
		state.visible = true
		if state.arrived:
			if map.ready:
				npc.position = Vector2(map.nearest(where)*map.pitch)
			_arrive(npc,state)
	if state.arrived:
		_update_pose(npc,goal)
		return
	var road = routes[int(state.here)]
	if not road.ready:
		return
	if state.route.is_empty():
		state.retry -= delta
		if state.retry > 0:
			return
		var dest := where
		if inside != state.here:
			dest = house.room.entry.global_position if state.here else house.doorstep.global_position
		state.route = road.route(npc.position,dest)
		if state.route.is_empty():
			state.retry = 2.0
			return
		npc.collision_layer = 4
	# 移动时不把玩家推到墙里；开口对话后暂停当前路线。
	var pt: Vector2 = state.route[0]
	npc.stride(pt,delta)
	if npc.position.distance_to(pt) < 0.05:
		state.route.remove_at(0)
		if state.route.is_empty():
			if state.here != inside:
				_enter(npc,state,inside)
			else:
				_arrive(npc,state)

func _enter(npc: Node2D, state: Dictionary, inside: bool) -> void:
	state.here = inside
	state.route = PackedVector2Array()
	npc.position = START + Floor.project(Floor.ENTRY) if inside else house.doorstep.global_position
	npc.stop_pose()

func _arrive(npc: Node2D, state: Dictionary) -> void:
	state.arrived = true
	npc.stop_pose()
	npc.collision_layer = 4 if state.here or hero.global_position.distance_to(npc.position)<50 else 5
	_update_pose(npc,state.goal)

func _update_pose(npc: Node2D, goal: String) -> void:
	var seat := ""
	match goal:
		"起居室": seat = "Sofa"
		"电脑": seat = "GamingChair"
		"吃饭": seat = "Seat3"
		"睡觉": seat = "BedA"
	if seat != "" and house.room:
		var actions = house.room.actions
		var taken: bool = actions.using == seat
		if taken and seat == "Seat3":
			seat = "Seat4"
			taken = false
		if taken:
			npc.stop_pose()
			return
		var pt: Vector2 = actions.spots[seat].global_position
		if goal == "电脑" and npc.pose != goal and not house.computer_on:
			house._on_power_pressed()
		if goal == "起居室" and npc.pose != goal and not house.switches.get("Television",false):
			house.room.get_node("Television").activated.emit()
		npc.rest(goal,pt)
	elif goal in ["营地","帐篷"]:
		npc.rest(goal,npc.global_position)

func want(i: int) -> String:
	return FAVORS[i][life.clock.day%3]

func _prepare(i: int) -> void:
	task = ""
	offered_day = life.clock.day
	var npc = people[i]
	npc.last_action = "再见"
	var words: Array[String] = []
	var goal: String = agenda[i].goal
	if i == 0:
		if quest.stage == quest.Stage.OFFER:
			words.append("你去流影啊？往右上那条路走。\n楼顶有块场记板。")
		elif quest.stage == quest.Stage.SEARCH:
			words.append("你昨晚那句“真给我配了个海景房”，\n我截了啊。")
		elif quest.stage == quest.Stage.READY:
			words.append("都找回来了？拿公司装去啊。\n上回你占着饭桌，我端着碗站着吃的。")
		else:
			words.append({
				"电脑":"别拔插头啊，导出到百分之九十九了。\n从你出门就九十九了。",
				"起居室":"找遥控器呢？我刚才还……哦，坐着了。",
				"睡觉":"你把手机亮度调低点儿……",
				"吃饭":"筷子自己拿。你那份我拿碗扣着呢。",
				"河边":"就这条胖的。刚把另外那条的也吃了。",
				"水井":"帮我拎一下。我袖子掉水里了。"
			}.get(goal,"你今天还得自己带电脑去上班吗？" if life.clock.minute<720 else "楼下那快递是不是你的？写的罐老师。"))
	else:
		if goal!="帐篷" and quest.stage==quest.Stage.SEARCH and "gpu" not in quest.inventory.items:
			words.append("去西边营地问玛茜。\n他早上捡了张显卡，非说是我掉的。")
		words.append({
			"蜂箱":"往后退点。上次我在这儿弯腰系鞋带，\n起来的时候一只眼都睁不开。",
			"河边":"这俩都叫泡泡。你喊一声试试，\n两条都回头。",
			"营地":"那苹果先别碰。我刚把它从火里扒出来。",
			"帐篷":"拉链帮我拉上……蚊子进来了。",
			"松林":"你头发上有根松针。左边。\n哎，你的左边。"
		}.get(goal,"早啊。你从东边走，路好走点。" if life.clock.minute<720 else "我再转一圈就回营地，饭在火上热着呢。"))
	if goal not in ["睡觉","帐篷"] and (i==1 or quest.stage==quest.Stage.DONE):
		var day: int = life.clock.day
		var id := want(i)
		# 当天再来送东西，直接接着上回的话说。
		if friends[i].favor == day:
			words.clear()
		if friends[i].done == day:
			words.append(FAVOR_LINES[id][3])
		elif friends[i].favor != day:
			words.append(FAVOR_LINES[id][0])
			npc.last_action = "我去拿"
			task = "accept"
		elif life.stores.bag.has(id):
			words.append(FAVOR_LINES[id][2])
			npc.last_action = "递过去"
			task = "give"
		else:
			words.append(FAVOR_LINES[id][1])
	npc.lines = words

func _complete(i: int) -> void:
	var f: Dictionary = friends[i]
	var day: int = life.clock.day
	if f.chat != day:
		f.chat = day
		f.bond = mini(100,f.bond+1)
	if offered_day != day:
		task = ""
	if task == "accept":
		f.favor = day
		life.say("今天给%s带%s　·　按住 J 找人" % [people[i].speaker_name.get_slice(" · ",1),Goods.LIST[want(i)][0]],3)
	if task == "give" and f.favor==day and f.done!=day and life.stores.bag.has(want(i)):
		f.done = day
		f.bond = mini(100,f.bond+5)
		Goods.change(life.stores.bag,want(i),-1)
		Goods.change(life.stores.bag,"milk",1)
		life.say("收到牛奶 × 1    ·    好感 +5")
	task = ""
	life.changed.emit()

func show_friends() -> void:
	info.show()
	page.queue_free()
	page = UI.panel(info,Rect2(313,112,526,397))
	UI.label(page,Rect2(30,16,469,54),"街坊    /    周"+life.clock.WEEK[life.clock.day%7],25,UI.GOLD)
	for i in 2:
		var npc = people[i]
		var f: Dictionary = friends[i]
		var row := UI.fill(page,Rect2(24,79+i*137,478,125),"15383d")
		var face := TextureRect.new()
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture = npc.portrait
		UI.attach(face,row,Rect2(16,14,96,96))
		UI.label(row,Rect2(128,6,345,37),"%s     好感 %d" % [npc.speaker_name,f.bond],19,UI.GOLD)
		UI.label(row,Rect2(128,42,345,34),("" if agenda[i].arrived else "正走向 ") + WHERE[destination(i)],18)
		var line := "今天还没碰上" if f.chat!=life.clock.day else "今天聊过了"
		if i == 0 and quest.stage != quest.Stage.DONE:
			line = "罐头的工位  ·  "+quest.objective.text
		elif f.done==life.clock.day:
			line = "今天的东西送到了"
		elif f.favor==life.clock.day:
			line = "今天要带  ·  "+Goods.LIST[want(i)][0]+" × 1"
		UI.label(row,Rect2(128,79,345,32),line,16,UI.MINT)
	UI.label(page,Rect2(23,347,480,35),"松开 J 关闭    ·    交谈时按 Esc 可取消",16,UI.PAPER,true)
