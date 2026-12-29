extends Node2D
const UI=preload("res://ui.gd")
const Cast=preload("res://arcade/cast.gd")
var fight
var lab
var depth:=false
var is_hud:=false
var seconds:=0.0

func box(x:float,y:float,w:float,h:float,c:String) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(c))

func cap(words:String,x:float,y:float,w:float,sz:int,c:String="fff1c9") -> void:
	var font:=UI.FONT.default_font
	draw_string(font,Vector2(x+2,y+3),words,HORIZONTAL_ALIGNMENT_CENTER,w,sz,Color("20142f"))
	draw_string(font,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_CENTER,w,sz,Color(c))

func _draw() -> void:
	if is_hud: return
	if not depth: _sunset()
	if fight==null: return
	if lab and not depth: _dojo()
	_action()

func _sunset() -> void:
	for n in 48:
		var col:=Color("19153b").lerp(Color("d5697c"),pow(n/48.0,1.8))
		draw_rect(Rect2(0,n*10,1152,11),col)
	box(0,460,1152,188,"221738")
	for j in 90: box((j*151)%1152,130+(j*29)%158,2+j%3,2,"f7bacc98")
	for i in range(-24,25):
		var width:=roundi(sqrt(24*24-i*i))*4
		box(826-width,251+i*4,width*2,4,"ffc5a0" if i<1 else "fa8d78")
	for j in 4:
		box(725,266+j*16,203,3+j*2,"ad5270")
	for layer in 2:
		for i in 22:
			var height:=48+posmod(i*491+layer*39,124)-layer*30
			var x:=i*56-layer*32
			box(x,444-height,55,height,"562954" if layer==0 else "2b2047")
			box(x+12,427-height,26,19,"562954" if layer==0 else "2b2047")
			for k in 4:
				for row in range(1,int(height/17)):
					if (k+row*i)%5<2: box(x+6+k*12,444-height+row*14,6,6,"ffa681" if layer==0 else "895780")
	for side in [0,1]:
		var x:int=46+side*1000
		box(x,144,62,302,"211830")
		box(x+6,150,50,213,"e35967" if side==0 else "3ab7aa")
		for i in 4: cap("松风街机"[i] if side==0 else "今夜开擂"[i],x+3,195+i*46,56,32)
	for i in 12:
		var x:=i*96
		box(x,385,10,78,"181530")
		box(x+2,392,3,62,"76506b")
	box(0,380,1152,9,"15132b")
	box(0,380,1152,3,"fbac76")
	box(0,426,1152,6,"170f28")
	box(0,454,1152,12,"5b3b5c")
	box(0,460,1152,4,"f09079")
	for i in range(-12,13):
		draw_line(Vector2(576+i*62,466),Vector2(576+i*132,650),Color("654064"),3)
	for i in [482,504,545,610]: box(0,i,1152,3,"634160")
	for i in 25:
		var x:=fmod(seconds*33+i*89,1152)
		var y:=417-fmod(seconds*42+i*123,276)
		box(x,y,4,4,"ffe983b4")

func _action() -> void:
	for f in fight.people:
		if not depth:
			box(f.x-57,515,114,11,"0d0c22a3")
			box(f.x-41,509,82,23,"100d2194")
		if f.move==32 and f.charge>0:
			var radius:float=13+f.charge*.9
			var core:=Vector2(f.x+72*f.face,403-f.y)
			draw_circle(core,radius,Color("63fff785"))
			draw_circle(core,radius*.6,Color("ecfffd"))
			for a in 4:
				var dot:=core+Vector2.from_angle(a*PI*.5+f.charge*.4)*(radius+6)
				box(dot.x,dot.y,8,8,"ffe29b")
		if f.move in [41,42] or f.od and f.move>=0:
			for j in 10:
				var ox:float=f.x-f.face*posmod(j*49+f.age*7,130)
				box(ox,363+j*15-f.y,21,4,"72fcfcb6" if not f.od else "fff585ca")
	for b in fight.bullets:
		if b.delay>0: continue
		if b.id==2:
			var x:float=b.x
			var y:float=519-b.y
			var sign_x:=signf(b.speed)
			for j in range(5,0,-1):
				var tx:float=x-sign_x*12*j
				var ty:float=y+b.vy*j
				box(tx-6,ty-10+j*4,20,8,"62f3e088")
			var color:="ffd45e" if b.power>=3 else "51e9e9"
			draw_circle(Vector2(x,y),23,Color("42e1fa45"))
			box(x-18,y-12,36,24,"183757")
			box(x-12,y-18,24,36,"183757")
			box(x-15,y-9,30,18,color)
			box(x-9,y-15,18,30,color)
			box(x-3,y-11,6,22,"ffffff")
			box(x-11,y-3,22,6,"ffffff")
			continue
		box(b.x-28,510-b.y,56,34,"321d4a")
		box(b.x-24,514-b.y,48,26,"ffe8ac" if b.id==3 else "69fdad")
		cap("▶" if b.id==3 else "✦",b.x-20,534-b.y,40,21)
	if fight.flash>0: box(0,0,1152,648,"ffca7030")

