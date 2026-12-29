extends RefCounted
const Tech=preload("res://arcade/techniques.gd")
const DUMMIES:=["站立","全防","首击后防","连续跳","轻拳抢招","手动 2P","电脑"]
const STOCK:=["自动补满","实战消耗","残血满气","对手力竭"]
const PLACE:=["中央","右版边","左版边","远距"]
const BAND:=["30435a","e9aa54","ff666a","63a5ef","b077ee","67dfba"]
# 每条示范都通过真实按键出招，只有实战命中判定会推进路线。
# 方向是相对于人物面向的数字键盘记法。
const INPUT:={
	0:[5,0,"J"],1:[5,1,"K"],2:[5,2,"L"],3:[5,3,"U"],4:[5,4,"I"],5:[5,5,"O"],
	8:[5,8,"R"],11:[5,11,"Y"],12:[2,0,"↓J"],13:[2,1,"↓K"],14:[2,2,"↓L"],
	15:[2,3,"↓U"],16:[2,4,"↓I"],27:[6,2,"前L"],28:[4,2,"后L"],29:[6,4,"前I"],
	32:[6,8,"前R"],34:[2,8,"↓R"],35:[4,8,"后R"],44:[5,8,"R"],45:[5,3,"U"],
	46:[2,9,"↓空格"],47:[4,9,"后空格"],48:[6,9,"前空格"],50:[3,9,"↘空格"]
}
const BASICS:=[
	["轻拳确认",[0,1,2]],["腿法起手",[3,4,5]],["下盘牵制",[15,13,2]],["低姿反击",[12,16,5]],
	["蹲拳上挑",[12,13,14]],["突进续压",[1,11,1,2]],["起身抢招",[0,13,5]],["换个起手",[3,1,14]]
]
const ROUTES:=[
	["门诊三连",[0,1,8,44]],["扫地出门",[3,4,8,45]],["低位上挑",[15,13,34]],
	["重拳放波",[1,2,32]],["转椅连击",[12,13,2,35]],["拔牙套餐",[0,1,2,8,44]],
	["侧身抢号",[27,8,45]],["跨步追击",[29,34]],["对空追击",[28,34]],
	["转椅收尾",[4,35,47]],["蹲腿绿冲",[16,11,1,2,8,44]],
	["飞速复诊",[0,1,11,0,13,34]],["一格处方",[3,4,8,46]],["拔牙接转椅",[1,2,8,47]],
	["上挑接三格",[13,2,8,44,48]],["绿冲大连段",[4,11,1,2,8,44,48]],
	["低位三格",[15,16,48]],["版边强攻",[0,1,2,35,48]],["下班打卡",[1,2,50]],
	["最后一单",[16,11,1,2,8,50]]
]
var fight
var routes: Array
var slot:=0
var location:=0
var manual:=false
var show_demo:=false
var delay:=0
var progress:=0
var learned:Dictionary={}
var tape:=[[],[]]
var demo_time:=0
var successful:=false
var result:=""
var practice_stock:=0
var practice_dummy:=0

func setup(duel) -> void:
	fight=duel
	routes=BASICS.duplicate(true)
	if fight.people[0].id==2: routes.append_array(ROUTES)
	reset()

func reset() -> void:
	show_demo=false
	fight.stock=practice_stock
	fight.dummy=practice_dummy
	fight.practice(location)
	progress=0
	successful=false
	result=""
	tape=[[],[]]

func demo() -> void:
	reset()
	fight.dummy=2
	fight.stock=2 if 50 in routes[slot][1] else 0
	fight.practice(1 if routes[slot][0]=="版边强攻" else 0)
	show_demo=true
	delay=16
	demo_time=0
	manual=false

func change(n:int) -> void:
	slot=posmod(slot+n,routes.size())
	practice_stock=2 if 50 in routes[slot][1] else 0
	location=1 if routes[slot][0]=="版边强攻" else 0
	reset()

func key(code:int) -> bool:
	match code:
		KEY_Q: reset()
		KEY_TAB: practice_dummy=(practice_dummy+1)%DUMMIES.size(); reset()
		KEY_X: practice_stock=(practice_stock+1)%STOCK.size(); reset()
		KEY_Z: location=(location+1)%PLACE.size(); reset()
		KEY_B: fight.boxes=not fight.boxes
		KEY_C: change(1)
		KEY_E: change(-1)
		KEY_V:
			if show_demo: reset()
			else: demo()
		KEY_N: manual=not manual
		KEY_M:
			manual=true
			step()
		_: return false
	return true

