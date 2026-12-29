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
const WHERE := {"吃饭":"蓝顶屋 · 餐厅","起居室":"蓝顶屋 · 客厅","电脑":"蓝顶屋 · 主卧","睡觉":"蓝顶屋 · 主卧","巡林":"村口东边","水井":"南边的水井","河边":"锦鲤池边","路口":"蓝顶屋前","营地":"西边的篝火旁","帐篷":"西边的帐篷","蜂箱":"北边的蜂箱","松林":"松林路口"}
const FAVORS := [["soup","fried","juice"],["apple","flower","porridge"]]
const ASKS := {"soup":"冰箱还有俩番茄吧？我想喝碗番茄蛋汤。","fried":"我闻见葱花味了。多炒一碗蛋炒饭呗？","juice":"今天想喝苹果奶昔，别放冰，牙疼。","apple":"我这一路光闻见苹果香了。能分我一个吗？","flower":"我捡了个小瓶子，想插朵雏菊。你家阳台有吗？","porridge":"今早赶着出门，锅都没刷。有牛奶粥吗？"}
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
	# 室内交任务时也立即把电脑摆上桌。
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
	# 接取和交付装机任务的原始对白与确认按钮始终优先。
	if i == 0 and quest.stage in [quest.Stage.OFFER,quest.Stage.CARRY]:
		return
	npc.last_action = "再见"
	var words: Array[String] = []
	var goal: String = agenda[i].goal
	if i == 0:
		if quest.stage == quest.Stage.SEARCH:
			if "board" in quest.inventory.items:
				words.append("床底下？那就是它自己滑进去的。\n我就说我没放那。")
			else:
				words.append("昨晚在家拆的主板，拿在手里看了半天。")
				words.append("落家里了？不可能。我又不傻。")
		elif quest.stage == quest.Stage.READY:
			words.append("都找回来了？按 B 装吧。\n说明书？呃……我垫桌脚了。")
		else:
			words.append({"电脑":"嘘……就差最后一关。\n这次我真记得存档了。","起居室":"遥控器呢？……哦，我坐着了。","睡觉":"……几点了？有事明早说行不行。","吃饭":"给你留了把椅子。汤还热着呢。","河边":"左边这条锦鲤，是不是比昨天胖了？","水井":"打桶水歇会儿。真重，快赶上那台主机了。"}.get(goal, "早啊。昨晚光顾着看风扇转了。" if life.clock.minute<720 else "刚去池边绕了一圈，鞋都湿了。"))
	else:
		if quest.stage == quest.Stage.SEARCH and "gpu" not in quest.inventory.items:
			words.append("显卡？去西边营地找玛茜，他刚把卡插上。")
		words.append({"蜂箱":"别往前凑，我上回鼻尖挨了一下。","河边":"这俩都叫泡泡！省得我喊两声。","营地":"刚烤的苹果。烫，先放会儿。","帐篷":"呼……帮我把帐篷拉链带上。","松林":"闻见没？下过雨，松针都是香的。"}.get(goal, "早。你帽子上那棵苗又长高了吧？" if life.clock.minute < 720 else "换班啦，待会儿去营地吃饭。"))
	if goal not in ["睡觉","帐篷"] and (i==1 or quest.stage==quest.Stage.DONE):
		var day: int = life.clock.day
		var id := want(i)
		if friends[i].done == day:
			words.append("谢啦。明儿见！" if friends[i].bond<15 else "老地方见，明天我给你留一份。")
		elif friends[i].favor != day:
			words.append(ASKS[id])
			npc.last_action = "我去找"
			task = "accept"
		elif life.stores.bag.has(id):
			words.append("给我的？那我可收下啦。\n带的这瓶牛奶给你。")
			npc.last_action = "给一份"
			task = "give"
		else:
			words.append("不着急，今天带份"+Goods.LIST[id][0]+"过来就好。")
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
		life.say("今天带一份"+Goods.LIST[want(i)][0]+"来。按住 J 看朋友在哪。",3)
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
	UI.label(page,Rect2(30,16,469,54),"村里的人    /    今天周"+life.clock.WEEK[life.clock.day%7],25,UI.GOLD)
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
		var line := "聊聊天吧。"
		if i == 0 and quest.stage != quest.Stage.DONE:
			line = "罐神的海景房  ·  "+quest.objective.text
		elif f.done==life.clock.day:
			line = "今天的忙已经帮过了。"
		elif f.favor==life.clock.day:
			line = "今天想要  ·  "+Goods.LIST[want(i)][0]+" × 1"
		UI.label(row,Rect2(128,79,345,32),line,16,UI.MINT)
	UI.label(page,Rect2(23,347,480,35),"松开 J 关闭    ·    交谈时按 Esc 可取消",16,UI.PAPER,true)
