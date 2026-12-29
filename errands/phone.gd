extends Node2D

const UI = preload("res://ui.gd")
const SHEETS := [
	"res://assets/town/album.png", "res://assets/town/album_02.png",
	"res://assets/town/album_03.png", "res://assets/town/album_04.png",
	"res://assets/town/album_05.png", "res://assets/town/album_06.png",
]
const AGES := [23,24,25,24,38,37,39,40,27,26,29,28,26,28,29,27,35,33,30,36,25,23,24,25]
# 这个数组只决定相册的展示顺序。聊天记录、年龄和任务判定始终用原来的照片编号。
const ORDER := [0,4,8,20,19,5,2,13,10,18,7,11,3,15,22,16,12,21,1,23,14,6,17,9]
var photos: Array[AtlasTexture] = []
var hub
var chosen := -1
var typing := false
var sent := -1
var offset := 0

func setup(owner_node:Node) -> void:
	hub=owner_node
	# 只在打开手机时载入大图。同一张照片在聊天、相册和预览之间共用纹理。
	for path in SHEETS:
		var sheet: Texture2D = load(path)
		var cell := sheet.get_size() / 2.0
		for i in 4:
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			# 略过拼接处的几个像素，缩略图滤波时不会串入相邻照片。
			var corner := Vector2(i % 2, floori(i / 2.0)) * cell
			tex.region = Rect2(corner + Vector2(6, 4), cell - Vector2(12, 8))
			tex.filter_clip = true
			photos.append(tex)
	draw_ui()

# 图集只含虚构成年模特。按卡片预设回复，不读硬盘相册也不联网。
static func reply(id:int) -> String:
	if AGES[id]<=25: return "太小"
	if AGES[id]>=30: return "太老"
	return "原图" if id in [12,13,14,15] else "小了"

func picture(base:Node,tex:Texture2D,r:Rect2) -> void:
	var pic:=TextureRect.new()
	pic.texture=tex
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(pic,base,r)
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func thumbnail(parent_node:Node, id:int, rect:Rect2) -> Button:
	var key_btn := UI.button(parent_node, rect, "", preview.bind(id))
	key_btn.disabled = typing
	picture(key_btn, photos[id], Rect2(Vector2(4, 4), rect.size - Vector2(8, 8)))
	return key_btn

func step_photo(direction:int) -> void:
	if typing or chosen < 0: return
	var index := wrapi(ORDER.find(chosen) + direction, 0, ORDER.size())
	preview(ORDER[index])

func draw_preview(card:Control) -> void:
	# 照片独占画布中央，文字和操作放在外面，避免遮住脸或动作。
	UI.fill(card, Rect2(117, 16, 762, 510), "0d1725")
	picture(card, photos[chosen], Rect2(120, 19, 756, 504))
	UI.button(card, Rect2(21, 241, 84, 58), "上一张", step_photo.bind(-1)).disabled = typing
	UI.button(card, Rect2(891, 241, 84, 58), "下一张", step_photo.bind(1)).disabled = typing
	UI.button(card, Rect2(120, 535, 175, 48), "返回相册   Esc", preview.bind(-1)).disabled = typing
	var status := "%02d / %02d     ·     %d 岁" % [ORDER.find(chosen) + 1, ORDER.size(), AGES[chosen]]
	if hub.history.has(chosen): status += "     ·     已发"
	UI.label(card, Rect2(302, 532, 392, 48), status, 20, UI.GOLD, true)
	UI.button(card, Rect2(701, 535, 175, 48), "发送中…" if typing else "发送   E", send, true).disabled = typing

