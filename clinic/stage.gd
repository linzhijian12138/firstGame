extends Node2D

const Route = preload("res://clinic/route.gd")
const CLINIC := preload("res://assets/clinic/clinic.png")
const RIDGE := preload("res://assets/clinic/ridge.png")
const CASE := preload("res://assets/clinic/luggage.png")
const People = preload("res://story/people.gd")
const HERO := preload("res://assets/player_frames.tres")
const INK := Color("291e37")
const GOLD := Color("ffcd60")
const MINT := Color("69f1c4")
const RED := Color("ff5e54")
const PAPER := Color("ffedb2")
const SHADOW := Color("291c3d80")
const FACE := ["down", "down_right", "right", "up_right", "up", "up_right", "right", "down_right"]

var route: Route
var outside := false
var elapsed := 0.0
var entering := false
var hesitation := false
var completed := false

func _ready() -> void:
	scale = Vector2(3,3)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	if outside:
		_draw_hill()
	else:
		_draw_clinic()

func _rect(x: float,y: float,w: int,h: int, color: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h), color)

func _shadow(pos: Vector2) -> void:
	_rect(pos.x-10,pos.y-1,20,3,SHADOW)
	_rect(pos.x-7,pos.y-2,14,5,SHADOW)

func _player(at: Vector2, facing: int, step: int) -> void:
	_shadow(at)
	var action: String = ("walk_" if step >= 0 else "idle_") + FACE[facing]
	var tex: Texture2D = HERO.get_frame_texture(action, maxi(0,step) % HERO.get_frame_count(action))
	draw_set_transform(at.round(), 0, Vector2(-1 if facing>=5 else 1, 1))
	draw_texture(tex, Vector2(-16,-34))
	draw_set_transform(Vector2.ZERO)

func _doctor(at: Vector2, facing: int, frame: int, jump := 0.0) -> void:
	_shadow(at)
	draw_set_transform((at-Vector2(0,jump)).round(),0,Vector2(-1 if facing>4 else 1,1))
	draw_texture(People.frame(2,facing,frame),Vector2(-16,-34))
	draw_set_transform(Vector2.ZERO)

func _sweat(pos: Vector2, t: float) -> void:
	for i in 4:
		var f := fposmod(t*1.4+i*0.26,1)
		if f>0.87:
			continue
		var x: float = pos.x+[-13,11,5,-8][i]
		var y := pos.y-32+roundf(f*7) - (4 if i>1 else 0)
		_rect(x-1,y,3,6,INK)
		_rect(x-2,y+2,5,3,INK)
		_rect(x,y+1,1,4,Color("8afffc"))
		_rect(x-1,y+2,3,3,Color("42bce6"))
		_rect(x-1,y+2,1,2,PAPER)

func _draw_clinic() -> void:
	var t := elapsed
	draw_texture(CLINIC,Vector2(-16,-16))
	var progress := smoothstep(0.35,1.87,t) if entering else 1.0
	var shock := t-1.9 if entering else 4.0
	var jump := 10.0*sin(shock/0.42*PI) if shock>0 and shock<0.42 else 0.0
	var step := int(t*11)%8
	var pos := Vector2(212-24*progress,96+29*progress).round()
	var facing := 7
	if entering:
		facing = 3 if t<0.31 else (1 if t>1.03 and t<1.39 else 7)
	if hesitation:
		facing = 6 if t<0.45 else (0 if t<1.18 else 7)
	var frame := 3 if fposmod(t,2.1)>1.95 else 1
	if entering and progress>0 and progress<1:
		frame = 4+step
	_doctor(pos,facing,frame,jump)
	_sweat(pos-Vector2(0,jump),t)
	if shock>=0 and shock<1.1:
		var y := pos.y-44-jump
		_rect(pos.x-2,y,5,9,INK)
		_rect(pos.x-1,y+1,3,6,GOLD)
		_rect(pos.x-2,y+9,5,4,INK)
		_rect(pos.x-1,y+10,3,2,GOLD)
		for i in 3:
			draw_line(pos+Vector2(9+i*3,-31-i*2-jump),pos+Vector2(10+i*4,-35-i*2-jump),GOLD,1)
	var slide := 1.0-pow(1.0-clampf((shock-0.1)/0.98,0,1),2)
	var box := (pos+Vector2(12-58*slide,16+8*slide)).round()
	draw_texture(CASE,box-Vector2(16,30))
	if shock<0.02:
		var wrist := box-Vector2(5,28)
		draw_line(pos+Vector2(2,-7),wrist,INK,4)
		draw_line(pos+Vector2(2,-7),wrist,PAPER,2)
		_rect(wrist.x-1,wrist.y-1,3,3,Color("ffd3ad"))
	if not entering or t>1.55:
		var a := smoothstep(1.55,2.59,t) if entering else 1.0
		_player(Vector2(71+41*a,172-27*a),3,step if a<1 else -1)
	if hesitation:
		for i in mini(3,1+int(t*3)):
			_rect(pos.x-5+i*5,pos.y-43,3,3,PAPER)

