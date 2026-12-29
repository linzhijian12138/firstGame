extends Node2D

const UI = preload("res://ui.gd")
const ALBUM = preload("res://assets/town/album.png")
const AGES := [23,24,25,24,38,37,39,40,27,26,29,28,26,28,29,27,35,33,30,36,25,23,24,25]
const ORDER := [0,4,8,20,19,5,2,13,10,18,7,11,3,15,22,16,12,21,1,23,14,6,17,9]
var hub
var chosen := -1
var typing := false
var sent := -1
var offset := 0

func setup(owner_node:Node) -> void:
	hub=owner_node
	draw_ui()

# 图集只含虚构成年模特。按卡片预设回复，不读硬盘相册也不联网。
static func reply(id:int) -> String:
	if AGES[id]<=25: return "太小"
	if AGES[id]>=30: return "太老"
	return "原图" if id in [12,13,14,15] else "小了"

func photo(parent_node:Node,id:int,r:Rect2) -> void:
	var tex:=AtlasTexture.new()
	tex.atlas=ALBUM
	tex.region=Rect2((id%4)*256+3,floori(id/4.0)*256+3,250,250)
	picture(parent_node,tex,r)

func picture(base:Node,tex:Texture2D,r:Rect2) -> void:
	var pic:=TextureRect.new()
	pic.texture=tex
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(pic,base,r)
	pic.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR

func draw_ui() -> void:
	UI.clear(self)
	var card:=UI.panel(self,Rect2(121,22,910,604),"182e40")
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
		photo(card,id,Rect2(314,y,92,92))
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
	if chosen<0:
		UI.label(card,Rect2(461,22,390,50),"相册    /    24",23,UI.GOLD)
		for i in 24:
			var k:int=ORDER[i]
			var x:=460+i%4*104
			var y:=81+floori(i/4.0)*81
			var key_btn:=UI.button(card,Rect2(x,y,97,77),"",preview.bind(k))
			photo(key_btn,k,Rect2(13,3,70,70))
			if hub.history.has(k):
				UI.fill(key_btn,Rect2(0,54,45,20),"154246")
				UI.label(key_btn,Rect2(0,53,45,20),"已发",13,UI.MINT,true)
			key_btn.disabled=typing
		UI.label(card,Rect2(450,558,430,24),"点击预览   ·   照片均为虚构成年模特",15,UI.MINT,true)
	else:
		UI.label(card,Rect2(461,20,395,59),"模特资料    /    %d 岁" % AGES[chosen],21,UI.GOLD)
		photo(card,chosen,Rect2(462,86,402,402))
		UI.button(card,Rect2(462,514,178,56),"返回相册",preview.bind(-1)).disabled=typing
		UI.button(card,Rect2(652,514,212,56),"发送中…" if typing else "发送   E",send,true).disabled=typing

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
	elif code in [KEY_E,KEY_ENTER]: send()
