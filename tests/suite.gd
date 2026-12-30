extends SceneTree

# 每组用例由 run.ps1 启动独立的 Godot 进程。先检查用户目录，再允许场景读写。

var p
var q
var d
var m
var main
var save
var item
var giver
var fox
var save_file="user://save_can.json"
var mode=""
var folder=""
var count=0
var failed=0

func _initialize():
	call_deferred("run")
func check(ok,msg):
	count+=1
	if not ok:
		failed+=1
		print("FAIL ",msg," paused=",paused)
func state():
	return JSON.parse_string(FileAccess.get_file_as_string(save_file))
func frames(n=5):
	for i in n:
		await physics_frame
func key(code,press=true,echo=false):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=press
	e.echo=echo
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code=KEY_E):
	key(code)
	key(code,false)
func click(x,y):
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(x,y)
	motion.global_position=motion.position
	root.push_input(motion,true)
	for press in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=Vector2(x,y)
		e.global_position=e.position
		e.pressed=press
		root.push_input(e,true)
# 图形测试切换窗口时 Godot 会释放按键。用真实按键状态持续按住 M，
# 等待一次绘制后再检查地图；行走测试同样按当前输入状态补发方向键。
func map_shot(name):
	for i in 6:
		if not Input.is_action_pressed("floor_map"):key(KEY_M)
		await process_frame
	await shot(name)

func shot(name):
	await frames(5)
	if folder.is_empty():return
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	check(pic.save_png(folder+"/"+name+".png")==OK,"wrote "+name)
func walk(code,ticks):
	key(code)
	for i in ticks:
		await physics_frame
		var action="move_left" if code==KEY_A else "move_right"
		if not Input.is_action_pressed(action):key(code)
	key(code,false)
	await frames(8)
func press_n(n):
	for i in n:
		tap()
		await frames(2)
func step_to(pos):
	p.global_position=pos
	await frames(14)

var bag
var inv
const PARTS=["case","board","cpu","cooler","ram","gpu","ssd","psu"]
const ORDER=["ssd","gpu","cooler","board","psu","case","ram","cpu"]

var clear={}
var route_length=0
func survey(office=false):
	clear.clear()
	var query=PhysicsShapeQueryParameters2D.new()
	var foot=p.get_node("CollisionShape2D")
	query.shape=foot.shape.duplicate()
	query.shape.height=48
	query.shape.radius=16
	query.collision_mask=1
	var space=p.get_world_2d().direct_space_state
	for x in (range(-425,-325) if office else range(-67,140)):
		for y in (range(-18,32) if office else range(-32,79)):
			var tile=Vector2i(x,y)
			query.transform=Transform2D(foot.rotation,Vector2(tile*16))
			if space.intersect_shape(query,1).is_empty():clear[tile]=true
func navigate(target):
	var origin=Vector2i((p.global_position/16).round())
	var prev={origin:origin}
	var queue=[origin]
	var dest=null
	var n=0
	while n<queue.size():
		var tile=queue[n]
		n+=1
		var goal=target.home if target==q.lvti else target.global_position
		if target.name.begins_with("Stop_") and target.name!="Stop_shop":
			goal=main.get_node("Errands").SPOTS[str(target.name).trim_prefix("Stop_")][1]
		if (not target.get("front_only") or tile.y*16>=goal.y-25) and Vector2(tile*16).distance_to(goal)<(63 if target==q.lvti or target.name.begins_with("Stop_") else 86):
			dest=tile
			break
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=tile+dir
			if not clear.has(next) or prev.has(next):continue
			prev[next]=tile
			queue.append(next)
	if dest==null:
		check(false,"no route to "+target.name)
		return
	var path=[]
	while dest!=origin:
		path.push_front(Vector2(dest*16))
		dest=prev[dest]
	var keys=[KEY_A,KEY_D,KEY_W,KEY_S]
	var actions=["move_left","move_right","move_up","move_down"]
	for point in path:
		for i in 15:
			var v=point-p.global_position
			if v.length()<4.5:break
			var want=[v.x < -2.7,v.x > 2.7,v.y < -2.7,v.y > 2.7]
			for j in 4:
				if want[j]!=Input.is_action_pressed(actions[j]):
					key(keys[j],want[j])
			await physics_frame
			route_length+=1
	for k in keys:key(k,false)
	await frames(4)
	print("Walked to ",target.name," at ",p.position.round()," distance ",roundi(p.position.distance_to(target.global_position)))
	check(d.speaker==target,"reached "+target.name)
var h
var t
func through(inside: bool, spam=false):
	var start=p.global_position
	tap()
	if not t.busy:
		check(false,"failed to open door "+str(d.speaker))
		print("FAIL no transition")
		quit(1)
		return
	await frames(3)
	check(t.busy and paused and t.curtain.visible,"paused through door")
	if spam:
		tap()
		tap(KEY_ESCAPE)
		tap(KEY_B)
	await frames(38)
	check(not paused and not t.busy and not t.curtain.visible,"transition finished")
	check(not bag.overlay.visible and not m.overlay.visible,"inputs ignored")
	check(t.indoors==inside and (h.room!=null)==inside,"right scene")
	check(state().indoors==inside,"door progress saved")
	check(start!=p.global_position,"moved")
	if inside:
		check(root.get_camera_2d()==h.room.get_node("Camera2D"),"room camera")
		check(p.global_position==h.room.entry.global_position,"entry marker")
	else:
		check(root.get_camera_2d()==p.get_node("Camera2D"),"player camera")
		check(p.global_position==h.doorstep.global_position,"doorstep")
func move(x,y,ticks):
	var keys=[]
	if x!=0: keys.append(KEY_D if x>0 else KEY_A)
	if y!=0: keys.append(KEY_S if y>0 else KEY_W)
	for k in keys:key(k)
	await frames(ticks)
	for k in keys:key(k,false)
	await frames(4)
func home_survey():
	var query=PhysicsShapeQueryParameters2D.new()
	var foot=p.get_node("CollisionShape2D")
	query.shape=foot.shape.duplicate()
	query.shape.height=42
	query.shape.radius=12
	query.collision_mask=1
	var space=p.get_world_2d().direct_space_state
	for x in range(390,802):
		for y in range(43,203):
			var tile=Vector2i(x,y)
			query.transform=Transform2D(foot.rotation,Vector2(tile*12))
			if Geometry2D.is_point_in_polygon(h.room.to_local(Vector2(tile*12)),h.room.floor_shape.polygon) and space.intersect_shape(query,1).is_empty():clear[tile]=true
func home_nav(target):
	var origin=Vector2i((p.global_position/12).round())
	var prev={origin:origin}
	var queue=[origin]
	var dest=null
	var n=0
	while n<queue.size():
		var tile=queue[n]
		n+=1
		if target.distance_to_surface(Vector2(tile*12))<(38 if target.name=="Switch" else 63) and target.can_reach(Vector2(tile*12)):
			dest=tile
			break
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=tile+dir
			if not clear.has(next) or prev.has(next):continue
			prev[next]=tile
			queue.append(next)
	if dest==null:
		check(false,"no route to "+target.name)
		return
	var path=[]
	while dest!=origin:
		path.push_front(Vector2(dest*12))
		dest=prev[dest]
	var keys=[KEY_A,KEY_D,KEY_W,KEY_S]
	var actions=["move_left","move_right","move_up","move_down"]
	for point in path:
		for i in 15:
			var v=point-p.global_position
			if v.length()<4.5:break
			var want=[v.x < -2.7,v.x > 2.7,v.y < -2.7,v.y > 2.7]
			for j in 4:
				if want[j]!=Input.is_action_pressed(actions[j]):
					key(keys[j],want[j])
			await physics_frame
			route_length+=1
	for k in keys:key(k,false)
	await frames(4)
	print("Walked to ",target.name," at ",p.position.round()," distance ",roundi(p.position.distance_to(target.global_position)))
	check(d.speaker==target,"reached "+target.name)

var room
func sqm(x,y):
	return h.ROOM_ORIGIN+Vector2(2700,516)+Vector2(x-y-24,(x+y-176)*0.5)*2.25
func go(x,y):
	await step_to(sqm(x,y))
	emit_spot()
func emit_spot():
	print("in ",room.get_node("Navigation/Plan").location," ",room.Plan.to_plan(room.to_local(p.position)).round()," active ",d.speaker)
func wheel(up=true):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
	e.position=Vector2(638,417)
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)
	await frames()

func click_at(u,v,id):
	await go(u,v)
	check(d.speaker==room.get_node(id),id)
	if d.speaker==room.get_node(id):tap()
	await frames()
# 用比实际角色更大的脚底碰撞体筛选可行走的点。
func room_scan():
	var query=PhysicsShapeQueryParameters2D.new()
	var foot=p.get_node("CollisionShape2D")
	query.shape=foot.shape.duplicate()
	query.shape.height=42
	query.shape.radius=12
	query.collision_mask=1
	var space=p.get_world_2d().direct_space_state
	for x in range(390,802):
		for y in range(43,203):
			var tile=Vector2i(x,y)
			query.transform=Transform2D(foot.rotation,Vector2(tile*12))
			if Geometry2D.is_point_in_polygon(room.to_local(Vector2(tile*12)),room.floor_shape.polygon) and space.intersect_shape(query,1).is_empty():clear[tile]=true
