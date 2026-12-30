extends CanvasLayer

const UI = preload("res://ui.gd")
const CONFIG := "user://preferences.cfg"
const SIZES := [Vector2i(960,540),Vector2i(1152,648),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]
var config := ConfigFile.new()
var volume := [74,58,78]
var window := 1
var fullscreen := false
var size_key: Button
var full_key: Button
var music := AudioStreamPlayer.new()
var air := AudioStreamPlayer.new()
var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var closing := false

func _ready() -> void:
	get_window().title="罐头历险记"
	get_tree().auto_accept_quit = false
	layer = 30
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	if config.load(CONFIG) == OK:
		for i in 3:
			var n: Variant = config.get_value("volume",str(i),volume[i])
			if n is int:
				volume[i] = clampi(n,0,100)
		var res: Variant = config.get_value("window","index",1)
		window = clampi(res,0,SIZES.size()-1) if res is int else 1
		fullscreen = config.get_value("window","full",false) == true
		_apply_window()
	_setup_audio()
	Travel.location_changed.connect(func(): fx("door"))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		finish()

func finish() -> void:
	if closing:
		return
	closing = true
	get_tree().paused = true
	# 循环声音先停下来，给音频线程留出混音缓冲区的释放时间。
	_stop_audio()
	var until := Time.get_ticks_msec() + 160
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	get_tree().quit()

func _stop_audio() -> void:
	for voice in voices:
		if is_instance_valid(voice):
			voice.stop()
	music.stop()
	air.stop()

func _setup_audio() -> void:
	add_child(music)
	add_child(air)
	for i in 6:
		var voice := AudioStreamPlayer.new()
		voices.append(voice)
		add_child(voice)
	for id in ["theme","village","step","door","ui","item","tumble","spit","splat"]:
		var path: String = "res://assets/audio/"+id+".wav"
		if ResourceLoader.exists(path):
			sounds[id] = load(path)
	for pair in [[music,"theme"],[air,"village"]]:
		if sounds.has(pair[1]):
			var loop: AudioStreamWAV = sounds[pair[1]]
			loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
			loop.loop_end = int(loop.get_length()*loop.mix_rate)
			pair[0].stream = loop
			if DisplayServer.get_name() != "headless":
				pair[0].play()
	_mix()

func _mix() -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.00001,volume[0]*0.01)))
	music.volume_db = linear_to_db(maxf(0.00001,volume[1]*0.01))-6
	air.volume_db = linear_to_db(maxf(0.00001,volume[2]*0.01))-10

func fx(id: String, pitch := 1.0, gain := 0.0) -> void:
	if closing or not sounds.has(id) or volume[2]==0 or DisplayServer.get_name()=="headless":
		return
	var voice := voices[cursor]
	cursor = (cursor+1)%voices.size()
	voice.stream = sounds[id]
	voice.pitch_scale = pitch
	voice.volume_db = linear_to_db(volume[2]*0.01) + gain - 6
	voice.play()

func _apply_window() -> void:
	if DisplayServer.get_name()=="headless":
		return
	var root := get_window()
	if fullscreen:
		root.mode = Window.MODE_FULLSCREEN
	else:
		root.mode = Window.MODE_WINDOWED
		root.size = SIZES[window]
		root.move_to_center()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		if event.is_action_pressed("ui_cancel"):
			_close()
		get_viewport().set_input_as_handled()

func open() -> void:
	if visible:
		return
	show()
	var shade := UI.fill(self,Rect2(0,0,1152,648),"171328ce")
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var card := UI.panel(self,Rect2(280,75,592,498))
	UI.label(card,Rect2(39,21,374,55),"声音与画面",27,UI.GOLD)
	for i in 3:
		var y := 91 + 53*i
		UI.label(card,Rect2(40,y,107,42),["总音量","背景音乐","环境与音效"][i],18)
		var num := UI.label(card,Rect2(494,y,67,42),str(volume[i]),18,UI.MINT,true)
		var slider := HSlider.new()
		UI.attach(slider,card,Rect2(170,y,312,42))
		slider.mouse_filter = Control.MOUSE_FILTER_STOP
		slider.value = volume[i]
		slider.value_changed.connect(_volume.bind(i,num))
		slider.drag_ended.connect(func(_changed): fx("ui"))
	UI.label(card,Rect2(40,268,120,50),"显示模式")
	full_key = UI.button(card,Rect2(176,268,359,50),"", _toggle)
	UI.label(card,Rect2(40,332,120,50),"窗口分辨率")
	size_key = UI.button(card,Rect2(176,332,359,50),"", _resolution)
	_labels()
	UI.button(card,Rect2(157,409,278,58),"保存并返回   Esc",_close,true)

func _volume(value: float,i: int,num: Label) -> void:
	volume[i] = roundi(value)
	num.text = str(volume[i])
	_mix()

func _toggle() -> void:
	fullscreen = not fullscreen
	_apply_window()
	_labels()

func _resolution() -> void:
	window = (window+1)%SIZES.size()
	if not fullscreen:
		_apply_window()
	_labels()

func _labels() -> void:
	full_key.text = "全屏    ›" if fullscreen else "窗口    ›"
	size_key.text = "%d × %d    ›" % [SIZES[window].x, SIZES[window].y]

func _close() -> void:
	for i in 3:
		config.set_value("volume",str(i),volume[i])
	config.set_value("window","index",window)
	config.set_value("window","full",fullscreen)
	if config.save(CONFIG)!=OK:
		full_key.text = "偏好未写入，请检查权限"
		return
	fx("ui")
	hide()
	for child in get_children():
		if child is Control:
			child.queue_free()

func archive_save() -> bool:
	var source := Travel.SAVE_PATH
	if not FileAccess.file_exists(source):
		return true
	var name := "user://backup-%d-%d.json" % [Time.get_unix_time_from_system(),Time.get_ticks_usec()]
	if FileAccess.file_exists(name):
		return false
	return DirAccess.rename_absolute(source,name)==OK