func hitboxes(canvas:Node2D) -> void:
	if fight==null: return
	var f=fight
	if f.boxes:
		for person in f.people:
			var hurt:Rect2=f.hurt_box(person)
			canvas.draw_rect(hurt,Color("59edea35"))
			canvas.draw_rect(hurt,Color("5dfee4"),false,2)
			var attack:Rect2=f.hit_box(person)
			if attack.has_area():
				canvas.draw_rect(attack,Color("ff46466f"))
				canvas.draw_rect(attack,Color("ff7572"),false,3)
		for b in f.bullets:
			if b.delay==0: canvas.draw_rect(Rect2(b.x-12,507-b.y,24,24),Color("ff6767"),false,2)

func _strip(c:Node2D,x:float,y:float,w:float,h:float,slant:float,ink:String) -> void:
	if w<.5: return
	c.draw_colored_polygon(PackedVector2Array([Vector2(x+slant,y),Vector2(x+w+slant,y),Vector2(x+w,y+h),Vector2(x,y+h)]),Color(ink))

func hud(canvas:Node2D) -> void:
	if fight==null:return
	var f=fight
	for i in 2:
		var p:Dictionary=f.people[i]
		var x:=40 if i==0 else 650
		var tint:=str(Cast.COLOR[p.id]) if i==0 or p.id!=f.people[0].id else "72e1d6"
		var slope:=9. if i==0 else -9.
		var side:=1 if i==0 else -1
		var hue:="ff526c" if i==0 else "34c8ff"
		var ratio:float=p.hp/float(f.HP[p.id])
		var edge:float=roundf(462*ratio)
		var start:float=x+(462-edge if i==0 else 0.)
		_strip(canvas,x-13,10,488,99,slope,"100f25c9")
		_strip(canvas,x-6,42,474,43,slope,"07081a")
		_strip(canvas,x,48,462,31,slope,"412441")
		_strip(canvas,start,48,edge,31,slope,hue)
		_strip(canvas,start+side,49,edge,19,slope*.62,Color(hue).lightened(.19).to_html())
		_strip(canvas,start+slope*.86,49,edge,3,side,"fffae7cf")
		for n in 9: _strip(canvas,x+46*(n+1),68,2,11,slope*.36,"10122961")
		var title:String=("1P   " if not i else ("2P   " if f.versus else "CPU   "))+Cast.NAMES[p.id]
		canvas.cap(title,x+(0 if i==0 else 306),36,153,22,"fff4d9")
		canvas.cap("%d"%p.hp,x+(299 if i==0 else 83),34,83,16,tint)
		for j in 2:
			var at:=Vector2(x+(424+j*25 if i==0 else 18+j*25),26)
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2.UP*9,at+Vector2.RIGHT*9,at+Vector2.DOWN*9,at+Vector2.LEFT*9]),Color("ffdf69" if f.wins[i]>j else "585273"))
		var energy:float=clampf(1.0-p.tired/250.0,0,1)*600 if p.tired else p.energy
		for j in 6:
			var dx:=x+(5-j if i==0 else j)*77
			var width:=72*clampf((energy-j*100)*.01,0,1)
			var green:=("ff9361" if energy<160 else "41efac") if not p.tired else "a097c1"
			_strip(canvas,dx,88,72,14,slope*.59,"3a3659")
			_strip(canvas,dx+(72-width if i==0 else 0.),88,width,14,slope*.59,green)
			_strip(canvas,dx+(72-width if i==0 else 0.)+side*3,88,width,3,side,"e6ffe89d")
		for j in 3:
			var dx:=x+(j*104 if i==0 else 358-j*104)
			var width:=98*clampf((p.meter-j*100)*.01,0,1)
			_strip(canvas,dx-3,570,104,23,slope*.85,"13172b")
			_strip(canvas,dx,573,98,17,slope*.65,"3d3c64")
			_strip(canvas,dx+(98-width if i else 0.),573,width,17,slope*.65,"549cfc")
			_strip(canvas,dx+(98-width if i else 0.)+side*4,573,width,5,side*1.5,"96eeff")
		if p.label_time>0:
			var col:="7bff65" if p.ink else ("63f7ff" if p.parry or p.flare else "ffef93")
			canvas.cap(p.label,x,134,462,20,col)
		if p.id==2 and p.hp*4<=f.HP[2] and p.meter>=300:
			canvas.cap("绝境投就绪",x+(308 if not i else 0),587,154,19,"ff816a")
		else:
			canvas.cap("必杀  %d" % int(p.meter/100),x+(313 if not i else 31),587,105,21)
		if p.tired: canvas.cap("力竭",x,39,462,19,"ff8956")
	for k in [0,1]:
		var w:=76. if k==0 else 71.
		var h:=51. if k==0 else 47.
		var pts:=PackedVector2Array()
		for pt in [Vector2(-.77,-1),Vector2(.77,-1),Vector2(1,-.7),Vector2(.64,1),Vector2(-.64,1),Vector2(-1,-.7)]:
			pts.append(Vector2(576,62)+pt*Vector2(w,h))
		canvas.draw_colored_polygon(pts,Color("877182" if k==0 else "15142c"))
	canvas.box(0,603,1152,45,"090e21c5")
	if lab: lab.hud(canvas)
	else: canvas.cap("%02d"%ceili(f.time/60.0),517,88,118,55)
	if f.intro>0:
		canvas.cap("第 %d 局" % (f.wins[0]+f.wins[1]+1) if f.intro>28 else "开打！",0,275,1152,62,"ffde8e")
	elif f.over>0:
		canvas.cap("平局" if f.winner<0 else ("K.O." if f.time>0 else "时间到"),0,285,1152,78,"ffdc7c")
	if not lab: canvas.cap("J+U 投     K+I 蓝防     蓝防接前前 绿冲     L+O 冲击     R 专属     空格 必杀     H 出招表     F6 切换画面",0,629,1152,17,"ffebca")
	if f.focus>0 and f.focus_kind in ["perfect","counter","crush"]:
		var x:=26 if f.focus_side==0 else 838
		var blue:bool=f.focus_kind=="perfect"
		var tone:="77faff" if blue else "ffb34a"
		canvas.box(x,275,288,47,"0c1023ef")
		canvas.box(x,275,7,47,tone)
		canvas.cap({"perfect":"精准防御   PERFECT","counter":"反冲击   COUNTER","crush":"重击   IMPACT"}[f.focus_kind],x,308,288,23,tone)
	if f.finale>0: _finale(canvas)

