extends RefCounted

# 逻辑每秒 60 帧，所有角色、训练假人和电脑都走同一条输入与判定路径。
signal cue(kind:String, side:int)
const Tech = preload("res://arcade/techniques.gd")
const MOVES = Tech.DATA
const LEFT:=74.0
const RIGHT:=1078.0
const HP:=[1000,1170,900,930,960,1030,990]
const SPEED:=[5.2,3.7,6.4,4.6,5.8,4.2,5.5]
const REACH:=[0,7,-5,-2,3,16,1]
const SPECIAL:=["飞叶","机箱重摔","夺命拔牙","消息轰炸","回身寸劲","试麦","凌空三连"]
const KEYS:=[
	[KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_L,KEY_U,KEY_I,KEY_O,KEY_F,KEY_T,KEY_R,KEY_SPACE,KEY_G,KEY_Y,KEY_P],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7,KEY_KP_8,KEY_KP_9,KEY_KP_0,KEY_KP_PERIOD,KEY_KP_ADD,KEY_KP_DIVIDE]]
const QUOTES:=["接住！","不可能","赶紧的吧","[视频]","小了","喂喂喂","我拆了啊"]
var people: Array[Dictionary]=[]
var held: Array[Dictionary]=[{},{}]
var bullets: Array[Dictionary]=[]
var sparks: Array[Dictionary]=[]
var wins:=[0,0]
var difficulty:=1
var versus:=false
var time:=5940
var tick:=0
var freeze:=0
var shake:=0
var flash:=0
var intro:=90
var over:=0
var winner:=-1
var completed:=false
var rng:=RandomNumberGenerator.new()
var lab=false
var dummy:=0
var stock:=0
var boxes:=false
var sequence: Array[String]=[]
var trace: Array[int]=[]
var total:=0
var last_damage:=0
var best:=0
var advantage:=0
var last_result:="等待出招"
var last_move:=-1
var finale:=0
var finisher:=-1
var focus:=0
var focus_side:=0
var focus_kind:=""
var beat:=0

func accent(side:int,style:String,frames:int) -> void:
	focus_side=side
	focus_kind=style
	focus=frames

func setup(a:int,b:int,level:int,local:bool) -> void:
	difficulty=level
	versus=local
	rng.randomize()
	begin(a,b)

func begin(a:int,b:int) -> void:
	people.clear()
	for i in 2:
		var id:=a if i==0 else b
		people.append({"id":id,"x":347.0+i*458,"y":0.0,"vy":0.0,"face":1-2*i,"hp":HP[id],
			"energy":600,"meter":0,"tired":0,"stun":0,"block":0,"move":-1,"age":0,"hit":false,
			"confirmed":false,"armor":0,"queue":-1,"expire":0,"parry":0,"dash":0,"counter":0,
			"pose":"idle","amount":0.0,"walking":false,"combo":0,"label":"","label_time":0,
			"think":0,"cost":0,"inv":0,"low":false,"grab":0,"level":0,"dir":0,"jump":false,
			"path":[],"trigger":0,"od":false,"boost":false,"charge":0,"window":0,"connected":false,
			"links":0,"vx":0.0,"rush":0,"bonus":0,"lag":0,"air_shot":false,"recover":0,
			"pushed":{},"palm":[],"ink":0,"flare":0,"rushed":false,"punish_scale":false,
			"parry_at":0,"parry_hit":false,"speed":1,"next_speed":1,"next_trigger":0})
	time=5940
	tick=0
	intro=90
	freeze=0
	shake=0
	flash=0
	over=0
	finale=0
	finisher=-1
	focus=0
	focus_kind=""
	beat=0
	winner=-1
	completed=false
	bullets.clear()
	sparks.clear()
	reset_keys()
	if not lab: cue.emit("round",0)

func practice(location:int=0) -> void:
	lab=true
	versus=true
	begin(people[0].id,people[1].id)
	intro=0
	people[0].x=[514.0,956.0,198.0,304.0][location]
	people[1].x=[618.0,1060.0,94.0,812.0][location]
	if location==2:
		people[0].face=-1
		people[1].face=1
	for f in people:
		f.meter=300 if stock!=1 else 0
	if stock==2: people[0].hp=int(HP[people[0].id]*0.22)
	if stock==3: people[1].tired=300; people[1].energy=0
	last_move=-1
	last_result="等待出招"
	last_damage=0
	total=0
	advantage=0
	trace.clear()
	sequence.clear()

