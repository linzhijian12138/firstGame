extends Node

signal changed
signal activity(kind: String)
const UI = preload("res://ui.gd")
const Art = preload("res://kitchen_art.gd")
const Goods = preload("res://goods.gd")
var stores: Dictionary = Goods.INITIAL.duplicate(true)
var guide := CanvasLayer.new()
var help_key: Button
var storage := ""
var view := CanvasLayer.new()
var hud := CanvasLayer.new()
var toast: Control
var note: Label
var remaining := 0.0
var needs := preload("res://wellbeing.gd").new()
var neighbours := preload("res://neighbours.gd").new()
var kitchen := CanvasLayer.new()
var clock := preload("res://day_cycle.gd").new()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hud.layer = 8
	view.layer = 17
	add_child(hud)
	add_child(view)
	toast = UI.panel(hud, Rect2(351, 528, 450, 56))
	note = UI.label(toast, Rect2(12, 6, 426, 44), "", 18, UI.PAPER, true)
	toast.hide()
	view.hide()
	add_child(clock)
	activity.connect(_on_activity)
	needs.setup(self)
	$"../CaseQuest".collected.connect(func(_id): Settings.fx("item"))
	$"../CaseQuest".accepted.connect(func(): Settings.fx("item",0.9))
	$"../Player/TalkRange".talk_started.connect(func(_pt): Settings.fx("ui",1.2))
	kitchen.layer = 18
	add_child(kitchen)
	add_child(neighbours)
	guide.layer = 16
	add_child(guide)
	guide.hide()
	help_key = UI.button(hud,Rect2(755,23,51,43),"F1",help)
	if not FileAccess.file_exists(Travel.SAVE_PATH) and not get_tree().paused:
		say("WASD 移动  ·  按住 M 看地图  ·  E 互动",8.0)

func _on_activity(action: String) -> void:
	Settings.fx("item" if action in ["下厨","工作","采摘"] else "ui",0.9)
	if action == "睡觉":
		clock.sleep()
	else:
		needs.apply(action)

func _process(delta: float) -> void:
	if not get_tree().paused:
		Settings.air.stream_paused = Travel.indoors or clock.darkness>0.7
	Settings.music.volume_db = linear_to_db(maxf(0.00001,Settings.volume[1]*0.01)) - 6.0 - clock.darkness*4.0
	hud.visible = not get_tree().paused
	if get_tree().paused:
		return
	help_key.visible = not $"../Player/TalkRange/DialogueBox".visible
	needs.visible = not $"../Player/TalkRange/DialogueBox".visible and not Input.is_action_pressed("floor_map")
	if $"../Backpack".toast_time > 0 or Input.is_action_pressed("friends"):
		toast.hide()
		remaining -= delta
		return
	remaining -= delta
	toast.visible = remaining > 0 and not $"../Player/TalkRange/DialogueBox".visible

func say(message: String, duration := 2.0) -> void:
	note.text = message
	remaining = duration
	toast.show()

func snapshot() -> Dictionary:
	return {"friends": neighbours.friends.duplicate(true), "needs": needs.values.duplicate(), "harvest": needs.harvested.duplicate(), "minutes": clock.total, "stores": stores.duplicate(true)}

func valid(data: Variant) -> bool:
	if not data is Dictionary or not needs.valid(data):
		return false
	if data.has("friends") and not neighbours.valid(data.friends):
		return false
	var minutes: Variant = data.get("minutes", clock.START)
	if typeof(minutes) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(minutes) or minutes < 0 or minutes > 1e10:
		return false
	var stock: Variant = data.get("stores", Goods.INITIAL)
	if not stock is Dictionary or not stock.has("bag"):
		return false
	for id in stock:
		if not Goods.valid(stock[id]):
			return false
	return true

func restore(data: Dictionary) -> void:
	remaining = 0
	neighbours.restore(data.get("friends",[neighbours.BLANK,neighbours.BLANK]))
	needs.values = data.get("needs", needs.DEFAULT).duplicate()
	needs.harvested = data.get("harvest", {}).duplicate()
	needs.adjust(0,0,0)
	clock.total = data.get("minutes", clock.START)
	clock.refresh()
	toast.hide()
	stores = data.get("stores", Goods.INITIAL).duplicate(true)

