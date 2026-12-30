extends Control
# 机箱近景、检修、接线与 POST 共用同一个 build。操作只改状态，故障由自检读回。
const UI=preload("res://ui.gd")
const Inv=preload("res://inventory.gd")
const Wire=preload("res://story/wires.gd")
const BUILD=preload("res://computer_build.gd")
const FAULTS={
	"PWR":["没反应","电源风扇没动。\n检查后部开关、主板供电和前面板开关线。","wire"],
	"CPU":["CPU　红灯","风扇在转，处理器没过自检。\n看看金三角、压杆和 CPU 供电。","cpu"],
	"DRAM":["DRAM　黄灯","内存训练超时。\n这套板子的双条配置要求 A2 / B2，两边都要扣紧。","ram"],
	"VGA":["VGA　白灯","独立显卡供电异常。\n检查显卡的 6+2 针线。","wire"],
	"VIDEO":["显示器　无信号","听到一声短响，主机还在运行。\n这颗处理器没有核显。看看视频线接在哪儿。","wire"],
	"FAN":["CPU FAN ERROR","处理器风扇读数 0 RPM。\n检查主板上的风扇接口。","wire"],
	"HEAT":["温度过高　已断电","48°C   →   83°C   →   99°C\n拆下散热器，检查底膜、硅脂和四角压力。","cooler"],
	"BOOT":["BOOT　绿灯","M.2　未检测到设备。\n短板翘起来了，检查尾部固定螺丝。","ssd"],
	"CASE":["验机未通过","主机已亮，交机检查没有通过。\n检查主板固定、机箱风扇与前置 USB。","board"]
}
const COLORS=["81dbb1","61d3f1","ff9b71","e9c55d","e79ff0","a5afee","eee0c4","89c165"]
var host
var b
var page:Control
var mode:=""
var selected:=-1
var message:=""
var fault:=""
var guide:=false
var booting:=false
var serial:=0
var terminal:Label

func init(parent):
	host=parent
	UI.attach(self,host,Rect2(0,0,1080,600))
	z_index=12
	hide()
func opened():
	b=host.board.build
	booting=false
	serial+=1
	selected=-1
	guide=false
	fault=""
	if not b.opened:show_view("cover")
	elif b.complete():show_view("wire")
	else:hide()
func touch():
	if not host.practice: host.quest.progress_changed.emit()
	Settings.fx("ui",1.08)
func title(rect:Rect2,text:String,px:=19,tint:=UI.PAPER):
	return UI.label(page,rect,text,px,tint,true)
func key(x,y,w,h,text,call,lit:=false):
	var k=UI.button(page,Rect2(x,y,w,h),text,call,lit)
	k.add_theme_font_size_override("font_size",17)
	return k
func icon(part:String,x,y,sz):
	var img:=TextureRect.new()
	img.texture=Inv.icon(part)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(img,page,Rect2(x,y,sz,sz))
func show_view(id:String,note:=""):
	if mode=="wire" and b.power and id in ["board","cpu","ram","ssd","cooler"]:
		show_view("wire","检修前请先关闭电源。")
		return
	mode=id
	message=note
	show()
	UI.clear(self)
	page=UI.panel(self,Rect2(0,0,1080,600),"173346")
	UI.fill(page,Rect2(26,71,1028,3),"366075")
	if mode=="wire":wires()
	elif mode=="post":diagnostics()
	elif mode in ["system","drive","install","desktop"]:system()
	else:hardware()

func leave():
	if booting:return
	if mode=="desktop":finish()
	elif mode=="cover":
		hide()
		host._exit_game(false)
	elif mode=="post" or mode=="system":show_view("wire")
	elif mode=="drive":show_view("system")
	elif mode=="wire":
		hide()
		host._exit_game(false)
	else:back()

func back():
	if b.complete():show_view("wire")
	elif not b.opened:show_view("cover")
	else:hide()