func reset_keys() -> void:
	held=[{},{}]
	for f in people:
		f.queue=-1
		f.jump=false
		f.path.clear()
		f.pushed.clear()
		f.palm.clear()

func key(code:int,pressed:bool) -> void:
	for i in (2 if versus else 1):
		var k:int=KEYS[i].find(code)
		if k<0 or (i==1 and lab and dummy!=5): continue
		if not pressed:
			held[i].erase(k)
		elif not held[i].has(k):
			held[i][k]=true
		else: continue
		var f:=people[i]
		if k<4:
			var d:=Tech.direction(f,held[i])
			f.path.append([d,tick])
			if f.path.size()>16: f.path.pop_front()
			if d!=5: _log(i,Tech.DIR[d])
			if pressed and d==6 and f.id==2: _record(f,6)
			if pressed and d==6 and (f.parry>0 or f.queue==10 or f.window>0 and Tech.normal(f.move)):
				if _twice(f):
					command(i,11)
					f.path.clear()
			if k==2 and pressed: f.jump=true
		elif pressed and k<10:
			_buttons(i,k)
		elif pressed and k<16: command(i,k-4)
		elif pressed and k==16: _log(i,"OD")

func _twice(f:Dictionary) -> bool:
	return f.path.size()>=3 and f.path[-1][0]==6 and f.path[-2][0]==5 and f.path[-3][0]==6 and tick-f.path[-3][1]<=12

# 同一拍的轻拳、前、轻腿、重拳单独记忆，避免方向搓招被普通技的按下或松开切断。
func _record(f:Dictionary,btn:int) -> bool:
	f.palm.append([btn,tick])
	if f.palm.size()>5: f.palm.pop_front()
	if f.palm.size()!=5 or tick-f.palm[0][1]>34: return false
	for j in 5:
		if f.palm[j][0]!=[0,0,6,3,2][j]: return false
	return true

func _near(i:int,button:int) -> bool:
	return held[i].has(button) and tick-people[i].pushed.get(button,-99)<=2

# 不给单键增加延迟。第二键晚一两帧到达时，只允许合并尚未生效的普通技起手。
func _merge(f:Dictionary) -> void:
	if Tech.normal(f.move) and f.age<=2 and not f.confirmed:
		f.move=-1
		f.low=false

func _buttons(i:int,b:int) -> void:
	var f:=people[i]
	var d:=Tech.direction(f,held[i])
	f.pushed[b]=tick
	var k:=b-4
	if f.id==2:
		if _record(f,k) and f.hp*4<=HP[2] and f.meter>=300 and not f.y:
			if f.move in [0,3] and not f.confirmed: f.move=-1
			f.palm.clear()
			_queue(i,50,k,false)
			_log(i,"绝境投")
			return
		if d in [4,6] and b>=7 and _near(i,7) and _near(i,8) and _near(i,9) and not f.y:
			_merge(f)
			_queue(i,41 if d==6 else 42,k,false)
			_log(i,"三腿")
			return
	var partner:=b+3 if b<7 else b-3
	if _near(i,partner):
		_merge(f)
		command(i,[6,10,7][k%3])
		return
	if f.id==2:
		for button in (range(4,7) if b<7 else range(7,10)):
			if button==b or not _near(i,button): continue
			if f.queue in Tech.OD:
				f.boost=true
				_log(i,"OD")
				return
			if f.move in Tech.OD and f.age<=2 and not f.od and not f.hit:
				if _pay(f,200):
					f.od=true
					if f.move==34: f.inv=11-f.age
					label(f,"OD  "+(SPECIAL[f.id] if f.move==8 else str(MOVES[f.move][7])))
					_log(i,"OD")
				return
	command(i,k)

func _log(i:int,s:String) -> void:
	if not lab or i!=0: return
	sequence.append(s)
	if sequence.size()>7: sequence.pop_front()

func command(i:int,k:int) -> void:
	var f:=people[i]
	if k==6: f.grab=10
	var move:=Tech.resolve(f,held[i],k,tick)
	if k==10:
		if (f.window>0 and Tech.cancel(f,11)) or (f.move<0 and _twice(f)):
			move=11
	_queue(i,move,k,held[i].has(16) and move in Tech.OD and f.id==2)
	_log(i,Tech.TAG[11 if move==11 else k])

