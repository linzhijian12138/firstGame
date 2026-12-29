extends "res://arcade/sculpt.gd"
const Cast=preload("res://arcade/cast.gd")
const SKIN_TONE:="f6b683"
const Ink:="231932"
const Ivory:="fff4db"
const Navy:="202345"
const Teal:="42f4df"
var who:=0
var suit:String
var hair:String
var accent:String
var top:Node3D
var head:Node3D
var waist:Node3D
var limbs:=[]
var eyes:=[]
var tails:=[]
var scarf:Node3D
var fill:OmniLight3D
var shadow:MeshInstance3D
var echoes:=[]
var sources:=[]
var last_ink:=0

func build(id:int,mirror:bool) -> void:
	who=id
	hair=Cast.HAIR[id]
	suit="00857e" if mirror else ["15877e","5e55a2","245db0","c93352","864396","e7edf4","704478"][id]
	accent="64ffe6" if mirror else ["ffb526","a7acff","ffbd23","ff5c6c","ff8eb9","60dafa","ff8244"][id]
	shadow=oval(self,Vector3(0,.012,0),Vector3(1.83,.014,.86),"+09061f91")
	waist=pivot(self)
	top=pivot(waist)
	head=pivot(top,Vector3(.022,1.16,.02))
	_torso()
	_head()
	for side in [-1,1]:
		limbs.append(_chain(side,true))
		limbs.append(_chain(side,false))
	fill=OmniLight3D.new()
	fill.omni_range=2.55
	fill.light_energy=0
	add_child(fill)

func _torso() -> void:
	var jacket:=Ivory if who==2 else suit
	profile(waist,[[-.19,.02,.02],[-.14,.26,.2],[.03,.31,.22],[.16,.28,.19],[.17,.01,.01]],Navy)
	profile(top,[[.06,.25,.19],[.19,.27,.22],[.28,.24,.194],[.45,.31,.217],[.63,.39,.26],[.76,.39,.23],[.84,.29,.185],[.88,.16,.14],[.88,.02,.02]],jacket)
	profile(top,[[.28,.02,.02],[.44,.083,.03,0,.208],[.7,.19,.037,0,.224],[.85,.14,.029,0,.165]],suit if who==2 else Navy)
	for d in [-1,1]:
		rod(top,Vector3(.08*d,.43,.207),Vector3(.186*d,.81,.19),.035,accent if who!=2 else "57cfe5")
		rod(top,Vector3(.294*d,.58,.165),Vector3(.195*d,.18,.134),.021,suit if who==2 else accent)
		rod(top,Vector3(.22*d,.29,.156),Vector3(.13*d,.22,.192),.011,Ink)
	rod(top,Vector3(0,.15,.208),Vector3(0,.64,.261),.012,"*a8c0d7")
	profile(waist,[[.03,.295,.223],[.055,.314,.236],[.145,.298,.23],[.16,.278,.207]],Ink)
	box(waist,Vector3(.015,.103,.235),Vector3(.18,.10,.033),"*afbacb")
	box(waist,Vector3(.015,.103,.26),Vector3(.117,.051,.03),accent)
	rod(top,Vector3(0,.75,0),Vector3(0,1.08,0),.133,SKIN_TONE)
	profile(top,[[.75,.2,.18],[.83,.249,.23],[.91,.202,.18]],suit)
	if who==2:
		_cross(top,Vector3(-.207,.649,.221),.128)
		for d in [-1,1]:
			rod(top,Vector3(.16*d,.86,.17),Vector3(.244*d,.67,.218),.017,Navy)
			rod(top,Vector3(.244*d,.67,.218),Vector3(.19*d,.48,.21),.017,Navy)
		oval(top,Vector3(.187,.46,.218),Vector3(.1,.1,.048),"*cedef2")
		oval(top,Vector3(.187,.46,.24),Vector3(.055,.055,.022),suit)
	else:
		scarf=pivot(top,Vector3(-.18,.835,0))
		var band:="b83d36" if who==0 else accent
		oval(top,Vector3(0,.83,0),Vector3(.54,.2,.53),band)
		profile(scarf,[[-.52,.01,.01,-.19],[-.45,.07,.032,-.17],[-.22,.093,.048,-.09],[0,.085,.063]],band)

