extends Node2D
# 24 像素头像和身体分层。城镇用八向步态，擂台按帧独立计算四肢关节。
const NAMES := ["豆芽","罐神","干医生","驴踢","龙师傅","大爷","玛茜"]
const STYLE := ["均衡 · 飞叶","重投 · 海景房","爆发 · 诊台奇袭","远程 · 刷屏","反打 · 寸劲","长手 · 试麦","连段 · 急袭"]
const COLOR := ["ffc548","afaeea","ffcd39","ec5976","ffa4bf","9ae2f8","f59363"]
const HAIR := ["ffb630","939ad9","edb329","efedf4","f99db5","a3d6ea","c67b53"]
const SHIRT := ["389b96","575283","4a76bb","b73f59","ec819e","f2ede4","654366"]
const INK := "2a2037"
var who := 0
var direction := Vector2.DOWN
var step := 0.0
var walking := false
var fighter := false
var move_id := -1
var phase := 0
var power := 0
var mirror := false
var pose := "idle"
var amount := 0.0
var blink := false

func block(x:float,y:float,w:float,h:float,c:String) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(c))

func blob(x:float,y:float,w:int,h:int,c:String,cut:=1) -> void:
	block(x+cut,y,w-2*cut,h,c)
	block(x,y+cut,w,h-2*cut,c)
	if cut>1: block(x+1,y+1,w-2,h-2,c)

func shade(c:String,v:float) -> String:
	return Color(c).darkened(v).to_html(false)

func _draw() -> void:
	var side:=1 if direction.x>0.35 else (-1 if direction.x< -0.35 else 0)
	var back:=direction.y< -0.35
	var profile:=absf(direction.y)<0.35
	var beat:=sin(step)
	var outfit:=str(SHIRT[who]) if not mirror else "2aa9bc"
	var lift:=roundf(absf(beat)*1.6) if walking else (1.0 if sin(step*0.6)>0.68 else 0.0)
	if fighter:
		_battle(outfit,beat)
		return
	draw_rect(Rect2(-7,-2,14,2),Color("23183060"))
	draw_rect(Rect2(-5,-3,10,4),Color("23183040"))
	for n in [-1,1]:
		var stride:float=n*roundf(beat*2) if walking else 0.0
		var dx:float=n*(1 if profile else 2)+side*stride
		blob(dx-2,-5,5,5-abs(int(minf(0,stride))),INK)
		block(dx-1,-4,3,2,"354b68")
		block(dx-1+side,-2+minf(0,stride),3,1,"bc6041")
	blob(-5,-11-lift,11,9,INK)
	blob(-4,-10-lift,9,6,outfit)
	block(-3,-9-lift,3,3,shade(outfit,-0.22))
	block(2,-9-lift,2,5,shade(outfit,0.21))
	for n in [-1,1]:
		var v:=roundf(n*beat*2) if walking else 0.0
		var x:float=n*(3 if profile else 5)-side*v
		blob(x-2,-9+v-lift,4,6,INK)
		block(x-1,-8+v-lift,2,2,outfit)
		block(x-1,-6+v-lift,2,2,"ffce93")
	if who==5: _mic(5,-9-lift)
	if who==4 and not back: block(-2,-7-lift,4,1,"ffe9da")
	draw_set_transform(Vector2(0,-14-lift),0,Vector2(-1 if side<0 else 1,1))
	_head(0 if not side else (4 if profile else 2),back)
	draw_set_transform(Vector2.ZERO)