func zone(tile):
	return room.Plan.room_at(room.Plan.to_plan(room.to_local(Vector2(tile*12))))
func visit(target):
	var origin=Vector2i((p.global_position/12).round())
	var prev={origin:origin}
	var queue=[origin]
	var dest=null
	var n=0
	while n<queue.size():
		var tile=queue[n]
		n+=1
		if zone(tile)==target and zone(tile+Vector2i.UP)==target and zone(tile+Vector2i.DOWN)==target and zone(tile+Vector2i.LEFT)==target and zone(tile+Vector2i.RIGHT)==target:
			dest=tile
			break
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=tile+dir
			if not clear.has(next) or prev.has(next):continue
			prev[next]=tile
			queue.append(next)
	if dest==null:
		check(false,"no route to "+target)
		return
	var path=[]
	while dest!=origin:
		path.push_front(Vector2(dest*12))
		dest=prev[dest]
	var keys=[KEY_A,KEY_D,KEY_W,KEY_S]
	var actions=["move_left","move_right","move_up","move_down"]
	for point in path:
		for i in 15:
			var v=point-p.global_position
			if v.length()<4.5:break
			var want=[v.x < -2.7,v.x > 2.7,v.y < -2.7,v.y > 2.7]
			for j in 4:
				if want[j]!=Input.is_action_pressed(actions[j]):
					key(keys[j],want[j])
			await physics_frame
			route_length+=1
	for k in keys:key(k,false)
	await frames(4)
	check(room.get_node("Navigation/Plan").location==target,"reached "+target+" got "+room.get_node("Navigation/Plan").location)
func run():
	var args=OS.get_cmdline_user_args()
	mode=args[0]
	if args.size()>1:
		folder=args[1]
		DirAccess.make_dir_recursive_absolute(folder)
	if not ProjectSettings.globalize_path(save_file).contains("/check/save-"):
		print("Not an isolated test");quit(3);return
	if mode=="menu":
		await main_menu()
		return
	main=load("res://main.tscn").instantiate()
	root.add_child(main)
	current_scene=main
	p=main.get_node("Player")
	q=main.get_node("CaseQuest")
	d=p.get_node("TalkRange")
	m=main.get_node("SaveGame/Menu")
	save=main.get_node("SaveGame")
	item=main.get_node("GlassCase")
	giver=main.get_node("Roommate")
	fox=main.get_node("ForestGuide")
	await frames(10)
	print(mode, " entered ",p.position," stage ",q.stage," hud ",q.journal.visible," item ",item.visible," camera ",p.get_node("Camera2D").get_screen_center_position())
	check((not paused or main.get_node("Errands").screen=="messages") and not d.box.visible,"no stale modals")
	bag=main.get_node("Backpack")
	inv=p.get_node("Inventory")
	print("items ",inv.items," tracking ",q.tracked)

	h=main.get_node("House")
	t=root.get_node("Travel")
	print("room ",t.indoors," power ",h.computer_on)

	match mode:
		"yuzu_accept","yuzu_chase","yuzu_report":await test_yuzu_save()
		"walk": await test_walk()
		"exam": await test_exam()
		"shared": await test_shared()
		"end","bench","scene","reload","final": await story()
		"video_save","video_like","video_load": await test_video_save()
		"ridge_save","ridge_load","ridge_search": await test_clinic_save()
		"time": await test_time()
		"people": await test_people()
		"food": await test_food()
		"zooms": await test_zooms()
		"badclinic","badram","done","badjson","badneeds","badfriend","badfuture","badparts": await test_save_guard()
		"save","load","desk","partial": await test_resume()
		_: quit(2)

