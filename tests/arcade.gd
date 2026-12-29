extends SceneTree
var fails=0
var count=0
var level
var hub
var player
var quest
var target=""
var shots=false
func _initialize(): call_deferred("run")

func check(ok,label):
	count+=1
	if not ok:
		fails+=1
		print("FAIL ",label)
func frames(n=5):
	for i in n: await physics_frame
func shot(tag):
	if not shots:return
	await frames(5)
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(target+"/"+tag+".png")==OK,"write "+tag)
func tap(code):
	for press in [true,false]:
		var k=InputEventKey.new()
		k.pressed=press
		k.keycode=code
		k.physical_keycode=code
		Input.parse_input_event(k)
		Input.flush_buffered_events()
func click_photo(x,y):
	var pointer=InputEventMouseMotion.new()
	pointer.position=Vector2(x,y)
	pointer.global_position=pointer.position
	root.push_input(pointer,true)
	for press in [true,false]:
		var btn=InputEventMouseButton.new()
		btn.button_index=MOUSE_BUTTON_LEFT
		btn.position=pointer.position
		btn.global_position=btn.position
		btn.pressed=press
		root.push_input(btn,true)

func check_gallery(phone):
	check(phone.photos.size()==24,"six sheets loaded")
	var seen={}
	for id in phone.ORDER:
		var tex=phone.photos[id]
		var key=[tex.atlas.resource_path,tex.region.position]
		check(not seen.has(key) and tex.get_size()==Vector2(756,504) and
			Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region),"unique 3:2 tile "+str(id))
		seen[key]=true
	await shot("gallery")
	click_photo(597,122)
	await frames()
	check(phone.chosen==phone.ORDER[0],"thumbnail opens large photo")
	await shot("first")
	tap(KEY_LEFT)
	check(phone.chosen==phone.ORDER.back(),"first wraps to last")
	tap(KEY_RIGHT)
	check(phone.chosen==phone.ORDER[0],"last wraps to first")
	click_photo(1010,286)
	await frames()
	check(phone.chosen==phone.ORDER[1],"next by mouse")
	click_photo(145,290)
	await frames()
	check(phone.chosen==phone.ORDER[0],"previous by mouse")
	tap(KEY_ESCAPE)
	await frames()
	click_photo(592,465)
	await frames()
	check(phone.chosen==12 and not phone.likes(phone.ORDER[0]),"album order preserved")
	await shot("large")
	tap(KEY_ESCAPE)
	await frames()
	check(phone.chosen==-1 and hub.screen=="phone" and hub.history.is_empty(),"preview never sends")

func shows(phone, text):
	for line in phone.find_children("*","Label",true,false):
		if line.is_visible_in_tree() and line.text==text: return true
	return false

func check_exchange(phone):
	check(hub.cpu_photo==3 and shows(phone,"等会") and not shows(phone,"我再去路边转转"),"reveal begins after collection")
	await frames(251)
	check(shows(phone,"穿红的这张别撤") and shows(phone,"我再去路边转转"),"photo-specific dialogue")
	check(shows(phone,"处理器已放入背包") and quest.inventory.items.count("cpu")==1,"one separate receipt")
	await shot("album")
	click_photo(405,165)
	await frames()
	check(phone.chosen==13,"view sent image in chat")
	tap(KEY_ESCAPE)
	await frames()
	check(hub.history==[0,4,8,13] and phone.chosen==-1,"history intact")
	click_photo(167,572)
	await frames()
	check(shows(phone,"太小") and shows(phone,"太老") and shows(phone,"小了"),"earlier short replies")
	await shot("miss")
	click_photo(289,570)
	await frames()
	check(shows(phone,"我再去路边转转"),"replay has no delay")
	# 额外发送只检查分支，随后还原到主线测试的四条记录。
	var state=hub.snapshot()
	check(not hub.record_photo(13) and not hub.record_photo(14),"no second processor")
	phone.draw_ui()
	check(shows(phone,"这张我都设壁纸了") and shows(phone,"这张也发个原图"),"repeat and new photo differ")
	check(not shows(phone,"处理器已放入背包") and quest.inventory.items.count("cpu")==1,"no second receipt")
	click_photo(167,572)
	await frames()
	check(shows(phone,"我再去路边转转") and phone.offset==2,"older exchange reachable")
	var old=state.duplicate(true)
	old.erase("cpu_photo")
	hub.restore(old)
	check(hub.cpu_photo==3,"1.2.1 history")
	old.cpu_photo=1
	check(not hub.valid(old),"unmatched receipt rejected")
	hub.history.resize(120)
	hub.history.fill(0)
	hub.history[0]=13
	hub.cpu_photo=0
	hub.record_photo(12)
	check(hub.cpu_photo==-1 and hub.history.size()==120 and hub.valid(hub.snapshot()),"expired receipt stays expired")
	hub.restore(state)
	quest.progress_changed.emit()

