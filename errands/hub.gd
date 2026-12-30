extends CanvasLayer
# 交谈只推进委托。实际交付时才把对应配件放进背包。
const UI = preload("res://ui.gd")
const Finale = preload("res://story/finale.gd")
const Cast = preload("res://story/people.gd")
const Point = preload("res://use_point.tscn")
const Phone = preload("res://errands/phone.gd")
const Fishing = preload("res://errands/fishing.gd")
const Scuffle = preload("res://errands/scuffle.gd")
const Shop = preload("res://errands/shop.gd")
const SIGNS := preload("res://assets/town/stops.png")
const SPOTS := {
	"cpu":[4,Vector2(240,-282)],
	"psu":[5,Vector2(1956,464)],
	"gpu":[6,Vector2(-760,290)],
	"yuzu":[Cast.YUZU,Vector2(1480,997)]
}
enum YuzuStep { UNASKED, CHASE, REPORT }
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

var t := 0.0
var phone
var shop
var chat_index:=0
var yuzu_step:=YuzuStep.UNASKED
var scuffle: Scuffle
var ending: Finale
var restore_shortcut := false
@onready var job=$"../FirstDay"

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var world = $"../Map"
	for id in SPOTS.keys()+["shop"]:
		var spot = Point.instantiate()
		var market:bool = id=="shop"
		spot.scale=Vector2.ONE/world.scale
		spot.name = "Stop_" + id
		spot.action = "进店" if market else "交谈"
		spot.position = world.to_local(Vector2(1220,740) if market else SPOTS[id][1])
		spot.hint_offset = Vector2(0,-211 if market else -193)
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

		var art = Fishing.new() if id=="psu" else Cast.new()
		art.who=SPOTS[id][0]
		art.scale=Vector2(4,4)
		spot.add_child(art)
		faces[id]=art
		var tag:=UI.label(spot,Rect2(-66,-155,132,28),Cast.NAMES[art.who],19,"fff1af",true)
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
	return {"cash":cash,"cells":cells.duplicate(),"asked":asked,"photos":history.duplicate(),"cpu_photo":cpu_photo,"box":box_seen,"yuzu":yuzu_step}

func valid(data:Variant) -> bool:
	if not data is Dictionary: return false
	if data.is_empty(): return true
	if not data.get("asked") is bool or not data.get("box") is bool: return false
	if not data.get("cells") is Array or data.cells.size()!=4 or not data.get("photos") is Array: return false
	if data.photos.size()>120: return false
	var stage = data.get("yuzu",0)
	for n in data.cells+[data.get("cash"),stage]+data.photos:
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n!=int(n) or n<0 or n>9999: return false
	if stage>YuzuStep.REPORT:return false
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
	yuzu_step=int(data.get("yuzu",0)) as YuzuStep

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
	if id=="gpu" and yuzu_step==YuzuStep.CHASE: return places.yuzu
	if id=="board": return job.places.door
	if id=="psu" and asked and cells[1]<2: return places.shop
	return places[id]

func missing(id:String) -> bool:
	return q.stage==q.Stage.SEARCH and not q.inventory.items.has(id)

func _process(dt:float) -> void:
	if get_tree().paused: return
	if pending_chapter and screen=="" and not Travel.busy:
		chapter(2)
		return
	t+=dt
	for prop in displays:
		var pos:Vector2=prop.to_local(hero.global_position)
		prop.modulate.a=move_toward(prop.modulate.a,0.4 if pos.y<0 and pos.y> -495 and absf(pos.x)<220 else 1.0,dt*5)
	for id in faces:
		var who=faces[id]
		var spot=places[id]
		var offset:Vector2=hero.global_position-spot.global_position
		var prompt=spot.get_node("Hint")
		if prompt.visible:
			# 近景时头顶可能钻进时钟下方，把交谈键让到名字旁边。
			var screen_pos=spot.get_global_transform_with_canvas().origin
			var zoom=get_viewport().get_camera_2d().zoom.x
			prompt.position=Vector2(126,-112) if screen_pos.y-193*zoom<137 else spot.hint_offset
		var phase:float=t*0.62+who.who*2.7
		# 小范围绕圈，靠近玩家后停下并按八方向转身。
		var local_dir:Vector2=offset
		who.walking=false
		if id=="psu":
			who.powered="psu" in q.inventory.items or q.stage==q.Stage.DONE
			local_dir=Vector2.LEFT
		elif offset.length()>146:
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

