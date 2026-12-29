extends Node2D

signal exit_requested
const UI=preload("res://ui.gd")
const Cast=preload("res://arcade/cast.gd")
const Duel=preload("res://arcade/duel.gd")
const Ring=preload("res://arcade/ring.gd")
const Lab=preload("res://arcade/lab.gd")
const Book=preload("res://arcade/manual.gd")
const Roof=preload("res://arcade/rooftop.gd")
const Pulse=preload("res://arcade/pulse.gd")
var world:=Node2D.new()
var theatre:=SubViewportContainer.new()
var camera_view:=SubViewport.new()
var roof:=Roof.new()
var glow:=Pulse.new()
var spark:=Pulse.new()
var use_3d:=true
var standalone:=false
var lab
var tab:=0
var audio=preload("res://arcade/sound.gd").new()
var hub
var ring:=Ring.new()
var box_layer:=Control.new()
var models: Array[Node2D]=[]
var match_data
var stage:="menu"
var mode:=0
var level:=1
var cursor:=0
var side:=0
var pair:=[0,6]
var seconds:=0.0
var overlay:=false
var quote:Label
var quote_left:=0.0
var was_air:=false
var axis_held:Dictionary={}
var menu_cursor:=0

func setup(parent_hub:Node) -> void:
	hub=parent_hub
	process_mode=PROCESS_MODE_ALWAYS
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	was_air=Settings.air.stream_paused
	Settings.air.stream_paused=true
	add_child(audio)
	add_child(world)
	world.add_child(theatre)
	theatre.size=Vector2(1152,648)
	theatre.stretch=true
	theatre.mouse_filter=Control.MOUSE_FILTER_IGNORE
	theatre.add_child(camera_view)
	camera_view.own_world_3d=true
	camera_view.msaa_3d=Viewport.MSAA_4X
	camera_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	camera_view.add_child(roof)
	world.add_child(ring)
	world.add_child(glow)
	for i in 2:
		var model:=Cast.new()
		model.fighter=true
		models.append(model)
		world.add_child(model)
	spark.front=true
	world.add_child(spark)
	var hit_layer:=Node2D.new()
	world.add_child(hit_layer)
	hit_layer.draw.connect(func(): ring.hitboxes(hit_layer))
	hit_layer.name="Boxes"
	var front:=Ring.new()
	front.is_hud=true
	add_child(front)
	front.draw.connect(func(): ring.hud(front))
	front.name="Hud"
	UI.attach(box_layer,self,Rect2(0,0,1152,648))
	menu()

func _exit_tree() -> void:
	if is_instance_valid(Settings.air): Settings.air.stream_paused=was_air