func _queue(i:int,move:int,k:int,boost:bool) -> void:
	var f:=people[i]
	if move>=32 or move in [8,11]: f.path.clear()
	f.boost=boost
	f.next_trigger=k+4
	f.next_speed=k%3 if k<6 else 1
	f.queue=move
	f.expire=tick+9

func label(f:Dictionary,words:String,frames:=46) -> void:
	f.label=words
	f.label_time=frames

func _ai() -> void:
	var bot:=people[1]
	var foe:=people[0]
	bot.think-=1
	if bot.stun>0: return
	if bot.id==2:
		if bot.move==36 and bot.age==10:
			bot.queue=[37,38,39,33][rng.randi_range(0,3)]
			bot.expire=tick+5
			return
		if bot.move==41 and bot.age==9 and absf(foe.x-bot.x)<133:
			command(1,6)
			return
		if bot.move==8 and bot.confirmed and bot.window==6:
			command(1,8)
			return
	if bot.think>0 or bot.block>0: return
	bot.think=rng.randi_range(9,17)+[17,6,0][difficulty]
	var dist:float=absf(bot.x-foe.x)
	var n:=rng.randf()
	var forward:=0 if bot.face==-1 else 1
	held[1].clear()
	if (foe.move>=0 or bullets.size()>0) and n<[0.08,0.28,0.51][difficulty]:
		held[1][1-forward]=true
		if foe.low: held[1][3]=true
		if difficulty==2 and n<0.17: command(1,10)
	elif bot.id==2 and bot.move<0 and n<0.54:
		if bot.hp<=225 and bot.meter==300 and dist<190: bot.queue=50
		elif foe.y>35: bot.queue=34
		elif bot.y>0: bot.queue=33
		elif dist>280: bot.queue=32 if n<0.32 else 36
		else: bot.queue=[8,35,41,27,16][rng.randi_range(0,4)]
		bot.expire=tick+6
		bot.boost=bot.energy>300 and n<0.08 and bot.queue in Tech.OD
	elif dist>154:
		held[1][forward]=true
		if n<0.18 and bot.id in [0,3]: command(1,8)
		elif n>0.87: bot.jump=true
		elif difficulty>0 and n<0.29: command(1,11)
	elif dist>103 and n<0.26: held[1][forward]=true
	elif n<[0.23,0.12,0.03][difficulty]: held[1][1-forward]=true
	elif bot.meter>=100 and n>.78: command(1,9)
	elif dist<100 and (bot.id==1 or n<0.28): command(1,6)
	else: command(1,8 if n>.65 else (7 if n>.55 else rng.randi_range(0,5)))

func _dummy() -> void:
	var f:=people[1]
	if dummy==5: return
	held[1].clear()
	if dummy==1 or (dummy==2 and not trace.is_empty() and f.recover<35):
		held[1][0 if f.face>0 else 1]=true
		if people[0].low: held[1][3]=true
	if dummy==3 and f.y==0: f.jump=true
	if dummy==4 and f.stun==0 and f.move<0 and f.block<=2 and absf(f.x-people[0].x)<140:
		command(1,0)

func _pay(f:Dictionary,cost:int) -> bool:
	if f.tired>0 or f.energy<cost: return false
	f.energy-=cost
	f.cost=55
	if f.energy<=0:
		f.tired=250
		label(f,"力竭",80)
	return true

func _burn(f:Dictionary) -> void:
	if f.tired<=0: _pay(f,mini(f.energy,36))

