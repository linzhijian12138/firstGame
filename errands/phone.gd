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
const PICKS := {
	12: "白裙子这张有原图没", 13: "红的这张 发个原图",
	14: "端杯子这张别撤啊", 15: "扎头发这张 就这张"
}
var photos: Array[AtlasTexture] = []
var hub
var chosen := -1
var enlarged := false
var typing := false
var offset := 0
var reveal: Tween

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

# 用固定的照片编号判断是否合意，文案可以随时改。
static func likes(id:int) -> bool:
	return PICKS.has(id)

func reply(index:int) -> String:
	var id:int = hub.history[index]
	if hub.history.find(id) < index:
		return "这张我都存两遍了" if likes(id) else "你往上翻"
	if AGES[id]<=25: return "太小"
	if AGES[id]>=30: return "太老"
	if not likes(id): return "小了"
	return {
		12: "这不是刚才那个吗", 13: "这套一共几张",
		14: "存了", 15: "等会 我内存满了"
	}[id]

func picture(base:Node,tex:Texture2D,r:Rect2) -> TextureRect:
	var pic:=TextureRect.new()
	pic.texture=tex
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(pic,base,r)
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 像素头像沿用 UI 的最近邻过滤。照片按实际显示尺寸取样，缩略图用多级纹理抗锯齿。
	if tex in photos:
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return pic

func thumbnail(parent_node:Node, id:int, rect:Rect2) -> Button:
	var key_btn := UI.button(parent_node, rect, "", preview.bind(id))
	key_btn.disabled = typing
	picture(key_btn, photos[id], Rect2(Vector2(4, 4), rect.size - Vector2(8, 8)))
	return key_btn

func step_photo(direction:int) -> void:
	if typing or chosen < 0: return
	var index := wrapi(ORDER.find(chosen) + direction, 0, ORDER.size())
	preview(ORDER[index])

func toggle_size() -> void:
	if typing or chosen < 0: return
	enlarged = not enlarged
	draw_ui()

