extends SceneTree
const Game=preload("res://arcade/duel.gd")
const Room=preload("res://arcade/lab.gd")
var done:=0
var failed:=0
var out:=""
var g
var l

func _initialize(): call_deferred("run")

func verify(ok:bool,note:String):
	done+=1
	if not ok:
		failed+=1
		if failed<16: print("FAIL ",note)

func frames(n:=4):
	for i in n: await physics_frame

func shot(name:String):
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	verify(root.get_texture().get_image().save_png(out+"/"+name+".png")==OK,"shot "+name)

func press(key,down):
	var e:=InputEventKey.new()
	e.pressed=down
	e.keycode=key
	e.physical_keycode=key
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(key):
	press(key,true)
	press(key,false)

func advance(count:int):
	for i in count: g.step()

func tap_game(key):
	g.key(key,true)
	g.key(key,false)

func reset():
	g=Game.new()
	g.setup(2,6,0,true)
	g.intro=0
	g.people[0].x=514.
	g.people[1].x=618.

func routes():
	for a in 7:
		for b in 7:
			g=Game.new()
			g.setup(a,b,0,true)
			l=Room.new()
			l.setup(g)
			for i in l.routes.size():
				l.slot=i
				l.demo()
				for j in 340:
					l.step()
					if not l.show_demo: break
				verify(l.successful and l.learned.is_empty() and g.total>0,"%d vs %d  %s"%[a,b,l.caption()])

func commands():
	for i in 6:
		for stance in 3:
			reset()
			if stance==1: g.key(KEY_S,true)
			if stance==2:
				tap_game(KEY_W)
				advance(5)
			tap_game(Game.KEYS[0][i+4])
			advance(1)
			verify(g.people[0].move==[0,12,18][stance]+i,"six buttons")
	for entry in [[KEY_D,KEY_K,26],[KEY_D,KEY_L,27],[KEY_A,KEY_L,28],[KEY_D,KEY_I,29],[KEY_A,KEY_O,30],[KEY_D,KEY_R,32],[KEY_A,KEY_R,35],[KEY_S,KEY_R,34],[KEY_A,KEY_Y,42],[KEY_A,KEY_F,24]]:
		reset()
		g.key(entry[0],true)
		tap_game(entry[1])
		advance(1)
		verify(g.people[0].move==entry[2],"doctor direction "+str(entry[2]))
	for face in [1,-1]:
		for key in [KEY_J,KEY_U]:
			for way in [1,-1]:
				reset()
				if face==-1: g.people[0].x=722
				advance(1)
				var side=KEY_D if face*way==1 else KEY_A
				g.key(KEY_S,true)
				advance(2)
				g.key(side,true)
				advance(1)
				g.key(KEY_S,false)
				tap_game(key)
				advance(1)
				var expected=[32,36] if way==1 else [8,35]
				verify(g.people[0].move==expected[int(key==KEY_U)],"mirrored command")
	reset()
	tap_game(KEY_D)
	g.key(KEY_S,true)
	g.key(KEY_D,true)
	tap_game(KEY_J)
	advance(1)
	verify(g.people[0].move==34,"623 punch")
	for k in [KEY_J,KEY_I,KEY_S,KEY_F,KEY_R]:
		reset()
		g.key(KEY_D,true)
		g.key(KEY_S,true)
		tap_game(KEY_R)
		g.key(KEY_S,false)
		g.key(KEY_D,false)
		advance(9)
		verify(g.people[0].move==36 and g.people[0].y>0,"leap")
		if k==KEY_S: g.key(KEY_S,true)
		tap_game(k if k!=KEY_S else KEY_U)
		advance(1)
		verify(g.people[0].move=={KEY_J:37,KEY_I:38,KEY_S:39,KEY_F:40,KEY_R:33}[k],"leap branch "+str(k))
	reset()
	g.key(KEY_S,true)
	g.key(KEY_A,true)
	tap_game(KEY_R)
	advance(10)
	tap_game(KEY_F)
	advance(7)
	verify(g.people[1].hp<990 and g.people[0].move==43,"forward blink into throw")
	reset()
	g.people[1].x=900.
	g.key(KEY_D,true)
	g.key(KEY_R,true)
	advance(44)
	verify(g.bullets.size()==3,"full charge")
	reset()
	tap_game(KEY_W)
	advance(6)
	tap_game(KEY_R)
	advance(9)
	verify(g.bullets.size()==1 and g.bullets[0].vy<0,"descending shot")
	reset()
	g.key(KEY_P,true)
	g.key(KEY_S,true)
	tap_game(KEY_R)
	advance(2)
	verify(g.people[0].inv>0 and g.people[0].energy==400 and g.people[0].od,"OD rising")
	for d in [0,1,2,3]:
		reset()
		g.people[0].meter=300
		if d==3: tap_game(KEY_W); advance(6)
		else: g.key([KEY_S,KEY_A,KEY_D][d],true)
		tap_game(KEY_SPACE)
		advance(1)
		verify(g.people[0].move==46+d and g.people[0].meter==[200,100,0,200][d],"super "+str(d))
	for hp in [225,226]:
		reset()
		g.people[0].hp=hp
		g.people[0].meter=300
		g.key(KEY_S,true)
		g.key(KEY_D,true)
		g.key(KEY_RIGHT,true)
		tap_game(KEY_SPACE)
		advance(21)
		verify((g.finale>0 and g.people[1].hp==580 and g.people[0].meter==0)==(hp==225),"critical throw gate")

