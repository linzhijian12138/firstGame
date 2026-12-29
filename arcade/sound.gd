extends Node
# 短促的非音乐音效在载入街机时生成一次，打击帧只负责播放。
var clips:={}
var tracks: Array[AudioStreamPlayer]=[]
var idx:=0
var voice:=""
var zh:=""
var speaking:=false
var next_voice_ms:=0
const EVENTS:={"veil":[.18,.15,782],"precise":[.43,.14,2419],"impact":[.38,.52,145],"charge":[.07,.13,1350],"shot":[.18,.31,695],"last":[.38,.47,118],"swing":[.09,0.15,360],"hit":[.13,0.50,185],"heavy":[.23,0.64,115],"parry":[.27,0.06,1740],"block":[.13,0.34,780],"rush":[.21,0.29,450],"super":[.42,0.08,720],"ko":[.5,0.43,175]}

func _ready() -> void:
	if DisplayServer.get_name()=="headless": return
	for i in 6:
		var track:=AudioStreamPlayer.new()
		tracks.append(track)
		add_child(track)
	for event in EVENTS: clips[event]=make_fx(EVENTS[event])
	# 使用 Windows 本机的朗读功能。没装对应语言包也可用屏幕字幕。
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var a:=DisplayServer.tts_get_voices_for_language("en")
		var b:=DisplayServer.tts_get_voices_for_language("zh")
		if a.size()>0: voice=a[0]
		if b.size()>0: zh=b[0]

func make_fx(params:Array) -> AudioStreamWAV:
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=22050
	var size:=int(params[0]*stream.mix_rate)
	var buffer:=PackedByteArray()
	buffer.resize(size*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=size
	for i in size:
		var t:=float(i)/size
		var pitch:float=params[2]*(1.0-.44*t)
		var body:=sin(TAU*pitch*i/stream.mix_rate)
		var sample:float=lerpf(body,rng.randf_range(-1.0,1.0),params[1])
		buffer.encode_s16(i*2,int(sample*minf(1.0,t*38)*exp(-5*t)*27000))
	stream.data=buffer
	return stream

func play(kind:String) -> void:
	if tracks.is_empty() or not clips.has(kind) or Settings.volume[2]==0: return
	var track:=tracks[idx%6]
	idx+=1
	track.volume_db=linear_to_db(Settings.volume[2]*0.01)-6
	track.stream=clips[kind]
	track.play()

func speak(words:String,english:=false) -> void:
	var speaker:=voice if english else zh
	var vol:=int(Settings.volume[0]*Settings.volume[2]*.008)
	# 快速换人或连续重击时不反复终止系统朗读。语音忙时仍立即更新字幕。
	var now:=Time.get_ticks_msec()
	if speaker=="" or vol<=0 or now<next_voice_ms: return
	if DisplayServer.tts_is_speaking(): return
	next_voice_ms=now+450
	speaking=true
	DisplayServer.tts_speak(words,speaker,vol,0.91 if english else 1.05,1.2,0,false)

func _exit_tree() -> void:
	if speaking: DisplayServer.tts_stop()