func _start(i:int) -> void:
	var f:=people[i]
	var k:int=f.queue
	if k<0: return
	if f.expire<tick:
		f.queue=-1
		return
	if f.dash>10: return
	if f.parry>0 and k!=11: return
	var cancel:bool=f.move>=0
	if cancel and not Tech.cancel(f,k): return
	if f.block>0 and k!=25: return
	f.queue=-1
	if k==25 and f.block<=0: return
	if f.y>0 and k in [6,7,10,11,24,32,34,36,41,42,43,50]: return
	if k==33 and f.air_shot: return
	if k==50 and (f.hp*4>HP[f.id] or f.meter<300):
		label(f,"需 25% 血量及 3 格必杀")
		return
	var level:int={46:1,47:2,48:3,49:1,50:3}.get(k,0)
	if k==9: level=clampi(int(f.meter/100),1,3)
	if f.meter<100*level:
		label(f,"需要 %d 格必杀"%level)
		return
	var fee:int={7:100,10:50,11:300 if cancel else (50 if f.parry else 100),25:200}.get(k,0)
	if f.boost and k in Tech.OD: fee=200
	if fee>0 and not _pay(f,fee):
		label(f,"斗气不足")
		return
	var old:int=f.move
	f.move=-1
	f.jump=false
	f.grab=0 if k not in [6,24] else f.grab
	f.armor=0
	f.counter=0
	f.parry=0
	f.block=0
	f.speed=f.next_speed
	f.trigger=f.next_trigger
	f.links=f.links+1 if cancel and Tech.normal(old) else 0
	if k==10:
		f.dash=0
		f.rush=0
		f.ink=0
		f.parry=11
		label(f,"蓝防",12)
		if i==0:
			last_result="蓝防"
			last_move=10
		cue.emit("veil",i)
		f.parry_at=tick
		f.parry_hit=false
		return
	if k==11:
		if i==0 and cancel and f.combo>0: trace.append(11)
		f.dash=13
		f.rush=19
		f.ink=23
		f.rushed=cancel
		f.window=0
		f.low=false
		label(f,"取消绿冲" if cancel else "绿冲",22)
		if i==0:
			last_result=f.label
			last_move=11
		f.pose="run"
		cue.emit("rush",i)
		return
	f.move=k
	f.age=0
	f.dash=0
	f.od=f.boost and k in Tech.OD
	f.bonus=4 if f.rush>0 and Tech.normal(k) else 0
	f.rush=0
	f.hit=false
	f.confirmed=false
	f.connected=false
	f.window=0
	f.low=k in Tech.LOW
	f.armor=2 if k==7 else 0
	if k==7:
		label(f,"斗气冲击",30)
		cue.emit("impact",i)
	f.level=level
	f.charge=0
	if i==0: last_move=k
	if k==25:
		f.inv=19
		label(f,"斗气反击")
	if k==34: f.inv=11 if f.od else 0
	if k==36: f.vx=0.0
	if k==40:
		f.vy=-30.0
		f.vx=0.0
	if k==33:
		f.air_shot=true
		f.vx=0.0
	if k in [31,37,38,39]:
		f.vx=0.0
		f.vy=-18.0 if k!=39 else -34.0
	if k==43:
		f.face=1 if f.x<people[1-i].x else -1
	if level>0:
		f.meter-=100*level
		f.inv=10 if k!=50 else 0
		flash=14
		freeze=10
		label(f,("绝境  " if f.hp*4<=HP[f.id] and level==3 else "")+(str(MOVES[k][7]) if k!=9 else "超必杀 "+str(level)))
		cue.emit("super",i)
	elif Tech.special(k) or k in range(26,32):
		label(f,("OD  " if f.od else "")+(SPECIAL[f.id] if k==8 else str(MOVES[k][7])))
		if k==8 and f.id==4: f.counter=9
	cue.emit("swing",i)