func _process(delta:float) -> void:
	seconds+=delta
	var active:bool=stage=="battle"
	var three:bool=use_3d and DisplayServer.get_name()!="headless"
	ring.depth=three
	glow.depth=three
	spark.depth=three
	theatre.visible=three
	camera_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if three and not overlay else SubViewport.UPDATE_DISABLED
	var game=match_data if active else null
	if three and not overlay: roof.present(pair,game,lab!=null,seconds)
	glow.fight=game
	spark.fight=game
	glow.queue_redraw()
	spark.queue_redraw()
	world.get_node("Boxes").queue_redraw()
	# 场地、人物、判定框同一变换。HUD 是它们的兄弟节点，镜头冲击不移动血条。
	var zoom:=1.0
	var offset:=Vector2.ZERO
	if active:
		var a:Dictionary=game.people[0]
		var b:Dictionary=game.people[1]
		var kick:float=minf(1.,game.focus*.115)
		var closeness:float=clampf((680.-absf(a.x-b.x))*.0019,0.,1.)
		zoom+=closeness*((.12 if three else .19)+.19*kick) if not lab else .035*kick
		var mid:float=(a.x+b.x)*.5
		offset.x=clampf(576.-mid*zoom,1152.*(1.-zoom),0.)
		# 靠近边界时收住镜头。有人起跳时留出头顶空间。
		var jump:float=maxf(a.y,b.y)
		if jump>0.:
			zoom=lerpf(zoom,1.,clampf(jump/129.,0.,1.))
			offset.x=clampf(offset.x,1152.*(1.-zoom),0.)
		offset.y=519.*(1.-zoom)
		if game.shake:
			offset.x=clampf(offset.x+game.shake*(1 if game.shake%2 else -1),1152.*(1.-zoom),0.)
	world.scale=Vector2.ONE*zoom
	world.position=offset.round()
	ring.seconds=seconds
	ring.queue_redraw()
	if stage=="battle" and not overlay:
		quote_left-=delta
		if quote_left<=0 and is_instance_valid(quote): quote.hide()
	for i in 2:
		var model=models[i]
		model.visible=not three
		if three: continue
		model.blink=fmod(seconds+i,3.2)<0.09
		if stage=="battle":
			var f:Dictionary=match_data.people[i]
			model.position=Vector2(f.x,519-f.y).round()
			model.scale=Vector2(4.0*f.face,4.0)
			model.pose=f.pose
			model.move_id=f.move
			model.power=f.level
			model.amount=f.amount
			model.phase=f.age
			model.walking=f.walking
			model.step=match_data.tick*(0.31 if f.walking else 0.105)
			model.modulate=Color("ff9090") if f.stun>0 and match_data.freeze>0 else Color.WHITE
		else:
			model.who=pair[i]
			model.move_id=-1
			model.position=Vector2(175+i*802,490)
			model.scale=Vector2(7 if i==0 else -7,7)
			model.step=seconds*4.0
			model.pose="win" if stage=="result" and i==match_data.winner else "idle"
			model.walking=false
			model.amount=0
			model.phase=0
			model.modulate=Color.WHITE
		model.mirror=i==1 and pair[0]==pair[1]
		model.queue_redraw()

func _physics_process(_delta:float) -> void:
	if stage!="battle" or overlay: return
	if lab:
		if lab.manual: return
		lab.step()
	else:
		match_data.step()
	$Hud.queue_redraw()
	if match_data.completed: result()

func banner(words:String) -> void:
	var title:=UI.label(box_layer,Rect2(0,19,1152,65),words,40,UI.GOLD,true)
	title.add_theme_color_override("font_outline_color",Color("18122d"))
	title.add_theme_constant_override("outline_size",7)
	UI.fill(box_layer,Rect2(423,80,306,25),"15152cf7")
	UI.label(box_layer,Rect2(0,80,1152,25),"S O N G F E N G    /    A R C A D E",15,"9ce2ce",true)

func menu() -> void:
	stage="menu"
	menu_cursor=0 if hub and hub.missing("gpu") else 1
	overlay=false
	position=Vector2.ZERO
	ring.fight=null
	ring.lab=null
	lab=null
	$Hud.queue_redraw()
	UI.clear(box_layer)
	banner("松风擂台" if standalone else "高手街霸交流群")
	if standalone:
		UI.label(box_layer,Rect2(975,2,150,32),"v"+str(ProjectSettings.get_setting("application/config/version")),16,UI.PAPER,true)
	var board:=UI.panel(box_layer,Rect2(364,117,424,451),"201e40")
	board.name="Modes"
	for i in 4:
		var btn:=UI.button(board,Rect2(30,23+i*65,364,55),["1    剧情赛   ·   赢下显卡","2    自由对战","3    本地双人","4    训练场   ·   连招挑战"][i],select_mode.bind(i),i==menu_cursor)
		btn.name="Mode"+str(i)
		if i==0 and standalone:
			btn.text="1    声音与画面"
		elif i==0 and (not hub or not hub.missing("gpu")):
			btn.disabled=true
			btn.text="已拿到显卡" if hub and hub.q.stage else "剧情赛请进村找玛茜"
	UI.button(board,Rect2(30,291,364,53),"电脑难度    ‹  "+["轻松","普通","高手"][level]+"  ›",cycle)
	UI.button(board,Rect2(30,361,172,58),"出招表    H",help)
	UI.button(board,Rect2(222,361,172,58),"退出    Esc",leave)
	UI.label(box_layer,Rect2(0,570,1152,48),"4   连招训练      ·      F3   斗气练习（训练中）      ·      F6   立体 / 像素",18,UI.PAPER,true)

