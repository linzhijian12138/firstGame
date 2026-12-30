extends Control

# 最后一句从对白原位移到画面中间，等字停稳了再显出 END。
# 演出跟着暂停层走，离开时一起释放，不在地图上留下计时器。
const UI = preload("res://ui.gd")
const HOLD := 0.9
const ZOOM_END := 2.05
const FADE_IN := 2.45
const FADE_END := 4.35
const RETURN_AT := 4.85
const TYPE_SIZE := 120
const ORIGIN := Vector2(365,520)
const FOCUS := Vector2(607,267)
const LETTERS := [
	[31,16,16,30,16,16,31],
	[17,25,25,21,19,19,17],
	[28,18,17,17,17,18,28],
]

var seconds := 0.0
var progress := 0.0
var end_alpha := 0.0
var card: Control
var line: Label
var hint: Label

func begin(dialogue: Control) -> void:
	card = dialogue
	line = UI.label(self,Rect2(0,0,740,188),"良心企业。",TYPE_SIZE,UI.PAPER,true)
	# 只在运动中对大字做缩小采样，避免细笔画在移动时断开。
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	line.pivot_offset = line.size / 2
	line.add_theme_color_override("font_outline_color", Color("201933"))
	line.add_theme_color_override("font_shadow_color", Color("a05236"))
	line.add_theme_constant_override("outline_size",9)
	line.add_theme_constant_override("shadow_offset_x",0)
	line.add_theme_constant_override("shadow_offset_y",8)
	line.add_theme_constant_override("shadow_outline_size",5)
	hint = UI.label(self,Rect2(396,568,360,44),"按 E 继续逛逛",17,"e5d2b8",true)
	_update_frame()

func ready_to_leave() -> bool:
	return seconds >= RETURN_AT

func _process(delta: float) -> void:
	seconds += delta
	_update_frame()
	if seconds >= RETURN_AT + 0.5:
		set_process(false)

func _update_frame() -> void:
	progress = smoothstep(HOLD,ZOOM_END,seconds)
	end_alpha = smoothstep(FADE_IN,FADE_END,seconds)
	card.modulate.a = 1.0 - smoothstep(HOLD,1.55,seconds)
	line.position = ORIGIN.lerp(FOCUS,progress).round() - line.pivot_offset
	line.scale = Vector2.ONE * lerpf(26.0 / TYPE_SIZE,1.0,progress)
	if progress == 1.0:
		line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hint.modulate.a = smoothstep(RETURN_AT,RETURN_AT+0.5,seconds)
	queue_redraw()

func _draw() -> void:
	if progress <= 0.0: return
	var dim := Color("0c1023")
	dim.a = 0.52 * progress
	draw_rect(Rect2(Vector2.ZERO,size),dim)
	var bar := roundf(72 * progress)
	draw_rect(Rect2(0,0,size.x,bar),Color("0a0e1c"))
	draw_rect(Rect2(0,size.y-bar,size.x,bar),Color("0a0e1c"))
	if end_alpha <= 0.0: return

	# 用五乘七点阵，保持三个字母的像素边缘清晰。
	var mint := Color(UI.MINT,end_alpha)
	for index in LETTERS.size():
		for y in 7:
			for x in 5:
				if LETTERS[index][y] & (16 >> x):
					draw_rect(Rect2(513+index*48+x*6,388+y*6,6,6),mint)
	var gold := Color(UI.GOLD,end_alpha*0.86)
	for side in [-1,1]:
		var distance := roundf(78 + 14 * end_alpha)
		var x: float = 576 + side * distance
		for y in range(-2,3):
			var w := 3 - absi(y)
			draw_rect(Rect2(x-w*2,407+y*4,4*w,4),gold)
		var edge: float = x+side*14
		var length := roundf(76*end_alpha)
		draw_rect(Rect2(edge-length if side<0 else edge,408,length,2),gold)