func _head(turn:int, back:bool) -> void:
	var h:=str(HAIR[who])
	var hi:=Color(h).lightened(0.38).to_html(false)
	var sh:=shade(h,0.25)
	var face:= "ffdcaa" if who in [0,5,6] else "ffe3ca"
	if who in [1,3,4]:
		blob(-9,-5,18,13,INK,2)
		blob(-8,-4,16,11,sh,2)
	if who in [2,6]:
		for n in [-1,1]:
			blob(n*7-3,-9,7,7,INK,2)
			blob(n*7-2,-8,5,5,sh)
			block(n*7-1,-8,3,2,hi)
	if who==3:
		for n in [-1,1]:
			for i in 6:
				block(n*7-1-i/2,-9+i,2+i,1,INK)
				if i>0: block(n*7-i/2,-9+i,i,1,"ead0d6")
	blob(-9,-8,18,15,INK,3)
	blob(-8,-7,16,13,h,2)
	block(-7,-2,14,7,sh)
	block(-6,-6,10,2,hi)
	if not back or turn>0:
		var left:= -6+turn
		blob(left-1,-4,15-turn,12,INK,2)
		blob(left,-3,13-turn,10,face,2)
		block(left,-1,1,5,"f6ac87")
		block(left+2,6,9-turn,1,"f7b386")
		for i in 3:
			var x:=left+i*4
			if x<6:
				block(x,-4,3,3+i%2,sh)
				block(x,-5,3,3+i%2,h)
		if not back:
			for eye in [left+2,6]:
				if turn==4 and eye==6: continue
				block(eye-1,3,2,1,"f89684")
				if who==3 or blink or (who==2 and eye<6):
					block(eye-1,1,3,1,INK)
					if who==2: block(eye-1,0,1,3,INK)
				else:
					block(eye-1,0,3,1,INK)
					block(eye,1,2,2,INK)
					block(eye,2,1,1,["5c3742","ad4242","e6ad09","625160","359fc4","6f5765","864457"][who])
					if who in [1,4]: block(eye,0,1,1,"fffafa")
				if who==1: block(eye,3,1,1,"fff6ee")
			var lip:=2+int(turn/2)
			block(lip,4,2,1,"b96052")
			if who==5: block(lip-2,4,5,1,"fffef4")
			if who==4: block(lip-2,4,1,1,"e3a743")
			if who==1: block(lip,5,1,1,"ab5346")
	else:
		block(-6,3,12,3,sh)
	if who==0:
		blob(-8,-8,16,7,INK,2)
		blob(-7,-7,14,5,h,2)
		block(-5,-6,8,2,"ffe378")
		block(-3,-3,13,2,INK)
		block(-3,-4,12,2,"ffce4d")
		block(0,-10,1,3,"467739")
		block(1,-11,3,2,"92c945")
		block(-2,-10,2,1,"b0e357")
		block(-6,6,12,2,"ab4536")
	elif who==3:
		blob(-5,-10,10,5,INK)
		blob(-4,-9,8,3,"c03459")
		block(-3,-9,6,1,"ffcb8e")
		for x in [-8,7]:
			blob(x-1,4,4,4,"fff4ee")
			block(x,8,2,2,"b33054")
	elif who==4:
		block(-10,-5,6,1,sh)
		block(-11,-4,2,2,h)
		blob(-7,-7,4,4,"376887")
		block(-6,-6,2,2,"62e7ff")
		block(-6,-3,3,3,"f4ba33")
		block(-6,-3,2,1,"fff091")
	elif who in [5,6]:
		for i in 5:
			var x:=i*4-8
			block(x,-7-i%3,3,5,h)
			block(x+1,-8-i%3,2,2,hi)
			block(x+2,-9-i%3,1,1,INK)
		if who==6:
			block(-1,-11,3,2,hi)
			block(-4,-7,8,2,h)
			block(-1,-5,4,2,hi)
			block(-7,-7,6,2,hi)
			block(5,-6,4,2,h)
			block(-7,-11,3,2,sh)
			block(-8,-12,2,2,INK)
			if not back: block(1,0,3,1,sh)
		else:
			block(-7,-7,12,2,hi)
			block(-5,-5,6,2,h)
	elif who==2:
		block(-7,-6,5,2,"ffec73")
		block(2,-6,4,1,"fff19e")
	if back and turn>0: blob(-8,-4,14,10,h,2)