func photo_click(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		toggle_size()

func draw_preview(card:Control) -> void:
	# 默认大图在 1152 × 648 窗口中逐像素显示。再点一下可以用满屏幕高度。
	var photo_rect := Rect2(120, 19, 756, 504)
	if enlarged:
		photo_rect = Rect2(90, 0, 972, 648)
	else:
		UI.fill(card, Rect2(117, 16, 762, 510), "0d1725")
	var image := picture(card, photos[chosen], photo_rect)
	image.mouse_filter = Control.MOUSE_FILTER_STOP
	image.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	image.gui_input.connect(photo_click)
	if enlarged:
		UI.button(card, Rect2(9, 16, 72, 44), "返回", toggle_size).disabled = typing
		UI.button(card, Rect2(9, 297, 72, 54), "上张", step_photo.bind(-1)).disabled = typing
		UI.button(card, Rect2(1071, 297, 72, 54), "下张", step_photo.bind(1)).disabled = typing
		UI.label(card, Rect2(0, 583, 90, 44), "%02d / %02d" % [ORDER.find(chosen)+1, ORDER.size()], 15, UI.MINT, true)
		UI.button(card, Rect2(1071, 581, 72, 48), "发送" if not typing else "…", send, true).disabled = typing
		return
	UI.button(card, Rect2(891, 16, 84, 44), "放大 F", toggle_size).disabled = typing
	UI.button(card, Rect2(21, 241, 84, 58), "上一张", step_photo.bind(-1)).disabled = typing
	UI.button(card, Rect2(891, 241, 84, 58), "下一张", step_photo.bind(1)).disabled = typing
	UI.button(card, Rect2(120, 535, 175, 48), "返回相册   Esc", preview.bind(-1)).disabled = typing
	var status := "%02d / %02d     ·     %d 岁" % [ORDER.find(chosen) + 1, ORDER.size(), AGES[chosen]]
	if hub.history.has(chosen): status += "     ·     已发"
	UI.label(card, Rect2(302, 532, 392, 48), status, 20, UI.GOLD, true)
	UI.button(card, Rect2(701, 535, 175, 48), "发送中…" if typing else "发送   E", send, true).disabled = typing

func bubble(card:Control, y:int, msg:String, mine:=false, avatar:=true) -> Control:
	var row := Control.new()
	UI.attach(row, card, Rect2(20,y,405,36))
	var line := UI.label(row, Rect2(0,0,1,36), msg, 17, "252337")
	var w := ceilf(line.get_minimum_size().x) + 24
	var x := 386 - w if mine else 66.0
	var bg := UI.fill(row, Rect2(x,0,w,36), "95ec89" if mine else "e1e1e5")
	row.move_child(bg,0)
	line.position.x = x + 12
	if avatar and not mine:
		picture(row, hub.portrait(4), Rect2(16,-2,40,40))
	return row

func exchange(card:Control, id:int, animate:bool) -> void:
	thumbnail(card,id,Rect2(272,101,134,92))
	UI.label(card,Rect2(86,109,170,24),"龙龙巧乌拉拉",14,"828894")
	var receipt := Control.new()
	UI.attach(receipt,card,Rect2(132,322,180,30))
	var icon := TextureRect.new()
	icon.texture = preload("res://inventory.gd").icon("cpu")
	UI.attach(icon,receipt,Rect2(6,0,32,32))
	UI.label(receipt,Rect2(42,0,136,32),"拿到了处理器",15,"477562")
	var rows := [
		bubble(card,135,"等会"),
		bubble(card,178,PICKS[id],false,false),
		bubble(card,227,"先给U",true),
		bubble(card,276,"你手倒是摊开啊"),
		receipt,
		bubble(card,361,"还有没"),
		bubble(card,410,"你还有U？",true),
		bubble(card,473,"我去刚才那再找找")
	]
	if not animate: return
	# 只在刚成交时逐条出现。返回、翻页或关手机不会中断已经完成的交付。
	var pauses := [0.0,0.32,0.55,0.48,0.18,0.7,0.52,1.05]
	reveal = create_tween()
	for i in rows.size():
		rows[i].hide()
		reveal.tween_interval(pauses[i])
		reveal.tween_callback(rows[i].show)

func draw_chat(card:Control, animate:bool) -> void:
	var end:int=hub.history.size()-offset
	var start:=maxi(0,end-3)
	if end==0:
		UI.label(card,Rect2(86,130,220,28),"龙龙巧乌拉拉",14,"828894")
		bubble(card,158,"昨天那张")
		bubble(card,202,"我点开就剩个撤回了",false,false)
	elif hub.cpu_photo==end-1:
		# 一次交付单独占一页，普通照片仍然每页最多三张。
		start=end-1
		exchange(card,hub.history[start],animate)
	else:
		if hub.cpu_photo>=start and hub.cpu_photo<end:
			start=hub.cpu_photo+1
		for i in range(start,end):
			var y:=101+138*(i-start)
			thumbnail(card,hub.history[i],Rect2(272,y,134,92))
			UI.label(card,Rect2(86,y+69,178,24),"龙龙巧乌拉拉",14,"828894")
			bubble(card,y+94,reply(i))
	UI.button(card,Rect2(33,529,115,43),"往上翻",page.bind(end-start)).disabled=start==0 or typing
	UI.button(card,Rect2(158,529,115,43),"回到底",page.bind(-120)).disabled=offset==0 or typing
	UI.button(card,Rect2(283,529,130,43),"退出  Esc",hub.close).disabled=typing

func draw_ui(animate:=false) -> void:
	if reveal and reveal.is_valid(): reveal.kill()
	UI.clear(self)
	if chosen >= 0 and enlarged:
		draw_preview(UI.fill(self, Rect2(0,0,1152,648), "0d1725"))
		return
	var card:=UI.panel(self,Rect2(78,22,996,604),"182e40")
	if chosen >= 0:
		draw_preview(card)
		return
	UI.fill(card,Rect2(20,20,405,564),"f3f0ed")
	UI.fill(card,Rect2(20,20,405,74),"ffffff")
	picture(card,hub.portrait(4),Rect2(35,30,53,53))
	UI.label(card,Rect2(102,29,300,29),"龙师傅",19,"263140")
	UI.label(card,Rect2(102,56,300,26),"对方正在输入…" if typing else "在线",14,"689085")
	draw_chat(card,animate)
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
	if id<0: enlarged=false
	draw_ui()
	Settings.fx("ui")

func send() -> void:
	if chosen<0 or typing: return
	typing=true
	var sent:=chosen
	offset=0
	draw_ui()
	Settings.fx("ui",1.25)
	await get_tree().create_timer(1.15,true).timeout
	if not is_inside_tree(): return
	typing=false
	var received:bool=hub.record_photo(sent)
	chosen=-1
	enlarged=false
	Settings.fx("ui",0.85)
	draw_ui(received)

func key(code:int) -> void:
	if typing: return
	if code==KEY_F or (enlarged and code==KEY_ESCAPE): toggle_size()
	elif code==KEY_ESCAPE:
		if chosen<0: hub.close()
		else: preview(-1)
	elif code==KEY_LEFT: step_photo(-1)
	elif code==KEY_RIGHT: step_photo(1)
	elif code in [KEY_E,KEY_ENTER]:
		if chosen<0 and reveal and reveal.is_running(): draw_ui()
		else: send()