func draw_ui() -> void:
	UI.clear(self)
	var card:=UI.panel(self,Rect2(78,22,996,604),"182e40")
	if chosen >= 0:
		draw_preview(card)
		return
	UI.fill(card,Rect2(20,20,405,564),"f3f0ed")
	UI.fill(card,Rect2(20,20,405,74),"ffffff")
	picture(card,hub.portrait(4),Rect2(35,30,53,53))
	UI.label(card,Rect2(102,29,300,29),"龙师傅",19,"263140")
	UI.label(card,Rect2(102,56,300,26),"对方正在输入…" if typing else "在线",14,"689085")
	var end:int=hub.history.size()-offset
	var start:=maxi(0,end-3)
	if end==0:
		UI.label(card,Rect2(78,170,294,31),"龙龙巧乌拉拉",15,"888d9a")
		picture(card,hub.portrait(4),Rect2(34,181,39,39))
		UI.fill(card,Rect2(80,204,148,42),"dfdfe3")
		UI.label(card,Rect2(91,204,135,42),"给我发张图",18,"2c2a38")
	for i in range(start,end):
		var id:int=hub.history[i]
		var y:=101+138*(i-start)
		thumbnail(card,id,Rect2(272,y,134,92))
		picture(card,hub.portrait(4),Rect2(36,y+76,40,40))
		UI.label(card,Rect2(86,y+69,200,24),"龙龙巧乌拉拉",14,"828894")
		var msg:=reply(id)
		if hub.history.find(id)<i: msg="发过了"
		if msg=="原图":
			var has_won:=false
			for earlier in i:
				if reply(hub.history[earlier])=="原图": has_won=true
			msg="还有吗" if has_won else "原图    ·   CPU 给你"
		UI.fill(card,Rect2(86,y+94,msg.length()*17+27,37),"e1e1e5")
		UI.label(card,Rect2(97,y+94,230,37),msg,17,"252337")
	UI.button(card,Rect2(33,529,115,43),"更早",page.bind(3)).disabled=start==0 or typing
	UI.button(card,Rect2(158,529,115,43),"最新",page.bind(-120)).disabled=offset==0 or typing
	UI.button(card,Rect2(283,529,130,43),"退出  Esc",hub.close).disabled=typing
	UI.label(card, Rect2(454, 17, 180, 41), "相册    /    24", 22, UI.GOLD)
	UI.label(card, Rect2(708, 18, 265, 41), "点击看大图   ·   虚构成年模特", 15, UI.MINT, true)
	for i in ORDER.size():
		var k:int = ORDER[i]
		var x := 454 + i % 4 * 130
		var y := 63 + floori(i / 4.0) * 87
		var key_btn := thumbnail(card, k, Rect2(x, y, 122, 84))
		if hub.history.has(k):
			UI.fill(key_btn, Rect2(4, 60, 42, 20), "154246ef")
			UI.label(key_btn, Rect2(4, 59, 42, 20), "已发", 13, UI.MINT, true)

func page(n:int) -> void:
	offset=clampi(offset+n,0,maxi(0,hub.history.size()-1))
	draw_ui()

func preview(id:int) -> void:
	if typing: return
	chosen=id
	draw_ui()
	Settings.fx("ui")

func send() -> void:
	if chosen<0 or typing: return
	typing=true
	sent=chosen
	offset=0
	draw_ui()
	Settings.fx("ui",1.25)
	await get_tree().create_timer(1.15,true).timeout
	if not is_inside_tree(): return
	typing=false
	# 先记图片再结算，读档不会丢掉最后一条消息。
	hub.history.append(sent)
	if hub.history.size()>120: hub.history.pop_front()
	if reply(sent)=="原图" and hub.missing("cpu"):
		hub.q._collect("cpu")
	else:
		hub.q.progress_changed.emit()
	chosen=-1
	Settings.fx("ui",0.85)
	draw_ui()

func key(code:int) -> void:
	if typing: return
	if code==KEY_ESCAPE:
		if chosen<0: hub.close()
		else: preview(-1)
	elif code==KEY_LEFT: step_photo(-1)
	elif code==KEY_RIGHT: step_photo(1)
	elif code in [KEY_E,KEY_ENTER]: send()
