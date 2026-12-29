extends Node2D
# 前后两层分别画地面、拖尾和接触点。只读对战帧号，定格和逐帧时不会继续播放。
var fight
var front:=false
var depth:=false
const MINT:=["027169","0bb96b","36ff90","bbff47","edffd5"]
const CYAN:=["123fac","197ffe","38caff","6fffea","ecffff"]
const FIRE:=["97104e","ea2849","ff6742","ffcb39","ffffd0"]

func _stroke(a:Vector2,b:Vector2,w:float,tint:Color) -> void:
	var axis:=b-a
	var ortho:=axis.orthogonal().normalized()*w
	draw_colored_polygon(PackedVector2Array([a-ortho*.8,a+ortho, a+axis*.38+ortho*.51,b]),tint)

func _halo(c:Vector2,r:float,col:String,strength:float) -> void:
	for n in 5: draw_circle(c,r*(1.0-n*.16),Color(col,strength*(.035+n*.015)))

func _fan(c:Vector2,side:float,theta:float,length:float,width:float,colors:Array,opacity:float,seed_value:int) -> void:
	# 一束朝相同方向收尖的碎笔，短线只落在边缘，避免把攻击轮廓涂满。
	for j in 29:
		var u:=float((j*17+seed_value)%29)/28.0-.5
		var span:=length*(.43+posmod(j*31+seed_value,61)*.01)
		var slope:=theta+u*width
		var dir:=Vector2(side*cos(slope),sin(slope))
		var p:=c+Vector2(0,u*66)+dir*float((j*27)%51)
		var w:=float(2+(27*j)%8)
		if j<9: w*=1.81
		_stroke(p,p+dir*span,w,Color(colors[mini(j/6,4)],opacity))
		for k in 2:
			var dot:=p+dir*(span+(11+j*23+k*37)%64)
			var z:=2+(17*j+k)%6
			draw_rect(Rect2(dot.round(),Vector2(z,z)),Color(colors[2+k],opacity))

func _veil(f:Dictionary,c:Vector2,d:float) -> void:
	var t:float=fight.beat*.1
	var flash:float=clampf(f.flare*.09,0,1)
	var r:=100+3*sin(t)+flash*14
	var base:=c+Vector2(0,-28 if depth else 4)
	if not front:
		_halo(base,r+59,"1867ff",1.8)
		draw_circle(base,r,Color("0d52c635"))
		for j in 34:
			var u:=float(posmod(fight.beat*4+j*51,209))
			var x:=float(posmod(j*113,178)-89)
			var p:=base+Vector2(x,102-u)
			_stroke(p,p-Vector2(x*.08,18+j%8),1+j%3,Color(CYAN[1+j%3],.76))
		for j in 5:
			_orbit(base+Vector2(0,115 if depth else 84),81+j*6,8+j*2,CYAN[j],.8)
		return
	var arc_center:=0.0 if d>0 else PI
	for j in 4:
		var start:float=arc_center-(1.15+j*.07)
		var end:float=arc_center+(1.15+j*.07)
		draw_arc(base,r-7+j*3,start,end,30,Color(CYAN[1+j],.80),[9,5,3,2][j])
	for j in 5:
		var a:=t*.85+j*TAU/5.0
		draw_arc(base,r+8+(j%2)*6,a,a+.8,14,Color(CYAN[2+j%3]),2)
		draw_rect(Rect2(base+Vector2.from_angle(a)*(r+9)-Vector2(3,3),Vector2(6,6)),Color("aefbff"))
	var shield:=base+Vector2(d*61,-19 if depth else -4)
	for j in 3:
		var pts:=PackedVector2Array()
		for a in 6: pts.append(shield+Vector2(d*19*sin(a*PI/3),35*cos(a*PI/3))*(j*.27+1))
		draw_colored_polygon(pts,Color("51adfe",.12+.15*flash))
		pts.append(pts[0])
		draw_polyline(pts,Color(CYAN[j+2],1-j*.23),2)
	if flash>0 and fight.focus<=0:
		_spark(shield,d,CYAN,flash,0.78)

func _orbit(pos:Vector2,rx:float,ry:float,col:String,a:float) -> void:
	var pts:=PackedVector2Array()
	for j in 41:
		var rad:=j*TAU/40.0
		pts.append(pos+Vector2(rx*cos(rad),ry*sin(rad)))
	draw_polyline(pts,Color(col,a),2)

