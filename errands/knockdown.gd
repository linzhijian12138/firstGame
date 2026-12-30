extends Node2D

# 最后一拳只播一次。用同一条物理时间轴驱动倒地、脚步、吐痰和落点。
const Cast = preload("res://story/people.gd")
const UI = preload("res://ui.gd")
const LAND := 0.42
const SPIT := 1.21
const SPLASH := SPIT + 0.36
const END := SPLASH + 0.67
const INK := "281f40"
const PIXEL := 5.0

var runner: Node2D
var caption: Label
var side := 1.0
var time := 0.0
var start: Vector2
var ground: Vector2
var from_here: Vector2
var recoil: Vector2
var stand: Vector2
var mouth: Vector2
var spot: Vector2

func begin(hero:Node2D, target:Vector2):
	runner=hero
	from_here=hero.position
	start=target
	side=1.0 if target.x>=hero.position.x else -1.0
	# 左右都能击倒。路边也给摊开的手脚、头顶的星星留出空间。
	ground=Vector2(clampf(start.x+side*93,240,912),clampf(start.y,385,416)).round()
	stand=ground-Vector2(174*side,7)
	# 在街道尽头出拳时先借力退半步，给柚子的落地姿势让出空间。
	recoil=Vector2(stand.x-side*maxf(28,(stand.x-from_here.x)*side+9),from_here.y)
	spot=ground+Vector2(-21*side,36)
	caption=UI.label(self,Rect2(0,0,120,62),"",33,UI.PAPER,true)
	caption.add_theme_color_override("font_outline_color",Color(INK))
	caption.add_theme_constant_override("outline_size",10)
	runner.direction=Vector2(side,0)
	runner.walking=false
	runner.blink=false
	runner.queue_redraw()
	tick(0)

func tick(dt:float) -> bool:
	var last:=time
	time+=dt
	if last<LAND and time>=LAND:Settings.fx("tumble")
	if last<0.69 and time>=0.69:Settings.fx("step",0.93)
	if last<SPIT-0.18 and time>=SPIT-0.18:Settings.fx("spit")
	if last<SPLASH and time>=SPLASH:Settings.fx("splat")
	# 收拳后走近，先仰头，吐的时候向前探身。发射点用嘴在当前姿势下的位置。
	var walk:=smoothstep(0.47,0.89,time)
	var step_back:=smoothstep(0.09,0.35,time)
	runner.position=from_here.lerp(recoil,step_back).lerp(stand,walk).round()
	runner.walking=walk>0 and walk<1
	runner.step+=dt*13
	var tilt:=0.13*(1.0-smoothstep(0.13,0.25,time))
	tilt-=0.15*smoothstep(0.9,1.08,time)
	tilt+=0.42*smoothstep(1.1,SPIT,time)
	tilt-=0.27*smoothstep(SPIT+0.13,SPIT+0.42,time)
	runner.rotation=side*tilt
	runner.blink=time>=1.07 and time<SPIT+0.18
	runner.queue_redraw()
	if last<SPIT and time>=SPIT:
		mouth=stand+Vector2(side*33,-74).rotated(0.27*side)
	caption.visible=false
	if time>=LAND and time<LAND+0.39:
		_word("咚！",ground+Vector2(35*side,-155),time-LAND)
	elif time>=SPIT and time<SPIT+0.56:
		_word("呸！",stand+Vector2(side*113,-157),time-SPIT)
	queue_redraw()
	return time>=END

func _word(text:String, center:Vector2, age:float):
	caption.visible=true
	caption.text=text
	caption.position=(center-Vector2(60,31+minf(1,age*6)*18)).round()

func _box(x:float,y:float,w:float,h:float,tint:String):
	draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(tint))

func _draw():
	var fall:=clampf((time-0.075)/(LAND-0.075),0,1)
	var since:=maxf(0,time-LAND)
	var bounce:=maxf(0,1-since*4.5)*absf(sin(since*22))
	var center:=start.lerp(ground,1-pow(1-fall,2))
	draw_set_transform(center.round(),0,Vector2.ONE*PIXEL)
	var radius:=roundi(8+fall*9)
	_box(-radius,-1,radius*2,2,"39213c5a")
	_box(-radius+3,-2,radius*2-6,4,"39213c44")
	# 头、腰、靴子分别着地。落地只弹一次，最后一帧贴住地面。
	var hip:=center-Vector2(side*26*fall,55-13*fall+48*sin(PI*fall)+19*bounce)
	var angle:=PI*0.5*(fall*fall*0.46+fall*0.54)+0.12*bounce
	draw_set_transform(hip.round(),angle*side,Vector2(side,1)*PIXEL)
	_body(roundi(4*sin(PI*fall)+2*bounce),fall)
	draw_set_transform(Vector2.ZERO)
	if time>=LAND:
		_dust(since)
		_stars(since)
	if time>=SPIT:_droplets()