func _update(i:int) -> void:
	var f:=people[i]
	var other:=people[1-i]
	for key_name in ["label_time","cost","inv","grab","counter","window","rush","ink","flare"]:
		f[key_name]=maxi(0,f[key_name]-1)
	if f.tired>0:
		if not (lab and stock==3 and i==1): f.tired-=1
		if f.tired==0: f.energy=600
	elif f.cost==0 and f.parry==0 and f.block==0 and f.queue<0: f.energy=mini(600,f.energy+2)
	if f.y>0 or f.vy!=0.0:
		f.y=maxf(0,f.y+f.vy)
		f.x+=f.vx
		f.vy-=1.25
		if f.y==0:
			f.vy=0.0
			f.vx=0.0
			f.air_shot=false
			if f.move in Tech.AIR or f.move in [31,33,35,36,37,38,40,49]:
				f.move=-1
				f.lag=3 if f.confirmed else 6
	f.walking=false
	f.amount=0.0
	if f.stun>0 or f.block>0 or f.lag>0:
		if f.block>0 and f.queue==25:
			_start(i)
			if f.move==25:
				_attack(i)
				return
		f.pose="hit" if f.stun else ("guard" if f.block else "duck")
		f.stun=maxi(0,f.stun-1)
		f.block=maxi(0,f.block-1)
		f.lag=maxi(0,f.lag-1)
		f.jump=false
		return
	other.combo=0
	other.punish_scale=false
	if f.move<0 and f.y==0:
		var face:=1 if f.x<other.x else -1
		if face!=f.face:
			f.path.clear()
			f.palm.clear()
		f.face=face
	f.dir=int(held[i].has(1))-int(held[i].has(0))
	_start(i)
	if f.move>=0:
		_attack(i)
		return
	if f.parry>0:
		var holding:bool=held[i].has(14) or (held[i].has(5) and held[i].has(8))
		if tick-f.parry_at>=10 and holding and f.tired==0 and f.energy>0:
			_pay(f,mini(2,f.energy))
		else: f.parry-=1
		f.pose="parry"
		return
	if f.dash>0:
		f.dash-=1
		f.x+=(19 if f.dash>=6 else 11)*f.face
		f.walking=true
		f.pose="run"
		return
	if f.jump:
		if f.y==0:
			f.vy=20.0
			f.vx=6.0*f.dir
		f.jump=false
	var crouch:bool=held[i].has(3) and f.y==0
	f.pose="jump" if f.y else ("duck" if crouch else "idle")
	if not crouch and f.dir and f.y==0 and not (lab and i==1 and dummy in [1,2]):
		f.x+=f.dir*SPEED[f.id]*(0.76 if f.dir!=f.face else 1.0)
		f.walking=true

func _shots(i:int,k:int) -> void:
	var f:=people[i]
	var angle:bool=k in [33,49]
	var power:int=f.charge
	var count:=1
	if k in [32,33]: count=3 if power>=30 else (2 if power>=12 or f.od else 1)
	if k in [46,49]: count=3
	for j in count:
		var speed:float=10.0 if f.id!=3 else 8.0
		var damage:int=[78,0,69,89][f.id]
		if f.id==2:
			speed=10.0+2*f.speed+(3 if f.od else 0)
			damage=65 if count==1 else (58 if k in [46,49] else 50)
		bullets.append({"owner":i,"x":f.x+f.face*67,"y":f.y+111,"speed":f.face*speed,"id":f.id,
			"vy":(-9.0-j*2 if angle else 0.0),"delay":j*6,"power":count,"move":k,"damage":damage})
	cue.emit("shot",i)

func _reach(f:Dictionary) -> float:
	var k:int=f.move
	if k==8: return [0,108,158,0,168,224,177][f.id]
	return MOVES[k][5]+REACH[f.id]+(9 if f.od else 0)

# 屏幕坐标中的判定框由训练场和实战共用。蹲下缩短受击框，飞身动作会改变打点。
func hurt_box(f:Dictionary) -> Rect2:
	var h:=158.0 if f.pose=="duck" or f.move in Tech.CROUCH or f.low and f.move>=0 else 229.0
	return Rect2(f.x-39,519-f.y-h,78,h)

func hit_box(f:Dictionary) -> Rect2:
	var k:int=f.move
	if k<0 or k in [36,40,41,42] or _reach(f)==0: return Rect2()
	var t:int=f.age-1
	var a:Array=MOVES[k]
	if t<a[1] or t>=a[1]+(15 if k==8 and f.id==6 else a[2]): return Rect2()
	var reach:=maxf(12,_reach(f)-38)
	var h:=86.0
	var center:=132.0 if k not in [12,13] else 95.0
	if k in Tech.LOW:
		center=26.0
		h=46.0
	elif k in Tech.LAUNCH:
		center=146.0
		h=210.0
	elif k in Tech.HEIGHT and k!=26:
		center=47.0
		h=116.0
	elif k in Tech.THROW or k==8 and f.id==1:
		center=95.0
		h=76.0
	return Rect2(f.x-(reach if f.face<0 else 0.0),519-f.y-center-h/2,reach,h)