func _rush(f:Dictionary,c:Vector2,d:float) -> void:
	var alpha:float=minf(1.0,f.ink*.12)
	var t:int=fight.beat
	var len:float=155.0+minf((23-f.ink)*12.,108.)
	if not front:
		_halo(c,170,"00e385",alpha*1.5)
		_fan(c+Vector2(-53*d,-14),-d,-.19,len,.9,MINT,alpha*.72,t/3)
		_fan(c+Vector2(-49*d,52),-d,.012,len*.92,.19,MINT,alpha*.63,t/2)
		return
	for j in 3:
		var points:=PackedVector2Array()
		for k in 25:
			var u:=float(k)/24.
			var y:=40+j*10+22*sin(t*.3-u*5+j*.9)
			var p:=c+Vector2((65-u*len)*d,y-100*u*u)
			points.append(p.round())
		draw_polyline(points,Color(MINT[j+2],alpha*(1-j*.16)),4-j)
	for j in 14:
		var dy:=posmod(t*9+j*41,166)
		var p:=c+Vector2(d*(53-(j*73)%105),83-dy)
		draw_rect(Rect2(p.round(),Vector2(5,5)),Color(MINT[2+j%3],alpha))

func _impact(f:Dictionary,c:Vector2,d:float) -> void:
	var strength:float=clampf((f.age+3)/15.,0,1)*clampf((42.-f.age)/9.,0,1)
	if not front:
		_fan(c-Vector2(d*47,14),-d,-.28,120+strength*110,1.38,FIRE,strength*.79,fight.beat/3)
		_halo(c,166,"fc304b",strength)
	else:
		var rad:float=0 if d>0 else PI
		var wind:=minf(1.,f.age/25.)
		for n in 4:
			var a:=rad-d*(1.-wind)*1.6
			draw_arc(c,94+n*7,a-.62,a+.78,19,Color(FIRE[1+n],strength*.73),8-n*2)

func _spark(pos:Vector2,d:float,palette:Array,life:float,mul:float) -> void:
	_halo(pos,98*mul,palette[2],life)
	for j in 23:
		var v:=Vector2.from_angle(j*2.39996)*mul
		var extent:float=(47+(j*67)%107)*(1.1-life*.31)
		var a:=pos+v*((1.0-life)*extent)
		_stroke(a,pos+v*extent,1+(j*11)%8,Color(palette[1+j%4],life))
	var axis:=Vector2(1,-.24*d)
	for j in [-1,1]:
		_stroke(pos,pos+axis*j*118*mul,6,Color(palette[4],life))
		_stroke(pos,pos+axis.orthogonal()*j*71*mul,5,Color(palette[4],life))
	draw_circle(pos,13*mul,Color(palette[4],life))

func _accent() -> void:
	var f:Dictionary=fight.people[fight.focus_side]
	var g:Dictionary=fight.people[1-fight.focus_side]
	var blue:bool=fight.focus_kind=="perfect"
	var palette:=CYAN if blue else FIRE
	var center:=Vector2((f.x+g.x)*.5,(383 if depth else 414)-(f.y+g.y)*.5)
	if blue: center=Vector2(f.x+f.face*61,(383 if depth else 430)-f.y)
	var alpha:=minf(1.,fight.focus*.108)
	if front:
		_spark(center,f.face,palette,alpha,1.2)
		return
	draw_rect(Rect2(0,0,1152,648),Color("050f2a" if blue else "210e29",alpha*(.36 if blue else .25)))
	for j in 73:
		var v:=Vector2.from_angle(j*2.4)
		var offset:float=220+posmod(j*271+fight.focus*12,311)
		var tint:=Color(palette[j%4],alpha*(.66 if blue else .45))
		_stroke(center+v*(offset+210),center+v*offset,2+j%9,tint)
	if blue:
		for j in 3:
			var radius:float=82.+(23-fight.focus)*6+j*47
			draw_arc(center,radius,j*.8-2.7,j*.8+2.4,62,Color(CYAN[1+j],alpha*.67),6-j*2)
		for d in [-1,1]:
			_fan(center+Vector2(96*d,19*d),d,d*.22,317,.56,CYAN,alpha*.67,13)

func _draw() -> void:
	if not fight: return
	if fight.focus>0: _accent()
	for f in fight.people:
		var c:=Vector2(f.x,430-f.y)
		var d:float=f.face
		if f.ink>0: _rush(f,c,d)
		if f.parry or f.flare: _veil(f,c,d)
		if f.move in [7,25]: _impact(f,c,d)
	if front:
		for hit in fight.sparks:
			if fight.focus>0: continue
			var palette:=CYAN if hit.color in ["76deff","70ffff","9efcf2"] else FIRE
			_spark(Vector2(hit.x,hit.y),1.,palette,minf(1.,hit.ttl*.095),.52)