func _camera(i: int) -> void:
	var at := route.origin(i).round()
	var dx := sin(-route.angle(i))
	var light := RED if route.lit and absf(at.x-route.position.x)<107 else GOLD
	_shadow(at)
	_rect(at.x-2,at.y-19,5,19,INK)
	_rect(at.x-1,at.y-18,2,17,Color("547593"))
	_rect(at.x-5,at.y-3,11,4,INK)
	_rect(at.x-4,at.y-3,9,2,Color("73909b"))
	_rect(at.x-7,at.y-24,15,10,INK)
	_rect(at.x-6,at.y-23,13,8,Color("728da8"))
	_rect(at.x-6,at.y-23,13,2,Color("e5e5c5"))
	var lens := at+Vector2(roundf(dx*5),-17)
	_rect(lens.x-3,lens.y-3,7,7,INK)
	_rect(lens.x-2,lens.y-2,5,5,light)
	_rect(lens.x-1,lens.y-1,2,2,PAPER)
	_rect(at.x-1,at.y-27,3,3,RED if route.lit else MINT)

func _goal() -> void:
	var at := Route.GOAL
	var dug := route.digging
	var bright := route.at_goal()
	var tint := MINT if bright else GOLD
	draw_set_transform(at,0,Vector2(1,0.5))
	draw_circle(Vector2.ZERO,19,Color(tint,0.17))
	for j in 12:
		var a := TAU*j/12.0 + route.time*0.35
		draw_arc(Vector2.ZERO,19,a,a+0.33,5,tint,1.4)
	draw_set_transform(Vector2.ZERO)
	if not completed:
		var y := at.y-19+roundf(2.0*sin(route.time*4))
		for i in 6:
			_rect(at.x-5+i,y+i,11-i*2,1,tint)
	if dug>0:
		_rect(at.x-13,at.y-3,26,7,Color("502d34"))
		_rect(at.x-9,at.y-5,18,11,Color("482937"))

func _mound(at: Vector2, dug: float) -> void:
	if dug<0.33:
		return
	var h := mini(9,roundi(14.0*(dug-0.33)))
	for i in h:
		_rect(at.x-15+i,at.y+4-i,31-2*i,1,Color("62383b") if i<3 else Color("955134"))
		if i>3:
			_rect(at.x-12+i,at.y+4-i,5,1,Color("ce8553"))
	if h>=8:
		_rect(at.x,at.y-10,1,6,Color("317447"))
		_rect(at.x-3,at.y-9,3,2,MINT)
		_rect(at.x+1,at.y-11,3,2,Color("adcf4b"))
	elif h>0:
		for i in 9:
			var f := fposmod(dug*4+i/9.0,1.0)
			_rect(at.x+(18*f+3)*(-1 if i%2 else 1),at.y-sin(f*PI)*10,2,2,Color("d9a059"))