func _cross(parent:Node,at:Vector3,s:float) -> void:
	box(parent,at,Vector3(s,s*.36,.023),"ed2549")
	box(parent,at,Vector3(s*.36,s,.024),"ed2549")

func _head() -> void:
	# 侧面也有鼻梁、下颌和耳廓，面部朝对手，肩膀独立转动。
	profile(head,[[-.315,.008,.015,0,.085],[-.297,.115,.12,0,.079],[-.22,.215,.208,0,.04],[-.105,.295,.267,0,.018],[.027,.315,.292],[.19,.292,.267],[.31,.19,.18],[.36,.025,.025]],SKIN_TONE,26)
	oval(head,Vector3(0,-.104,.278),Vector3(.065,.069,.068),"eca071")
	rod(head,Vector3(-.08,-.191,.248),Vector3(.069,-.181,.249),.012,"6b3537")
	for side in [-1,1]:
		oval(head,Vector3(.29*side,-.081,.017),Vector3(.128,.17,.098),SKIN_TONE)
		oval(head,Vector3(.306*side,-.08,.057),Vector3(.063,.101,.038),"de7766")
		var eye:=pivot(head,Vector3(.132*side,-.028,.262))
		eye.rotation.y=.44*side
		eyes.append(eye)
		oval(eye,Vector3.ZERO,Vector3(.174,.143,.035),Ink)
		oval(eye,Vector3(0,-.005,.007),Vector3(.16,.124,.037),"fff7ef")
		oval(eye,Vector3(.026,0,.024),Vector3(.09,.122,.042),"201933")
		oval(eye,Vector3(.028,-.033,.043),Vector3(.063,.039,.014),accent)
		oval(eye,Vector3(.011,.025,.044),Vector3(.03,.036,.015),"+fff7fd")
		rod(eye,Vector3(-.081,-side*.026+.086,.021),Vector3(.091,side*.026+.086,.021),.017,Ink)
		oval(eye,Vector3(0,-.094,-.009),Vector3(.104,.026,.019),"dd8064")
	_coiffure()

func _lock(at:Vector3,wide:float,long:float,lean:float,col:String) -> Node3D:
	var n:=profile(head,[[-long,.005,.006,lean,.038],[-long*.64,wide*.54,wide*.53,lean*.51,.043],[-long*.16,wide,wide*.91],[long*.15,wide*.77,wide*.75],[long*.28,.01,.01]],col,10)
	n.position=at
	return n

