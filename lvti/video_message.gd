extends CanvasLayer

const UI = preload("res://ui.gd")
const Actor = preload("res://lvti/actor.gd")
const Quest = preload("res://case_quest.gd")
const Inventory = preload("res://inventory.gd")
const CLIP := preload("res://assets/lvti/share.ogv")
const SCREEN := Rect2(36,31,306,540)
# 竖屏原片 544 × 960，大图按游戏窗口高度等比居中，坐标相对手机面板。
const LARGE_SCREEN := Rect2(249.4, -17, 367.2, 648)
enum Mode { CLOSED, COVER, PLAYING, PAUSED, FINISHED, REWARDED }

@onready var quest: Quest = $"../CaseQuest"
@onready var lvti: Actor = $"../Lvti"
var mode := Mode.CLOSED
var movie := VideoStreamPlayer.new()
var thumbnail := Button.new()
var zoom: Button
var backdrop: ColorRect
var enlarged := false
var panel: Control
var cover: Control
var illustration: TextureRect
var cover_line: Label
var summary: Label
var timer: Label
var bar: ColorRect
var play: Button
var mute: Button
var like: Button
var heart: Control
var reply: Label
var prompt: Label
var muted := false
var elapsed := 0.0
var pop := 0.0
var music_paused := false
var air_paused := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	set_process(false)
	lvti.activated.connect(_open)
	UI.fill(self,Rect2(0,0,1152,648),"0d1320b8").mouse_filter = Control.MOUSE_FILTER_STOP
	panel = UI.panel(self,Rect2(143,17,866,614),"193f43")
	_build_phone()
	_build_chat()
	_build_viewer()

func _picture(parent: Control, rect: Rect2, tex: Texture2D) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	UI.attach(pic,parent,rect)
	return pic

func _build_phone() -> void:
	UI.panel(panel,Rect2(19,14,340,582),"201d30")
	UI.attach(movie,panel,SCREEN)
	# 手机框和封面仍沿用像素美术，视频本身保留原片颜色和分辨率。
	movie.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	movie.expand = true
	movie.loop = false
	# 无声的自动化环境不初始化声轨，避免音频时钟拖慢固定帧率测试。
	if DisplayServer.get_name()=="headless":
		movie.audio_track = -1
	movie.stream = CLIP
	movie.finished.connect(_finished)
	cover = UI.fill(panel,SCREEN,"cb5c50")
	cover.clip_contents = true
	cover.draw.connect(_draw_cover)
	UI.label(cover,Rect2(0,36,306,48),"大   吉",32,"ffefb6",true)
	illustration = _picture(cover,Rect2(-9,89,324,288),Actor.art(0,3))
	cover_line = UI.label(cover,Rect2(3,411,300,62),"",23,UI.PAPER,true)
	UI.attach(thumbnail,panel,SCREEN)
	thumbnail.flat = true
	thumbnail.focus_mode = Control.FOCUS_NONE
	thumbnail.mouse_filter = Control.MOUSE_FILTER_STOP
	thumbnail.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for key in ["normal","pressed","focus","hover"]:
		thumbnail.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	thumbnail.pressed.connect(_toggle_play)
	UI.fill(panel,Rect2(36,576,306,6),"583643")
	bar = UI.fill(panel,Rect2(36,576,0,6),UI.GOLD)

func _draw_cover() -> void:
	# 用整数像素画驴踢的手机封面。点开才会出现视频第一帧。
	for i in 18:
		cover.draw_rect(Rect2(0,i*30,306,30),Color("c95054").lerp(Color("ffad65"),i/17.0))
	for j in 46:
		var y := j*6-138
		var w := floorf(sqrt(maxf(0.0,138*138-y*y))/6)*6
		cover.draw_rect(Rect2(153-w,224+y,2*w,6),Color("f7bc6b"))
	for cloud in [[-34,76],[220,120],[-40,310],[231,312]]:
		for i in [0,1,2]:
			cover.draw_rect(Rect2(cloud[0]+i*18,cloud[1]+i*12,112-27*i,6),Color("ffe2a4"))
	for star in [Vector2(48,126),Vector2(250,82),Vector2(81,61),Vector2(256,291),Vector2(39,260)]:
		cover.draw_rect(Rect2(star-Vector2(3,9),Vector2(6,18)),Color(UI.PAPER))
		cover.draw_rect(Rect2(star-Vector2(9,3),Vector2(18,6)),Color(UI.PAPER))
	for j in 16:
		var h := (j*11)%5*6
		cover.draw_rect(Rect2(j*20,385-h,20,190+h),Color("a34252"))
		cover.draw_rect(Rect2(j*20,409-h,20,170+h),Color("702e48"))

func _bubble(y: int, width: int, words: String, mine := false) -> Label:
	var x := 832-width if mine else 392
	var color := "ffe5a5" if mine else "2d6460"
	UI.fill(panel,Rect2(x+5,y,width-10,52),color)
	UI.fill(panel,Rect2(x,y+5,width,42),color)
	UI.fill(panel,Rect2(x+width if mine else x-6,y+13,6,9),color)
	return UI.label(panel,Rect2(x+17,y,width-29,52),words,20,UI.INK if mine else UI.PAPER)