func visit(id:String) -> void:
	if get_tree().paused: return
	if id=="shop":
		show_shop()
	elif q.stage==q.Stage.OFFER:
		var greeting={"cpu":"昨天撤的啥","gpu":"哎，你不是今天报到吗？","psu":"哎，小伙子，抬下脚。踩着线了。","yuzu":"你昨晚几点睡的？我四点醒了还看你在线。"}
		say([[Cast.NAMES[faces[id].who],greeting[id]]])
	elif id=="gpu":
		_visit_masi()
	elif id=="yuzu":
		_visit_yuzu()
	elif id=="cpu":
		if history.is_empty():
			say([
				["罐头","哎，你捡了块 U？"],
				["龙师傅","嗯"],
				["罐头","我工位上丢的。还我呗？"],
				["龙师傅","昨晚群里撤的图，挑张好的私发我"]
			],open_phone)
		else:
			open_phone()
	else:
		_visit_wu()

func _visit_wu():
	if not missing("psu"):
		say([["罐头","吴叔，几条了？"],["大老吴","嘘。"],["罐头","还没开张啊。"],["大老吴","啧。"]])
	elif not asked:
		asked=true
		_track("psu")
		say([
			["大老吴","哎哎，别踩我线。"],
			["罐头","吴叔，您凳子底下那电源哪儿来的？"],
			["大老吴","就在这草里捡的。你的啊？"],
			["罐头","嗯，我找半天了。"],
			["大老吴","那正好。你帮我跑趟便利店呗，我这收音机没电了。"],
			["罐头","几号的？"],
			["大老吴","南孚五号，来两节。回来你把电源拿走。"]
		])
	elif cells[1]>=2:
		cells[1]-=2
		Settings.fx("item",1.18)
		q._collect("psu")
		say([["大老吴","行，响了。电源你拿走吧。"],["罐头","哎，漂动了！"],["大老吴","你先把脚抬起来。"]])
	elif cells[1]==1: say([["大老吴","就一节啊？你看，这边还空着呢。"]])
	elif cells[2]>0: say([["大老吴","我让你买几号的？"],["罐头","五号。"],["大老吴","那你看看你买的几号。"]])
	elif cells[0]+cells[3]>0: say([["大老吴","南孚的。你走出去老远我还喊了一嗓子呢。"]])
	else: say([["大老吴","就井那头的便利店。南孚五号啊，两节。"]])

func _track(id:String):
	q.tracked=id
	q._update_journal()
	q.progress_changed.emit()

func _visit_masi():
	if not missing("gpu"):
		if q.stage==q.Stage.SEARCH:
			say([["玛茜","他往这边来了没？"],["罐头","你自己回头看一眼呗。"],["玛茜","你帮我看一眼。"]])
		else:
			say([["罐头","晚上还打不？"],["玛茜","柚子在吗？"],["罐头","在啊。"],["玛茜","那他下了你喊我。"]])
		return
	match yuzu_step:
		YuzuStep.UNASKED:
			say([
				["罐头","你早上捡那张显卡，背面是不是贴了个 07？"],
				["玛茜","嗯。你咋知道？"],
				["罐头","我工位上丢的啊。给我呗。"],
				["玛茜","行啊。你先帮我把柚子揍一顿。"],
				["罐头","他又咋了？"],
				["玛茜","没咋啊，我就想揍他。"],
				["罐头","那你去啊。"],
				["玛茜","我打不过啊。"],
				["罐头","……他人呢？"],
				["玛茜","刚去便利店买水了。你往南边路口瞅一眼。"]
			],_accept_chase)
		YuzuStep.CHASE:
			say([["玛茜","便利店南边那个路口，没找着啊？"],["罐头","要不你跟我一块儿去？"],["玛茜","我在这儿给你看着显卡。"]])
		YuzuStep.REPORT:
			say([
				["玛茜","打了没？"],
				["罐头","打了。他让你在这儿等他。"],
				["玛茜","……给，显卡。"],
				["玛茜","哎，罐头。"],
				["罐头","干嘛？"],
				["玛茜","你先别走啊。"]
			],_give_gpu)

func _accept_chase():
	yuzu_step=YuzuStep.CHASE
	_track("gpu")
	close()

func _visit_yuzu():
	if not missing("gpu") or yuzu_step==YuzuStep.REPORT:
		say([["柚子","你还想干嘛？"],["罐头","刚才那瓶水……"],["柚子","滚。"]])
	elif yuzu_step==YuzuStep.UNASKED:
		say([["柚子","哎，罐头，帮我拧一下。"],["罐头","这不一拧就开了吗？"],["柚子","废话，我都拧半天了。"]])
	else:
		say([
			["柚子","喝水不？我多买了一瓶。"],
			["罐头","玛茜让我来揍你一顿。"],
			["柚子","他让你揍你就揍啊？"],
			["罐头","我不揍你，他不把显卡给我。"],
			["柚子","那你他妈揍他啊！"]
		],_start_chase)