func hardware():
	var name_text="拆侧板" if mode=="cover" else Inv.CATALOG[mode].name
	title(Rect2(30,12,1020,54),"07 号工位     /     "+name_text+"    ·    装配细节",25,UI.GOLD)
	UI.fill(page,Rect2(42,98,488,403),"102739")
	UI.fill(page,Rect2(51,107,470,385),"1c4151")
	var help=""
	var summary=""
	var part="case" if mode=="cover" else mode
	icon(part,548,115,105)
	title(Rect2(662,135,362,68),Inv.CATALOG[part].name,27,UI.MINT)
	match mode:
		"cover":
			help="先卸下侧板上的两颗手拧螺丝。\n接着把玻璃往外提。\n装配过程中随时可以退回背包。"
			UI.fill(page,Rect2(147,139,278,314),"fbeed0")
			UI.fill(page,Rect2(155,147,262,298),"42627b")
			for i in 3:fan(368,206+84*i,34)
			for j in 4:UI.fill(page,Rect2(182,175+59*j,116,5),"6997a4")
			UI.fill(page,Rect2(194,158,12,258),"8bcee6")
			for i in 2:
				var loose=bool(b.screws & (1<<i))
				key(98,166+i*200,78,50,"已卸" if loose else "✚",change.bind("case",i),loose)
			summary="玻璃侧面朝向你"
		"board","cooler":
			var board=mode=="board"
			var bits=b.screws if board else b.bolts
			icon(mode,161,148,248)
			for i in 4:
				var fixed=bool(bits & (1<<i))
				key(74+(i%2)*334,133+int(i/2)*258,87,50,"已紧" if fixed else "＋ 拧紧",change.bind("screw",i),fixed)
			if board:
				help="铜柱已对齐。点四个角上螺丝。\n主板别晃，后面还得插卡。"
				summary="主板固定　%d / 4"%bits4(bits)
			else:
				help="拆底膜，薄涂一次硅脂。涂多了可擦掉。\n装回风扇时对角交替拧紧，\n动底座要重新固定四角。"
				key(565,360,203,48,"撕底膜" if b.film else "底膜已撕",change.bind("film",0),not b.film).disabled=not b.film
				key(778,360,228,48,["挤一点硅脂","再压匀一点","再涂一层","擦掉重新涂"][b.paste],change.bind("paste",0),b.paste==2)
				summary="硅脂　%s   /   固定　%d / 4"%[["无","偏少","均匀","太厚"][b.paste],bits4(bits)]
		"cpu":
			help="打开压杆，旋转芯片，让两个三角\n都在左上角，再压下锁杆。\n检修时散热器已临时取下。"
			UI.fill(page,Rect2(137,131,292,282),"cec192")
			UI.fill(page,Rect2(152,146,262,252),"5c4e4a")
			for j in 16:
				UI.fill(page,Rect2(165+15*j,146,5,243),"b69963")
			icon("cpu",189,174,192)
			title(Rect2(103,107,44,40),"◢",26,UI.GOLD)
			title(Rect2(152+(1 if b.turn in [1,2] else 0)*218,148+(1 if b.turn>=2 else 0)*205,38,38),["◢","◣","◤","◥"][b.turn],27,"fff05f")
			key(98,425,173,48,"顺时针转 90°",change.bind("turn",0)).disabled=not b.lever or b.clamped
			key(281,425,207,48,"压下锁杆" if b.lever and not b.clamped else "抬起锁杆",change.bind("lever",0),b.clamped)
			summary=("已锁紧" if b.clamped else "已打开" if b.lever else "未开锁")+"　 /　芯片标记在"+["左上","右上","右下","左下"][b.turn]
		"ram":
			help="两条内存，主板要求 A2 和 B2。\n点插槽装入或取出，再扣紧卡扣。\n自检时会检测两条内存的接触。"
			for j in 4:
				var inserted=bool(b.dimms&(1<<j))
				var locked=bool(b.seated&(1<<j))
				var x=74+j*108
				title(Rect2(x,122,96,38),BUILD.DIMMS[j],22,UI.GOLD)
				key(x,169,96,224,"取出" if inserted else "插入",change.bind("mem",j),inserted)
				for pos in [8,80]:UI.fill(page,Rect2(x+pos,181,6,190),"533d50" if inserted else "133245")
				key(x,401,96,54,"已扣紧" if locked else "压紧",change.bind("lock",j),locked).disabled=not inserted
			summary="已插入　%d / 2    已扣紧　%d / 2"%[bits4(b.dimms),bits4(b.seated)]
		"ssd":
			help="M.2 插到底之后按下尾端。\n用固定螺丝把它压在铜柱上。"
			icon("ssd",152,123,269)
			key(168,408,225,54,"固定螺丝" if not b.tight else "已固定",change.bind("ssd",0),b.tight)
			summary="固定到位" if b.tight else "尾端翘起"
	title(Rect2(546,208,478,138),help,19)
	title(Rect2(532,421,510,58),summary,20,UI.GOLD)
	title(Rect2(30,519,719,54),message if message!="" else "可按 Esc 暂停装机，进度自动保留。" if mode=="cover" else "可以先装下一件，开机后再根据自检结果返工。",18,UI.MINT)
	key(774,518,261,56,"提起侧板" if mode=="cover" else "返回接线" if b.complete() else "回到配件盘",next_stage,true)