func cycle() -> void:
	level=(level+1)%3
	menu()

func select_mode(index:int) -> void:
	if index==0 and standalone:
		Settings.open()
		return
	if index==0 and (not hub or not hub.missing("gpu")): return
	mode=index
	pair=[2 if mode==3 else 0,6]
	side=0
	cursor=pair[0]
	select()

func select() -> void:
	stage="select"
	UI.clear(box_layer)
	banner("训练场   /   选人" if mode==3 else "选择角色")
	var board:=UI.panel(box_layer,Rect2(306,151,540,331),"201e40")
	UI.label(board,Rect2(10,12,520,45),"选择你的角色" if side==0 else ("选择 2P 角色" if mode==2 else ("选择训练假人" if mode==3 else "选择电脑对手")),22,UI.GOLD,true)
	for i in 8:
		var btn:=UI.button(board,Rect2(22+i%4*125,62+floori(i/4.0)*120,118,114),"",pick.bind(i),cursor==i)
		if i<7:
			var avatar:=Cast.new()
			avatar.who=i
			avatar.scale=Vector2(3,3)
			avatar.position=Vector2(59,82)
			btn.add_child(avatar)
			UI.label(btn,Rect2(0,77,118,32),Cast.NAMES[i],18,UI.INK if cursor==i else UI.PAPER,true)
		else: btn.text="？  随机"
	for i in 2:
		var id:int=pair[i]
		var title:=UI.panel(box_layer,Rect2(21+i*822,494,288,86),"201e40")
		UI.label(title,Rect2(0,8,288,34),("1P   " if i==0 else ("2P   " if mode==2 else ("假人   " if mode==3 else "CPU   ")))+Cast.NAMES[id],23,Cast.COLOR[id],true)
		UI.label(title,Rect2(0,41,288,34),Cast.STYLE[id],17,UI.PAPER,true)
	UI.button(box_layer,Rect2(424,510,304,53),"确认    Enter",pick.bind(cursor),true)
	UI.label(box_layer,Rect2(0,589,1152,42),"方向键 选择    ·    鼠标点选    ·    Esc 返回",18,UI.MINT,true)

func pick(id:int) -> void:
	var pick_id:=randi_range(0,6) if id==7 else id
	pair[side]=pick_id
	Settings.fx("ui",1.35)
	audio.speak(Cast.NAMES[pick_id])
	if side==0 and mode!=0:
		side=1
		cursor=6
		select()
	else: battle()

func battle() -> void:
	overlay=false
	stage="battle"
	UI.clear(box_layer)
	quote=UI.label(box_layer,Rect2(0,144,1152,51),"",25,UI.PAPER,true)
	quote.add_theme_color_override("font_outline_color",Color("20132f"))
	quote.add_theme_constant_override("outline_size",6)
	quote.hide()
	match_data=Duel.new()
	match_data.cue.connect(cue)
	match_data.lab=mode==3
	match_data.setup(pair[0],pair[1],level,mode in [2,3])
	lab=null
	if mode==3:
		lab=Lab.new()
		lab.setup(match_data)
	ring.lab=lab
	for i in 2: models[i].who=pair[i]
	ring.fight=match_data