func _body(kick:int,fall:float):
	# 单独画摔倒的姿态，原图集自带的站立影子不能跟着身体翻转。
	for j in [-1,1]:
		var leg:int=j*3
		_box(leg-2,3,5,7,INK)
		_box(leg-1,4,3,5,"555379")
		var boot:int=leg+j*kick
		_box(mini(boot,leg)-2,6,5+kick,4,INK)
		_box(mini(boot,leg)-1,7,3+kick,2,"555379")
		_box(boot-3,9,6,4,INK)
		_box(boot-2,9,4,2,"914c55")
		_box(boot-2,11,4,1,"ffd588")
		var hand:int=j*(7+roundi(3*fall))
		_box(mini(hand,j*5)-2,-3,4+absi(hand-j*5),5,INK)
		_box(mini(hand,j*5)-1,-2,2+absi(hand-j*5),3,"fff3dc")
		_box(hand-2,-3,4,5,INK)
		_box(hand-1,-2,2,3,"ffbb91")
	_box(-6,-5,13,11,INK)
	_box(-5,-4,11,8,"b68a62")
	_box(-4,-4,9,7,"fff4dc")
	_box(-4,3,9,1,"d8aa78")
	_box(-5,-3,11,2,"e47037")
	_box(-1,-2,2,3,"ffc74c")
	# 取猫耳帽和脸，闭眼帧上画两道挤起来的眼角。
	draw_texture_rect_region(Cast.SHEET,Rect2(-16,-23,32,22),Rect2(64,Cast.YUZU*180,32,22))
	for j in [-1,1]:
		_box(-1+j*4,-8,1,1,INK)
		_box(-1+j*4,-6,1,1,INK)

func _dust(age:float):
	var u:=age/0.34
	if u>=1:return
	for j in [-1,1]:
		for k in 4:
			var at:=ground+Vector2(j*(47+k*16+u*48),-7-sin(u*PI)*(12+k*8))
			var r:=ceili((1-u)*(8+k))
			draw_rect(Rect2(at.round()-Vector2(r,r),Vector2(2*r,2*r)),Color("ffe4a4" if k%2 else "fffae4"))

func _stars(age:float):
	for i in 3:
		var a:=age*4+i*TAU/3
		var pt:=ground+Vector2(side*36+cos(a)*49,-119+sin(a)*9)
		draw_set_transform(pt.round(),0,Vector2.ONE*3)
		_box(-1,-4,3,9,INK)
		_box(-4,-1,9,3,INK)
		_box(-2,-2,5,5,"ffaa32")
		_box(0,-3,1,7,"ffea76")
		_box(-3,0,7,1,"ffea76")
		_box(0,0,1,1,"ffffff")
	draw_set_transform(Vector2.ZERO)

func _droplets():
	if time<SPLASH:
		for i in 3:
			var u:=(time-SPIT-i*0.046)/(SPLASH-SPIT)
			if u<0:continue
			var at:=mouth.lerp(spot,u)
			at.y-=4*u*(1-u)*38
			draw_set_transform(at.round(),0,Vector2.ONE*(4-i))
			_box(-3,-1,6,3,"246360")
			_box(-2,-2,4,5,"246360")
			_box(-2,-1,4,3,"b5efac")
			_box(-1,-1,2,1,"ffffff")
			if i==0:_box(1,0,1,1,"e6ffe5")
	else:
		var u:=minf(1,(time-SPLASH)*3)
		draw_set_transform(spot,0,Vector2.ONE*4)
		_box(-6,-1,12,3,"47645a")
		_box(-4,-2,8,5,"47645a")
		_box(-5,0,10,1,"91c888")
		_box(-3,-1,6,3,"b5efac")
		_box(-2,-1,3,1,"fffee3")
		if u<1:
			for j in [-1,1]:
				for k in 3:
					_box(j*(3+u*(6+3*k)),-(4+k*2)*sin(u*PI),2,2,"f3ffdc")
	draw_set_transform(Vector2.ZERO)
