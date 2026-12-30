extends Control

# 追打只占用便利店南边这段街。原地图暂停，走路和出拳都用当前视口坐标，
# 不移动世界中的交互点，不把追逐中的坐标写入存档。
const Cast = preload("res://story/people.gd")
const Knockdown = preload("res://errands/knockdown.gd")
const UI = preload("res://ui.gd")
const STREET := Rect2(176,353,745,124)
const ROUTE := [Vector2(867,451),Vector2(530,378),Vector2(208,455),Vector2(494,456),Vector2(823,367),Vector2(275,372)]
const GOAL := 4
# 第二拳后柚子回一拳。先看清方向，再给玩家留出侧移的时间。
const WINDUP := 0.56
const CONTACT := 0.69
const RECOVERED := 1.12
const REACH := 152.0
var hub
var camera
var hidden_nodes := []
var runner := Cast.new()
var yuzu := Cast.new()
var marks := []
var button: Button
var cue: Label
var effects := Node2D.new()
var ending: Knockdown
var replies: Control
var ribbon: Control
var bar: Control
var route := 0
var rest := 0.48
var hits := 0
var swing := 0.0
var hit := false
var dash := 0.0
var fist := Vector2.RIGHT
var impact := Vector2.ZERO
var flinch := 0.0
var counter := -1.0
var counter_from: Vector2
var counter_dir: Vector2
var counter_hit := false
var finished := false

func setup(owner_hub):
	hub=owner_hub
	for node in [hub.hero.sprite,hub.places.yuzu,hub.job.hover,hub.q.journal,hub.get_node("../SaveGame/Menu/Shortcut")]:
		if node.visible:
			hidden_nodes.append(node)
			node.hide()
	camera=hub.hero.get_node("Camera2D")
	if camera.scaling:camera.scaling.kill()
	camera.zoom=Vector2.ONE*1.25
	camera.pan=Vector2(1352,908)
	camera._place()
	runner.position=Vector2(302,450)
	yuzu.position=Vector2(714,405)
	yuzu.who=Cast.YUZU
	for actor in [runner,yuzu]:
		add_child(actor)
		actor.scale=Vector2(5,5)
	effects.draw.connect(_draw_effects)
	add_child(effects)
	ribbon=UI.panel(self,Rect2(400,25,352,66),"183448")
	UI.label(ribbon,Rect2(23,8,135,50),"追上柚子",23,UI.GOLD,true)
	for i in GOAL:
		var frame=UI.fill(ribbon,Rect2(162+42*i,21,35,24),"0c1f33")
		marks.append(UI.fill(frame,Rect2(4,4,27,16),"497174"))
	bar=UI.panel(self,Rect2(194,539,764,80),"163849")
	UI.label(bar,Rect2(18,12,540,56),"WASD 移动　·　他还手就往边上躲　·　Esc 先走",19,UI.PAPER,true)
	button=UI.button(bar,Rect2(565,15,181,50),"出拳　空格",punch,true)
	cue=UI.label(self,Rect2(0,0,236,42),"",21,UI.MINT,true)
	cue.add_theme_color_override("font_outline_color",Color("24152f"))
	cue.add_theme_constant_override("outline_size",8)
	_pose(runner,Vector2.ZERO,yuzu.position-runner.position,0)
	_pose(yuzu,Vector2.ZERO,runner.position-yuzu.position,0)
	_feedback()

func _exit_tree():
	for node in hidden_nodes:
		if is_instance_valid(node):node.show()
	if is_instance_valid(camera) and camera.is_inside_tree():
		camera.zoom=Vector2.ONE*camera.VILLAGE[camera.level]
		camera.follow(0.0)

func leave():
	if finished or ending:return
	finished=true
	hub.finish_chase(false)

func near() -> bool:
	return ((yuzu.position-runner.position)*Vector2(1,1.7)).length()<=138