func _attack(i:int) -> void:
	var f:=people[i]
	var k:int=f.move
	var data:Array=MOVES[k]
	var age:int=f.age
	var wind:int=data[1]
	var body:int=data[2]
	f.pose="punch" if k==9 else str(data[0])
	f.amount=clampf(1.0-absf(age-wind)*0.095,0,1)
	if k==32 and age==5 and held[i].has(f.trigger) and f.charge<30:
		f.charge+=1
		if f.charge in [12,30]: cue.emit("charge",i)
		return
	f.age+=1
	if k==8 and age<wind:
		f.x+=f.face*[0,6,9,0,7,2,10][f.id]
	if k==8 and f.id==6:
		f.pose="kick"
		body=15
		f.amount=0.35+0.65*absf(cos((age-wind)*PI/6.0))
		if age==wind+6 or age==wind+12: f.hit=false
		if age in [wind+4,wind+10]: f.x+=f.face*18
	if k==8 and f.id==1: f.pose="throw"
	if k==9:
		f.pose=["punch","throw","impact","punch","punch","impact","kick"][f.id]
		if age<wind: f.x+=f.face*(17 if f.level==1 else 19)
	if k==7 and age<=wind: f.x+=3*f.face
	if k in [27,29,39,48,50] and age<=wind: f.x+=f.face*(9 if k in [39,48,50] else 4)
	if k==34 and age==wind:
		f.vy=15.5 if f.od else 13.5
		f.vx=3.0*f.face
	if k in [35,47] and age>=4 and age<wind+body:
		f.x+=f.face*(7 if k==35 else 9)
		f.amount=0.55+0.45*cos((age-wind)*PI/3.5)
		if (age-wind)%7==0: f.hit=false
	if k==36 and age==3:
		f.vy=17.0 if f.od else 15.0
		f.vx=(11.0 if f.od else 8.0)*f.face
	if k in [38,31] and age<9: f.x+=f.face*9
	if k in [41,42]:
		if age>=wind and age<wind+body:
			f.x+=f.face*(19 if k==41 else -16)
			f.walking=true
			if age<wind+6 or f.od: f.inv=2
		if k==41 and age==wind+body: f.face=1 if f.x<people[1-i].x else -1
	if age>=wind and age<wind+body and not f.hit and k not in [36,40,41,42]:
		if k in [32,33,46,49] or (k==8 and f.id in [0,3]):
			_shots(i,k)
			f.hit=true
		else:
			var g:=people[1-i]
			var grab:bool=k in Tech.THROW or (k==8 and f.id==1)
			if hit_box(f).intersects(hurt_box(g)) and (not grab or (g.y==0 and g.vy==0)):
				f.hit=true
				_strike(i,k,grab)
	if age>=wind+body+data[3]:
		f.move=-1
		f.armor=0