func _coiffure() -> void:
	var shade:=Color(hair).darkened(.23).to_html(false)
	var lit:=Color(hair).lightened(.22).to_html(false)
	oval(head,Vector3(0,.136,-.061),Vector3(.748,.632,.674),hair)
	oval(head,Vector3(0,.034,-.16),Vector3(.67,.66,.51),shade)
	for j in 11:
		var phi:=j*.41+1.08
		_lock(Vector3(.303*sin(phi),.14,.29*cos(phi)),.095,.255+.043*(j%3),.078*sin(phi),shade if j%2 else hair)
	for j in 7:
		var d:float=(j-3)/3.
		var p:=Vector3(d*.289,.25-.063*absf(d),.262-.153*d*d)
		var n:=_lock(p,.082+.018*(j%2),.17+.042*((j+2)%3)+.1*pow(absf(d),4),.069*d+.051,lit if j==2 or j==5 else hair)
		if who==5: n.rotation.z=2.38+d*.78
	match who:
		0:
			oval(head,Vector3(0,.243,-.015),Vector3(.78,.518,.76),accent)
			for side in [-1,1]:
				rod(head,Vector3(0,.436,0),Vector3(side*.084,.618,0),.024,"246047")
				oval(head,Vector3(side*.138,.622,0),Vector3(.251,.091,.134),"8aca2c").rotation.z=side*.35
		1,4:
			for side in [-1,1]:
				var tail:=_lock(Vector3(.28*side,.08,-.145),.142,.72,.118*side,hair)
				tails.append(tail)
				oval(head,Vector3(-.257,.202,.178+side*.01),Vector3(.109,.096,.136),Teal if side>0 else "ffccb8").position.y+=side*.047
		2:
			for side in [-1,1]:
				var at:=Vector3(.304*side,.265,-.102)
				oval(head,at,Vector3(.372,.356,.339),hair)
				oval(head,at+Vector3(-.028,.031,.012),Vector3(.344,.311,.343),lit)
				rod(head,at-Vector3(.068*side,.083,0),at-Vector3(.036*side,.031,0),.171,accent)
				var tail:=_lock(at,.121,.365,.106*side,hair)
				tails.append(tail)
			_lock(Vector3(0,.342,-.07),.094,.26,.24,lit).rotation.z=-2.8
		3:
			for side in [-1,1]:
				profile(head,[[.108,.159,.094,.26*side],[.256,.125,.077,.319*side],[.515,.001,.001,.445*side]],hair)
				oval(head,Vector3(side*.381,-.194,.067),Vector3.ONE*.191,Ivory)
			profile(head,[[.322,.294,.27],[.449,.19,.19],[.51,.04,.04],[.52,.001,.001]],suit)
		5:
			for j in 7: _lock(Vector3(.079*(j-3),.305,-.06),.1,.236,.089*(j-2),hair).rotation.z=2.75+.2*j
		6:
			for j in 8:
				var tail:=_lock(Vector3(-.175,.276,-.277),.137,.298+.08*(j%3),-.068*(j%4),shade if j%2 else hair)
				tail.rotation.x=.68+.101*j
				tails.append(tail)
			_lock(Vector3(.174,.34,0),.11,.258,.29,lit).rotation.z=-1.91
			oval(head,Vector3(-.179,.287,-.23),Vector3(.275,.226,.22),accent)

func _chain(side:int,arm:bool) -> Dictionary:
	var upper:=pivot(self)
	var lower:=pivot(self)
	var end:=pivot(self)
	var edge:=Ivory if who==2 else suit
	var limb_color:=SKIN_TONE if arm else Navy
	var joint:=oval(self,Vector3.ZERO,Vector3.ONE*(.206 if arm else .24),limb_color)
	if arm:
		profile(upper,[[-.1,.035,.03],[0,.143,.14],[.27,.168,.153],[.72,.139,.13],[.78,.138,.128],[.82,.101,.1],[1,.1,.09]],edge)
		profile(upper,[[.57,.152,.145],[.64,.15,.141]],suit if who==2 else accent)
		profile(upper,[[.69,.145,.135],[.75,.15,.136]],accent)
		profile(lower,[[-.04,.106,.1],[.3,.123,.121],[.62,.099,.097],[1,.09,.085]],SKIN_TONE)
		profile(lower,[[.59,.1,.093],[.61,.124,.118],[.88,.117,.11],[.9,.09,.085]],Ink)
		for j in 2: profile(lower,[[.63+j*.14,.126,.12],[.69+j*.14,.126,.12]],accent)
		oval(end,Vector3(.012,0,0),Vector3(.319,.291,.267),suit if who==2 else Ink)
		for n in 4:
			oval(end,Vector3(.107,.084-.051*n,.016),Vector3(.14,.084,.228),accent)
		oval(end,Vector3(.02,-.033,.088),Vector3(.163,.111,.115),accent)
		oval(end,Vector3(.014,.071,.037),Vector3(.243,.179,.207),accent)
		if who==2: _cross(end,Vector3(.014,.055,.139),.097)
	else:
		var trouser:="39365e" if side<0 else "292947"
		profile(upper,[[-.08,.075,.083],[0,.179,.163],[.312,.181,.157],[.55,.148,.136],[.78,.155,.143],[.97,.123,.116],[1,.084,.078]],trouser)
		rod(upper,Vector3(0,.02,.153),Vector3(.02,.69,.134),.023,accent)
		profile(upper,[[.72,.158,.15],[.79,.161,.153]],Ink)
		profile(lower,[[0,.121,.119],[.31,.132,.134],[.72,.084,.091],[1,.081,.083]],Navy)
		profile(lower,[[.47,.133,.135],[.54,.14,.141],[.8,.113,.124],[.98,.115,.107]],edge)
		for j in 2: profile(lower,[[.54+j*.102,.144-j*.007,.146-j*.008],[.61+j*.102,.14-j*.007,.142-j*.008]],accent)
		oval(end,Vector3(.058,.017,0),Vector3(.432,.253,.245),Ink)
		oval(end,Vector3(.114,.002,0),Vector3(.383,.188,.23),edge)
		oval(end,Vector3(.083,-.07,0),Vector3(.471,.097,.25),Ivory)
		oval(end,Vector3(.211,-.012,0),Vector3(.203,.151,.22),accent)
		for j in 3: box(end,Vector3(.046+j*.042,.118-j*.014,0),Vector3(.028,.019,.123),accent)
	return {"a":upper,"b":lower,"end":end,"joint":joint}