func punch():
	if finished or ending or swing>0 or flinch>0 or dash>0 or counter>=0:return
	swing=0.34
	fist=runner.position.direction_to(yuzu.position)
	if fist.is_zero_approx():fist=Vector2.RIGHT
	hit=near()
	if not hit:
		Settings.fx("step",1.55)
		return
	hits+=1
	marks[hits-1].color=Color(UI.GOLD)
	flinch=0.41
	impact=yuzu.position-fist*34-Vector2(0,57)
	Settings.fx("door",1.8+hits*0.08,-3)
	if hits==GOAL:
		# 收拳、击倒和吐痰一气呵成，防止连按跳过落地或重复交任务。
		for node in [yuzu,cue,bar,ribbon]:node.hide()
		ending=Knockdown.new()
		add_child(ending)
		runner.z_index=0
		ending.z_index=1
		effects.z_index=2
		ending.begin(runner,yuzu.position)
		return
	# 往空的一边退，让柚子有机会跑开，避免把他堵在画面边缘连按。
	route=2 if yuzu.position.x>550 else 0
	dash=0.46
	rest=0.0

func _physics_process(dt:float):
	if finished or not hub:return
	swing=maxf(0,swing-dt)
	if ending:
		effects.queue_redraw()
		if ending.tick(dt):
			finished=true
			replies=Control.new()
			UI.attach(replies,self,Rect2(0,0,1152,648))
			replies.z_index=4
			hub.finish_chase(true)
		return
	if flinch>0:
		flinch=maxf(0,flinch-dt)
		if flinch==0 and hits==2:
			counter=0
			counter_from=yuzu.position
			counter_dir= -fist
	var move:=Input.get_vector("move_left","move_right","move_up","move_down")
	if swing>0.14:move=Vector2.ZERO
	var walk:=Vector2.ZERO
	if flinch>0:
		if flinch>0.29:walk=fist*250
	elif counter>=0:
		# 反击时可以自由移动。只有被打中的短暂后仰会打断移动。
		_counter_step(dt)
		if counter_hit and counter<CONTACT+0.21:move=Vector2.ZERO
	elif dash>0:
		dash=maxf(0,dash-dt)
		walk=yuzu.position.direction_to(ROUTE[route])*585
	elif rest>0:
		rest-=dt
	else:
		var goal:Vector2=ROUTE[route]
		walk=yuzu.position.direction_to(goal)*(167+hits*22)
		if yuzu.position.distance_to(goal)<6:
			route=(route+1)%ROUTE.size()
			rest=0.45
	yuzu.position=(yuzu.position+walk*dt).clamp(STREET.position,STREET.end)
	var next:Vector2=runner.position+move*dt*325
	var sep:=next-yuzu.position
	if (dash==0 or counter>=0) and sep.length()<85:
		next=yuzu.position+(sep.normalized() if sep.length()>0.01 else Vector2.LEFT)*85
	runner.position=next.clamp(STREET.position,STREET.end)
	var offset:=yuzu.position-runner.position
	_pose(runner,move,offset if near() or move.is_zero_approx() or swing>0 else move,dt)
	var looking:=walk if walk.length()>0 and flinch<=0 else -offset
	_pose(yuzu,walk,counter_dir if counter>=0 else looking,dt)
	yuzu.blink=flinch>0 or yuzu.blink
	yuzu.rotation=sin(flinch*28)*0.16 if flinch>0 else 0.0
	runner.rotation=signf(fist.x)*0.13 if swing>0.2 else 0.0
	if counter>=0:
		# 抬手时后仰，打出去后再收拳。出拳途中不再跟着玩家改变方向。
		var lean:=smoothstep(0,WINDUP,counter)-smoothstep(WINDUP,CONTACT,counter)
		yuzu.rotation=signf(counter_dir.x)*(-0.16*lean+_extension()*0.21)
		if counter_hit and counter<CONTACT+0.24:
			runner.blink=true
			runner.rotation=signf(counter_dir.x)*0.24*(1.0-smoothstep(CONTACT,CONTACT+0.24,counter))
	yuzu.z_index=int(offset.y>0)
	runner.z_index=int(offset.y<=0)
	effects.z_index=2
	cue.z_index=3
	_feedback()
	effects.queue_redraw()

func _extension() -> float:
	return smoothstep(WINDUP,CONTACT,counter)*(1.0-smoothstep(CONTACT+0.05,CONTACT+0.23,counter))