func help() -> void:
	if guide.visible:
		UI.clear(guide)
		guide.hide()
		get_tree().paused = false
		return
	if get_tree().paused or $"../Player/TalkRange/DialogueBox".visible:
		return
	get_tree().paused = true
	guide.show()
	var shade := UI.fill(guide,Rect2(0,0,1152,648),"150e25c4")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := UI.panel(guide,Rect2(190,68,772,512))
	UI.label(card,Rect2(35,21,472,58),"罐头历险记　/　操作",27,UI.GOLD)
	UI.button(card,Rect2(592,27,145,47),"返回   F1",help)
	var tips := [
		["WASD  /  方向键","走路。鼠标滚轮调远近。"],
		["E  互动","走近按 E。旁边有好几样东西时，按 Tab 切换。"],
		["B  任务背包","选中配件，按 E 追踪。找齐后回 07 号工位。"],
		["I  生活物品","点一下就能吃。井边和营地的菜篮每天都能拿。"],
		["按住 J  找人","看看阿橘和小栗在哪儿，今天要给谁带什么。"],
		["按住 M  地图","看镇上的路、家里的房间和公司的工位。"],
		["空格  操作","在床上按空格睡到早上七点。做饭时瞄准绿格。"],
		["Esc  存档","游戏会自动存档。按 Esc 暂停、改设置或回主菜单。"]
	]
	for i in tips.size():
		UI.label(card,Rect2(38,87+49*i,184,44),tips[i][0],18,UI.MINT)
		UI.label(card,Rect2(224,87+49*i,531,44),tips[i][1],18)

func _input(event: InputEvent) -> void:
	if guide.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		help()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		help()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_I:
		if not view.visible and get_tree().paused:
			return
		if view.visible:
			close()
		elif not get_tree().paused and not $"../Player/TalkRange/DialogueBox".visible and not $"../Player/TalkRange".locked:
			open_bag()
		get_viewport().set_input_as_handled()
		return
	if view.visible and event.is_action_pressed("backpack") and storage.is_empty():
		get_viewport().set_input_as_handled()
		_parts()
	elif view.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("backpack")):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	UI.clear(view)
	view.hide()
	get_tree().paused = false
	storage = ""