# 双骨骼逆解。膝盖朝前、肘部向下，端点过远时限制拉伸，避免反折。
func _pose_link(index:int,base:Vector3,target:Vector3,pole:Vector3,length:float,angle:=0.0) -> void:
	var data:Dictionary=limbs[index]
	var axis:=base.direction_to(target)
	var dist:=minf(base.distance_to(target),2.035*length)
	var tip:=base+axis*dist
	var bend:=(pole-axis*pole.dot(axis)).normalized()
	var joint:=(base+tip)*.5+bend*sqrt(maxf(.0002,length*length-.25*dist*dist))
	span(data.a,base,joint)
	span(data.b,joint,tip)
	data.joint.position=joint
	data.end.position=tip
	data.end.rotation.z=angle

func drive(f:Dictionary,tick:int,preview:=false) -> void:
	var mode:String=f.pose
	var id:int=f.move
	var u:float=f.amount
	var a:float=tick
	var walk:=sin(a*.33) if f.walking else 0.
	var bounce:=sin(a*.117)
	var duck:=mode in ["duck","lowp","lowk"]
	var hurt:=mode=="hit"
	var guard:=mode in ["guard","parry"]
	var flying:bool=f.y>0.
	var running:bool=f.dash>0 or mode=="run"
	var front_kick:=mode in ["kick","spin","dive","lowk"]
	var swinging:=mode in ["punch","lowp","skill","impact","throw","cast","aircast","rise","chop"]
	var strength:=u if swinging or front_kick else 0.
	var force:=smoothstep(0.0,1.0,strength)
	var tilt:float=-.083-.128*force-.11*float(duck)+.37*float(hurt)
	var twist:float=-.47-.34*force
	var move_back:=id in [1,2,13,14,20,26,27,28,34,44,48,50] or mode=="impact"
	var stride:=.364+.06*float(duck)
	if move_back: twist+=1.16*force
	if front_kick: tilt=.41*force-.12
	if mode=="rise": tilt=-.27+.63*force
	if mode=="win": tilt=.07
	if mode=="spin": twist=-.5+float(f.age)*TAU/7.
	if running: tilt=-.48
	if preview: twist=.04
	var height:=1.015+.026*bounce-.375*float(duck)-.11*float(running)-.04*absf(walk)
	if f.move==7: height-=.22*(1.-force)
	waist.position=Vector3(-.063-.129*float(hurt)+.071*force,height,0)
	top.rotation=Vector3(0,twist,tilt)
	head.rotation=Vector3(.035-.24*float(hurt),(.30 if preview else .83)-twist*.75,-tilt*.58+.016*bounce)
	for eye in eyes: eye.scale.y=.115 if hurt or posmod(tick+who*9,174)<4 else 1.
	for j in tails.size(): tails[j].rotation.z=.13*sin(a*.18+j*1.2)-.16*force-.21*float(running)
	if scarf: scarf.rotation.z=-1.12-.18*bounce-.35*float(running)
	var tint:="1799ff" if f.parry or f.flare else ("30ff65" if f.ink else ("ff3420" if id in [7,25] else "ffbd3f"))
	var lit:bool=f.parry or f.flare or f.ink or id in [7,25] or f.stun>0 and f.stun>10 or (f.od and f.move>=0)
	fill.light_color=Color(tint)
	fill.position=Vector3(.57,1.32,.65)
	fill.light_energy=1.65 if lit else 0.
	var size_shadow:=1.-minf(.42,f.y*.002)
	shadow.position.y=.008-f.y*.01
	shadow.scale=Vector3(1.88*size_shadow,.014,.78*size_shadow)
	for j in 2:
		var d:int=2*j-1
		var shoulder:=waist.position+top.transform*Vector3(.293*d,.684,-.118*d)
		var hip:=waist.position+Vector3(.127*d,-.03,-.092*d)
		var left:bool=d<0
		var arm_target:=Vector3(.079 if left else .561,1.73+.023*bounce-(.37 if duck else 0.),.338 if left else -.047)
		var foot:=Vector3((stride+walk*.34)*d,.114+maxf(0.,d*cos(a*.33)*.156)*float(f.walking),-.2*d)
		var angle:float=0.
		if flying:
			foot=Vector3(.394*d,.52+.19*d,-.172*d)
			angle=-.35
		if running:
			arm_target=Vector3(-.472 if left else .923,1.341 if left else 1.1,-.26*d)
			foot=Vector3(.553*d,.144+.218*maxf(walk*d,0.),-.16*d)
		if guard:
			arm_target=Vector3(.401+.182*d,1.927-.09*d,.06-.185*d)
			if mode=="parry": arm_target=Vector3(.508+.12*d,1.61+.26*d,.11-.23*d)
		if mode=="win" and left: arm_target=Vector3(-.29,2.613,.08)
		if hurt: arm_target=Vector3(-.38+.35*d,1.37+.316*d,-.26*d)
		if mode=="vault": arm_target=Vector3(-.142+.609*d,2.04+.2*d,-.126*d)
		if swinging and (left==move_back or mode in ["cast","aircast","throw"]):
			var goal:=Vector3(1.422,1.616-.61*float(duck),-.124*d)
			if mode=="rise": goal=Vector3(.57,2.697,0.)
			if mode=="chop": goal.y=2.08-.73*force
			if mode=="cast": goal.y=1.218
			if mode=="aircast": goal.y=.943
			if mode=="throw": goal.y=1.201
			if mode=="impact": goal.y=1.354
			arm_target=arm_target.lerp(goal,force)
		if front_kick and not left:
			var goal:=Vector3(1.477,.41 if duck else (1.518 if id%3==2 else 1.023),-.059)
			if mode=="spin": goal=Vector3(cos(twist)*1.45,1.31,-sin(twist)*1.45)
			if mode=="dive": goal.y=.09
			foot=foot.lerp(goal,1. if mode=="spin" else force)
			angle=-.62*force
		_pose_link(j*2,shoulder,arm_target,Vector3(-.35,-1,-.32*d),.494, .31 if guard else 0.)
		_pose_link(j*2+1,hip,foot,Vector3(1,.06,-.32*d),.548,angle)


	_trail(f.get("ink",0))

# 绿冲时在世界坐标记录两次真实姿态。残影跟随发动位置，掉帧也不会漂移到对手身上。
func _trail(ink:int) -> void:
	if ink==0 and not last_ink: return
	if echoes.is_empty():
		for node in find_children("*","MeshInstance3D",true,false):
			if node!=shadow and node.get_aabb().size.length()>.29: sources.append(node)
		for j in 2:
			var layer:=pivot(self)
			layer.top_level=true
			var m:=paint("+0bc99038" if j==0 else "+8aff602b")
			m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
			m.cull_mode=BaseMaterial3D.CULL_BACK
			for source in sources:
				var echo:=MeshInstance3D.new()
				echo.mesh=source.mesh
				echo.material_override=m
				echo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				layer.add_child(echo)
			echoes.append(layer)
	if ink>last_ink:
		for layer in echoes: layer.visible=false
	for j in 2:
		var layer:Node3D=echoes[j]
		if ink<=10+j*2:
			layer.hide()
		elif ink<=23-j*3 and not layer.visible:
			for k in sources.size():
				layer.get_child(k).transform=sources[k].global_transform
			layer.show()
	last_ink=ink