func _counter_step(dt:float):
	var previous:=counter
	counter+=dt
	yuzu.position=(counter_from+counter_dir*54*_extension()).clamp(STREET.position,STREET.end)
	if previous<CONTACT and counter>=CONTACT:
		# 只在拳头伸到最远时判定一次，错开拳路就能躲过。
		var end:=counter_from+counter_dir*REACH
		var closest:=Geometry2D.get_closest_point_to_segment(runner.position,counter_from+counter_dir*38,end)
		counter_hit=((runner.position-closest)*Vector2(1,1.25)).length()<=53
		if counter_hit:
			impact=runner.position-counter_dir*33-Vector2(0,57)
			Settings.fx("door",1.68,-2)
		else:
			Settings.fx("step",1.62)
	if counter_hit and counter>=CONTACT and counter<CONTACT+0.19:
		var shove:=counter_dir*dt*880*(1-(counter-CONTACT)/0.19)
		runner.position=(runner.position+shove).clamp(STREET.position,STREET.end)
	if counter>=RECOVERED:counter= -1

func _pose(actor,velocity:Vector2,facing:Vector2,dt:float):
	actor.walking=not velocity.is_zero_approx()
	actor.step+=dt*(13 if actor.walking else 3)
	actor.blink=fmod(actor.step+5,17)<0.44
	actor.direction=facing
	actor.queue_redraw()

func _feedback():
	cue.position=yuzu.position.round()-Vector2(118,209)
	cue.text="柚子"
	if flinch>0:cue.text=["哎！","你还打？","操！"][hits-1]
	elif counter>=0:
		cue.text="躲开！" if counter<CONTACT else ("还打不打？" if counter_hit else "你别跑啊！")
	elif dash>0:cue.text="你真打啊？" if hits==1 else "快追！"
	elif swing>0 and not hit:cue.text="够不着！"
	elif near():cue.text="现在打！"
	var bright:=near() and flinch<=0 and dash<=0
	var color:=UI.MINT if bright else UI.GOLD
	if counter>=0 and counter<CONTACT:color="ff9775"
	cue.add_theme_color_override("font_color",Color(color))
	button.disabled=dash>0 or flinch>0 or swing>0 or counter>=0
	button.text="出拳！　空格" if bright else "出拳　空格"
	if counter>=0 and counter<CONTACT:button.text="WASD　躲开"

func _draw_effects():
	if counter>=0:
		if counter<WINDUP:
			# 橙色箭头只标记将要出拳的方向，蓄力时没有伤害。
			var axis:=counter_dir
			var tip:=counter_from+axis*REACH
			for i in 3:
				var center:=tip-axis*(i*31+fmod((WINDUP-counter)*110,31))
				for side in [-1,1]:
					var tail:Vector2=center-axis*13+axis.orthogonal()*side*10
					effects.draw_line(tail.round(),center.round(),Color("522238"),10)
					effects.draw_line(tail.round(),center.round(),Color("ff8855"),5)
			var hand:=yuzu.position+Vector2(0,-58)
			_glove(hand,hand-counter_dir*(26+counter*28),"ffdfad")
		elif counter<CONTACT+0.23:
			var hand:=yuzu.position+Vector2(0,-58)
			_glove(hand,hand+counter_dir*(33+65*_extension()),"fff4dc")
			if counter_hit:_burst(counter-CONTACT)
		return
	if swing<=0.12:return
	var hand:=runner.position+Vector2(0,-54)
	var reach:=sin((0.34-swing)/0.22*PI)
	_glove(hand,hand+fist*(40+51*reach),"3b9796")
	if hit:_burst(0.34-swing)

func _glove(hand:Vector2,tip:Vector2,sleeve:String):
	var end:=tip.round()
	effects.draw_line(hand,end,Color("28203b"),26)
	effects.draw_line(hand,end,Color(sleeve),16)
	effects.draw_rect(Rect2(end-Vector2(16,15),Vector2(32,30)),Color("33233b"))
	effects.draw_rect(Rect2(end-Vector2(11,10),Vector2(22,20)),Color("f99062"))
	effects.draw_rect(Rect2(end-Vector2(11,10),Vector2(22,12)),Color("ffe0a4"))

func _burst(age:float):
	for i in 8:
		var axis:=Vector2.from_angle(i*PI/4+0.25)
		var star:=impact+axis*(30+age*195)
		var tint:=Color("fff5b1") if i%2 else Color("ff9540")
		effects.draw_line(star.round(),(star+axis*19).round(),tint,7)
		effects.draw_rect(Rect2(star.round()-Vector2(4,4),Vector2(8,8)),Color.WHITE)