func drive():
	for side in 2:
		for delay in [2,3,4]:
			reset()
			g.command(side,0)
			advance(delay)
			g.command(1-side,10)
			advance(6-delay)
			verify((g.people[side].stun>0)==(delay>=3) and g.people[1-side].hp==Game.HP[g.people[1-side].id],"symmetric parry window")
	reset()
	tap_game(KEY_G)
	advance(2)
	tap_game(KEY_D)
	tap_game(KEY_D)
	advance(1)
	verify(g.people[0].dash>0 and g.people[0].energy==500,"rush from parry")
	reset()
	g.setup(2,2,0,true)
	g.intro=0
	g.key(KEY_D,true)
	tap_game(KEY_R)
	g.key(KEY_LEFT,true)
	tap_game(KEY_KP_9)
	advance(22)
	verify(g.bullets.size()==2,"both fire")
	advance(22)
	verify(g.bullets.is_empty() and g.people[0].hp==900 and g.people[1].hp==900,"shot clash")
	reset()
	g.people[0].energy=100
	tap_game(KEY_Y)
	advance(20)
	tap_game(KEY_T)
	advance(1)
	verify(g.people[0].tired>0 and g.people[0].move==-1,"burnout locks impact")
	advance(245)
	verify(not g.people[0].tired and g.people[0].energy==600,"burnout recovery")
	reset()
	tap_game(KEY_Y)
	advance(1)
	verify(g.people[0].energy==500,"rush one")
	reset()
	g.key(KEY_RIGHT,true)
	tap_game(KEY_K)
	advance(9)
	tap_game(KEY_Y)
	advance(6)
	verify(g.people[0].energy==300 and g.people[0].dash>0,"block cancel")
	reset()
	g.key(KEY_RIGHT,true)
	tap_game(KEY_K)
	advance(9)
	g.key(KEY_RIGHT,false)
	g.key(KEY_LEFT,true)
	tap_game(KEY_KP_8)
	advance(6)
	verify(g.people[1].move==25 and g.people[1].energy==364,"drive reversal")
	for delay in [0,3,6]:
		reset()
		tap_game(KEY_J)
		advance(delay)
		tap_game(KEY_KP_PERIOD)
		advance(7-delay)
		if delay==0: verify(g.people[1].label=="格挡" and not g.people[0].stun,"ordinary parry")
		if delay==3: verify(g.people[1].label=="精准防御" and g.people[0].stun>0,"perfect")
		if delay==6: verify(g.people[1].hp<990,"too late")
	reset()
	g.people[0].x=955.
	g.people[1].x=1060.
	g.people[1].energy=0
	g.people[1].tired=150
	g.key(KEY_RIGHT,true)
	tap_game(KEY_T)
	advance(27)
	verify(g.people[1].stun>60 and g.people[1].label=="眩晕","corner stun")
	reset()
	tap_game(KEY_T)
	advance(8)
	tap_game(KEY_KP_8)
	advance(39)
	verify(g.people[0].hp<900 and g.people[1].hp==990,"counter impact")