func _mic(x:float,y:float) -> void:
	block(x,y-2,2,7,INK)
	blob(x-1,y-5,4,5,"3c445c")
	block(x,y-4,2,2,"d6eff8")
	block(x,y+1,2,1,"ee7651")

# 关节点取整后逐像素连线。脚底固定在本地原点，攻击时仅改变关节，避免拉伸整张角色图。
func limb(a:Vector2,b:Vector2,w:int,c:String) -> void:
	var n:=maxi(1,ceili(a.distance_to(b)))
	for k in range(n+1):
		var v:=a.lerp(b,float(k)/n).round()
		block(v.x-w,v.y-w,2*w+1,2*w+1,INK)
	for k in range(n+1):
		var v:=a.lerp(b,float(k)/n).round()
		block(v.x-w+1,v.y-w+1,2*w-1,2*w-1,c)
		block(v.x-w+1,v.y-w+1,2,1,Color(c).lightened(.28).to_html())

func _battle(outfit:String,beat:float) -> void:
	var punch:=amount if pose in ["punch","throw","impact","skill","lowp","chop","cast","aircast","rise"] else 0.0
	var kick:=amount if pose in ["kick","lowk","spin","dive"] else 0.0
	var guard:=pose in ["guard","parry"]
	var duck:=pose in ["duck","lowp","lowk"]
	var hurt:=pose=="hit"
	var leap:=pose in ["jump","vault","aircast","dive","rise"]
	var hip:=Vector2(0,-15+(6 if duck else 0)+roundf(beat))
	var shoulder:=hip+Vector2(-6 if hurt else 1+roundf(punch*4),-12)
	var leg:=7.0*beat if walking else 0.0
	var rear:=Vector2(-10+leg,-3-(5 if leap else 0))
	var front:=Vector2(10-leg,-3-(9 if leap else 0)).lerp(hip+Vector2(25,-10),kick)
	if pose=="lowk": front=Vector2(11+kick*22,-3)
	if pose=="dive": front=hip+Vector2(14+kick*9,14+kick*5)
	if pose=="spin":
		var rotation:=phase*TAU/7.0
		front=hip+Vector2(26*cos(rotation),-10+sin(rotation)*4)
		rear=hip+Vector2(-10*cos(rotation),11)
		shoulder.x=-6*cos(rotation)
		for j in 8:
			var t:=rotation-j*.22
			block(29*cos(t),-22+sin(t)*6,5,2,"83ffed" if j<4 else "3991b9")
	if pose=="vault":
		front=hip+Vector2(13,2)
		rear=hip+Vector2(-10,-3)
		shoulder.x=7
	if move_id in [41,42]:
		shoulder.x=8
		rear=Vector2(-18,-3)
		for j in 5: block(-33+j*3,-31+j*5,29-j*3,2,"5dfbea")
	var glove:=str(COLOR[who]) if not mirror else "99fff6"
	var pants:="353456" if not mirror else "294c65"
	for foot in [rear,front]:
		var knee:Vector2=(hip+foot)/2+Vector2(4,-3 if foot==front else 0)
		limb(hip,knee,4,pants)
		limb(knee,foot,3,pants)
		blob(foot.x-3,foot.y-3,9,6,INK)
		block(foot.x-2,foot.y-2,6,3,glove)
		block(foot.x-2,foot.y+1,7,1,"ffefca")
	var fist:=shoulder+Vector2(12, -6 if guard else -2+roundf(beat))
	fist=fist.lerp(shoulder+Vector2(24,0),punch)
	if pose=="rise":
		fist=shoulder+Vector2(12+5*punch,6-31*punch)
		if who==2 and punch>.35:
			draw_arc(shoulder,24,-1.15*punch,.6,11,Color("87faff"),2)
			draw_arc(shoulder,27,-.9*punch,.24,11,Color("ffeb80"),1)
	if pose=="chop": fist=shoulder+Vector2(17+6*punch,-20+27*punch)
	if pose=="aircast": fist=shoulder+Vector2(12+8*punch,15*punch)
	if pose=="vault": fist=shoulder+Vector2(8,-18)
	var elbow:=(fist+shoulder)*0.5+Vector2(2,6*(1.0-punch))
	limb(shoulder,elbow,3,outfit)
	limb(elbow,fist,3,"f1ae7d")
	blob(fist.x-3,fist.y-4,8,8,INK)
	blob(fist.x-2,fist.y-3,6,6,glove)
	if who==5: _mic(fist.x,fist.y-2)
	if move_id in [8,9,34,43,44,48,50]:
		match who:
			1:
				blob(fist.x-3,fist.y-11,13,17,INK,2)
				block(fist.x-2,fist.y-10,11,15,"faf2f2")
				block(fist.x-1,fist.y-9,9,12,"456484")
				for k in 2:
					blob(fist.x,fist.y-8+5*k,4,4,"63ebfc")
					block(fist.x+1,fist.y-7+5*k,2,2,"844a95")
			2:
				for n in [-1,1]:
					var angle:=Vector2(n*3,-10) if pose=="rise" else Vector2(11,n*3)
					limb(fist,fist+angle,2,"c4e9f9")
					block(fist.x+angle.x-1,fist.y+angle.y-1,3,3,"fff8ca")
			3:
				blob(fist.x-2,fist.y-9,8,12,INK)
				block(fist.x-1,fist.y-8,6,9,"8de6d8")
				block(fist.x,fist.y-6,4,2,"f9ffff")
			4:
				for k in 4: block(fist.x-14+k,fist.y-6+k*4,10,1,"ffcefd")
			5:
				for k in 3:
					draw_arc(fist,6+k*5,-0.95,0.95,8,Color("fff294"),1.4)
			6:
				draw_arc(hip,21,-1.45,0.64,8,Color("ffb865"),2)
				draw_arc(hip,24,-1.35,0.40,8,Color("ffe3a0"),1)
	if move_id==9:
		for k in power:
			draw_arc(shoulder,25+k*3,-1.2,1.75,16,Color(glove,0.7),1)
	limb(shoulder,hip,6,outfit)
	block(hip.x-5,hip.y-2,12,3,INK)
	block(hip.x+2,hip.y-2,3,2,glove)
	block(shoulder.x-4,shoulder.y-4,10,2,glove)
	if who==2:
		block(shoulder.x-3,shoulder.y-1,6,5,"f8ffea")
		block(shoulder.x-1,shoulder.y,2,3,"e83d51")
		block(shoulder.x-2,shoulder.y+1,4,1,"e83d51")
	if who==1 or who==4:
		blob(shoulder.x-10,shoulder.y-8,7,17,INK,2)
		blob(shoulder.x-9,shoulder.y-7,5,14,str(HAIR[who]))
	draw_set_transform(shoulder+Vector2(1,-10))
	_head(2,false)
	draw_set_transform(Vector2.ZERO)
	var hand:=shoulder+Vector2(4,-7 if guard else 1)
	if pose=="parry": hand+=Vector2(6,0)
	if hurt: hand=shoulder+Vector2(-11,4)
	if pose=="win": hand=shoulder+Vector2(-10,-15)
	if pose=="throw": hand.x+=15*punch
	if pose in ["cast","aircast"]: hand+=Vector2(12,5 if pose=="aircast" else -3)
	if pose=="rise": hand=shoulder+Vector2(-7,10)
	if pose=="vault": hand+=Vector2(-15,-19)
	var joint:=shoulder+Vector2(-6,7)
	limb(shoulder-Vector2(4,0),joint,4,outfit)
	limb(joint,hand,3,"f6b989")
	blob(hand.x-4,hand.y-4,9,8,INK,2)
	blob(hand.x-3,hand.y-3,7,6,glove)
	block(hand.x-2,hand.y-2,4,1,"fff4bd")