func _start_chase():
	start("scuffle")
	panel.get_child(0).color=Color("10152c22")
	scuffle=Scuffle.new()
	UI.attach(scuffle,panel,Rect2(0,0,1152,648))
	scuffle.setup(self)

func finish_chase(won:bool):
	if screen!="scuffle":return
	if not won:
		close()
		return
	# 收尾动作播完后先存档，跳过对白或退出游戏也不用重打。
	yuzu_step=YuzuStep.REPORT
	_track("gpu")
	q.journal.hide()
	say([
		["柚子","我都躺下了，你他妈还吐痰？"],
		["罐头","你一拳抡我嘴上，我吐一口咋了？" if scuffle.counter_hit else "又没吐你身上。"],
		["柚子","玛茜还在营地是吧？"],
		["罐头","嗯。"],
		["柚子","你让他别走。"]
	])

func _give_gpu():
	if yuzu_step==YuzuStep.REPORT and missing("gpu"):
		yuzu_step=YuzuStep.UNASKED
		q._collect("gpu")
	close()

func start(mode:String) -> void:
	UI.clear(panel)
	screen=mode
	talk.clear_target()
	get_tree().paused=true
	show()
	var shade:=UI.fill(panel,Rect2(0,0,1152,648),"10152caa")
	shade.mouse_filter=Control.MOUSE_FILTER_STOP

func close() -> void:
	if restore_shortcut:
		$"../SaveGame/Menu/Shortcut".show()
		restore_shortcut=false
	ending=null
	scuffle=null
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
	# 打完后的对白放在画面上边，只翻对话框，柚子继续躺在街上。
	var stage: Control
	if scuffle and scuffle.finished:
		screen="dialog"
		stage=scuffle.replies
		UI.clear(stage)
	else:
		start("dialog")
	var data:Array=lines[current]
	var card=_card(data[0],stage)
	var words=UI.label(card,Rect2(195,58,719,72),data[1],22)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	UI.label(card,Rect2(195,127,280,38),"%d / %d" % [current+1,lines.size()],16,UI.MINT)
	UI.button(card,Rect2(746,122,162,46),"继续    E",advance,true)
	Settings.fx("ui")

func _card(speaker:String,stage:Control=null) -> Control:
	var card:=UI.panel(stage if stage else panel,Rect2(105,16 if stage else 426,942,190),"153748")
	var index=Cast.NAMES.find(speaker)
	var pic:=TextureRect.new()
	if index>=0:
		pic.texture=portrait(index)
	elif speaker=="主管":
		pic.texture=preload("res://assets/town/studio.png")
	else:
		pic.texture=preload("res://inventory.gd").icon("gpu" if speaker=="资产标签" else "board")
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	UI.attach(pic,card,Rect2(23,23,144,144))
	if index==Cast.YUZU:pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UI.label(card,Rect2(195,22,450,40),speaker,23,UI.GOLD)
	return card

# 点亮后直接接主管的消息。在已通关的工位上仍能重看。
func epilogue():
	restore_shortcut=$"../SaveGame/Menu/Shortcut".visible
	$"../SaveGame/Menu/Shortcut".hide()
	say(job.LAST_CHAT,_last_line)

func _last_line():
	start("ending")
	var card=_card("罐头")
	ending=Finale.new()
	UI.attach(ending,panel,Rect2(0,0,1152,648))
	ending.begin(card)

static func portrait(index:int) -> Texture2D:
	return Cast.face(index)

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


var pending_chapter:=false
func queue_chapter():
	pending_chapter=true
func chapter(n:int):
	# 过场必须等医生、商店或相册自行关闭，不能在任务最后一句抢走按键。
	pending_chapter=false
	start("chapter")
	var b=UI.panel(panel,Rect2(213,159,726,330),"19374b")
	UI.label(b,Rect2(25,19,676,50),"罐头历险记　 /　 "+("第一章" if n==1 else "第二章"),19,UI.MINT,true)
	UI.label(b,Rect2(30,69,666,76),"良心企业" if n==1 else "点　亮",43,UI.GOLD,true)
	var tip="先去锦鲤池找那台白机箱。\nB 查线索　·　按住 M 看地图　·　E 互动" if n==1 else "八件都在包里了。回公司，去 07 号工位按 E。\n先把机箱的玻璃侧板卸下来。"
	UI.label(b,Rect2(22,152,682,76),tip,20,UI.PAPER,true)
	UI.button(b,Rect2(245,246,236,55),"继续     E",close,true)

func open_messages():
	chat_index=0
	chat()