func _strike(i:int,k:int,is_grab:=false,projectile:=false,power:=0) -> void:
	var f:=people[i]
	var g:=people[1-i]
	if g.inv>0 or (k==34 and f.y>g.y+80): return
	if g.move==34 and f.y>0 and g.age<11: return
	var super_move:bool=k in Tech.SUPER
	var pressure:bool=k in [7,25] or super_move
	var counter:bool=g.move>=0
	var back:bool=held[1-i].has(0 if g.face>0 else 1)
	var crouch:bool=held[1-i].has(3)
	var low:bool=k in Tech.LOW
	var high:bool=k in Tech.HEIGHT
	var guard:bool=back and g.stun==0 and g.y==0 and not counter and not g.dash and (crouch if low else (not crouch if high else true))
	var color:="ffcc64"
	var damage:int=power if projectile else MOVES[k][4]
	if k==8 and not projectile: damage=[78,184,115,89,136,102,44][f.id]
	if k==9: damage+=60*(f.level-1)+(45 if f.hp*4<=HP[f.id] else 0)
	if k==48 and f.hp*4<=HP[f.id]: damage+=46
	if not projectile and f.od: damage=roundi(damage*1.22)
	if is_grab:
		if (g.stun>0 and k!=50) or g.block>0: return
		if k in [6,24] and g.grab>0 and not g.parry and g.move in [-1,6,24]:
			label(g,"拆投")
			g.move=-1
			f.move=-1
			g.x+=f.face*52
			f.x-=f.face*38
			cue.emit("block",i)
			return
		guard=false
		if g.parry:
			damage=roundi(damage*1.35)
			label(f,"抓蓝防")
	elif g.parry>0 or g.counter>0:
		var perfect:bool=(tick-g.parry_at<2 and not g.parry_hit) or g.counter>0
		label(g,"精准防御" if perfect else "格挡")
		g.energy=mini(600,g.energy+100)
		g.parry_hit=true
		g.flare=18 if perfect else 9
		g.counter=0
		if not g.tired: g.cost=12
		if perfect:
			g.parry=0
			g.pose="parry"
			accent(1-i,"perfect",23)
			if not projectile:
				g.punish_scale=true
				f.stun=23
				f.move=-1
				f.armor=0
		cue.emit("precise" if perfect else "parry",1-i)
		freeze=14 if perfect else 4
		_effect(g,"70ffff")
		if i==0: last_result="精准格挡" if perfect else "格挡"
		elif lab:
			last_result="精防" if perfect else "蓝防成功"
			last_damage=0
			advantage=23 if perfect and not projectile else 0
		return
	elif g.armor>0 and g.move==7 and not super_move and k!=25:
		g.armor-=1
		if k==7:
			f.armor=0
			accent(1-i,"counter",18)
			cue.emit("impact",1-i)
		label(g,"霸体")
		_effect(g,"ff8044")
		cue.emit("block",i)
		freeze=6
		return
	if not projectile and not is_grab:
		f.confirmed=true
		f.window=11
	var against:bool=g.x<LEFT+58 or g.x>RIGHT-58
	var splat:bool=k==7 and against and (guard or g.tired>0)
	var dazed:bool=splat and g.tired>0
	var recovery:int=maxi(0,MOVES[k][1]+MOVES[k][2]+MOVES[k][3]-f.age+1) if not projectile else maxi(0,MOVES[k][3]-f.age+MOVES[k][1])
	if guard and not splat:
		color="76deff"
		g.block=clampi(int(MOVES[k][6])-6,9,21)+(4 if g.tired else 0)+(0 if projectile else f.bonus)
		if g.tired and (super_move or Tech.special(k)): g.hp=maxi(1,g.hp-maxi(1,damage/9))
		g.x+=f.face*17
		_burn(g)
		cue.emit("block",i)
		if i==0:
			advantage=g.block-recovery
			last_result="被防"
			last_damage=0
	else:
		var punish:=false
		if splat:
			g.stun=80 if dazed else 42
			damage=55
			if dazed:
				g.tired=0
				g.energy=600
			label(g,"眩晕" if dazed else "撞墙",g.stun)
		elif counter and not is_grab:
			var prior:Array=MOVES[g.move]
			punish=g.age>=prior[1]+prior[2]
			damage+=26 if punish else 12
			label(f,"确反" if punish else "破招")
		if not projectile: f.connected=true
		g.move=-1
		g.jump=false
		g.queue=-1
		g.armor=0
		g.dash=0
		g.rush=0
		g.ink=0
		g.flare=0
		g.block=0
		g.parry=0
		g.counter=0
		g.vx=0.0
		g.stun=maxi(g.stun,MOVES[k][6]+(0 if projectile else f.bonus)+(4 if punish else (2 if counter else 0)))
		g.pose="hit"
		var loss:=roundi(damage*maxf(0.42,1-f.combo*0.085)*(0.5 if f.punish_scale else 1.0))
		g.hp=maxi(0,g.hp-loss)
		if k==24:
			var at:float=f.x
			f.x=g.x
			g.x=at
			f.face=-f.face
			g.face=-f.face
		g.x+=f.face*(45 if pressure or is_grab else (6 if k in [35,47] else 12))
		if is_grab: g.vy=11.0
		if k in Tech.LAUNCH: g.vy=9.0
		if k==8 and f.id==6 and f.age>=23: g.vy=8.0
		if k in [9,48,50]: g.vy=11.0
		if k==7 and (counter or splat) or k==25: g.stun=maxi(43,g.stun)
		if k==50:
			finisher=i
			finale=48
			cue.emit("last",i)
		if i==0:
			if f.combo==0:
				total=0
				trace.clear()
			if trace.is_empty() or trace.back()!=k or k not in [35,47,32,46,49]: trace.append(k)
			total+=loss
			last_damage=loss
			best=maxi(best,total)
			advantage=g.stun-recovery
			last_result="确反" if punish else ("破招" if counter else "命中")
		f.combo+=1
		if f.combo>1: label(f,"%d HIT" % f.combo)
		if not super_move: f.meter=mini(300,f.meter+33)
		g.meter=mini(300,g.meter+21)
		cue.emit("heavy" if damage>=95 else "hit",i)
		shake=8 if pressure else 4
		if k==7 or k==25 or super_move or damage>=105:
			accent(i,"strike" if k!=7 else "crush",17 if pressure else 10)
	freeze=8 if pressure else 4
	_effect(g,color)