func _dojo() -> void:
	box(0,0,1152,648,"10243bec")
	for x in range(0,1152,48):
		box(x,0,1,465,"314156")
		box(x,463,2,4,"91cccd")
	for y in range(0,458,48): box(0,y,1152,1,"344a60")
	for j in range(-13,14):
		draw_line(Vector2(576+j*48,466),Vector2(576+j*80,648),Color("345065"),2)
	for y in [466,483,505,532,564,603]: box(0,y,1152,2,"39566a")
	for x in [74,576,1078]: box(x-2,278,4,248,"64dcc46b")
	for x in range(0,1152,48): box(x+3,459,33,4,"58b9ab")
	for j in 5:
		box(143+j*201,298,63,4,"95fff8")
		box(135+j*201,295,79,10,"80ffec29")

func _finale(c:Node2D) -> void:
	# 夜诊收据逐栏盖章，最后一格落下才解除定格。
	var t:int=48-fight.finale
	c.box(0,0,1152,648,"1019328d")
	var x:=maxi(252,1050-t*108)
	c.draw_set_transform(Vector2(0,-101))
	c.box(x+9,150,648,192,"180e2a")
	c.box(x,140,648,192,"fff0c9")
	for j in 32: c.box(x+7+j*20,148,12,4,"b87759")
	c.cap("松 风 夜 诊       /       末 班 号   0 0 1",x,182,648,21,"87ead7")
	c.box(x+29,201,590,68,"263650")
	c.cap("下班前最后一位",x,251,648,42,"ffe794")
	for j in 3:
		if t<8+j*13: continue
		c.box(x+39+j*196,278,170,42,"be3f4b")
		c.cap(["挂号","开单","下班！"][j],x+39+j*196,308,170,23,"fff5e3")
	c.draw_set_transform(Vector2.ZERO)