func bits4(mask):
	var n=0
	for i in 4:n+=int(bool(mask&(1<<i)))
	return n

func fan(x,y,r):
	for a in range(-r,r,3):
		var width=floori(sqrt(r*r-a*a))
		UI.fill(page,Rect2(x-width,y+a,width*2,3),"1f314c" if abs(a)<r-4 else "94d5db")
	for i in 8:
		var dir=Vector2.RIGHT.rotated(i*PI/4)
		for j in 8:
			var v=dir.rotated(j*.064)*(8+j*2)
			UI.fill(page,Rect2(Vector2(x,y)+v.round(),Vector2(5,5)),"8ed5d5")
	UI.fill(page,Rect2(x-4,y-4,12,12),"f0fff5")

func next_stage():
	if mode=="cover":
		if b.screws!=3:show_view(mode,"玻璃还没松，看看左侧的两颗螺丝。");return
		b.opened=true
		b.screws=0
		touch()
	back()

func change(action:String,i:int):
	var bit=1<<i
	var msg=""
	match action:
		"case":b.screws|=bit
		"turn":b.turn=(b.turn+1)%4
		"lever":
			if not b.lever or b.clamped:
				b.lever=true
				b.clamped=false
			else:b.clamped=true
		"mem":
			if b.dimms&bit:
				b.dimms^=bit
				b.seated&=~bit
			elif bits4(b.dimms)<2:b.dimms|=bit
			else:msg="只有两条。点已插入的位置可以取出。"
		"lock":b.seated|=bit
		"film":
			b.film=false
			b.bolts=0
		"paste":
			b.paste=(b.paste+1)%4
			b.bolts=0
		"ssd":b.tight=true
		"screw":
			if mode=="board":b.screws|=bit
			elif bits4(b.bolts)==1 and not (b.bolts & (1<<(3-i))):msg="先紧对角，这边等一下。"
			else:b.bolts|=bit
	touch()
	show_view(mode,msg)

