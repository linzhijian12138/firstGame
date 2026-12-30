extends Control

const UI = preload("res://ui.gd")
const Goods = preload("res://goods.gd")
const Art = preload("res://kitchen_art.gd")
const MENU := {
	"fried": [{"rice":1, "herb":1, "egg":1}, ["炒蛋", "下饭", "撒葱花"]],
	"soup": [{"tomato":1, "egg":1}, ["煸番茄", "加热水", "淋蛋液"]],
	"porridge": [{"rice":1, "milk":1}, ["淘米", "慢煮", "倒牛奶"]],
	"juice": [{"apple":1, "milk":1}, ["切苹果", "加牛奶", "打奶泡"]]
}
var life: Node
var stove: Sprite2D
var recipe := ""
var step := 0
var cursor := 0.0
var tick := 0.0
var result: Label
var panel: Control
var lane: Control
var hit_button: Button
var targets := [0.28,0.73,0.48]

func start(source: Node, art: Sprite2D) -> void:
	life = source
	stove = art
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	stove.frame = 1
	var shade := UI.fill(self,Rect2(0,0,1152,648),"100e27b3")
	shade.mouse_filter = MOUSE_FILTER_STOP
	panel = UI.panel(self,Rect2(183,76,786,496))
	UI.label(panel,Rect2(30,14,320,56),"今天吃什么？",26,UI.GOLD)
	UI.button(panel,Rect2(610,22,150,44),"关火   Esc",leave)
	var i := 0
	for id in MENU:
		var row := UI.fill(panel,Rect2(25,82+i*82,735,74),"13383c")
		Art.show_icon(row,id,14,4,64)
		UI.label(row,Rect2(94,4,200,33),Goods.LIST[id][0],21)
		UI.label(row,Rect2(94,38,200,30),"饱腹 +%d    体力 +%d" % [Goods.LIST[id][2], Goods.LIST[id][3]],15,UI.MINT)
		var j := 0
		for key in MENU[id][0]:
			Art.show_icon(row,key,300+j*91,4,36)
			UI.label(row,Rect2(290+91*j,35,90,34),Goods.LIST[key][0]+" ×"+str(count(key)),15, UI.PAPER if count(key)>0 else "ff8867")
			j += 1
		UI.button(row,Rect2(582,14,136,46),"%d   开始" % (i+1) if enough(id) else "缺食材",choose.bind(id),enough(id))
		i += 1
	result = UI.label(panel,Rect2(18,418,750,50),"背包和冰箱里的食材都能用　·　做好才扣食材",18,UI.PAPER,true)

func count(id: String) -> int:
	return int(life.stores.bag.get(id,0))+int(life.stores.get("Fridge",{}).get(id,0))

func enough(id: String) -> bool:
	for item in MENU[id][0]:
		if count(item) < MENU[id][0][item]:
			return false
	return true

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		leave()
	elif recipe.is_empty() and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		choose(MENU.keys()[event.keycode-KEY_1])
	elif not recipe.is_empty() and (event.keycode == KEY_SPACE or event.is_action_pressed("interact")):
		hit()

func choose(id: String) -> void:
	if not enough(id):
		var missing := PackedStringArray()
		for item in MENU[id][0]:
			if count(item) < MENU[id][0][item]:
				missing.append(Goods.LIST[item][0])
		result.text = "还缺" + "、".join(missing) + "。井边拿米、奶和葱，营地拿蛋、番茄和苹果。"
		return
	if life.stores.bag.get(id,0)>=9999:
		result.text = "这道菜装满了，先吃掉一份。"
		return
	recipe = id
	UI.clear(panel)
	UI.panel(panel,Rect2(0,0,786,496))
	UI.label(panel,Rect2(30,14,500,58),"小灶台   /   "+Goods.LIST[id][0],26,UI.GOLD)
	UI.button(panel,Rect2(596,22,160,42),"取消   Esc",leave)
	lane = Control.new()
	UI.attach(lane,panel,Rect2(68,74,650,260))
	lane.draw.connect(_paint)
	result = UI.label(panel,Rect2(40,340,706,42),"指针进绿格时，按空格或点下面的按钮",19,UI.MINT,true)
	hit_button = UI.button(panel,Rect2(240,396,306,64),"",hit,true)
	_caption()

func _caption() -> void:
	hit_button.text = "%d / 3     %s     空格" % [step+1,MENU[recipe][1][step]]

func _process(delta: float) -> void:
	if recipe == "":
		return
	tick += delta
	cursor = pingpong(tick * (0.62 + 0.085 * step),1.0)
	lane.queue_redraw()

func _paint() -> void:
	var steam := int(tick * 16)
	for i in 6:
		var n := (i*5+steam)%18
		lane.draw_rect(Rect2(238+30*i+roundf(sin(n*0.65))*5,75-n*4,10,12),Color(1,1,0.89,0.6-0.03*n))
	for i in 3:
		var x := 245+60*i
		var f := 6*sin(tick*14+i)
		lane.draw_rect(Rect2(x,152+f,36,27-f),Color("f15a36"))
		lane.draw_rect(Rect2(x+9,161+f,18,18-f),Color("ffdd6b"))
	for p in [[197,92,262,23,"36243b"],[211,107,231,28,"243448"],[226,134,197,17,"162638"],[213,99,229,8,"9bbed3"],[451,84,103,21,"44233b"],[458,86,92,9,"e0934f"]]:
		lane.draw_rect(Rect2(p[0],p[1],p[2],p[3]),Color(p[4]))
	var ingredients: Array = MENU[recipe][0].keys()
	for i in 3:
		var y := 31-absf(roundf(22*sin(tick*4+i)))
		var item: String = ingredients[i%ingredients.size()]
		if i == 1 and step == 2:
			item = recipe
		lane.draw_texture_rect(Art.icon(item),Rect2(217+72*i,y,80,80),false)
	lane.draw_rect(Rect2(0,202,650,50),Color(UI.INK))
	lane.draw_rect(Rect2(6,208,638,38),Color("c16540"))
	lane.draw_rect(Rect2(6+638*(targets[step]-0.13),208,638*0.26,38),Color("47c395"))
	lane.draw_rect(Rect2(638*cursor,195,12,64),Color("fff2c5"))

func hit() -> void:
	if absf(cursor - targets[step])>0.13:
		Settings.fx("ui",0.72)
		result.text = "没赶上。等指针回到绿格再按，食材还在。"
		return
	Settings.fx("ui",1.1+step*0.16)
	step += 1
	if step < 3:
		tick = 0
		cursor = 0
		result.text = "下一步　" + MENU[recipe][1][step]
		_caption()
		return
	# 三次命中才结算，退出和失误都不会吞掉食材。
	if enough(recipe):
		for id in MENU[recipe][0]:
			var needed: int = MENU[recipe][0][id]
			var take := mini(needed,life.stores.bag.get(id,0))
			Goods.change(life.stores.bag,id,-take)
			if take < needed:
				Goods.change(life.stores.Fridge,id,take-needed)
		Goods.change(life.stores.bag,recipe,1)
		life.activity.emit("下厨")
		life.say(Goods.LIST[recipe][0]+"做好了。按 I 打开背包就能吃。",3.0)
	leave()

func leave() -> void:
	hide()
	set_process(false)
	stove.frame = 0
	get_tree().paused = false
	queue_free()