func chat():
	start("messages")
	var group=chat_index>=3
	var card=UI.panel(panel,Rect2(267,54,618,538),"152e41")
	UI.label(card,Rect2(28,21,562,45),"昨晚  21:17　 /　 高手街霸交流群 (219)" if group else "昨晚  21:14　 /　 流影传媒 · 人事",21,UI.GOLD)
	UI.fill(card,Rect2(25,75,568,3),"365763")
	for i in range(3 if group else 0,chat_index+1):
		var msg=job.STAFF[i]
		var y=98+i%3*110
		var me=msg[0]=="罐头"
		var pic=TextureRect.new()
		pic.texture=Cast.face(7 if i in [0,2] else (0 if me else 2 if i==4 else 3))
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		UI.attach(pic,card,Rect2(511 if me else 26,y+4,76,76))
		UI.label(card,Rect2(116,y,386,26),msg[0],15,UI.MINT).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT if me else HORIZONTAL_ALIGNMENT_LEFT
		var w=mini(396,msg[1].length()*19+30)
		var bubble=UI.fill(card,Rect2(501-w if me else 116,y+32,w,52),"9ae6b9" if me else "ffe7ba")
		UI.label(bubble,Rect2(8,0,w-16,52),msg[1],18,"272439",true)
	UI.button(card,Rect2(27,452,140,55),"跳过  Esc",job.intro_done)
	UI.button(card,Rect2(349,452,237,55),["回复","等回复","转发到群里","看回复","看回复","第二天 · 早上"][chat_index]+"    E",next_message,true)
	Settings.fx("ui",1.06)
func next_message():
	chat_index+=1
	if chat_index==6:job.intro_done()
	else:chat()

func badge():
	start("badge")
	var b=UI.panel(panel,Rect2(323,115,506,418),"294359")
	UI.label(b,Rect2(20,20,466,52),"流影传媒　 /　 入职登记",24,UI.GOLD,true)
	var art=Cast.new()
	art.position=Vector2(125,241)
	art.scale=Vector2(4,4)
	b.add_child(art)
	UI.label(b,Rect2(214,87,250,170),"罐头\n后期制作 · 剪辑师\n工位  07　靠窗",21)
	UI.label(b,Rect2(21,254,464,44),"打卡时间　"+life.clock.date_text(),18,UI.MINT,true)
	UI.button(b,Rect2(117,324,272,58),"确认领牌　 E",job.signed,true)

func evidence():
	start("evidence")
	var b=UI.panel(panel,Rect2(152,129,848,384),"17374b")
	UI.label(b,Rect2(28,22,791,54),"器材区　/　翻找返修件",25,UI.GOLD,true)
	UI.label(b,Rect2(22,82,805,60),"07 号工位。单子上说，箱号得把这俩数倒过来。",20,UI.PAPER,true)
	for i in 3:
		var text=["07","70","17"][i]+"  号箱"
		var key=UI.button(b,Rect2(37+i*263,164,245,102)," %d    %s"%[i+1,text],answer.bind(i))
		key.add_theme_font_size_override("font_size",20)
	UI.label(b,Rect2(15,298,818,40),"点击选择或按 1 / 2 / 3   ·   Esc 返回",18,UI.MINT,true)

func answer(i:int):
	if screen!="evidence" or not missing("board"):return
	if i!=1:
		say([["罐头","又是一箱转接头。"]],evidence)
		return
	q._collect("board")
	say([["罐头","找着了。谁把俩鼠标压上头了？"]])

func _input(event:InputEvent):
	if screen=="ending":
		# 连按 E 翻消息时别直接跳过片尾。Esc 随时可以收起。
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo and (event.keycode==KEY_ESCAPE or (ending.ready_to_leave() and event.keycode in [KEY_E,KEY_ENTER,KEY_SPACE])):
				close()
		elif event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
			if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and ending.ready_to_leave():
				close()
		return
	if screen=="" or not event is InputEventKey:return
	get_viewport().set_input_as_handled()
	if event.echo or not event.pressed:return
	var key=event.keycode
	var ok=key in [KEY_ENTER,KEY_SPACE,KEY_E]
	if screen=="scuffle":
		if key==KEY_ESCAPE:scuffle.leave()
		elif ok:scuffle.punch()
	elif screen=="phone":phone.key(key)
	elif screen=="messages":
		if ok:next_message()
		elif key==KEY_ESCAPE:job.intro_done()
	elif screen=="chapter" and ok:close()
	elif screen=="badge" and ok:job.signed()
	elif screen=="evidence" and key in [KEY_1,KEY_2,KEY_3]:answer(key-KEY_1)
	elif key==KEY_ESCAPE:close()
	elif screen=="dialog" and ok:advance()
	elif screen=="shop":shop.key(key)