func wires():
	title(Rect2(15,12,320,50),"海景房    /    接线与自检",23,UI.GOLD)
	for i in 5:
		var part=["board","cpu","ram","cooler","ssd"][i]
		key(366+i*112,18,103,42,Inv.CATALOG[part].name,show_view.bind(part))
	key(934,18,116,42,"退回背包",leave)
	title(Rect2(30,83,216,36),"线束   /   点击拿起",18,UI.MINT)
	title(Rect2(796,83,263,36),"接口   /   点击插入",18,UI.MINT)
	var wire=Wire.new()
	wire.layout(b.lead,selected,COLORS)
	page.add_child(wire)
	for i in 8:
		var attached=b.lead[i]!=-1
		var x=key(37,127+46*i,197,40,BUILD.LEADS[i]+("  ✓" if attached else ""),select_lead.bind(i),selected==i)
		if attached and selected!=i:x.add_theme_color_override("font_color",Color(COLORS[i]))
		UI.fill(page,Rect2(26,139+i*46,7,16),COLORS[i])
	for i in BUILD.PORTS.size():
		var has=b.lead.has(i)
		var btn=key(820,119+i*38,226,34,BUILD.PORTS[i],port.bind(i))
		if has:btn.add_theme_color_override("font_color",Color(COLORS[b.lead.find(i)]))
	title(Rect2(262,81,537,36),"已接 %d / 8　　点上方配件可拆检"%[8-b.lead.count(-1)],17,UI.GOLD)
	title(Rect2(28,494,1024,34),message if message!="" else "点左边的线，再点右边的口。点已接的接口可拔出。",17,UI.MINT)
	key(32,533,170,46,"电源　I　开" if b.power else "电源　O　关",toggle_power,b.power)
	key(215,533,178,46,"接线手册　H",book)
	key(405,533,202,46,"拔掉全部线",reset_leads)
	title(Rect2(611,533,192,46),"已试机 %d 次"%b.attempts,17)
	key(814,532,232,48,"按下开机键",post,true)
	if guide:
		var shield=UI.fill(page,Rect2(0,0,1080,600),"161236ae")
		shield.mouse_filter=Control.MOUSE_FILTER_STOP
		var book_panel=UI.panel(page,Rect2(157,62,766,451),"174855")
		UI.label(book_panel,Rect2(31,16,703,58),"07 号机　 /　 快速接线手册",24,UI.GOLD,true)
		for i in 8:
			UI.label(book_panel,Rect2(45+350*(i%2),90+48*int(i/2),330,40),BUILD.LEADS[i]+"  →  "+BUILD.PORTS[BUILD.ANSWER[i]],18,COLORS[i])
		UI.label(book_panel,Rect2(18,285,731,78),"本机没有核显。双条内存用 A2 和 B2。\n螺丝拧紧，硅脂涂匀，散热器底座的透明贴纸记得撕。",18,UI.PAPER,true)
		UI.button(book_panel,Rect2(278,374,211,50),"收起来　H",book,true)

func book():
	guide=not guide
	show_view("wire")
func select_lead(i):
	selected=-1 if selected==i else i
	show_view("wire","已拿起 "+BUILD.LEADS[i]+"。请选择接口。" if selected>=0 else "")
func port(i):
	if b.power:show_view("wire","先把电源拨到 O 再动线。");return
	if selected<0:
		if b.lead.has(i):b.attach(b.lead.find(i),-1)
		else:show_view("wire","先选左侧线束。");return
	else:
		b.attach(selected,i)
		selected=-1
	touch()
	show_view("wire")
func toggle_power():
	b.power=not b.power
	touch()
	show_view("wire")
func reset_leads():
	if b.power:show_view("wire","先断电。");return
	b.lead.fill(-1)
	selected=-1
	touch()
	show_view("wire","已把线全部拔回左侧。")

func post():
	b.attempts=mini(9999,b.attempts+1)
	fault=b.self_test()
	selected=-1
	b.power=false
	touch()
	show_view("post")

