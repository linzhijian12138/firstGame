extends Node2D
const Plan = preload("res://floor_plan.gd")
const HUES := {"oak":"e3a978","wood":"bc7759","tile":"cbb096","aqua":"65afaf","stone":"d6a881","deck":"a46846"}
var rng := RandomNumberGenerator.new()

func at(x:float,y:float,z:=0.0) -> Vector2:
	return ((Plan.project(Vector2(x,y))-Vector2(0,z))/3).round()*3

func quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,hue:Color) -> void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),hue)

func mat(x:float,y:float,w:float,h:float,hue:String) -> void:
	quad(at(x,y),at(x+w,y),at(x+w,y+h),at(x,y+h),Color(hue))

func rug(x:int,y:int,w:int,h:int,hue:String) -> void:
	var pad := 0
	for col in ["7f4138","ffe09d",hue,"ffd284",hue]:
		mat(x+pad,y+pad,w-pad*2,h-pad*2,col)
		pad += 3
	for k in range(16,w-16,8):
		mat(x+k,y+13,3,3,"fff0c5")
		mat(x+k,y+h-16,3,3,"fff0c5")

func _draw() -> void:
	rng.seed = 5138
	# 夜空、地台、地板和踢脚线依次铺设，静态绘制只在建房时执行。
	draw_rect(Rect2(-1000,-1000,7800,5000),Color("242143"))
	for i in 750:
		var pos := Vector2(rng.randi_range(0,5500),rng.randi_range(-300,2600))
		draw_rect(Rect2(pos,Vector2.ONE*rng.randi_range(2,6)),Color("79c6e2",rng.randf_range(0.12,0.52)))
	# 远处是清晨的河岸和窗灯。室内随相机移动仍能看见街景。
	for layer in 3:
		for x in range(-300,5460,126):
			var y:=rng.randi_range(420,1050)+layer*480
			var width:=rng.randi_range(130,196)
			draw_rect(Rect2(x,y,width,3000),Color(["424774","34375d","1a2246"][layer]))
			for wy in range(y+18,y+760,54):
				for wx in range(x+12,x+width-26,36):
					draw_rect(Rect2(wx,wy,19,22),Color("bb805f" if rng.randf()>.81 else "39476c"))
	for i in range(75,-1,-6):
		draw_set_transform(Vector2(0,i))
		for r in Plan.ROOMS:
			mat(r[1],r[2],r[3]-r[1],r[4]-r[2],"522b3c" if i>40 else "9f503b")
	draw_set_transform(Vector2.ZERO)
	for r in Plan.ROOMS:
		var wood:bool = r[5] in ["oak","wood","deck"]
		var h := 16 if wood else 24
		var w := 68 if wood else 24
		var c := Color(HUES[r[5]])
		mat(r[1],r[2],r[3]-r[1],r[4]-r[2],c.darkened(0.23).to_html())
		for y in range(r[2],r[4],h):
			var start:int = r[1] - (rng.randi_range(0,54) if wood else 0)
			for k in range(start,r[3],w):
				var x:int = maxi(k,r[1])
				var width := mini(k+w,r[3])-x
				var depth := mini(y+h,r[4])-y
				if width<3 or depth<3: continue
				mat(x,y,width-1,depth-1,c.lightened(rng.randf_range(-0.03,0.16)).to_html())
				if width>15:
					mat(x+2,y+1,width-6,1,"fff3ab5e")
					if wood: mat(x+6,y+6,width/3.0,1,"ad51362e")
	rug(247,202,188,116,"2d8883")
	rug(524,176,132,120,"99628c")
	rug(142,390,130,130,"346879")
	rug(749,458,55,62,"c4573b")
	for wall in Plan.WALLS:
		var outer:bool = (wall[0]==wall[2] and wall[0]==100) or (wall[1]==wall[3] and wall[1]<=180) or (wall[1]<160 and wall[3]<=180)
		var a:=at(wall[0],wall[1])
		var b:=at(wall[2],wall[3])
		var ht:=150 if outer else 27
		var up:=Vector2(0,ht)
		quad(a,b,b-up,a-up,Color("ffe0ab" if outer else "a75b3a"))
		draw_line(a,b,Color("743642"),8)
		draw_line(a-up,b-up,Color("682d37"),16)
		draw_line(a-up,b-up,Color("ffac54"),7)
		for p in [a,b]:
			draw_line(p,p-up,Color("864039"),14)
			draw_line(p+Vector2(3,0),p-up+Vector2(3,0),Color("d9823b"),6)
		if outer:
			draw_line(a-Vector2(0,20),b-Vector2(0,20),Color("a3593d"),6)
			draw_line(a-Vector2(0,24),b-Vector2(0,24),Color("ffe49c"),4)
			draw_line(a-up+Vector2(0,19),b-up+Vector2(0,19),Color("a35e47"),3)
			var lamps:=maxi(2,floori(a.distance_to(b)/68))
			for k in lamps:
				var spot:=a.lerp(b,(k+0.5)/lamps)-up+Vector2(0,24)
				draw_rect(Rect2(spot-Vector2(9,6),Vector2(18,20)),Color("ffd35a"))
				draw_rect(Rect2(spot-Vector2(4,3),Vector2(9,14)),Color("fff4b0"))
	for win in [[272,140],[545,100],[718,88]]:
		var p:=at(win[0],win[1],36)
		var v:=Vector2(132,66)
		for inset in [0,6,12]:
			var dx:Vector2=v*(inset/132.0)
			var u:=p+dx-Vector2(0,inset)
			var t:=Vector2(0,96-2*inset)
			var s:=v-2*dx
			quad(u,u+s,u+s-t,u-t,Color(["833636","ffe8a8","57b2be"][inset/6]))
		draw_line(p+v*0.5,p+v*0.5-Vector2(0,90),Color("fff4bf"),6)
		draw_line(p-Vector2(0,100),p+v-Vector2(0,100),Color("633243"),9)
	# 在窗楣下垂下藤蔓，墙上贴几张剪辑工作的分镜。
		for j in range(0,123,9):
			var base:=p+v*(j/132.0)-Vector2(0,102)
			for k in rng.randi_range(1,5):
				draw_rect(Rect2(base+Vector2(0,k*7),Vector2(10,9)),Color("508465" if k%2 else "90b555"))
	for x in [388,416,444]:
		var pin:=at(x,140,61)
		var a:=Vector2(51,25)
		var b:=Vector2(0,58)
		quad(pin,pin+a,pin+a-b,pin-b,Color("ffefc8"))
		quad(pin+Vector2(5,-12),pin+a-Vector2(6,17),pin+a-Vector2(6,56),pin-Vector2(-5,51),Color("579598" if x!=416 else "de7648"))
	for pair in [[806,488],[585,420],[510,380],[205,253],[686,252]]:
		draw_circle(at(pair[0],pair[1]),6,Color("ffef96"))