func run():
	if not ProjectSettings.globalize_path("user://").contains("/check/save-"):
		quit(3)
		return
	var args=OS.get_cmdline_user_args()
	if args.size()>1:
		target=args[1]
		shots=true
		DirAccess.make_dir_recursive_absolute(target)
	level=load("res://main.tscn").instantiate()
	root.add_child(level)
	current_scene=level
	hub=level.get_node("Errands")
	player=level.get_node("Player")
	quest=level.get_node("CaseQuest")
	await frames(9)
	var room=level.get_node("House")
	var file=level.get_node("SaveGame")
	if args[0]=="arcade_load":
		check(not file.unreadable and hub.history==[0,4,8,13],"restored photos")
		check(hub.cpu_photo==3,"restored exchange")
		check(hub.cash==9 and hub.cells==[0,0,1,0] and hub.asked,"loaded exchange")
		check(quest.inventory.items==["cpu","psu","board"],"reward persistence")
		file._on_reset_requested()
		check(hub.cash==18 and hub.history.is_empty() and not hub.asked,"reset errands")
		print("Reload checks ",count," failures ",fails)
		quit(fails)
		return
	check(quest.pickups.size()==3,"only two direct finds plus hidden memory")
	quest.restore_progress(quest.Stage.SEARCH,-1,"board")
	hub.life.remaining=0.0
	await frames(6)
	for id in ["shop","cpu","gpu","psu"]:
		player.position=hub.places[id].global_position+Vector2(0,63)
		await frames(58)
		check(player.get_node("TalkRange").speaker==hub.places[id],"reach "+id)
		await shot(id)
	hub.open_phone()
	var phone=hub.phone
	check(phone.AGES.size()==24 and phone.ORDER.size()==24,"24 cards")
	check(shows(phone,"我刚点开你就撤了"),"group callback")
	await check_gallery(phone)
	for id in 24:
		check(phone.likes(id)==(id in [12,13,14,15]),"same photo gate "+str(id))
	for id in [0,4,8,13]:
		phone.preview(id)
		if id==13: await shot("preview")
		phone.send()
		tap(KEY_RIGHT)
		check(phone.chosen==id and phone.typing,"ignore navigation in flight")
		await frames(82)
		check(not phone.typing and hub.history.back()==id,"sent "+str(id))
		check(quest.inventory.items.has("cpu")== (id==13),"photo gate")
	await check_exchange(phone)
	tap(KEY_ESCAPE)
	await frames()
	hub.visit("psu")
	tap(KEY_ESCAPE)
	await frames()
	hub.show_shop()
	tap(KEY_3)
	await frames()
	await shot("market")
	tap(KEY_ESCAPE)
	hub.visit("psu")
	check(hub.lines[0][1].contains("几号"),"wrong battery")
	tap(KEY_ESCAPE)
	hub.show_shop()
	tap(KEY_2)
	tap(KEY_2)
	tap(KEY_ESCAPE)
	hub.visit("psu")
	check(hub.cells==[0,0,1,0] and hub.cash==9 and "psu" in quest.inventory.items,"exchange")
	tap(KEY_ESCAPE)
	room.set_room(true)
	var plan=preload("res://floor_plan.gd")
	player.position=room.ROOM_ORIGIN+plan.project(Vector2(415,289))
	await frames(145)
	await shot("flat")
	var cam=room.room.camera
	cam.level=0
	cam._scale_view(1.0/3.0)
	await shot("home")
	var mkey=InputEventKey.new()
	mkey.keycode=KEY_M
	mkey.physical_keycode=KEY_M
	mkey.pressed=true
	Input.parse_input_event(mkey)
	await shot("plan")
	mkey=mkey.duplicate()
	mkey.pressed=false
	Input.parse_input_event(mkey)
	cam.level=1
	cam._scale_view(0.5)
	player.position=room.ROOM_ORIGIN+plan.project(Vector2(320,409))
	await frames(38)
	tap(KEY_F)
	check(hub.box_seen,"search box")
	player.position=room.ROOM_ORIGIN+plan.project(Vector2(221,480))
	await frames(37)
	await shot("bedroom")
	tap(KEY_F)
	check("board" in quest.inventory.items,"search below bed")
	tap(KEY_ESCAPE)
	room.set_room(false)
	player.position=Vector2(576,364)
	await frames()
	hub.open_game()
	await frames()
	await shot("cabinet")
	tap(KEY_3)
	await frames()
	await shot("choose")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await frames(133)
	check(hub.cabinet.stage=="battle","versus")
	hub.cabinet._pad(1,0,true)
	check(hub.cabinet.match_data.held[1].has(0),"gamepad second seat")
	hub.cabinet._pad(1,0,false)
	tap(KEY_R)
	tap(KEY_KP_5)
	await frames(14)
	check(hub.cabinet.match_data.people[1].move==4,"2P attack")
	await shot("bout")
	tap(KEY_H)
	await frames()
	await shot("manual")
	tap(KEY_H)
	hub.finish_game(false)
	await frames()
	check("gpu" not in quest.inventory.items,"no free GPU")
	var Duel=load("res://arcade/duel.gd")
	for a in 7:
		for b in 7:
			var battle=Duel.new()
			battle.setup(a,b,1,true)
			battle.intro=0
			battle.people[0].x=518
			battle.people[1].x=620
			for i in 580:
				if i%19==0: battle.command(0,(i/19)%12)
				if i%23==0: battle.command(1,11-(i/23)%12)
				battle.held[0].clear()
				battle.held[1].clear()
				battle.held[0][1 if battle.people[0].x<battle.people[1].x else 0]=true
				battle.held[1][0 if battle.people[0].x<battle.people[1].x else 1]=true
				battle.step()
			check(battle.wins.max()>0 or battle.people[0].hp<Duel.HP[a] or battle.people[1].hp<Duel.HP[b],"damage %d %d"%[a,b])
	duel_rules(Duel)
	var bad=hub.snapshot()
	bad.photos=[24]
	check(not hub.valid(bad),"invalid photo rejected")
	var settings=root.get_node("Settings")
	settings._stop_audio()
	await create_timer(0.3,true).timeout
	await frames(12)
	print("Arcade checks ",count," failures ",fails)
	quit(1 if fails else 0)