func diagnostics():
	var passed=fault=="OK"
	var row=["硬件自检通过","32 GB   ·   GPU  12 GB   ·   M.2  2 TB\n风扇  1080 RPM     CPU  38°C","system"] if passed else FAULTS[fault]
	title(Rect2(30,11,1020,54),"POST    /    第 %d 次开机"%b.attempts,23,UI.GOLD)
	UI.fill(page,Rect2(64,103,952,363),"0d172c")
	icon("computer" if passed else "board",106,172,180)
	title(Rect2(296,131,677,66),row[0],30,UI.MINT if passed else "ff976f")
	title(Rect2(287,212,688,124),row[1],21)
	for i in 5:
		var name_text=["PWR","CPU","DRAM","VGA","BOOT"][i]
		UI.fill(page,Rect2(333+111*i,360,20,11),"ff6947" if name_text==fault else ("77f2b7" if passed else "445464"))
		title(Rect2(298+111*i,377,90,48),name_text,16)
	title(Rect2(12,481,557,76),"已自动断电，可安全检修。" if not passed else "请选择系统启动盘。",19,UI.MINT)
	key(569,497,202,58,"返回接线",back)
	key(790,497,221,58,"进入启动菜单" if passed else "定位检修",show_view.bind(row[2]),true)

func system():
	title(Rect2(25,11,1030,52),"流影传媒　 /　 工作站部署",24,UI.GOLD)
	UI.fill(page,Rect2(64,102,952,372),"101d2c")
	if mode=="system":
		title(Rect2(121,120,839,78),"选择启动设备",28,UI.MINT)
		key(229,226,622,67,"01　 M.2　2 TB    /    空白系统盘",show_view.bind("system","没有可启动的系统。试试公司发的安装 U 盘。"))
		key(229,315,622,67,"02　 USB　32 GB    /    流影 · 装机工具",show_view.bind("drive"))
	elif mode=="drive":
		title(Rect2(121,120,839,78),"选择系统的安装位置",28,UI.MINT)
		key(229,226,622,67,"磁盘 0　　 2 TB    /    未分配空间",deploy)
		key(229,315,622,67,"磁盘 1　 32 GB    /    安装介质",show_view.bind("drive","安装介质为只读，不能作为系统盘。"))
	elif mode=="install":
		terminal=title(Rect2(97,168,883,171),"复制文件中…",25,UI.MINT)
	elif mode=="desktop":
		running_case()
		title(Rect2(302,150,653,86),"欢迎回来，罐头",34,UI.MINT)
		title(Rect2(319,246,619,130),"剪辑工作站 07     /     初始化完成\n桌面有一个新文件夹　「招聘片_素材」",21)
		key(381,499,318,63,"结束练习" if host.practice else "打开主管的消息",finish,true)
	if mode in ["system","drive"]:
		title(Rect2(101,404,878,44),message,19,UI.GOLD)
		key(409,507,262,51,"返回接线　Esc",back)
# 直接显示本次装好的机箱。和安装界面共用图层及风扇动画。
func running_case():
	var frame:=AtlasTexture.new()
	frame.atlas=preload("res://assets/workbench/bench.png")
	frame.region=Rect2(8,34,186,158)
	var glass:=TextureRect.new()
	glass.texture=frame
	glass.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(glass,page,Rect2(93,166,248,211))
	var result=preload("res://assembly_board.gd").new()
	result.build=b
	UI.attach(result,page,Rect2(82,121,1080,600))
	result.scale=Vector2.ONE*4/9
	title(Rect2(69,388,298,42),"●  已点亮　/　风扇正常",17,UI.MINT)

func deploy():
	serial+=1
	var request=serial
	booting=true
	show_view("install")
	for step in ["复制系统文件","初始化设备驱动","部署剪辑软件","正在重新启动"]:
		for i in 5:
			terminal.text=step+"\n\n"+"▰".repeat(i+1)+"▱".repeat(4-i)
			await get_tree().create_timer(.13,true).timeout
			if not is_inside_tree() or request!=serial:return
	b.power=true
	b.disk=true
	b.launched=true
	booting=false
	if not host.practice:
		if not host.quest.finish_computer():
			b.launched=false
			show_view("wire","自检状态改变，请重新开机。")
			return
	Settings.fx("item")
	show_view("desktop")
func finish():
	var story=not host.practice
	hide()
	host._exit_game(story)
	if story:host.quest.get_node("../Errands").chapter(3)