func cue(kind:String,i:int) -> void:
	audio.play(kind)
	if kind=="round":
		audio.speak("Round "+str(match_data.wins[0]+match_data.wins[1]+1),true)
		return
	if kind=="fight":
		audio.speak("Fight!",true)
		return
	if kind=="ko":
		audio.speak("K O!",true)
		return
	var who:int=pair[i]
	if kind=="last":
		quote.hide()
		quote_left=0.0
		audio.speak("下一个！")
		return
	if match_data.finale>0: return
	if kind=="super" or (kind=="heavy" and who==2 and not lab):
		quote.text=Cast.NAMES[who]+"    "+Duel.QUOTES[who]
		if not lab: quote.show()
		quote_left=0.82
		if who==3: Settings.fx("ui",1.5)
		else: audio.speak(Duel.QUOTES[who])

func help() -> void:
	if overlay: return
	overlay=true
	if match_data: match_data.reset_keys()
	tab=2 if stage=="battle" and 2 in pair else 0
	show_tab(tab)

func show_tab(id:int) -> void:
	tab=posmod(id,Book.TABS.size())
	var prev:=box_layer.get_node_or_null("Pause")
	if prev:
		box_layer.remove_child(prev)
		prev.queue_free()
	var dim:=UI.fill(box_layer,Rect2(0,0,1152,648),"15132cde")
	dim.name="Pause"
	dim.mouse_filter=Control.MOUSE_FILTER_STOP
	Book.draw_page(dim,tab,show_tab,resume,menu)

func resume() -> void:
	var panel:=box_layer.get_node_or_null("Pause")
	if panel: panel.queue_free()
	overlay=false

func result() -> void:
	stage="result"
	ring.fight=null
	position=Vector2.ZERO
	$Hud.queue_redraw()
	UI.clear(box_layer)
	banner("对局结束")
	var b:=UI.panel(box_layer,Rect2(364,188,424,310),"211e40")
	var win:bool=match_data.winner==0
	UI.label(b,Rect2(10,17,404,70),"%d   ︰   %d" % match_data.wins,48,UI.GOLD,true)
	var line:=("玛茜    卡了。" if win else "玛茜    再来？") if mode==0 else ("1P 获胜" if win else ("2P 获胜" if mode==2 else "电脑获胜"))
	UI.label(b,Rect2(10,93,404,44),line,23,UI.PAPER,true)
	var prize:=mode==0 and win
	UI.button(b,Rect2(28,151,368,58),"拿回显卡    E" if prize else "再来一局    E",confirm,true)
	if not prize: UI.button(b,Rect2(28,221,368,58),"重新选人",select_mode.bind(mode))

func confirm() -> void:
	if mode==0 and match_data.winner==0: hub.finish_game(true)
	else: battle()

func leave() -> void:
	if hub: hub.finish_game(false)
	else: exit_requested.emit()

func key(event:InputEventKey) -> void:
	var code:=event.keycode
	if event.pressed and code==KEY_F6:
		use_3d=not use_3d
		return
	if overlay:
		if event.pressed and code in [KEY_ESCAPE,KEY_H]: resume()
		elif event.pressed and code in [KEY_LEFT,KEY_RIGHT,KEY_TAB]: show_tab(tab+(-1 if code==KEY_LEFT else 1))
		return
	if event.pressed:
		if code==KEY_H and stage in ["battle","menu"]: help(); return
		if code==KEY_ESCAPE:
			if stage=="menu": leave()
			elif stage=="battle": help()
			elif stage=="result" and mode==0 and match_data.winner==0: confirm()
			else: menu()
			return
		match stage:
			"menu":
				if code in [KEY_1,KEY_2,KEY_3,KEY_4]: select_mode(code-KEY_1)
				elif code in [KEY_ENTER,KEY_E]: select_mode(menu_cursor)
				elif code in [KEY_DOWN,KEY_UP]:
					var start:=0 if standalone or (hub and hub.missing("gpu")) else 1
					menu_cursor=wrapi(menu_cursor+(1 if code==KEY_DOWN else -1),start,4)
					for k in range(start,4):
						var btn=box_layer.get_node("Modes/Mode"+str(k))
						btn.text=btn.text.trim_prefix("▶  ")
						if menu_cursor==k: btn.text="▶  "+btn.text
				elif code==KEY_D: cycle()
			"select":
				if code in [KEY_ENTER,KEY_E,KEY_SPACE]: pick(cursor); return
				cursor=posmod(cursor+int({KEY_UP:-4,KEY_DOWN:4,KEY_LEFT:-1,KEY_RIGHT:1}.get(code,0)),8)
				if cursor<7: pair[side]=cursor
				select()
			"result":
				if code in [KEY_ENTER,KEY_E,KEY_SPACE]: confirm(); return
	if stage=="battle":
		if lab:
			if event.pressed and lab.key(code):
				if match_data.tick==0:
					quote.hide()
					position.x=0
				$Hud.queue_redraw()
				return
			if lab.show_demo: return
		match_data.key(code,event.pressed)