func _build_chat() -> void:
	_picture(panel,Rect2(375,20,90,80),Actor.art(0,3))
	UI.label(panel,Rect2(480,25,156,38),"驴踢",26,UI.GOLD)
	summary = UI.label(panel,Rect2(481,61,200,28),"视频消息",17,UI.MINT)
	UI.button(panel,Rect2(696,38,134,46),"Esc   返回",_close)
	UI.fill(panel,Rect2(386,110,446,3),"31625c")
	_bubble(134,299,"你捡着一块固态？",true)
	_bubble(201,165,"嗯 路边")
	reply = _bubble(264,278,"看完点个赞就给你")
	UI.fill(panel,Rect2(386,343,446,3),"31625c")
	timer = UI.label(panel,Rect2(389,356,205,35),"",19,UI.MINT)
	prompt = UI.label(panel,Rect2(586,356,248,35),"",17,UI.PAPER,true)
	play = UI.button(panel,Rect2(388,402,243,60),"",_play_or_close,true)
	mute = UI.button(panel,Rect2(645,402,185,60),"",_toggle_sound)
	like = UI.button(panel,Rect2(388,479,442,88),"",_like)
	like.add_theme_font_size_override("font_size",22)
	heart = Control.new()
	UI.attach(heart,like,Rect2(52,41,1,1))
	heart.draw.connect(_draw_heart)
	for key in ["normal","hover","pressed","disabled"]:
		var style := like.get_theme_stylebox(key).duplicate() as StyleBoxFlat
		style.bg_color = Color("305255" if key=="disabled" else ("ad3c52" if key=="normal" else "d65260"))
		style.border_color = Color("42716c" if key=="disabled" else "ff9c74")
		like.add_theme_stylebox_override(key,style)

func _build_viewer() -> void:
	zoom = UI.button(panel,Rect2(645,352,185,43),"F   放大",_toggle_size)
	backdrop = UI.fill(panel,Rect2(-143,-17,1152,648),"0d1725")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_picture(backdrop,Rect2(94,240,108,96),Actor.art(0,3))
	UI.label(backdrop,Rect2(212,254,132,38),"驴踢",25,UI.GOLD)
	UI.label(backdrop,Rect2(212,291,140,30),"视频消息",17,UI.MINT)
	UI.fill(backdrop,Rect2(78,386,236,6),"374556")
	UI.label(backdrop,Rect2(846,426,236,36),"Esc   返回聊天",17,UI.MINT,true)
	backdrop.hide()
	zoom.hide()
	# 只更改布局，播放器不离开场景树。切换时不中断声音，也不会重置观看进度。
	for widget in [movie,thumbnail,bar,timer,play,mute,zoom]:
		panel.move_child(widget,-1)

func _fit(widget:Control, area:Rect2) -> void:
	widget.position = area.position
	widget.size = area.size

func _toggle_size() -> void:
	if mode in [Mode.PLAYING,Mode.PAUSED]:
		_set_large(not enlarged)

func _set_large(value:bool) -> void:
	if enlarged == value: return
	enlarged = value
	backdrop.visible = value
	_fit(movie,LARGE_SCREEN if value else SCREEN)
	_fit(thumbnail,LARGE_SCREEN if value else SCREEN)
	_fit(timer,Rect2(-65,322,236,40) if value else Rect2(389,356,205,35))
	timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if value else HORIZONTAL_ALIGNMENT_LEFT
	bar.position = Vector2(-65,369) if value else Vector2(36,576)
	_fit(play,Rect2(712,192,218,56) if value else Rect2(388,402,243,60))
	_fit(mute,Rect2(712,264,218,56) if value else Rect2(645,402,185,60))
	_fit(zoom,Rect2(712,336,218,56) if value else Rect2(645,352,185,43))
	zoom.text = "F   缩小" if value else "F   放大"
	_clock()

func _draw_heart() -> void:
	var ready := quest.video_liked() or mode==Mode.FINISHED
	var color := Color("ff7265" if ready else "749994")
	for y in 9:
		var width: int = [2,4,5,5,4,3,2,1,0][y]
		if y<2:
			for side in [-1,1]:
				heart.draw_rect(Rect2(side*12-2*width,(y-4)*4,width*4,4),color)
		else:
			heart.draw_rect(Rect2(-4*width-2,(y-4)*4,8*width+4,4),color)
	heart.draw_rect(Rect2(-14,-8,8,4),Color(UI.PAPER if ready else "b4ccc0"))
	if pop>0:
		for i in 8:
			var pos := Vector2.RIGHT.rotated(i*PI/4)*(23+12*(1-pop))
			heart.draw_rect(Rect2(pos.round(),Vector2(4,4)),Color(UI.GOLD,pop))