func _press(id:int) -> void:
	var spec:Array=INPUT[id]
	var face:int=fight.people[0].face
	var buttons:Array=[]
	if spec[0] in [2,3]: buttons.append(3)
	if spec[0] in [6,3]: buttons.append(1 if face==1 else 0)
	if spec[0]==4: buttons.append(0 if face==1 else 1)
	buttons.append(spec[1]+4)
	for k in buttons: fight.key(fight.KEYS[0][k],true)
	buttons.reverse()
	for k in buttons: fight.key(fight.KEYS[0][k],false)

func _play() -> void:
	demo_time+=1
	if demo_time>330:
		show_demo=false
		result="按 Q 复位"
		return
	if delay>0:
		delay-=1
		return
	var f:Dictionary=fight.people[0]
	if fight.freeze or f.queue>=0: return
	var chain:Array=routes[slot][1]
	if progress>=chain.size(): return
	if progress and f.move==35 and f.age<24: return
	if f.move>=0 and not f.connected: return
	if f.dash>10: return
	_press(chain[progress])

func caption() -> String:
	var parts:=PackedStringArray()
	for id in routes[slot][1]: parts.append(INPUT[id][2])
	return "  ›  ".join(parts)

func _band(f:Dictionary) -> int:
	if f.stun or f.block: return 4
	if f.parry or f.dash: return 5
	if f.move<0: return 3 if f.lag else 0
	var data:Array=Tech.DATA[f.move]
	if f.age<=data[1]: return 1
	return 2 if f.age<=data[1]+data[2] else 3

func step() -> void:
	if show_demo: _play()
	var before:int=fight.tick
	fight.step()
	if fight.tick!=before:
		for i in 2:
			tape[i].append(_band(fight.people[i]))
			if tape[i].size()>60: tape[i].pop_front()
	var route:Array=routes[slot][1]
	progress=0
	for id in fight.trace:
		if id!=route[progress]: break
		progress+=1
		if progress==route.size(): break
	if progress==route.size() and not successful:
		successful=true
		if show_demo:
			result="示范完成   Q 试一遍"
			show_demo=false
		else:
			result="连招达成！"
			learned[slot]=true
	elif not fight.people[0].combo and not fight.freeze and not show_demo:
		if not successful: progress=0

func hud(c:Node2D) -> void:
	var i:int=fight.last_move
	var title:="按键记录"
	if i>=0:
		var a:Array=Tech.DATA[i]
		var word:String=a[7] if i!=8 else fight.SPECIAL[fight.people[0].id]
		title="%s    起 %d   持 %d   收 %d" % [word,a[1],a[2],a[3]]
	c.box(26,174,408,99,"0d193ae6")
	c.box(27,175,5,97,"76ecce")
	c.cap(title,33,199,398,17,"ffdb85")
	c.cap("%s  %+dF    伤害 %d    连段 %d    最佳 %d" % [fight.last_result,fight.advantage,fight.last_damage,fight.total,fight.best],32,226,401,15)
	for row in 2:
		for k in tape[row].size():
			c.box(418-(tape[row].size()-k)*6,239+row*13,5,10,BAND[tape[row][k]])
	c.box(459,174,666,99,"101833e6")
	c.box(1120,175,4,97,"fcc271")
	var text:String="按 V 示范" if result.is_empty() else result
	if show_demo: text="示范中"
	c.cap("%02d / %02d     %s     ·     %s" % [slot+1,routes.size(),routes[slot][0],text],468,199,645,18,"91ffcf" if successful else "ffdc89")
	c.cap(caption(),466,231,650,21)
	var n:int=routes[slot][1].size()
	for j in n: c.box(792-n*22+44*j,248,39,7,"79f6bd" if progress>j else "485274")
	c.cap("定格" if manual else "训练",517,86,118,30,"ffdc81")
	c.box(46,537,1060,25,"100f26db")
	c.cap("输入   "+"   ".join(fight.sequence),48,556,463,16,"a6e6ff")
	c.cap("%s   ·   %s   ·   %s   ·   已完成 %d" % [DUMMIES[fight.dummy],STOCK[fight.stock],PLACE[location],learned.size()],499,556,609,16,"92f4cc")
	c.cap("Q 复位   Tab 假人   Z 站位   X 资源   E / C 连招   V 示范   B 判定框   N 定格   M 逐帧   H 出招表",0,627,1152,18,"ffebca")