func open_storage(id: String) -> void:
	storage = id
	if not stores.has(id):
		stores[id] = {}
	view.show()
	get_tree().paused = true
	_draw_storage()
	Settings.fx("door",1.6,-6)
	var page := view.get_child(1) as Control
	page.position.y += 24
	create_tween().tween_property(page, "position:y", 65.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw_storage() -> void:
	UI.clear(view)
	UI.fill(view, Rect2(0, 0, 1152, 648), "19152ac5")
	var cold := storage == "Fridge"
	var page := UI.panel(view, Rect2(142, 65, 868, 518))
	UI.label(page, Rect2(36, 14, 660, 48), ("冰箱" if cold else "收纳柜   /   " + str(get_parent().get_node("House").room.actions.zone(storage))), 25, UI.GOLD)
	UI.button(page, Rect2(718, 18, 125, 42), "关闭   E", close)
	for side in 2:
		var x := 28 + side * 416
		UI.fill(page, Rect2(x, 76, 396, 366), "133639")
		UI.label(page, Rect2(x + 12, 78, 350, 36), "随身物品   →   存入" if side == 0 else "柜内物品   →   取出", 18, UI.MINT)
		var source: Dictionary = stores.bag if side == 0 else stores[storage]
		var n := 0
		for id in Goods.LIST:
			if not source.has(id):
				continue
			var rect := Rect2(x + 10 + (n % 2) * 191, 119 + floori(n / 2.0) * 45, 185, 41)
			var key := UI.button(page, rect, "     %s  × %d" % [Goods.LIST[id][0], source[id]], transfer.bind(id, side))
			key.add_theme_font_size_override("font_size", 16)
			Art.show_icon(key,id,3,3,34)
			n += 1
		if n == 0:
			UI.label(page, Rect2(x, 182, 396, 80), "空空的", 20, "82b29f", true)
	UI.label(page, Rect2(28, 453, 806, 40), "点一下移一件    ·    Shift 加点击移整叠    ·    " + ("冰箱只收食物和食材" if cold else "电脑配件单独保管"), 17, UI.PAPER, true)

func transfer(id: String, side: int) -> void:
	var src: Dictionary = stores.bag if side == 0 else stores[storage]
	var dst: Dictionary = stores[storage] if side == 0 else stores.bag
	if not src.has(id):
		return
	if storage == "Fridge" and side == 0 and Goods.LIST[id][1] in ["用品", "礼物"]:
		var hint: Label = view.get_child(1).get_child(-1)
		hint.text = "这东西放卧室的柜子里，冰箱留给吃的。"
		return
	var count := int(src[id]) if Input.is_key_pressed(KEY_SHIFT) else 1
	count = mini(count, 9999 - int(dst.get(id, 0)))
	Goods.change(src, id, -count)
	Goods.change(dst, id, count)
	changed.emit()
	_draw_storage()

func cook(stove: Sprite2D) -> void:
	var game := preload("res://cooking.gd").new()
	kitchen.add_child(game)
	game.start(self,stove)

func open_bag() -> void:
	get_tree().paused = true
	view.show()
	_draw_bag()

func _draw_bag(message := "井边拿米、牛奶和葱。西边营地有鸡蛋、番茄和苹果。") -> void:
	UI.clear(view)
	UI.fill(view, Rect2(0,0,1152,648),"16162bcc")
	var page := UI.panel(view, Rect2(114,59,924,530))
	UI.label(page,Rect2(35,18,475,58),"生活物品    ¥%d    南孚五号 ×%d" % [$"../Errands".cash,$"../Errands".cells[1]],23,UI.GOLD)
	UI.button(page,Rect2(561,24,165,48),"装机清单   B",_parts)
	UI.button(page,Rect2(739,24,153,48),"关闭    I",close)
	UI.label(page,Rect2(37,78,835,44),"饱腹  %d / 100       体力  %d / 100       清洁  %d / 100" % needs.values,18,UI.MINT)
	var n := 0
	for id in Goods.LIST:
		if not stores.bag.has(id):
			continue
		var info: Array = Goods.LIST[id]
		var block := UI.button(page, Rect2(31+(n%4)*216,132+floori(n/4.0)*77,210,71),"",consume.bind(id))
		Art.show_icon(block,id,6,5,56)
		UI.label(block,Rect2(64,3,144,32),"%s ×%d" % [info[0],stores.bag[id]],16)
		var how: String = "食用   +%d 饱腹" % info[2] if info[2]>0 else {"towel":"擦干   +8 清洁","soap":"去洗手台用","flower":"送给朋友"}.get(id,"带去厨房")
		UI.label(block,Rect2(64,33,145,30),how,14,UI.MINT)
		n += 1
	UI.label(page,Rect2(30,454,865,50),message,18,UI.PAPER,true)

func _parts() -> void:
	close()
	$"../Backpack"._open()

func consume(id: String) -> void:
	if not stores.bag.has(id):
		return
	var info: Array = Goods.LIST[id]
	var msg := "去厨房开火，背包和冰箱里的食材都能用。"
	if info[2] > 0:
		needs.adjust(info[2], info[3], 0)
		Goods.change(stores.bag,id,-1)
		# 固体和饮料各用自己的吃法，数值依旧由物品表控制。
		msg = {
			"apple":"这苹果有点酸。",
			"tomato":"咬了一口番茄。工牌上也溅了一点。",
			"milk":"一口气把牛奶喝完了。",
			"fried":"锅底那点焦脆的最好吃。",
			"soup":"汤喝完了，碗底还剩一块番茄。",
			"porridge":"这碗粥刚好凉到能入口。",
			"juice":"杯底还剩点儿苹果碎。"
		}.get(id,info[0]+"吃完了。")
	elif id == "towel":
		needs.adjust(0,0,8)
		Goods.change(stores.bag,id,-1)
		msg = "擦了把汗。"
	elif id == "flower":
		msg = "小栗捡了个玻璃瓶，正缺一朵花。"
	elif id == "soap":
		msg = "去洗手台洗手时会用掉一块。"
	changed.emit()
	_draw_bag(msg)