func _open() -> void:
	if get_tree().paused or Travel.busy or Travel.indoors:
		return
	if quest.stage==Quest.Stage.OFFER:
		$"../Life".say("昨晚群里那条他还在看。先去公司报到。")
		return
	get_tree().paused = true
	elapsed = 0
	pop = 0
	music_paused = Settings.music.stream_paused
	air_paused = Settings.air.stream_paused
	show()
	set_process(true)
	Settings.fx("ui")
	mode = Mode.FINISHED if quest.video_watched or quest.video_liked() else Mode.COVER
	_refresh()

func _close() -> void:
	if not visible:
		return
	_set_large(false)
	mode = Mode.CLOSED
	movie.stop()
	movie.paused = false
	_background(false)
	hide()
	set_process(false)
	get_tree().paused = false

func _background(quiet: bool) -> void:
	Settings.music.stream_paused = quiet or music_paused
	Settings.air.stream_paused = quiet or air_paused

func _input(event: InputEvent) -> void:
	if not visible or event is not InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	if event.is_action_pressed("ui_cancel"):
		if enlarged: _set_large(false)
		else: _close()
	elif event.keycode==KEY_F:
		_toggle_size()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if not like.disabled:
			_like()
		else:
			_play_or_close()
	elif event.keycode==KEY_M:
		_toggle_sound()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		movie.stop()
		return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode==Mode.PLAYING:
		_toggle_play()

func _toggle_sound() -> void:
	muted = not muted
	_sound()

func _sound() -> void:
	mute.text = "M   开声音" if muted else "M   静音"
	movie.volume_db = -80.0 if muted else -4.0

func _play_or_close() -> void:
	if mode==Mode.REWARDED:
		_close()
	else:
		_toggle_play()

func _toggle_play() -> void:
	match mode:
		Mode.PLAYING:
			movie.paused = true
			mode = Mode.PAUSED
		Mode.PAUSED:
			movie.paused = false
			mode = Mode.PLAYING
		Mode.COVER,Mode.FINISHED,Mode.REWARDED:
			movie.paused = false
			movie.show()
			movie.play()
			if not movie.is_playing():
				cover_line.text = "播放失败，点此重试"
				return
			mode = Mode.PLAYING
		_:
			return
	_background(true)
	_refresh()

func _finished() -> void:
	# 只有实际播完才会收到 finished，关闭、暂停和界面倒计时都不能发奖。
	if mode!=Mode.PLAYING:
		return
	_background(false)
	quest.finish_video()
	mode = Mode.FINISHED
	_refresh()

func _like() -> void:
	if mode != Mode.FINISHED or not quest.like_video():
		return
	mode = Mode.REWARDED
	pop = 1.0
	_refresh()

func _refresh() -> void:
	var playing := mode in [Mode.PLAYING,Mode.PAUSED]
	if not playing: _set_large(false)
	zoom.visible = playing
	prompt.visible = not playing
	var liked := quest.video_liked()
	cover.visible = not playing
	movie.visible = playing
	like.disabled = mode!=Mode.FINISHED or liked
	heart.queue_redraw()
	heart.scale = Vector2.ONE
	illustration.texture = Inventory.icon("ssd") if mode==Mode.REWARDED else Actor.art(0,3)
	illustration.size = Vector2(224,224) if mode==Mode.REWARDED else Vector2(324,288)
	cover_line.text = "点开看看" if mode==Mode.COVER else "看完了"
	summary.text = "视频消息"
	reply.text = "看完点个赞就给你"
	play.text = "E   播放视频"
	like.text = "看完再点赞"
	prompt.text = "点左边播放"
	if playing:
		play.text = "E   暂停" if mode==Mode.PLAYING else "E   继续播放"
	elif mode==Mode.FINISHED:
		play.text = "再看一遍"
		like.text = "E   点赞"
		prompt.text = "点下面的心"
		summary.text = "已看完"
		reply.text = "赞呢？"
	if liked:
		like.text = "已赞   1"
		summary.text = "已点赞"
		reply.text = "喏"
		if not playing:
			play.text = "E   再看一遍"
			cover_line.text = "点开重播"
			prompt.text = "固态给过了"
	if mode==Mode.REWARDED:
		play.text = "E   返回"
		cover_line.text = "固态硬盘  ×  1"
		prompt.text = "固态硬盘到手"
	_sound()
	_clock()

func _clock() -> void:
	var duration := movie.get_stream_length()
	var seconds := 0.0
	if mode in [Mode.PLAYING,Mode.PAUSED]:
		seconds = movie.stream_position
	elif mode!=Mode.COVER:
		seconds = ceilf(duration)
	timer.text = "00:%02d   /   00:%02d" % [floori(seconds),ceili(duration)]
	bar.size.x = roundf((236.0 if enlarged else SCREEN.size.x)*clampf(seconds/maxf(duration,0.01),0,1))

func _process(delta: float) -> void:
	elapsed += delta
	if mode == Mode.PLAYING:
		_clock()
	if cover.visible:
		var anchor := Vector2(41,116) if mode==Mode.REWARDED else Vector2(-9,89)
		illustration.position = anchor + Vector2(0,roundf(sin(elapsed*3)*3))
	if pop>0:
		pop = maxf(0,pop-delta*1.75)
		heart.scale = Vector2.ONE*(1.0+0.28*sin(PI*pop))
		heart.queue_redraw()