# 接一个手柄时，可与键盘 1P 同玩。接两个手柄则按设备列表分配。
func _input(event: InputEvent) -> void:
	if event is not InputEventJoypadButton and event is not InputEventJoypadMotion: return
	get_viewport().set_input_as_handled()
	var pads:=Input.get_connected_joypads()
	var index:=maxi(0,pads.find(event.device))
	if index>1: return
	var seat:=0
	if mode==2 and stage=="battle": seat=1 if pads.size()<2 else index
	if lab and stage=="battle": seat=index
	if event is InputEventJoypadMotion:
		var mapping:Dictionary={JOY_AXIS_LEFT_X:[0,1],JOY_AXIS_LEFT_Y:[2,3],JOY_AXIS_TRIGGER_LEFT:[-1,14],JOY_AXIS_TRIGGER_RIGHT:[-1,11]}
		if not mapping.has(event.axis): return
		for j in 2:
			var action:int=mapping[event.axis][j]
			if action<0: continue
			var pressed:bool=event.axis_value*(-1 if j==0 else 1)>0.52
			var tag:int=event.device*20+action
			if axis_held.get(tag,false)==pressed: continue
			axis_held[tag]=pressed
			_pad(seat,action,pressed)
	else:
		var mapping:Dictionary={JOY_BUTTON_DPAD_LEFT:0,JOY_BUTTON_DPAD_RIGHT:1,JOY_BUTTON_DPAD_UP:2,JOY_BUTTON_DPAD_DOWN:3,
			JOY_BUTTON_X:4,JOY_BUTTON_Y:5,JOY_BUTTON_RIGHT_SHOULDER:6,JOY_BUTTON_A:7,JOY_BUTTON_B:8,
			JOY_BUTTON_LEFT_SHOULDER:9,JOY_BUTTON_LEFT_STICK:10,JOY_BUTTON_RIGHT_STICK:12,JOY_BUTTON_BACK:13,
			JOY_BUTTON_START:16,JOY_BUTTON_MISC1:17,JOY_BUTTON_PADDLE1:15}
		if mapping.has(event.button_index): _pad(seat,mapping[event.button_index],event.pressed)

func _pad(seat:int,action:int,pressed:bool) -> void:
	var ev:=InputEventKey.new()
	ev.pressed=pressed
	if stage=="battle" and not overlay and action!=16:
		if lab and lab.show_demo: return
		if action<16 or action==17: match_data.key(Duel.KEYS[seat][16 if action==17 else action],pressed)
		return
	var mapping:Dictionary={0:KEY_LEFT,1:KEY_RIGHT,2:KEY_UP,3:KEY_DOWN,4:KEY_D,5:KEY_H,7:KEY_ENTER,8:KEY_ESCAPE,16:KEY_ESCAPE}
	if overlay and action==8:
		if pressed: menu()
		return
	if not mapping.has(action): return
	ev.keycode=mapping[action]
	key(ev)