func _effect(g:Dictionary,color:String) -> void:
	sparks.append({"x":g.x,"y":386-g.y,"ttl":13,"color":color})

# 每一枚薄荷弹独立相消，蓄力多发可以抵消对方单发后继续飞行。
func _clash() -> void:
	for n in range(bullets.size()-1,-1,-1):
		if n>=bullets.size(): continue
		var a:=bullets[n]
		if a.delay>0: continue
		for m in n:
			var b:=bullets[m]
			if b.owner==a.owner or b.delay>0: continue
			if absf(a.x-b.x)>30 or absf(a.y-b.y)>30: continue
			sparks.append({"x":(a.x+b.x)*0.5,"y":519-(a.y+b.y)*0.5,"ttl":11,"color":"9efcf2"})
			cue.emit("block",a.owner)
			bullets.remove_at(n)
			bullets.remove_at(m)
			break

func step() -> void:
	if completed: return
	if intro>0:
		intro-=1
		if intro==28: cue.emit("fight",0)
		return
	if finale>0:
		finale-=1
		if finale in [39,25,13]:
			cue.emit("heavy",finisher)
			_effect(people[1-finisher],"97fff6")
		return
	if over>0:
		over-=1
		if over==0:
			if wins.max()==2: completed=true
			else:
				var carry:=[people[0].meter,people[1].meter]
				begin(people[0].id,people[1].id)
				for i in 2: people[i].meter=carry[i]
		return
	beat+=1
	focus=maxi(0,focus-1)
	shake=maxi(0,shake-1)
	flash=maxi(0,flash-1)
	if freeze>0:
		freeze-=1
		return
	if not lab: time-=1
	tick+=1
	if lab and dummy!=6: _dummy()
	elif not versus or lab: _ai()
	# 格挡在两人攻击判定前同时生效，精防窗口固定为输入当帧和下一帧。
	for i in 2:
		var f:=people[i]
		if f.queue==10 and not (f.stun or f.lag or f.block or f.dash): _start(i)
	# 同帧输入交替结算。停顿期间也接收指令，但不吃掉有效帧。
	_update(tick%2)
	_update(1-tick%2)
	if bullets.size()>1: _clash()
	for n in range(bullets.size()-1,-1,-1):
		var b:=bullets[n]
		if b.delay>0:
			b.delay-=1
			continue
		b.x+=b.speed
		b.y+=b.vy
		var enemy:=people[1-b.owner]
		if hurt_box(enemy).grow(12).has_point(Vector2(b.x,519-b.y)):
			_strike(b.owner,b.move,false,true,b.damage)
			bullets.remove_at(n)
		elif b.x<0 or b.x>1152 or b.y<0: bullets.remove_at(n)
	for n in range(sparks.size()-1,-1,-1):
		sparks[n].ttl-=1
		if sparks[n].ttl<=0: sparks.remove_at(n)
	var p:=people[0]
	var other:=people[1]
	var d:float=other.x-p.x
	if absf(d)<81 and absf(p.y-other.y)<95 and p.move!=41 and other.move!=41:
		var shift:float=(81-absf(d))*(1 if d>=0 else -1)*0.5
		p.x-=shift
		other.x+=shift
	for f in people:
		f.x=clampf(f.x,LEFT,RIGHT)
		if not lab: continue
		f.recover=0 if f.stun or f.block or f.move>=0 else f.recover+1
		f.hp=maxi(1,f.hp)
		if f.recover>=35: f.hp=int(HP[f.id]*0.22) if stock==2 and f==p else HP[f.id]
		if stock!=1 and f.recover>=22 and f.dash==0 and f.parry==0 and (stock!=3 or f==p):
			f.energy=600
			f.meter=300
			f.tired=0
	if lab: return
	if time==0 or p.hp<=0 or other.hp<=0:
		var diff:float=float(p.hp)/HP[p.id]-float(other.hp)/HP[other.id]
		winner=-1 if is_zero_approx(diff) else (0 if diff>=0 else 1)
		if winner>=0:
			wins[winner]+=1
			people[winner].pose="win"
			people[1-winner].pose="hit"
			cue.emit("ko",maxi(0,winner))
		over=106