func test_walk():

	if not t.indoors:
		await step_to(Vector2(475,213))
		await through(true,true)
	room=h.room
	check(is_instance_valid(room),"instance")
	print("initial ",room.to_local(p.global_position)," camera ",room.camera.get_screen_center_position()," frame ",room.computer.frame)
	room_scan()
	var origin=Vector2i((p.position/12).round())
	var seen={origin:true}
	var queue=[origin]
	var found={}
	var n=0
	while n<queue.size():
		var tile=queue[n]
		n+=1
		var point=room.Plan.to_plan(room.to_local(Vector2(tile*12)))
		var loc=room.Plan.room_at(point)
		found[loc]=found.get(loc,0)+1
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=tile+dir
			if not clear.has(next) or seen.has(next):continue
			seen[next]=true
			queue.append(next)
	print("reachable ",seen.size()," / ",clear.size()," regions ",found.size()," ",found)
	for a in room.Plan.ROOMS:
		check(found.has(a[0]),"accessible "+a[0])

	for target in ["玄关","餐厅","卫生间","客厅","阳台","卧室","厨房"]:
		await visit(target)
	print("visited ",7," rooms movement ticks ",route_length," checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_exam():

	if not t.indoors:
		await step_to(Vector2(475,213))
		await through(true,true)
	room=h.room
	check(is_instance_valid(room),"instance")
	print("initial ",room.to_local(p.global_position)," camera ",room.camera.get_screen_center_position()," frame ",room.computer.frame)
	room_scan()
	var origin=Vector2i((p.position/12).round())
	var seen={origin:true}
	var queue=[origin]
	var found={}
	var n=0
	while n<queue.size():
		var tile=queue[n]
		n+=1
		var point=room.Plan.to_plan(room.to_local(Vector2(tile*12)))
		var loc=room.Plan.room_at(point)
		found[loc]=found.get(loc,0)+1
		for dir in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=tile+dir
			if not clear.has(next) or seen.has(next):continue
			seen[next]=true
			queue.append(next)
	print("reachable ",seen.size()," / ",clear.size()," regions ",found.size()," ",found)
	for a in room.Plan.ROOMS:
		check(found.has(a[0]),"accessible "+a[0])

	var life=main.get_node("Life")
	var a=room.actions
	var targets=a.spots.duplicate()
	for name in ["LightA","Switch","Television","Stove","Exit"]:
		targets[name]=room.get_node(name)
	var best={}
	var score={}
	for tile in queue:
		var pt=Vector2(tile*12)
		for name in targets:
			var t1=targets[name]
			if pt.distance_to(t1.global_position)>195:continue
			if not t1.can_reach(pt):continue
			var s=t1.distance_to_surface(pt)+pt.distance_to(t1.global_position)*0.1
			if score.get(name,10000)>s:
				score[name]=s
				best[name]=pt
	for name in targets:
		if mode.begins_with("pics") and name not in ["Sofa","BedA","Fridge","TubA","GamingChair","ShowerC"]: continue
		if not best.has(name):
			check(false,"inaccessible "+name)
			continue
		p.global_position=best[name]
		await frames(6)
		if d.speaker!=targets[name]:
			var ok=false
			for tile in queue:
				var pt=Vector2(tile*12)
				if pt.distance_to(targets[name].global_position)>160:continue
				if not targets[name].can_reach(pt):continue
				p.global_position=pt
				await frames(4)
				if d.speaker==targets[name]:
					ok=true
					break
			if not ok:
				check(false,"miss "+name+" got "+str(d.speaker))
				continue
		check(d.speaker==targets[name],"usable "+name)
		if name in ["Exit"]:continue
		var last=p.global_position
		tap()
		await frames(21)
		if name not in a.spots:
			if name=="Stove":
				check(paused and life.kitchen.get_child_count()==1,"cook")
				tap(KEY_ESCAPE)
				await frames()
			check(targets[name].action in ["开灯","关灯","开机","关机","打开","关闭","开火","关火","做饭"],name)
			continue
		if life.view.visible:
			check(life.storage==name,"store "+name)
			if name=="Fridge":
				var num=life.stores.bag.apple
				for key1 in life.view.find_children("*","Button",true,false):
					if key1.text.contains("苹果"):
						var pos=key1.get_global_rect().get_center()
						click(pos.x,pos.y)
						break
				check(life.stores.bag.apple==num-1,"deposit")
				check(state().life.stores.Fridge.get("apple",0)==1,"stored in save")
				life.transfer("apple",1)
				check(life.stores.bag.apple==num,"withdraw")
			if mode.begins_with("pics"):await shot(name)
			tap()
		else:
			check(a.using==name and d.locked, "action "+name)
			if mode.begins_with("pics"):
				await frames(14)
				await shot(name)
			if a.resting:
				if name=="BedA":
					tap(KEY_SPACE)
					await frames(111)
				else:tap()
			else:
				await frames(150)
				if name=="Dining" and life.view.visible:tap(KEY_I)
		await frames(4)
		check(p.is_physics_processing() and not paused and not d.locked and last.distance_to(p.global_position)<3,"resume "+name)
	print("targets ",targets.size()," checks ",count," failures ",failed)
	quit(1 if failed else 0)

# 模拟键盘走路、鼠标装机、交付和开机。
# 从主地图的实际交互点进入，不跳过按键和物理检测。
func clinic_talk(c,decline):
	tap()
	await frames(5)
	check(paused and c.mode==c.Mode.ENTER,"clinic entry")
	if decline:
		await frames(190)
	else:
		tap()
	await press_n(5)
	check(c.mode==c.Mode.WAIT,"doctor hesitates")
	await frames(90)
	await press_n(4)
	check(c.mode==c.Mode.TALK and c.line==9,"deal")
	if decline:
		click(924,520)
	else:
		tap(KEY_2)
	check(c.mode==c.Mode.REPLY and clinic_has_line(c,"干医生","嗯。" if decline else "我知道啊。"),"doctor acknowledges the selected answer")
	await press_n(1)
	check(c.mode==c.Mode.QUESTION and clinic_has_line(c,"罐头","啥情况啊？"),"player follows up")
	await press_n(1)
	check(c.mode==c.Mode.ASK and clinic_has_line(c,"干医生","他来拔牙，被我不小心给拔死了。赶紧的吧。"),"doctor explains before choice")
	if decline:
		click(925,579)
	else:
		tap(KEY_1)
	await frames(4)

func clinic_has_line(c,who,words):
	var labels=[]
	for label in c.hud.find_children("*","Label",true,false):
		labels.append(label.text)
	return who in labels and words in labels

func test_clinic():
	var c=main.get_node("Clinic")
	var door=main.get_node("ClinicDoor")
	var r=c.route
	check(q.clinic_step==0 and not q.pickups.ram.visible,"memory locked")
	q.pickups.ram.pick_up()
	check("ram" not in inv.items,"locked pickup ignored")
	await navigate(door)
	await clinic_talk(c,true)
	check(not paused and q.clinic_step==0,"decline")
	await clinic_talk(c,false)
	check(c.mode==c.Mode.TRAIL and state().clinic==1,"two carriers")
	if c.mode!=c.Mode.TRAIL:return
	tap(KEY_B)
	click(1067,57)
	var start=r.position
	await frames(12)
	check(c.mode==c.Mode.PAUSE and r.position==start and not bag.overlay.visible,"pause")
	click(451,381)
	key(KEY_D)
	await frames(295)
	check(r.failures==1 and r.position==start and r.release_keys,"caught and reset to first flag")
	key(KEY_D,false)
	await frames(2)
	for i in 3:
		# 在旗子旁等到探头转开，按键走到下一面旗。第二段从村里重新进入。
		var period=TAU/(1.03+0.06*i)
		var departure=[4.93,1.42,0.45][i]
		for j in 390:
			if absf(fposmod(r.time,period)-departure)<0.015:break
			await physics_frame
		key(KEY_D)
		for j in 330:
			await physics_frame
			if r.checkpoint>i or r.position.x>=795 or r.caught>0:break
		key(KEY_D,false)
		await frames(2)
		print("Hill ",i," pos ",r.position," time ",r.time," step ",q.clinic_step)
		check(r.caught<=0 and (r.checkpoint>i or r.at_goal()),"walk past beam "+str(i))
		if r.caught>0:return
		if i==0:
			check(state().clinic==2,"first checkpoint written")
			tap(KEY_ESCAPE)
			tap(KEY_2)
			await frames(6)
			check(not paused and not c.visible and d.speaker==door,"leave at flag")
			tap()
			await frames(3)
			check(paused and c.mode==c.Mode.TRAIL and r.checkpoint==1 and r.position.x==301,"resume at bridge")
	check(state().clinic==3 and r.at_goal() and not q.pickups.ram.visible,"last flag")
	key(KEY_E)
	await frames(38)
	key(KEY_E,false)
	await frames(4)
	check(r.digging==0 and state().clinic==3,"cancel short hold")
	key(KEY_E)
	await frames(108)
	key(KEY_E,false)
	check(q.clinic_step==4 and state().clinic==4 and c.mode==c.Mode.FINISH,"buried before last line")
	check(q.pickups.ram.visible and "ram" not in inv.items,"clue only")
	await press_n(5)
	check(not paused and not c.visible and q.tracked=="ram","return to village")
	tap()
	await frames(5)
	check(not c.visible and q.clinic_step==4,"cannot restart after burial")

func test_clinic_save():
	var c=main.get_node("Clinic")
	if mode=="ridge_save":
		main.get_node("FirstDay").shift=3
		q.restore_progress(q.Stage.SEARCH,-1,"ram")
		await step_to(Vector2(475,1134))
		q.mark_clinic(3)
		check(state().clinic==3,"saved last flag")
	elif mode=="ridge_load":
		check(not save.unreadable and q.clinic_step==3 and not q.pickups.ram.visible,"progress loaded")
		tap()
		await frames(6)
		check(c.visible and c.route.position.x==538 and c.route.checkpoint==2,"continue at flag")
		tap(KEY_ESCAPE)
		tap(KEY_2)
		q.mark_clinic(4)
		check(state().clinic==4,"saved burial")
	else:
		check(q.clinic_step==4 and q.pickups.ram.visible and "ram" not in inv.items,"ready to search after reload")
		await step_to(Vector2(815,1065))
		tap()
		await frames(6)
		check(state().items==["ram"] and not q.pickups.ram.visible,"search the bush")
		q.pickups.ram.pick_up()
		check(inv.items==["ram"],"memory once")
	print("Clinic checks ",count," failures ",failed)
	quit(1 if failed else 0)

# 在真实的播放器上测完播信号，包含退出、暂停、重播与跨进程补赞。
func test_video():
	var v=main.get_node("VideoMessage")
	check(not q.pickups.has("ssd"),"SSD removed from road")
	check(not q.like_video() and "ssd" not in inv.items,"no early reward")
	q.track("ssd")
	await frames()
	check(q.tracked=="ssd" and q.pointer.visible and "驴踢" in q.objective.text,"locate Lvti")
	await navigate(q.lvti)
	tap()
	await frames(3)
	check(paused and v.mode==v.Mode.COVER and v.like.disabled,"start on cover")
	if v.mode!=v.Mode.COVER:return
	check(is_equal_approx(v.movie.get_stream_length(),376.0/29.0),"full video duration")
	check(v.movie.material==null and v.movie.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR,"video has no pixel grid")
	tap(KEY_F)
	check(not v.enlarged and not v.zoom.visible,"no zoom before playback")
	click(701,539)
	click(315,307)
	await frames(85)
	check(v.mode==v.Mode.PLAYING and v.movie.stream_position>1 and v.like.disabled,"start from thumbnail")
	tap(KEY_M)
	check(v.muted and v.movie.volume_db<=-70,"muted")
	tap(KEY_M)
	tap(KEY_SPACE)
	var time=v.movie.stream_position
	await frames(24)
	check(v.mode==v.Mode.PAUSED and is_equal_approx(time,v.movie.stream_position),"pause")
	await shot("video")
	click(855,390)
	await frames()
	check(v.enlarged and v.movie.size.is_equal_approx(v.LARGE_SCREEN.size) and v.mode==v.Mode.PAUSED,"video fits height")
	await shot("video-large")
	tap(KEY_M)
	tap(KEY_ESCAPE)
	check(not v.enlarged and v.movie.get_rect()==v.SCREEN and v.muted and v.visible and is_equal_approx(time,v.movie.stream_position),"return to chat keeps paused frame and volume")
	tap(KEY_M)
	tap(KEY_ESCAPE)
	await frames(3)
	check(not paused and not v.visible and not state().video_watched,"no watch on cancel")
	check(not root.get_node("Settings").music.stream_paused,"restore background")
	tap()
	await frames(2)
	tap()
	await frames(28)
	check(v.movie.stream_position<1 and not q.video_watched,"start over on return")
	v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(8)
	check(v.mode==v.Mode.PAUSED and v.like.disabled,"pause on focus loss")
	click(675,444)
	await frames(630)
	click(710,533)
	check(v.like.disabled and not q.video_watched and "ssd" not in inv.items,"cannot like before end")
	tap(KEY_F)
	check(v.enlarged and v.mode==v.Mode.PLAYING and v.movie.stream_position>9,"expand during playback without restarting")
	await frames(174)
	check(not v.enlarged and not v.backdrop.visible and v.movie.get_rect()==v.SCREEN,"return to chat on finish")
	check(v.mode==v.Mode.FINISHED and not v.like.disabled and state().video_watched,"end enables like")
	check("ssd" not in state().items and "赞" in q.clue_for("ssd"),"no automatic reward")
	click(699,546)
	await frames(6)
	check(q.video_liked() and inv.items.count("ssd")==1 and v.mode==v.Mode.REWARDED,"like awards one drive")
	click(699,546)
	check(not q.like_video() and inv.items.count("ssd")==1,"cannot duplicate")
	tap(KEY_ESCAPE)
	await frames(5)
	check(main.get_node("Errands").screen=="chapter" and not v.visible and q.stage==q.Stage.READY,"last part can unlock assembly")

func test_video_save():
	var v=main.get_node("VideoMessage")
	if mode=="video_save":
		await step_to(Vector2(-300,493))
		tap()
		await frames(4)
		check(not paused and not v.visible,"no reward before quest")
		main.get_node("FirstDay").shift=3
		q.restore_progress(q.Stage.SEARCH,-1,"ram")
		tap()
		await frames(2)
		tap()
		await frames(810)
		check(q.video_watched and not q.video_liked() and state().tracked=="ssd","watch saved before like")
		check(q.clinic_step==0 and inv.items.is_empty(),"clinic independent")
	elif mode=="video_like":
		check(q.video_watched and not q.video_liked() and not save.unreadable,"restore after watching")
		tap()
		await frames()
		check(v.mode==v.Mode.FINISHED and not v.like.disabled,"ready to like on return")
		tap()
		await frames()
		check(inv.items==["ssd"] and state().items==["ssd"] and not q.pickups.ram.visible,"keyboard like")
	else:
		check(q.video_liked() and inv.items==["ssd"],"inventory persisted")
		tap()
		await frames()
		check(v.like.disabled and v.like.text.contains("已赞"),"like persisted")
		click(637,453)
		await frames(816)
		check(v.like.disabled and v.mode==v.Mode.FINISHED,"replay for free")
		tap(KEY_ESCAPE)
		await frames()
		check(not q.like_video() and inv.items==["ssd"],"one reward after replay")
		tap(KEY_ESCAPE)
		await frames()
		m.right_button.pressed.emit()
		await frames()
		m.left_button.pressed.emit()
		await frames(6)
		check(not q.video_watched and not q.video_liked() and inv.items.is_empty(),"reset clears video")
	print("Video ",mode," checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_time():

	var life=main.get_node("Life")
	var c=life.clock
	if mode=="load":
		check(c.day==2 and c.minute==420,"resume time")
		check(t.indoors,"resume home")
		check(h.switches.LightA==false,"switch restored")
		await through_if_close()
	else:
		for n in [365,780,1095,1320]:
			c.total=n
			c.refresh()
			await frames(10)
			check(c.minute==n,"advance")
			await shot("sky"+str(n))
		check(c.darkness==1,"night")
		c.total=1439.88
		await frames(10)
		check(c.day==1 and c.minute==0,"midnight")
		tap(KEY_B)
		var value=c.total
		await frames(10)
		check(c.total==value,"frozen")
		tap(KEY_B)
		c.sleep()
		await frames()
		check(c.day==1 and c.minute==420,"before dawn")
		await step_to(Vector2(475,213))
		await through(true,true)
		var room=h.room
		c.total=1440+1310
		c.refresh()
		await step_to(sqm(218,483))
		await frames(30)
		await shot("warm")
		room.get_node("LightA").activated.emit()
		await frames(14)
		await shot("dark")
		check(not h.switches.LightA,"switch off")
		room.actions.begin("BedA")
		await frames(32)
		tap(KEY_SPACE)
		await frames(60)
		await shot("sleep")
		await frames(45)
		check(c.day==2 and c.minute==420,"awaken")
		check(state().life.minutes>=3300 and state().life.minutes<3301,"saved")
	print("Clock ", c.date_text()," checks ",count," failures ",failed)
	quit(1 if failed else 0)
func through_if_close():
	await step_to(h.room.exit.global_position-Vector2(66,26))
	await through(false,true)
	await frames(8)

func test_people():

	var l=main.get_node("Life")
	var c=l.clock
	var n=l.neighbours
	if mode=="load":
		check(n.friends[1].bond>=6 and n.friends[1].done==0,"saved errand")
	else:
		await step_to(fox.position+Vector2(0,67))
		check(d.speaker==fox,"near fox")
		tap()
		await frames(5)
		tap(KEY_ESCAPE)
		check(n.friends[1].favor<0 and not d.box.visible,"cancel")
		for i in 2:
			tap()
			await frames(4)
			await shot("fox"+str(i))
			for j in 6:
				if not d.box.visible:break
				tap()
				await frames(3)
		check(l.stores.bag.apple==1 and l.stores.bag.milk==1,"gift")
		check(n.friends[1].bond==6,"bond")
		n._prepare(1)
		check(fox.lines.size()==1 and fox.lines[0]==n.FAVOR_LINES["apple"][3],"follow-up remembers the apple")
		for list in n.FAVORS:
			for id in list:
				var notes=n.FAVOR_LINES[id]
				check(notes.size()==4 and l.Goods.LIST[id][0] in notes[0] and "牛奶" in notes[2],"specific request and reward for "+id)
		key(KEY_J)
		await shot("people")
		key(KEY_J,false)
		await step_to(Vector2(475,213))
		await through(true)
		await frames(55)
		var hit={}
		var foot=PhysicsShapeQueryParameters2D.new()
		foot.collision_mask=1
		foot.shape=fox.get_node("CollisionShape2D").shape
		foot.exclude=[fox.get_rid(),giver.get_rid()]
		var space=fox.get_world_2d().direct_space_state
		for start in [570,600,690,705,780,795,855,930,960,1080,1140,1155,1290,1350,1440+360,1440+420,1440+460]:
			c.total=start
			c.refresh()
			await frames(2)
			for tick in 3000:
				for actor in [giver,fox]:
					foot.transform=Transform2D(PI/2,actor.position)
					var h1=space.intersect_shape(foot,1)
					if not h1.is_empty():
						var name0=actor.name+" "+h1[0].collider.name
						if name0 not in hit:hit[name0]=actor.position
				if n.agenda[0].arrived and n.agenda[1].arrived:break
				await frames(1)
			print(start," ",n.agenda[0].goal," ",giver.position," ",giver.pose," | ",n.agenda[1].goal," ",fox.position)
			for j in 2:check(n.agenda[j].arrived,"arrived "+n.agenda[j].goal)
			if start==1155:check(h.computer_on and giver.pose=="电脑","using pc")
			if start==1350:check(giver.pose=="睡觉" and fox.pose=="帐篷","sleep")
			if start==780:check(h.switches.get("Television",false),"watch")
			if start in [705,780,1155,1350]:
				await step_to(giver.position+Vector2(0,62))
				await frames(20)
				await shot("npc"+str(start))
		check(hit.is_empty(),"wall hits "+str(hit))
		print("collision issues ",hit)
	print("Checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_food():

	var l=main.get_node("Life")
	var bag0=l.stores.bag
	var v=l.needs.values
	if mode=="load":
		check(bag0.has("juice") and not bag0.has("fried") and not bag0.has("soap"),"cooked saved")
		check(l.needs.harvested.has("Camp") and l.needs.harvested.has("GardenB1"),"harvest saved")
		check(v[2]>90 and v[1]>95,"rest saved")
	else:
		await walk(KEY_S,25)
		check(v[0]<84 and v[1]<92 and v[2]<88,"walking")
		for place in ["Market","Camp"]:
			var obj=main.get_node(place)
			await step_to(obj.position+Vector2(0,48))
			check(d.speaker==obj,"basket "+place)
			tap()
			var old=bag0.duplicate()
			await frames()
			tap()
			check(bag0==old and l.needs.harvested.has(place),"limit "+place)
		tap(KEY_B)
		await frames(3)
		tap(KEY_I)
		await frames(3)
		check(l.view.visible and paused and not bag.overlay.visible,"bag switch")
		tap(KEY_B)
		await frames()
		check(bag.overlay.visible and not l.view.visible,"switch back")
		tap(KEY_B)
		await frames()
		await step_to(Vector2(475,213))
		await through(true)
		var a=h.room.actions
		await step_to(h.room.get_node("Stove").global_position+Vector2(0,25))
		check(d.speaker==h.room.get_node("Stove"),"stove")
		var raw=l.stores.duplicate(true)
		tap()
		await frames()
		if l.kitchen.get_child_count()==0:
			print("FAIL stove not found ",d.speaker)
			quit(1)
			return
		await shot("recipes")
		var kitchen=l.kitchen.get_child(0)
		l.stores.bag.erase("egg")
		l.stores.Fridge.erase("egg")
		tap(KEY_1)
		check(kitchen.recipe.is_empty() and "鸡蛋" in kitchen.result.text,"recipe lists missing ingredient")
		for slot in ["bag","Fridge"]:
			if raw[slot].has("egg"):l.stores[slot].egg=raw[slot].egg
		tap(KEY_1)
		await frames()
		tap(KEY_SPACE)
		tap(KEY_ESCAPE)
		await frames(6)
		check(l.stores==raw and not paused,"cancel safely")
		for i in 4:
			tap()
			await frames()
			var game=l.kitchen.get_child(0)
			var recipe=game.MENU.keys()[i]
			tap(KEY_1+i)
			await frames(3)
			check(game.recipe==recipe,"choose "+recipe)
			for j in 3:
				for k in 190:
					if abs(game.cursor-game.targets[j])<0.052:break
					await frames(1)
				if i==0 and j==2:await shot("timing")
				if j==1:click(576,500)
				else:tap(KEY_SPACE)
				await frames(4)
			check(bag0.has(recipe) and not paused,"made "+recipe)
		await frames()
		check(l.kitchen.get_child_count()==0,"shut down")
		l.needs.adjust(-55,-55,-68)
		tap(KEY_I)
		await shot("food")
		l.consume("fried")
		check(not bag0.has("fried") and v[0]>45,"ate")
		tap(KEY_I)
		await frames()
		for id in ["GardenB1","TubA","BedA"]:
			a.begin(id)
			await frames(16)
			if id=="BedA":tap(KEY_SPACE)
			await frames(175)
		check(v[2]>92 and v[1]>95,"rested")
		l.needs.pick("Camp")
		check(l.needs.harvested.Camp==1,"resupply next day")
		await frames()
	print("Checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_zooms():


	var out=p.get_node("Camera2D")
	check(is_equal_approx(out.zoom.x,0.75),"out default")
	await shot("village")
	await wheel(false)
	await frames(20)
	for pos in [Vector2(-1078, -520),Vector2(2176,1240),Vector2(2190,-512), Vector2(-1050,1190)]:
		await step_to(pos)
		await frames(60)
		var rect=out.bounds.grow(1.0)
		var sz=Vector2(576,324)/out.zoom
		check(rect.has_point(out.get_screen_center_position()-sz) and rect.has_point(out.get_screen_center_position()+sz),"corner")
	await shot("corner")
	await step_to(Vector2(475,213))
	await through(true,true)
	room=h.room
	check(is_equal_approx(room.camera.zoom.x,2.0/3.0),"in default")
	await go(251,448)
	for up in [false,false,true,true,true,true,false,false]:
		await wheel(up)
		await frames(18)
		var cam=room.camera
		var sz=Vector2(576,324)/cam.zoom
		var rect=cam.bounds.grow(1.0)
		check(rect.has_point(cam.get_screen_center_position()-sz) and rect.has_point(cam.get_screen_center_position()+sz),"interior edge")
		await shot("scale"+str(cam.level))
	print("Checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_save_guard():

	var l=main.get_node("Life")
	if mode.begins_with("bad"):
		var raw=FileAccess.get_file_as_string(save_file)
		check(save.unreadable and not save._save(),"no writing")
		await move(0,1,65)
		tap(KEY_ESCAPE)
		await frames(4)
		check(FileAccess.get_file_as_string(save_file)==raw,"unchanged bad")
	else:
		check(not save.unreadable,"readable")
		check(save._save(),"save")
		var raw=FileAccess.get_file_as_string(save_file)
		check(state().version==5 and state().clinic==4 and state().life.stores.bag.apple==2,"valid state")

		if mode=="done":check(q.stage==3,"lit")
		l.needs.pick("Market")
		l.clock.total=2381
		l.neighbours.friends[0].bond=26
		tap(KEY_ESCAPE)
		await frames()
		m.right_button.pressed.emit()
		await frames()
		m.left_button.pressed.emit()
		await frames(8)
		check(q.stage==0 and t.indoors and paused,"reset")
		check(not l.stores.bag.has("rice") and l.clock.day==0 and l.neighbours.friends[0].bond==0,"life reset")
		check(state().items.is_empty() and state().life.harvest.is_empty() and state().clinic==0,"reset data")
		var files=Array(DirAccess.get_files_at("user://")).filter(func(x):return x.begins_with("backup-"))
		check(files.size()==1,"backup")
		var backed=JSON.parse_string(FileAccess.get_file_as_string("user://"+files[0]))
		check(backed.case_stage==JSON.parse_string(raw).case_stage and backed.clinic==4,"preserve progress before reset")
	print("Save checks ",count," failures ",failed)
	quit(1 if failed else 0)

func test_resume():

	if not t.indoors:
		await step_to(Vector2(475,213))
		await through(true,true)
	room=h.room
	check(is_instance_valid(room),"instance")
	print("initial ",room.to_local(p.global_position)," camera ",room.camera.get_screen_center_position()," frame ",room.computer.frame)


	if mode=="save":
		check(p.position==room.entry.global_position,"old home relocated")
		check(room.computer.frame>1,"old power preserved")
		await click_at(384,193,"Television")
		room.get_node("LightA").activated.emit()
		room.get_node("Stove").activated.emit()
		await frames()
		tap(KEY_ESCAPE)
		await go(262,465)
		check(state().switches.Television and not state().switches.LightA,"switches saved")
	elif mode=="load":
		check(room.get_node("Navigation/Plan").location=="卧室","position loaded")
		check(room.get_node("Furnishings/LampA/Art").frame==0,"lamp off")
		check(room.get_node("Furnishings/TV/Art").frame==1,"TV on")
		check(room.get_node("Furnishings/Kitchen/Art").frame==0,"stove reset")
		check(room.computer.frame>1,"PC running")
		tap(KEY_B)
		await frames()
		check(paused and bag.overlay.visible,"backpack")
		tap(KEY_B)
		await frames()
		tap(KEY_ESCAPE)
		await frames()
		m.right_button.pressed.emit()
		await frames(4)
		m.left_button.pressed.emit()
		await frames(12)
		check(paused and h.room!=null and q.stage==0 and h.switches.is_empty() and state().switches=={},"reset starts morning")
		check(root.get_camera_2d()==h.room.camera,"wake camera")
	elif mode=="partial":
		check(state().tracked=="gpu" and q.stage==1 and inv.items==["cpu","board"],"tracked parts")
		await go(316,420)
		check(d.speaker!=room.power_switch and room.computer.frame==0,"PC locked")
		if d.speaker==room.power_switch:tap()
		await frames()
		check(not h.computer_on and inv.items==["cpu","board"],"no duplication")
		await go(766,487)
		check(d.speaker==room.get_node("Exit"),"entry accessible")
		await through(false)
		check(not state().indoors and q.tracked=="gpu","tracking remains")
	elif mode=="desk":
		check(h.room.computer.frame==0 and inv.items.size()==8 and inv.build.installed.size()==3,"empty desk with 3/7")
		tap(KEY_B);await frames();tap();await frames()
		check(not bag.assembly.visible and not paused,"only assemble at work")
		check(not paused and state().installed.size()==3,"assembly kept")
	print("done ",mode," tests ",count," failed ",failed)
	quit(1 if failed else 0)

func main_menu() -> void:
	var settings=root.get_node("Settings")
	main=load("res://title.tscn").instantiate()
	root.add_child(main)
	current_scene=main
	await frames(35)
	await shot("home")
	check(settings.sounds.has_all(["theme","village","step","door","ui","item","tumble"]),"sounds")
	if folder!="":
		check(settings.music.playing,"BGM")
	check(not main.saved,"fresh")
	click(260,398)
	await frames()
	check(settings.visible,"open settings")
	await shot("options")
	settings.find_children("*","HSlider",true,false)[1].value=47
	check(settings.volume[1]==47,"volume")
	settings._resolution()
	await frames(8)
	check(settings.window==2,"resolution")
	tap(KEY_ESCAPE)
	await frames()
	check(not settings.visible and FileAccess.file_exists("user://preferences.cfg"),"persist")
	click(284,274)
	await frames(30)
	main=current_scene
	if not main.has_node("Player"):
		print("FAIL could not start")
		quit(1)
		return
	p=main.get_node("Player")
	m=main.get_node("SaveGame/Menu")
	q=main.get_node("CaseQuest")
	var l=main.get_node("Life")
	await shot("spawn")
	tap(KEY_ESCAPE)
	await frames()
	tap(KEY_F1)
	await frames()
	check(l.guide.visible and paused,"guide")
	await shot("help")
	tap(KEY_ESCAPE)
	await frames()
	check(not paused,"guide close")
	await walk(KEY_S,15)
	await frames()
	var original=p.position
	tap(KEY_ESCAPE)
	await frames()
	await shot("pause")
	check(paused and m.overlay.visible,"pause")
	click(485,542)
	await frames()
	check(settings.visible,"open in game")
	tap(KEY_ESCAPE)
	await frames()
	check(not settings.visible and paused,"still paused")
	click(652,545)
	await frames(30)
	main=current_scene
	check(not paused and main.name=="Title","home")
	if main.name!="Title":quit(1);return
	check(main.saved and main.buttons[0].text=="继续游戏","resume default")
	click(278,331)
	await frames(5)
	check(is_instance_valid(main.question),"new warn")
	tap(KEY_ESCAPE)
	await frames()
	check(FileAccess.file_exists(save_file),"cancel")
	click(280,275)
	await frames(20)
	main=current_scene
	check(main.get_node("Player").position.distance_to(original)<4,"restored")
	tap(KEY_ESCAPE)
	await frames()
	click(652,545)
	await frames(20)
	click(277,330)
	await frames(5)
	click(704,396)
	await frames(25)
	check(current_scene.name=="Main" and current_scene.get_node("Errands").screen=="messages","new")
	var files=DirAccess.get_files_at("user://")
	check(Array(files).any(func(x):return x.begins_with("backup-")),"backup created")
	settings._stop_audio()
	await create_timer(0.35,true).timeout
	await frames(10)
	print("Menu checks ",count," failures ",failed)
	quit(1 if failed else 0)

# 家具重叠时的选择、电脑工作、跨场景遮挡和日常补给。
func test_shared():
	var life=main.get_node("Life")
	var c=life.clock
	var social=life.neighbours
	await step_to(Vector2(475,213))
	await through(true)
	room=h.room
	await frames(48)
	await step_to(sqm(320,409))
	var previous=d.speaker
	check(previous==room.power_switch and d.choices.size()>1,"desk priority")
	tap(KEY_TAB)
	await frames(3)
	check(d.speaker!=previous,"cycle target")
	await step_to(sqm(311,456))
	await step_to(sqm(320,409))
	tap()
	await frames(3)
	check(h.computer_on,"power")
	room.actions.begin("GamingChair")
	await frames(20)
	var before=c.total
	var energy=life.needs.values[1]
	tap(KEY_SPACE)
	await frames(126)
	check(c.total>before+45 and life.stores.bag.get("milk",0)==1,"desk work")
	check(life.needs.values[1]<energy,"work energy")
	for target in ["GardenA1","Sink"]:
		room.actions.begin(target)
		await frames(96)
		check(not d.locked and p.is_physics_processing(),target)
	check(life.stores.bag.has("herb"),"balcony herbs")
	var in_chair=room.actions.spots.Sofa.global_position
	c.total=780
	social.agenda[0].snap=true
	giver.sprite.self_modulate.a=0.4
	await frames(25)
	check(giver.pose=="起居室" and giver.sprite.global_position.distance_to(in_chair)<96,"sofa")
	check(is_equal_approx(giver.sprite.self_modulate.a,1.0),"no stale opacity")
	room.actions.begin("Sofa")
	await frames(6)
	check(giver.pose=="","shared seat")
	tap()
	await frames(6)
	check(giver.pose=="起居室","resumes")
	print("Furniture checks ",count," failures ",failed)
	quit(1 if failed else 0)

var job
var hub
var a
var bench

func reach(target):
	if mode=="scene":
		await step_to(target.global_position+Vector2(0,49))
		if not d.speaker==target:check(false,"preview "+target.name)
	else:
		await navigate(target)
	if failed:print("At ",p.position," wanted ",target.name," has ",d.speaker)
func door(id):
	await reach(job.places[id])
	tap()
	await frames(36)
	check(job.inside==(id=="door") and not paused,"cross "+id)
	if mode!="scene":survey(job.inside)
func convo():
	await frames(2)
	for i in 24:
		if hub.screen!="dialog":break
		tap()
		await frames(2)
func story():
	job=main.get_node("FirstDay")
	hub=main.get_node("Errands")
	a=bag.assembly
	bench=a.service
	if mode in ["final","reload"]:
		check(not save.unreadable and job.inside and not h.room,"load office")
		check(p.global_position.distance_to(job.places.desk.global_position)<115,"back at desk")
		if mode=="final":
			check(q.stage==q.Stage.DONE and inv.items.is_empty() and job.desk.sprite_frames.get_frame_texture("default",0)==job.BOOT,"lit forever")
			tap()
			await frames()
			await watch_ending(true)
			tap()
			await convo()
			check(hub.screen=="ending","repeat at the desk")
			tap(KEY_ESCAPE)
			await frames()
			check(hub.ending==null and not paused and state().case_stage=="DONE","escape out of replay")
		else:
			check(q.stage==q.Stage.READY and inv.build.complete() and inv.build.screws==15 and inv.build.attempts==1,"wire progress")
			tap()
			await frames()
			check(paused and bench.mode=="wire","resume after PWR")
			await wiring()
	elif mode=="bench":
		tap(KEY_ESCAPE)
		await frames()
		h.set_room(false)
		job.shift=3
		job.receipt=true
		q.clinic_step=4
		inv.items.assign(PARTS)
		q.restore_progress(q.Stage.READY,-1)
		await job.travel(true)
		await step_to(job.places.desk.global_position+Vector2(0,38))
		await assembly()
	else:
		await journey()
	print("Story ",mode," ticks ",route_length," checks ",count," failures ",failed)
	paused=false
	if main:
		main.queue_free()
		await frames(2)
		root.get_node("Settings")._stop_audio()
		await create_timer(.45,true).timeout
		await frames(10)
	quit(1 if failed else 0)
# 三个独立进程复用一个测试存档，最后一件配件留给玛茜发。
func test_yuzu_save():
	hub=main.get_node("Errands")
	job=main.get_node("FirstDay")
	check(not save.unreadable and hub.faces.psu.powered,"load fishing radio")
	if mode=="yuzu_accept":
		await step_to(hub.places.gpu.global_position+Vector2(0,58))
		tap()
		await convo()
		check(hub.yuzu_step==1 and state().errands.yuzu==1,"accepted")
	elif mode=="yuzu_chase":
		check(hub.yuzu_step==1 and job.destination()==hub.places.yuzu,"restore chase")
		await step_to(hub.places.yuzu.global_position+Vector2(0,58))
		tap()
		await convo()
		await chase_yuzu()
		check(state().errands.yuzu==2 and inv.items.size()==7,"won but no GPU yet")
		check(hub.scuffle==null and not paused and p.sprite.visible and hub.places.yuzu.visible,"automatic return after final blow")
	else:
		check(hub.yuzu_step==2 and job.destination()==hub.places.gpu,"restore handover")
		await step_to(hub.places.gpu.global_position+Vector2(0,58))
		tap()
		await convo()
		await frames(5)
		check(hub.screen=="chapter" and inv.has_all_parts() and save._valid(state()),"GPU last unlocks assembly")
		var invalid=state()
		invalid.errands.yuzu=2
		check(not save._valid(invalid),"cannot have card and pending handover")
	print("Yuzu ",mode," checks ",count," failures ",failed)
	quit(1 if failed else 0)

# 用实际移动、空格和鼠标事件追人，不改位置和命中数。
func chase_yuzu():
	var shown:=false
	var replied:=false
	var silent:=true
	var actions=[KEY_A,KEY_D,KEY_W,KEY_S]
	for i in 1200:
		if hub.screen!="scuffle":break
		var chase=hub.scuffle
		if chase.ending:
			for code in actions:key(code,false)
			await check_knockdown(chase)
			break
		if chase.counter>=0 and not replied:
			for code in actions:key(code,false)
			replied=true
			await check_counter(chase,mode=="yuzu_chase")
			continue
		# 回拳时仍有尚未开始的逃跑计时；回拳提示和已隐藏的终结界面单独检查。
		if chase.flinch>0 or chase.dash>0:
			silent=silent and chase.cue.get_parent()==chase.ribbon and chase.cue.text=="追上柚子"
		var delta=chase.yuzu.position-chase.runner.position
		var directions=[delta.x< -52,delta.x>52,delta.y< -26,delta.y>26]
		for k in 4:
			var down=directions[k] and not chase.near()
			if Input.is_key_pressed(actions[k])!=down:key(actions[k],down)
		if chase.near() and chase.swing<=0 and chase.flinch<=0 and chase.dash<=0:
			if chase.hits==0:click(850,578)
			else:tap(KEY_SPACE)
			if not shown:
				shown=true
				check(chase.hits==1,"close punch via click")
				tap(KEY_SPACE)
				check(chase.hits==1,"no duplicate during hit")
				await shot("punch")
		await physics_frame
	for code in actions:key(code,false)
	check(silent,"no speech on hit or escape")
	check(replied and hub.yuzu_step==2 and hub.screen=="" and not paused,"four hits end chase without dialogue")

# 主线站在拳路上挨一下，独立读档用例往路边躲。两条路线都要能接上第四拳。
func check_counter(chase,dodge:bool):
	check(chase.hits==2 and chase.counter<chase.WINDUP,"Yuzu turns after second punch")
	var original:Vector2=chase.runner.position
	var sidestep=KEY_W if original.y>chase.STREET.get_center().y else KEY_S
	var aimed:Vector2=chase.counter_dir
	tap(KEY_SPACE)
	check(chase.hits==2 and not chase.counter_hit,"no extra punch during windup")
	if dodge:key(sidestep)
	await shot("counter-ready")
	check(chase.cue.text=="躲开！" and chase.counter_dir==aimed,"marked direction stays locked")
	while chase.counter<chase.CONTACT and chase.counter>=0:await physics_frame
	if dodge:key(sidestep,false)
	await shot("counter")
	check(chase.cue.text=="追上柚子" and chase.cue.get_parent()==chase.ribbon,"no speech after counter")
	check(chase.counter_hit!=dodge and chase.hits==2,"counter can hit or miss but never resets progress")
	if not dodge:
		check((chase.runner.position-original).dot(aimed)>10,"knockback away from Yuzu")
	while chase.counter>=0:await physics_frame
	check(chase.hits==2 and hub.yuzu_step==1,"counter yields to chase without ending it")

func check_knockdown(chase):
	var finish=chase.ending
	check(chase.hits==4 and not chase.yuzu.visible and not chase.bar.visible,"last hit hides running pose and controls")
	var sounds=root.get_node("Settings").sounds
	check(sounds.has("tumble") and not sounds.has("spit") and not sounds.has("splat"),"only landing sound for knockdown")
	tap(KEY_SPACE)
	tap(KEY_ESCAPE)
	check(hub.screen=="scuffle" and chase.hits==4,"no skipping or extra hits")
	if failed:return
	while finish.time<finish.LAND:await physics_frame
	await shot("down")
	check(not chase.cue.is_visible_in_tree() and finish.get_child_count()==0,"no overhead captions on landing")
	check(hub.yuzu_step==1 and "gpu" not in inv.items,"no early handover")
	var stopped:Vector2=chase.runner.position
	check(not chase.runner.walking and (stopped.x-finish.from_here.x)*finish.side<=0,"holds position after recoil")
	tap(KEY_E)
	check(hub.screen=="scuffle" and not chase.finished,"cannot skip landing")
	await frames(20)
	await shot("fallen")
	check(chase.runner.position==stopped and is_zero_approx(chase.runner.rotation),"no follow-up gesture")
	# 不再按键。两条分支都必须自行返回地图并指向玛茜。
	for i in 40:
		if hub.screen!="scuffle":break
		await physics_frame
	check(hub.screen=="" and hub.scuffle==null and not paused,"returns to street with no extra input")

func journey():
	check(h.room and hub.screen=="messages","opening")
	await press_n(5)
	await shot("group")
	tap()
	await frames()
	await shot("morning")
	check(job.shift==1 and not paused,"new job")
	await map_shot("home-plan")
	key(KEY_M,false)
	await frames()
	if mode=="scene":await step_to(h.room.entry.global_position)
	else:
		home_survey()
		await home_nav(h.room.exit)
	await through(false)
	await frames(30)
	if failed:return
	if mode!="scene":survey()
	await shot("town")
	await map_shot("map")
	check(job.directory.visible and job.directory.last_target==job.places.door,"map target")
	key(KEY_M,false)
	await door("door")
	if failed:return
	await shot("office")
	check(job.inside and p.get_node("Camera2D").level==0,"overview")
	await map_shot("officemap")
	check(job.directory.visible and job.directory.last_target==job.places.hr,"office map")
	key(KEY_M,false)
	await frames()
	await reach(job.places.hr)
	tap()
	await convo()
	await shot("badge")
	check(hub.screen=="badge","paperwork")
	tap()
	await frames()
	check(job.shift==2,"clock in")
	await reach(job.places.desk)
	await shot("empty")
	tap()
	await press_n(10)
	await shot("phone")
	await convo()
	check(job.shift==3 and q.stage==q.Stage.SEARCH and hub.screen=="chapter","first chapter")
	if failed:return
	tap()
	await frames()
	tap(KEY_B)
	await shot("bag")
	tap(KEY_D)
	tap()
	await frames()
	check(q.tracked=="board","switch tracking")
	await reach(job.places.box)
	tap()
	await convo()
	check("board" not in inv.items,"no guessing before file")
	await reach(job.places.file)
	tap()
	await convo()
	await reach(job.places.box)
	tap()
	await frames(2)
	tap(KEY_1)
	await convo()
	check(hub.screen=="evidence" and inv.items.is_empty(),"bad carton")
	tap(KEY_2)
	await convo()
	check(inv.items==["board"],"motherboard")
	await door("out")
	check(not job.inside and p.get_node("Camera2D").level==1,"restore zoom")
	if failed:return
	for id in ["cooler","case"]:
		await reach(q.pickups[id])
		tap()
		await frames()
		check(id in inv.items,"pickup "+id)
	if failed:return
	await reach(hub.places.psu)
	await shot("fishing")
	check(not hub.faces.psu.powered and hub.places.psu.global_position==hub.SPOTS.psu[1],"Wu fishing on bank")
	tap()
	await press_n(1)
	await shot("wu-request")
	check(hub.screen=="dialog" and hub.lines[hub.current][0]=="罐头" and hub.lines[hub.current][1].begins_with("大老吴，"),"address Wu during request")
	await convo()
	check(hub.asked and "两节" in q.clue_for("psu"),"heard battery request")
	await reach(hub.places.shop)
	tap()
	await shot("shop")
	tap(KEY_2)
	check("还差一节" in q.clue_for("psu"),"battery clue counts partial purchase")
	tap(KEY_2)
	check("大老吴" in q.clue_for("psu") and job.destination()==hub.places.psu,"battery clue directs back after shopping")
	tap(KEY_ESCAPE)
	await frames()
	check(hub.cells[1]==2 and hub.cash==12,"paid")
	await reach(hub.places.psu)
	tap()
	await convo()
	await frames(12)
	await shot("radio")
	check("psu" in inv.items and hub.cells[1]==0 and hub.faces.psu.powered,"radio trade")
	tap()
	await shot("wu-return")
	check(hub.screen=="dialog" and hub.lines[hub.current][0]=="罐头" and hub.lines[hub.current][1].begins_with("大老吴，"),"address Wu after trade")
	await convo()
	await reach(hub.places.yuzu)
	tap()
	await convo()
	check(hub.screen=="" and hub.yuzu_step==0 and "gpu" not in inv.items,"early visit to Yuzu")
	if failed:return
	await reach(hub.places.cpu)
	tap()
	await convo()
	check(hub.screen=="phone","photo client")
	if hub.screen!="phone": return
	check(hub.phone.photos.size()==24 and hub.phone.photos[0].get_size()==Vector2(756,504),"full-size photo regions")
	click(584,117)
	await frames(5)
	var pic=hub.phone.get_child(0).find_children("*","TextureRect",true,false)[0]
	check(pic.material==null and pic.size==Vector2(756,504) and pic.texture==hub.phone.photos[0] and pic.texture_filter==CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,"unfiltered native preview")
	await shot("album")
	click(521,309)
	await frames()
	check(hub.phone.enlarged and hub.phone.get_child(0).get_child(0).size==Vector2(972,648),"click for full height")
	await shot("album-large")
	tap(KEY_RIGHT)
	check(hub.phone.chosen==hub.phone.ORDER[1] and hub.phone.enlarged,"next photo stays enlarged")
	tap(KEY_LEFT)
	tap(KEY_ESCAPE)
	check(not hub.phone.enlarged and hub.phone.chosen==0 and hub.history.is_empty(),"esc restores preview without sending")
	tap(KEY_F)
	check(hub.phone.enlarged,"expand with F")
	tap()
	await frames(83)
	check(not inv.items.has("cpu") and hub.history==[0] and not hub.phone.enlarged,"wrong photo sent once from enlarged view")
	await shot("chat")
	click(976,201)
	await frames(5)
	tap()
	await frames(145)
	await shot("exchange")
	tap(KEY_ESCAPE)
	await frames()
	check(inv.items.has("cpu"),"CPU after accepted frame")
	await reach(hub.places.gpu)
	tap()
	await press_n(3)
	check(hub.screen=="dialog" and hub.lines[hub.current][0]=="玛茜","Masi asks for help")
	await shot("masi")
	await press_n(2)
	check("我就想揍他" in hub.lines[hub.current][1],"Masi has no backstory for it")
	await shot("reason")
	tap(KEY_ESCAPE)
	await frames()
	check(hub.yuzu_step==0 and "gpu" not in inv.items,"can leave before accepting")
	tap()
	await convo()
	check(state().errands.yuzu==1 and q.tracked=="gpu" and save._valid(state()),"save chase")
	check(job.destination()==hub.places.yuzu and "柚子" in q.clue_for("gpu"),"chase tracker")
	var invalid_chase=state()
	invalid_chase.errands.yuzu=1.5
	check(not save._valid(invalid_chase),"reject invalid Yuzu step")
	await map_shot("yuzu-map")
	check(job.directory.last_target==hub.places.yuzu,"Yuzu on map")
	key(KEY_M,false)
	await frames()
	tap()
	await convo()
	check("gpu" not in inv.items and hub.yuzu_step==1,"no premature reward")
	await reach(hub.places.yuzu)
	tap()
	await shot("yuzu")
	await press_n(4)
	check(hub.screen=="dialog" and hub.lines[hub.current][0]=="柚子" and "揍他" in hub.lines[hub.current][1],"Yuzu talks back")
	await shot("retort")
	await convo()
	check(hub.screen=="scuffle","chase started")
	if failed:return
	tap(KEY_SPACE)
	await frames(3)
	check(hub.scuffle.hits==0,"punch out of reach")
	tap(KEY_ESCAPE)
	await frames()
	check(p.sprite.visible and hub.places.yuzu.visible and p.get_node("Camera2D").zoom.x==0.75 and not paused,"restore street after cancel")
	check(hub.yuzu_step==1 and "gpu" not in inv.items,"cancel gives nothing")
	tap()
	await convo()
	await chase_yuzu()
	if failed:return
	check(hub.screen=="" and state().errands.yuzu==2 and save._valid(state()),"automatic report save")
	await shot("return")
	check(hub.scuffle==null and p.sprite.visible and hub.places.yuzu.visible and q.journal.visible and not paused,"restore map after knockdown")
	check("gpu" not in inv.items and job.destination()==hub.places.gpu and "营地" in q.clue_for("gpu"),"return to Masi")
	tap()
	await convo()
	check(not paused and hub.yuzu_step==2,"no repeat chase")
	await reach(hub.places.gpu)
	tap()
	await frames()
	tap(KEY_ESCAPE)
	await frames()
	check(hub.yuzu_step==2 and "gpu" not in inv.items,"can resume interrupted handover")
	tap()
	await frames(2)
	check(hub.screen=="dialog" and "没提我吧" in hub.lines[2][1],"Masi asks who sent you")
	await convo()
	check("gpu" in inv.items and state().errands.yuzu==0,"received GPU at camp")
	tap()
	await frames(2)
	check(hub.screen=="dialog" and hub.lines[0][0]=="玛茜","follow-up after handover")
	var early_followup=hub.lines.duplicate(true)
	await convo()
	check(hub.screen=="" and inv.items.count("gpu")==1,"no repeated handover")
	if failed:return
	if mode=="scene":
		q.mark_clinic(4)
		q._collect("ram")
		q.finish_video()
		q.like_video()
		await frames(8)
	else:
		await test_clinic()
		await reach(q.pickups.ram)
		tap()
		await frames(4)
		check(inv.items.size()==7 and "ram" in inv.items,"seven")
		if failed:return
		await test_video()
	await shot("chapter2")
	check(hub.screen=="chapter" and inv.has_all_parts(),"all eight")
	tap()
	await frames()
	# 驴踢会在路牌前散步，离开时按他停下来的位置重新测碰撞。
	if mode!="scene":survey()
	await reach(hub.places.gpu)
	tap()
	await frames(2)
	check(hub.screen=="dialog" and hub.lines!=early_followup and hub.lines[0][0]=="罐头","Masi follow-up after all eight")
	await convo()
	check(inv.has_all_parts() and inv.items.size()==8 and not paused,"follow-up keeps all parts")
	tap(KEY_B)
	tap()
	await frames()
	check(not paused and not a.visible,"workbench unavailable in road")
	await door("door")
	if failed:return
	await reach(job.places.desk)
	await assembly()

func press_at(x,y):
	var pt=bench.get_global_transform_with_canvas()*Vector2(x,y)
	click(pt.x,pt.y)
	await frames(2)

func assembly():
	tap()
	await frames(7)
	check(paused and a.visible and bench.mode=="cover","bench")
	if failed:return
	await shot("glass")
	await press_at(916,540)
	check(not inv.build.opened,"locked cover")
	for y in [186,386]:await press_at(138,y)
	await press_at(916,540)
	check(inv.build.opened and not bench.visible,"case open")
	if failed:return
	await press_at(255*3,70*3)
	await press_at(60*3,89*3)
	await frames(20)
	check(inv.build.installed.is_empty(),"unsupported CPU")
	for i in [0,1,2,4,3,5,6]:
		var id=inv.build.PARTS[i]
		var from=a._tile(i).get_center()*3
		await press_at(from.x,from.y)
		var to=a.board.SLOTS[id].get_center()*3
		await press_at(to.x,to.y)
		check(inv.build.installed.has(id),"placed "+id)
		if failed:return
		if id in ["board","cooler"]:
			if id=="cooler":
				await press_at(635,385)
				await press_at(884,385)
				await press_at(884,385)
				await shot("paste")
			for j in [0,3,1,2]:await press_at(109+(j%2)*334,161+int(j/2)*258)
		if id=="cpu":
			await press_at(356,445)
			for j in 2:await press_at(150,446)
			await press_at(356,445)
			await shot("socket")
		if id=="ram":
			for j in [1,3]:
				await press_at(110+108*j,255)
				await press_at(110+108*j,423)
			await shot("memory")
		if id=="ssd":await press_at(229,438)
		if id not in ["gpu","psu"]:await press_at(917,543)
		if id=="cooler":await shot("assembly")
	check(bench.visible and bench.mode=="wire" and inv.build.complete(),"all mounted")
	check(save._valid(state()) and state().installed.size()==7,"save seven")
	var invalid=state()
	invalid.bench.lead[0]=8
	invalid.bench.lead[6]=8
	check(not save._valid(invalid),"reject duplicate ports")
	invalid=state()
	invalid.indoors=true
	check(not save._valid(invalid),"no simultaneous home and office")
	invalid=state()
	invalid.bench.seated=15
	check(not save._valid(invalid),"no empty clips")
	await press_at(900,554)
	check(bench.fault=="PWR" and q.stage==2,"off")
	await press_at(628,522)
	if mode=="bench":
		tap(KEY_ESCAPE)
		await frames()
		tap(KEY_ESCAPE)
		await frames()
		check(not paused,"leave safely")
		return
	await wiring()

func wiring():
	var b=inv.build
	tap(KEY_H)
	await shot("manual")
	tap(KEY_H)
	for i in 8:
		await press_at(120,145+i*46)
		await press_at(911,136+(3 if i==6 else b.ANSWER[i])*38)
	await shot("wires")
	await press_at(114,550)
	await press_at(889,551)
	check(bench.fault=="VIDEO","wrong HDMI gives black monitor "+bench.fault)
	await shot("fault")
	await press_at(619,525)
	await press_at(119,421)
	await press_at(926,402)
	await press_at(100,552)
	check(b.self_test()=="OK","repaired "+str(b.snapshot()))
	if failed:return
	for pair in [["clamped",false,"CPU"],["turn",1,"CPU"],["seated",8,"DRAM"],["dimms",3,"DRAM"],["film",true,"HEAT"],["bolts",7,"HEAT"],["paste",0,"HEAT"],["tight",false,"BOOT"],["screws",8,"CASE"]]:
		var old=b.get(pair[0])
		b.set(pair[0],pair[1])
		check(b.self_test()==pair[2],"test "+str(pair[0]))
		b.set(pair[0],old)
	for i in 8:
		b.attach(i,-1)
		check(b.self_test()==["PWR","CPU","VGA","FAN","PWR","CASE","VIDEO","CASE"][i],"wire "+str(i))
		b.attach(i,b.ANSWER[i])
	await press_at(901,554)
	await press_at(901,528)
	await press_at(470,259)
	check(bench.mode=="system" and q.stage==2,"no OS on blank drive")
	await press_at(490,338)
	await press_at(470,342)
	check(bench.mode=="drive" and not b.disk,"reject media")
	await press_at(536,253)
	await frames(191)
	check(bench.mode=="desktop" and q.stage==3 and state().case_stage=="DONE","desktop")
	await shot("desktop")
	tap()
	await frames(5)
	await watch_ending(false)
	await frames(18)
	check(not paused and not bag.overlay.visible and save._valid(state()),"finish")
	await shot("lit")

# 实际推进对话并按时间抽查转场，防止按 E 翻页时顺手关掉结尾。
func watch_ending(replay:bool):
	check(hub.screen=="dialog" and hub.lines==job.LAST_CHAT,"message after boot or on replay")
	if failed:return
	await press_n(2)
	await shot("reply")
	await convo()
	check(hub.screen=="ending" and hub.ending!=null and paused and not m.shortcut.visible,"auto roll")
	if failed:return
	var screen=hub.ending
	await shot("punchline")
	check(screen.line.text=="良心企业。" and screen.progress==0 and screen.end_alpha==0,"last line starts in dialogue")
	tap()
	click(939,568)
	await frames(83)
	check(hub.screen=="ending" and paused and screen.progress>0 and screen.progress<1 and screen.end_alpha==0,"zoom before END")
	await shot("zoom")
	await frames(42)
	check(screen.progress==1 and screen.card.modulate.a==0 and screen.end_alpha==0,"hold title alone")
	await shot("titlehold")
	await frames(60)
	check(screen.end_alpha>0.2 and screen.end_alpha<0.9 and not screen.ready_to_leave(),"END fades in")
	await shot("fade")
	await frames(128)
	check(screen.end_alpha==1 and screen.ready_to_leave() and screen.hint.modulate.a==1,"hold END")
	await shot("ending")
	if replay:click(563,587)
	else:tap()
	await frames()
	check(not paused and hub.screen.is_empty() and m.shortcut.visible and state().case_stage=="DONE" and inv.items.is_empty(),"return to office")