func _carriers() -> void:
	var p := route.position.round()
	var dig := route.digging
	var step := int(route.motion)%8
	var bob := int(route.moving and step in [1,2,5,6])
	var dest := p.lerp(Route.GOAL, smoothstep(0,0.3,dig))
	var spread := 23+roundf(dig*2)
	var left := dest-Vector2(spread,0)
	var right := dest+Vector2(spread,0)
	var direction := route.facing
	var idle := not route.moving
	if completed:
		_player(left,1,-1)
		_doctor(right,7,1 if fposmod(elapsed,2.0)<1.9 else 3)
		return
	_player(left,2 if dig>0 else direction,-1 if idle else step)
	_doctor(right,6 if dig>0 else direction,(2 if dig>0 else 1) if idle else 4+((step+4)%8))
	if dig<0.82:
		# 箱子平抬，两侧提手随步伐一起摆动，下落时从上到下裁切。
		var pos := (dest-Vector2(14,16+bob-roundf(7*minf(1,dig*2.7)))).round()
		var remaining := maxi(1,14-roundi(maxf(0,dig-0.3)*26))
		_rect(dest.x-14,dest.y-1,28,3,SHADOW)
		_rect(pos.x,pos.y,28,remaining,INK)
		if remaining>2:
			_rect(pos.x+1,pos.y+1,26,remaining-2,Color("a03e42"))
			_rect(pos.x+2,pos.y+1,24,2,Color("e87a54"))
			for x in [4,21]:
				_rect(pos.x+x,pos.y,3,remaining,INK)
				_rect(pos.x+x+1,pos.y+1,1,remaining-1,Color("e69647"))
			if remaining>8:
				_rect(pos.x+11,pos.y+4,6,4,PAPER)
				_rect(pos.x+12,pos.y+5,4,2,Color("389685"))
		if dig<0.24:
			for side in [-1,1]:
				var handle := Vector2(dest.x+side*14,pos.y+10)
				var elbow := dest+Vector2(side*(spread-3),-6)
				draw_line(elbow,handle,INK,5)
				draw_line(elbow,handle,Color("d48439" if side<0 else "dfdbdd"),3)
				_rect(handle.x-1,handle.y-2,3,3,Color("ffdaaf"))
	_mound(dest,dig)
	if route.lit:
		_sweat(right,route.time)


# 用整数像素移动整个舞台，使角色、地面和探照范围保持同步。
func follow() -> void:
	if not outside:
		position = Vector2.ZERO
		return
	var x := clampf(route.position.x-150,0,464)
	var y := clampf(route.position.y-128,0,144)
	position = -Vector2(x,y).round()*3

func _draw_hill() -> void:
	draw_texture(RIDGE,Vector2.ZERO)
	for j in 30:
		var phase := elapsed*1.7+j*5.3
		if sin(phase) > 0:
			var x := float((j*53+50)%835)
			var y := Route.height(x)+(-1 if j%2 == 0 else 1)*float(42+j%6*5)
			_rect(x+sin(phase)*3,y+cos(phase)*4,2,2,Color(PAPER,sin(phase)*0.8))
	for i in range(1,Route.REST.size()):
		var x: float = Route.REST[i]
		var y := roundf(Route.height(x))-26
		_rect(x-1,y-21,3,23,INK)
		_rect(x,y-20,1,20,PAPER)
		for j in 10:
			_rect(x+1+j,y-20+floorf(j/3.0),1,8-roundi(j*0.65),MINT if route.checkpoint>=i else GOLD)
	for i in route.beams.size():
		var beam := route.beams[i].duplicate()
		var color := RED if route.lit and absf(route.position.x-Route.POSTS[i])<107 else GOLD
		draw_colored_polygon(beam,Color(color,0.33))
		beam.append(beam[0])
		draw_polyline(beam,Color(color,0.82),1.0)
		_camera(i)
	if completed:
		_mound(Route.GOAL,1.0)
	else:
		_goal()
	_carriers()
