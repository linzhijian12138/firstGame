extends CanvasLayer
# 只把已成交的结果写入存档。打开界面、预览、打到一半都不会发配件。
const UI = preload("res://ui.gd")
const Cast = preload("res://arcade/cast.gd")
const Point = preload("res://use_point.tscn")
const Phone = preload("res://errands/phone.gd")
const Shop = preload("res://errands/shop.gd")
const Cabinet = preload("res://arcade/cabinet.gd")
const PORTRAITS := [preload("res://assets/town/long.png"),preload("res://assets/town/uncle.jpg"),preload("res://assets/town/masi.jpg")]
const SIGNS := preload("res://assets/town/stops.png")
const SPOTS := {"cpu":[4,Vector2(240,-282)],"psu":[5,Vector2(1480,1000)],"gpu":[6,Vector2(-760,290)]}
const SEARCH := {"Computer":"桌上有个空主板盒。保修贴呢？床底下倒是露了个角。","ShoesA":"两双一模一样的拖鞋。两双都是左脚。","Fridge":"半瓶没气的可乐。","WardrobeC":"好家伙，吊牌一件都没剪。","Sofa":"坐垫缝里有一块钱，黏着口香糖。","Cartons":"全是气泡膜。啪。","BedA":"床底下一块主板，防静电袋都没拆。"}
@onready var q = $"../CaseQuest"
@onready var hero = $"../Player"
@onready var house = $"../House"
@onready var life = $"../Life"
@onready var talk = $"../Player/TalkRange"
var places := {}
var faces := {}
var displays := []
var cash := 18
var cells := [0,0,0,0]
var asked := false
var history := []
var cpu_photo := -1
var box_seen := false
var screen := ""
var panel: Control
var lines := []
var next: Callable
var current := 0
var hint: Label
var near := ""
var t := 0.0
var phone
var shop
var cabinet
var mic_delay := -1.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var world = $"../Map"
	for id in ["cpu","psu","gpu","shop"]:
		var spot = Point.instantiate()
		var market:bool = id=="shop"
		spot.scale=Vector2.ONE/world.scale
		spot.name = "Stop_" + id
		spot.action = "进店" if market else "交谈"
		spot.position = world.to_local(Vector2(1220,740) if market else SPOTS[id][1])
		spot.hint_offset = Vector2(0,-211 if market else -165)
		spot.activated.connect(visit.bind(id))
		world.add_child(spot)
		places[id]=spot
		if market:
			display(spot.global_position + Vector2(-24,-25),0,248)
			spot.get_node("Hint").position=Vector2(0,-285)
			spot.front_only=true
			var wall:=StaticBody2D.new()
			var shape:=CollisionShape2D.new()
			var block:=RectangleShape2D.new()
			block.size=Vector2(158,55)
			shape.shape=block
			wall.position=Vector2(0,-62)
			wall.add_child(shape)
			spot.add_child(wall)
			continue
		if id=="gpu": display(spot.global_position+Vector2(-93,-19),2,131)
		if id=="psu": display(spot.global_position+Vector2(96,-18),1,109)
		var art:=Cast.new()
		art.who=SPOTS[id][0]
		art.scale=Vector2(4,4)
		spot.add_child(art)
		faces[id]=art
		var tag:=UI.label(spot,Rect2(-66,-135,132,28),Cast.NAMES[art.who],19,"fff1af",true)
		tag.add_theme_color_override("font_outline_color",Color("24182d"))
		tag.add_theme_constant_override("outline_size",7)
		tag.z_index=3
	panel=Control.new()
	UI.attach(panel,self,Rect2(0,0,1152,648))
	hint=UI.label(life.hud,Rect2(391,486,370,42),"",19,UI.GOLD,true)
	hint.add_theme_color_override("font_outline_color",Color("211934"))
	hint.add_theme_constant_override("outline_size",8)
	hint.hide()

func display(pt:Vector2,slot:int,height:float) -> void:
	var art:=Sprite2D.new()
	art.texture=SIGNS
	art.hframes=3
	art.frame=slot
	art.offset.y=-362
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://errands/signs.gdshader")
	ink.set_shader_parameter("pixels",floorf(height/3.0))
	art.material=ink
	var world=$"../Map"
	art.position=world.to_local(pt)
	art.scale=Vector2.ONE*(height/724.0)/world.scale
	world.add_child(art)
	displays.append(art)

func snapshot() -> Dictionary:
	return {"cash":cash,"cells":cells.duplicate(),"asked":asked,"photos":history.duplicate(),"cpu_photo":cpu_photo,"box":box_seen}