# 固定在近身距离，逐帧输入，断言行为而非只检查动画名称。
func duel_rules(rules):
	for move in 6:
		var bout=rules.new()
		bout.setup(0,6,0,true)
		bout.intro=0
		bout.people[1].x=444
		bout.command(0,move)
		for f in 17: bout.step()
		check(bout.people[1].hp<rules.HP[6],"normal "+str(move))
	var fight=rules.new()
	fight.setup(0,1,1,true)
	fight.intro=0
	fight.people[1].x=443
	fight.key(KEY_RIGHT,true)
	fight.command(0,0)
	for i in 6: fight.step()
	check(fight.people[1].block>0 and fight.people[1].hp==rules.HP[1],"held back to block")
	fight.begin(0,1)
	fight.intro=0
	fight.people[1].x=443
	fight.command(0,0)
	# 精防为两帧窗口，在轻拳即将生效时再格挡。
	for i in 3: fight.step()
	fight.command(1,10)
	for i in 3: fight.step()
	check(fight.people[0].stun>0 and fight.people[1].hp==rules.HP[1],"parry window")
	fight.begin(0,1)
	fight.intro=0
	fight.people[1].x=443
	fight.command(0,6)
	fight.command(1,6)
	for i in 9: fight.step()
	check(fight.people[0].hp==1000 and fight.people[1].hp==1170,"throw tech")
	fight.begin(0,1)
	fight.intro=0
	fight.people[1].x=443
	fight.command(0,0)
	for i in 7: fight.step()
	fight.command(0,1)
	for i in 14: fight.step()
	check(fight.people[0].combo==2,"cancel from light to medium")
	fight.begin(0,1)
	fight.intro=0
	fight.people[0].x=976
	fight.people[1].x=1070
	fight.held[1][1]=true
	fight.people[0].energy=100
	fight.command(0,7)
	for i in 28: fight.step()
	check(fight.people[1].stun>0 and fight.people[0].tired>0,"corner and burnout")
	for i in 3:
		fight.begin(0,1)
		fight.intro=0
		fight.people[0].meter=(i+1)*100
		fight.people[1].x=499
		fight.command(0,9)
		for frame in 27: fight.step()
		check(fight.people[0].meter<100 and fight.people[1].hp==1170-165-60*i,"super "+str(i+1))
	fight.begin(1,2)
	fight.intro=0
	fight.time=2
	fight.people[1].hp-=25
	fight.step()
	fight.step()
	check(fight.winner==0 and fight.wins[0]==1,"round decided by ratio")