func run():
	if not ProjectSettings.globalize_path("user://").contains("/check/save-"):
		quit(3)
		return
	var args=OS.get_cmdline_user_args()
	if args.size()>1:
		out=args[1]
		DirAccess.make_dir_recursive_absolute(out)
	routes()
	commands()
	drive()
	var main=load("res://title.tscn").instantiate()
	root.add_child(main)
	current_scene=main
	await frames(28)
	tap(KEY_F2)
	await frames()
	await shot("arcade")
	tap(KEY_4)
	await frames()
	await shot("choose")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	await frames()
	var c=main.machine
	verify(c.stage=="battle" and c.lab and c.pair==[2,6],"training entry")
	l=c.lab
	g=c.match_data
	tap(KEY_H)
	await frames()
	await shot("moves")
	tap(KEY_RIGHT)
	await frames()
	await shot("supers")
	tap(KEY_RIGHT)
	await frames()
	await shot("keys")
	tap(KEY_RIGHT)
	tap(KEY_RIGHT)
	await frames()
	await shot("drive")
	tap(KEY_H)
	tap(KEY_B)
	tap(KEY_N)
	await frames()
	var before=g.tick
	await frames(4)
	verify(g.tick==before and g.boxes,"freeze")
	tap(KEY_M)
	await frames()
	verify(g.tick==before+1,"one frame")
	tap(KEY_N)
	tap(KEY_TAB)
	tap(KEY_Z)
	tap(KEY_X)
	verify(l.location==1 and g.dummy==1 and g.stock==1,"change options")
	tap(KEY_C)
	tap(KEY_E)
	tap(KEY_V)
	await frames(58)
	verify(l.successful and l.learned.is_empty(),"demonstration")
	tap(KEY_Q)
	tap(KEY_TAB)
	tap(KEY_J)
	await frames(6)
	tap(KEY_K)
	await frames(13)
	tap(KEY_L)
	await frames(19)
	verify(l.learned.has(0),"manual keyboard combo")
	for j in 23: tap(KEY_C)
	tap(KEY_V)
	await frames(46)
	await shot("dojo")
	await frames(90)
	verify(l.successful and g.total>350,"long string")
	await shot("success")
	tap(KEY_E)
	tap(KEY_B)
	tap(KEY_Q)
	press(KEY_D,true)
	press(KEY_R,true)
	await frames(23)
	await shot("shot")
	press(KEY_R,false)
	press(KEY_D,false)
	for j in 5: tap(KEY_C)
	tap(KEY_V)
	for n in 130:
		if g.finale>0:break
		await frames(1)
	verify(g.finale>0 and not c.quote.visible,"critical sequence")
	await frames(35)
	verify(not c.quote.visible,"finisher is clear")
	await shot("last")
	tap(KEY_ESCAPE)
	c.menu()
	tap(KEY_ESCAPE)
	await frames()
	verify(not main.machine and not FileAccess.file_exists("user://save_arcade.json"),"no save")
	root.get_node("Settings")._stop_audio()
	await create_timer(.35,true).timeout
	await frames(10)
	print("Dojo checks ",done," failures ",failed)
	quit(1 if failed else 0)
