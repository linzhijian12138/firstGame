extends Node2D
const UI = preload("res://ui.gd")
const Cast = preload("res://story/people.gd")
const PRODUCTS := [["普通五号",1],["南孚五号",3],["南孚七号",3],["充电电池",15],["鲜牛奶",4,"milk"],["红苹果",2,"apple"]]
const COLORS := ["7cd6ab","feb429","d6904b","b8abf2","b9ecf4","f65e51"]
var hub
var message:Label
var balance:Label
var tally: Array[Label]=[]
var clerk

func setup(owner_node:Node) -> void:
	hub=owner_node
	var page:=UI.panel(self,Rect2(401,43,674,561),"153b44")
	UI.label(page,Rect2(34,24,342,55),"松风便利店    /    24h",27,UI.GOLD)
	balance=UI.label(page,Rect2(469,25,173,51),"",22,UI.MINT,true)
	for i in PRODUCTS.size():
		var x:=30+i%2*310
		var y:=94+floori(i/2.0)*95
		var key_btn:=UI.button(page,Rect2(x,y,299,87),"",buy.bind(i))
		if i<4:
			draw_cell(key_btn,i)
		else:
			preload("res://kitchen_art.gd").show_icon(key_btn,PRODUCTS[i][2],5,11,56)
		UI.label(key_btn,Rect2(70,10,200,32),"%d   %s" % [i+1,PRODUCTS[i][0]],20)
		tally.append(UI.label(key_btn,Rect2(70,44,207,29),"",17,UI.MINT))
	message=UI.label(page,Rect2(35,385,613,55),"点货架或按 1 到 6 选货。电池按节卖。",18,UI.PAPER,true)
	UI.button(page,Rect2(36,464,338,57),"帮忙理货    + ¥6",work)
	UI.button(page,Rect2(394,464,242,57),"出门     Esc",hub.close,true)
	clerk=Cast.new()
	clerk.who=8
	clerk.mirror=true
	clerk.position=Vector2(242,399)
	clerk.scale=Vector2(7,7)
	add_child(clerk)
	var sign:=UI.panel(self,Rect2(81,376,311,86),"984837")
	UI.label(sign,Rect2(0,0,311,86),"收 银 台",30,UI.GOLD,true)
	refresh()

func draw_cell(btn:Button,i:int) -> void:
	var w:=16 if i==2 else 21
	var h:=39 if i==2 else 52
	UI.fill(btn,Rect2(26,10,w-9,7),"d9ceaf")
	UI.fill(btn,Rect2(21,15,w,h),"222032")
	UI.fill(btn,Rect2(21,15,w,16),COLORS[i])
	UI.fill(btn,Rect2(21,15+h-6,w,5),COLORS[i])
	UI.fill(btn,Rect2(24,16,3,h-4),"ffffff6a")
	UI.label(btn,Rect2(20,25,w,28),"+",14,UI.PAPER,true)

func refresh() -> void:
	balance.text="钱包    ¥ %d" % hub.cash
	for i in PRODUCTS.size():
		var n:int=hub.cells[i] if i<4 else hub.life.stores.bag.get(PRODUCTS[i][2],0)
		tally[i].text="¥ %d      持有 %d" % [PRODUCTS[i][1],n]

func buy(i:int) -> void:
	var item:Array=PRODUCTS[i]
	if hub.cash<item[1]:
		message.text="差点儿钱？帮我把那箱货摆了，给你六块。"
		return
	if i<4:
		if hub.cells[i]>=9999: return
		hub.cells[i]+=1
	else:
		if hub.life.stores.bag.get(item[2],0)>=9999: return
		hub.life.Goods.change(hub.life.stores.bag,item[2],1)
	hub.cash-=item[1]
	message.text="买了%s  ×1" % item[0]
	if i==1 and hub.cells[1]>=2 and hub.asked: message.text="两节南孚五号，齐了。去井东边找唱歌的大爷。"
	refresh()
	hub.q.progress_changed.emit()
	Settings.fx("item")

func work() -> void:
	if hub.cash>=6:
		message.text="你这钱够买两节了。缺钱再来找我。"
		return
	hub.cash+=6
	hub.life.needs.adjust(-3,-4,-1)
	hub.life.clock.total+=15
	hub.life.clock.advanced.emit(15.0,false)
	hub.life.clock.refresh()
	message.text="理了 15 分钟货。老板给了六块。"
	hub.q.progress_changed.emit()
	refresh()

func key(code:int) -> void:
	if code>=KEY_1 and code<=KEY_6: buy(code-KEY_1)

func _process(delta:float) -> void:
	if clerk:
		clerk.step+=delta*3
		clerk.queue_redraw()

func brick(x:int,y:int,w:int,h:int,c:String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(c))

func _draw() -> void:
	brick(0,0,1152,648,"302238")
	for i in 16:
		for j in 4:
			brick(i*78-j*12,410+j*63,74,60,"ad6256" if (i+j)%2 else "cd8461")
	for x in [41,198,355,512,669,826,983]:
		brick(x,44,148,337,"6c3941")
		brick(x+6,51,136,320,"41616e")
		brick(x+6,57,135,9,"b6f1de")
		for row in 4:
			var y:=88+row*74
			for i in 6:
				var a:int=x+13+i*20
				brick(a+3,y,9,9,"fff2cb")
				brick(a,y+9,15,39,COLORS[(row+i*2)%6])
				brick(a,y+16,15,15,"ffffcf")
			brick(x+5,y+52,138,10,"f5be83")
	brick(64,372,329,96,"713f38")
	brick(64,362,329,13,"ffca7c")
