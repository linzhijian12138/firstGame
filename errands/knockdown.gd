extends Node2D

# 落地后留出一小段时间展示晕倒动作，再自动回到街上。
const Cast = preload("res://story/people.gd")
const LAND := 0.42
const END := LAND + 0.9
const INK := "281f40"
const PIXEL := 5.0

var runner: Node2D
var side := 1.0
var time := 0.0
var start: Vector2
var ground: Vector2
var from_here: Vector2
var recoil: Vector2

func begin(hero:Node2D, target:Vector2):
	runner=hero
	from_here=hero.position
	start=target
	side=1.0 if target.x>=hero.position.x else -1.0
	# 左右都能击倒。路边也给摊开的手脚、头顶的星星留出空间。
	ground=Vector2(clampf(start.x+side*93,240,912),clampf(start.y,385,416)).round()
	# 收拳后只后撤，不再向倒地位置走近。靠墙时给摔倒的手脚让出空间。
	var gap:=(ground.x-from_here.x)*side
	recoil=from_here-Vector2(side*maxf(12,193-gap),0)
	runner.direction=Vector2(side,0)
	runner.walking=false
	runner.blink=false
	runner.queue_redraw()
	tick(0)

func tick(dt:float) -> bool:
	var last:=time
	time+=dt
	if last<LAND and time>=LAND:Settings.fx("tumble")
	runner.position=from_here.lerp(recoil,smoothstep(0.09,0.35,time)).round()
	runner.rotation=side*0.13*(1.0-smoothstep(0.13,0.25,time))
	queue_redraw()
	return time>=END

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