func valid(data:Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("asked") is bool or not data.get("box") is bool: return false
	if not data.get("cells") is Array or data.cells.size()!=4 or not data.get("photos") is Array: return false
	if data.photos.size()>120: return false
	for n in data.cells+[data.get("cash")]+data.photos:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n!=int(n) or n<0 or n>9999: return false
	for n in data.photos:
		if n>=24: return false
	var receipt = data.get("cpu_photo", -1)
	if typeof(receipt) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(receipt) or receipt != int(receipt):
		return false
	if receipt != -1:
		if receipt < 0 or receipt >= data.photos.size(): return false
		if not Phone.likes(int(data.photos[int(receipt)])): return false
	return true

func restore(data:Dictionary) -> void:
	cash=int(data.get("cash",18))
	cells=data.get("cells",[0,0,0,0]).map(func(n):return int(n))
	history=data.get("photos",[]).map(func(n):return int(n))
	# 旧存档只存照片编号。新存档标记实际交付的那条，翻旧消息不会再发奖励。
	cpu_photo=int(data.cpu_photo) if data.has("cpu_photo") else history.find_custom(Phone.likes)
	asked=data.get("asked",false)
	box_seen=data.get("box",false)
	mic_delay=-1

func record_photo(id:int) -> bool:
	history.append(id)
	if history.size()>120:
		history.pop_front()
		cpu_photo=maxi(-1,cpu_photo-1)
	if Phone.likes(id) and missing("cpu"):
		# _collect 会立刻触发存档，先记下交付位置，再播放聊天。
		cpu_photo=history.size()-1
		if q._collect("cpu"): return true
		cpu_photo=-1
	q.progress_changed.emit()
	return false

func target(id:String) -> Node2D:
	if id=="board": return house.get_node("Door")
	if id=="psu" and asked and cells[1]<2: return places.shop
	return places[id]

func missing(id:String) -> bool:
	return q.stage==q.Stage.SEARCH and not q.inventory.items.has(id)

func _process(dt:float) -> void:
	if get_tree().paused: return
	t+=dt
	for prop in displays:
		var pos:Vector2=prop.to_local(hero.global_position)
		prop.modulate.a=move_toward(prop.modulate.a,0.4 if pos.y<0 and pos.y> -495 and absf(pos.x)<220 else 1.0,dt*5)
	for id in faces:
		var who=faces[id]
		var spot=places[id]
		var offset:Vector2=hero.global_position-spot.global_position
		var phase:float=t*0.62+who.who*2.7
		# 小范围绕圈，靠近玩家后停下并按八方向转身。
		var local_dir:Vector2=offset
		who.walking=false
		if offset.length()>146:
			var reach:Vector2=SPOTS[id][1]+Vector2(cos(phase)*19,sin(phase)*13)
			local_dir=reach-spot.global_position
			spot.global_position=spot.global_position.move_toward(reach,dt*32)
			who.walking=true
		if local_dir.length()>0.02:
			who.direction=Vector2.from_angle(roundf(local_dir.angle()/(PI/4))*PI/4)
		who.step+=dt*(8 if who.walking else 3)
		who.blink=fmod(who.step,18)<0.42
		who.queue_redraw()
		who.modulate.a=move_toward(who.modulate.a,0.4 if offset.y<0 and offset.y> -51 and absf(offset.x)<36 else 1.0,dt*5)
	if mic_delay>=0 and not talk.box.visible and not talk.locked:
		mic_delay-=dt
		if mic_delay<0 and not house.room:
			say([["大爷","喂！"],["你","咋了？"],["大爷","没喊你，试麦呢。喂喂喂。"]])
	near=""
	if house.room and missing("board") and not talk.locked and not talk.box.visible:
		var best:=98.0
		for id in SEARCH:
			var site=house.room.actions.spots.get(id)
			if id=="Computer": site=house.room.power_switch
			if not site or not site.can_reach(hero.global_position): continue
			var distance:float=site.distance_to_surface(hero.global_position)
			if distance<best:
				best=distance
				near=id
	hint.visible=near!=""
	if near!="": hint.text="F  翻找"+str({"BedA":"床底","Computer":"电脑桌","Fridge":"冰箱","WardrobeC":"衣柜","ShoesA":"鞋柜","Cartons":"纸箱","Sofa":"沙发"}[near])

func search() -> void:
	if near=="" or not missing("board") or not house.room: return
	if near=="BedA":
		q._collect("board")
		say([["你",SEARCH.BedA],["你","找到了。你家床底下。"],["罐神","？"],["罐神","我什么时候放床底下了？"],["你","那你问我？"],["罐神","估计是自己滑进去的。"],["罐神","我就说我没放那。"]])
	else:
		if near=="Computer":
			box_seen=true
			q.progress_changed.emit()
		life.say(SEARCH[near],4.0)
		Settings.fx("ui")

func visit(id:String) -> void:
	if get_tree().paused: return
	if id=="shop":
		show_shop()
	elif id=="gpu":
		if missing(id):
			say([["你","捡了张显卡？我朋友的。"],["玛茜","嗯。"],["你","还我啊。"],["玛茜","打赢我。"],["你","凭啥？"],["玛茜","那不给了。"]],open_game)
		else: open_game()
	elif q.stage==q.Stage.OFFER:
		say([[Cast.NAMES[faces[id].who],"村口那人抱着个没底的纸箱转半天了。你认识？"]])
	elif id=="cpu":
		if history.is_empty():
			say([
				["你","龙师傅，路边那块 CPU 是你捡的？"],
				["龙师傅","嗯，兜里呢。"],
				["你","罐头丢的。你看多少钱能给我？"],
				["龙师傅","不要钱。你上回往群里发的那组图，还有没？"]
			],open_phone)
		else:
			open_phone()
	elif not missing("psu"):
		say([["大爷","站远点，别挡着我看词儿。"]])
	elif not asked:
		asked=true
		q.tracked="psu"
		q._update_journal()
		q.progress_changed.emit()
		say([["你","大爷，压歌本这电源哪来的？"],["大爷","捡的。"],["你","给我呗。"],["大爷","成。话筒没电了，帮我买两节电池去。"],["你","几号？"],["大爷","五号。南孚的啊。"]])
	elif cells[1]>=2:
		cells[1]-=2
		q._collect("psu")
		say([["大爷","正好两节。给，拿走吧。"],["你","您接着唱。"]],func(): mic_delay=2.4; close())
	elif cells[1]==1: say([["大爷","一节？我搁里头再塞根手指头啊？"]])
	elif cells[2]>0: say([["大爷","我让你买几号的？"],["你","五号。"],["大爷","那你看看你买的几号。"]])
	elif cells[0]+cells[3]>0: say([["大爷","南孚的啊。我特意又喊了你一句。"]])
	else: say([["大爷","井往东北走，小卖部。南孚五号，两节。"]])

func start(mode:String) -> void:
	UI.clear(panel)
	screen=mode
	talk.clear_target()
	get_tree().paused=true
	show()
	var shade:=UI.fill(panel,Rect2(0,0,1152,648),"10152caa")
	shade.mouse_filter=Control.MOUSE_FILTER_STOP

func close() -> void:
	screen=""
	hide()
	UI.clear(panel)
	get_tree().paused=false

func say(words:Array,after:=Callable()) -> void:
	lines=words
	next=after
	current=0
	_page()

func _page() -> void:
	if current>=lines.size():
		var run:=next
		next=Callable()
		if run.is_valid(): run.call()
		else: close()
		return
	start("dialog")
	var data:Array=lines[current]
	var card:=UI.panel(panel,Rect2(105,426,942,190),"153748")
	var index:=Cast.NAMES.find(data[0])
	if index>=4:
		var pic:=TextureRect.new()
		pic.texture=portrait(index)
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		UI.attach(pic,card,Rect2(23,23,144,144))
	else:
		var art:=Cast.new()
		art.who=maxi(0,index)
		art.scale=Vector2(6,6)
		art.position=Vector2(94,166)
		card.add_child(art)
	UI.label(card,Rect2(195,22,450,40),data[0],23,UI.GOLD)
	UI.label(card,Rect2(195,61,730,66),data[1],24)
	UI.label(card,Rect2(195,127,280,38),"%d / %d" % [current+1,lines.size()],16,UI.MINT)
	UI.button(card,Rect2(746,122,162,46),"继续    E",advance,true)
	Settings.fx("ui")

static func portrait(index:int) -> Texture2D:
	if index!=4: return PORTRAITS[index-4]
	var face:=AtlasTexture.new()
	face.atlas=PORTRAITS[0]
	face.region=Rect2(35,49,782,782)
	return face

func advance() -> void:
	current+=1
	_page()

func open_phone() -> void:
	start("phone")
	phone=Phone.new()
	panel.add_child(phone)
	phone.setup(self)

func show_shop() -> void:
	start("shop")
	shop=Shop.new()
	panel.add_child(shop)
	shop.setup(self)

func open_game() -> void:
	start("game")
	cabinet=Cabinet.new()
	panel.add_child(cabinet)
	cabinet.setup(self)

func finish_game(won:bool) -> void:
	if won and missing("gpu"):
		q._collect("gpu")
		say([["玛茜","刚才那个投我拆了啊。"],["你","那你怎么躺地上了？"],["玛茜","我这边拆了。"],["你","咱俩一个屏幕。"],["玛茜","……显卡拿走。"]])
	else: close()

func _input(event:InputEvent) -> void:
	if not event is InputEventKey or event.echo: return
	if screen=="":
		if event.pressed and event.keycode==KEY_F and not get_tree().paused and near!="":
			get_viewport().set_input_as_handled()
			search()
		return
	get_viewport().set_input_as_handled()
	if screen=="game":
		cabinet.key(event)
	elif event.pressed:
		if screen=="phone": phone.key(event.keycode)
		elif event.keycode==KEY_ESCAPE: close()
		elif screen=="dialog" and event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]: advance()
		elif screen=="shop": shop.key(event.keycode)
