extends RefCounted

# 所有时间以 60 Hz 物理帧表示。战斗逻辑不使用渲染帧或墙钟，方便重放和单独测试。
signal cue(kind:String, side:int)
const LEFT:=74.0
const RIGHT:=1078.0
const HP:=[1000,1170,930,930,960,1030,990]
const SPEED:=[5.2,3.7,6.4,4.6,5.8,4.2,5.5]
const REACH:=[0,7,-5,-2,3,16,1]
const SPECIAL:=["飞叶","机箱重摔","夺命拔牙","消息轰炸","回身寸劲","试麦","凌空三连"]
# 动作、前摇、有效帧、收招、基础伤害、距离、硬直
const MOVES:=[
	["punch",4,3,8,37,116,13],["punch",7,4,12,65,131,17],["punch",11,4,19,103,148,23],
	["kick",5,3,10,42,127,13],["kick",9,4,14,75,150,18],["kick",14,5,20,115,180,24],
	["throw",5,3,25,126,102,30],["impact",23,5,27,130,172,33],["skill",10,5,19,111,166,22],
	["super",8,6,25,165,230,34]]
const KEYS:=[
	[KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_L,KEY_U,KEY_I,KEY_O,KEY_F,KEY_T,KEY_R,KEY_SPACE,KEY_G,KEY_Y],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_3,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_7,KEY_KP_8,KEY_KP_9,KEY_KP_0,KEY_KP_PERIOD,KEY_KP_ADD]]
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
			"think":0,"cost":0,"inv":0,"low":false,"grab":0,"level":0,"dir":0,"jump":false})
	time=5940
	tick=0
	intro=90
	freeze=0
	shake=0
	flash=0
	over=0
	winner=-1
	bullets.clear()
	sparks.clear()
	reset_keys()
	cue.emit("round",0)

func reset_keys() -> void:
	held=[{},{}]
	for f in people:
		f.queue=-1
		f.jump=false

func key(code:int,pressed:bool) -> void:
	for i in (2 if versus else 1):
		var k:int=KEYS[i].find(code)
		if k<0: continue
		if not pressed:
			held[i].erase(k)
			continue
		if held[i].has(k): continue
		held[i][k]=true
		if k==2: people[i].jump=true
		if k>=4: command(i,k-4)

# 轻中重拳、轻中重腿、投、冲击、专属、超必、防反、突进。
func command(i:int,k:int) -> void:
	var f:=people[i]
	if k==6: f.grab=10
	f.queue=k
	f.expire=tick+9

func label(f:Dictionary,words:String,frames:=46) -> void:
	f.label=words
	f.label_time=frames

func _ai() -> void:
	var bot:=people[1]
	var foe:=people[0]
	bot.think-=1
	if bot.think>0 or bot.stun>0 or bot.block>0: return
	bot.think=rng.randi_range(9,17)+[17,6,0][difficulty]
	var dist:float=absf(bot.x-foe.x)
	var n:=rng.randf()
	var forward:=0 if bot.face==-1 else 1
	held[1].clear()
	if (foe.move>=0 or bullets.size()>0) and n<[0.08,0.28,0.51][difficulty]:
		held[1][1-forward]=true
		if foe.low: held[1][3]=true
		if difficulty==2 and n<0.17: command(1,10)
	elif dist>154:
		held[1][forward]=true
		if n<0.18 and bot.id in [0,3]: command(1,8)
		elif n>0.87: bot.jump=true
		elif difficulty>0 and n<0.29: command(1,11)
	elif n<[0.23,0.12,0.03][difficulty]:
		held[1][1-forward]=true
	elif bot.meter>=100 and n>.78:
		command(1,9)
	elif dist<100 and (bot.id==1 or n<0.28): command(1,6)
	else:
		command(1,8 if n>.65 else (7 if n>.55 else rng.randi_range(0,5)))

func _pay(f:Dictionary,cost:int) -> bool:
	if f.tired>0 or f.energy<cost: return false
	f.energy-=cost
	f.cost=55
	if f.energy<=0:
		f.tired=210
		label(f,"力竭",80)
	return true

func _start(i:int) -> void:
	var f:=people[i]
	var k:int=f.queue
	if k<0 or f.expire<tick or f.parry>0: return
	# 打中了才能取消普通技。由弱到强，专属招式还可取消到必杀。
	if f.move>=0:
		if not f.confirmed or f.age>int(MOVES[f.move][1])+9: return
		if not (k==9 and f.move!=9 or f.move<6 and (k in [8,11] or k<6 and k%3>f.move%3)): return
	f.queue=-1
	if k==9 and f.meter<100:
		label(f,"需要 1 格必杀")
		return
	var fee:int={7:200,10:65,11:115}.get(k,0)
	if fee>0 and not _pay(f,fee): return
	f.move=-1
	if k==10:
		f.parry=15
		return
	if k==11:
		f.dash=11
		cue.emit("rush",i)
		return
	f.move=k
	f.age=0
	f.dash=0
	f.hit=false
	f.confirmed=false
	f.low=k in [3,4] and held[i].has(3) and f.y==0
	f.armor=2 if k==7 else 0
	if k==9:
		f.level=mini(3,f.meter/100)
		f.meter-=100*f.level
		f.inv=10
		flash=18
		freeze=12
		label(f,("绝境  " if f.hp<HP[f.id]*0.25 else "")+"超必杀  "+str(f.level),57)
		cue.emit("super",i)
	if k==8:
		label(f,SPECIAL[f.id])
		if f.id==4: f.counter=9
	cue.emit("swing",i)

func _update(i:int) -> void:
	var f:=people[i]
	var other:=people[1-i]
	for key_name in ["label_time","cost","inv","grab","counter"]:
		f[key_name]=maxi(0,f[key_name]-1)
	if f.tired>0:
		f.tired-=1
		if f.tired==0: f.energy=350
	elif f.cost==0 and f.queue<0: f.energy=mini(600,f.energy+2)
	if f.y>0 or f.vy>0:
		f.y=maxf(0,f.y+f.vy)
		f.vy-=1.25
		if f.y==0: f.vy=0.0
	f.walking=false
	f.amount=0.0
	if f.stun>0 or f.block>0:
		f.pose="hit" if f.stun else "guard"
		f.stun=maxi(0,f.stun-1)
		f.block=maxi(0,f.block-1)
		f.jump=false
		return
	other.combo=0
	if f.move<0: f.face=1 if f.x<other.x else -1
	f.dir=int(held[i].has(1))-int(held[i].has(0))
	_start(i)
	if f.move>=0:
		_attack(i)
		return
	if f.parry>0:
		f.parry-=1
		f.pose="parry"
		return
	if f.dash>0:
		f.dash-=1
		f.x+=15*f.face
		f.walking=true
		f.pose="run"
		return
	if f.jump:
		if f.y==0: f.vy=21.0
		f.jump=false
	var crouch:bool=held[i].has(3) and f.y==0
	f.pose="jump" if f.y else ("duck" if crouch else "idle")
	if not crouch and f.dir:
		f.x+=f.dir*SPEED[f.id]*(0.76 if f.dir!=f.face else 1.0)
		f.walking=true

func _attack(i:int) -> void:
	var f:=people[i]
	var k:int=f.move
	var data:Array=MOVES[k]
	var age:int=f.age
	var wind:int=data[1]
	var body:int=data[2]
	f.age+=1
	f.pose="punch" if k==9 else str(data[0])
	f.amount=clampf(1.0-absf(age-wind)*0.095,0,1)
	if k==8 and age<wind:
		f.x+=f.face*[0,6,11,0,7,2,10][f.id]
	if k==9 and age<wind: f.x+=f.face*17
	# 玛茜的三段踢分别判定，第一段蹭到也可能被后退或跳跃躲开。
	if k==8 and f.id==6:
		f.pose="kick"
		body=15
		f.amount=0.35+0.65*absf(cos((age-wind)*PI/6.0))
		if age==wind+6 or age==wind+12: f.hit=false
		if age in [wind+4,wind+10]: f.x+=f.face*18
	if k==8 and f.id==1: f.pose="throw"
	if k==9:
		f.pose=["punch","throw","impact","punch","punch","impact","kick"][f.id]
		if f.level>1 and age<wind: f.x+=f.face*2
	if k==7 and age<=wind: f.x+=3*f.face
	if age>=wind and age<wind+body and not f.hit:
		if k==8 and f.id in [0,3]:
			bullets.append({"owner":i,"x":f.x+f.face*67,"y":f.y+76,"speed":f.face*(10 if f.id==0 else 8),"id":f.id})
			f.hit=true
		else:
			var foe:=people[1-i]
			var dx:float=(foe.x-f.x)*f.face
			var reach:int=data[5]+REACH[f.id]
			if k==8: reach=[0,108,158,0,168,224,177][f.id]
			var is_grab:bool=k==6 or (k==8 and f.id==1)
			if dx>=-10 and dx<=reach and absf(f.y-foe.y)<(35 if is_grab or f.low else 125) and (not is_grab or foe.y==0):
				f.hit=true
				_strike(i,k,is_grab)
	if age>=wind+body+data[3]:
		f.move=-1
		f.armor=0

func _strike(i:int,k:int,is_grab:=false,projectile:=false) -> void:
	var f:=people[i]
	var g:=people[1-i]
	if g.inv>0: return
	var pressure:bool=k==7 or k==9
	var counter:bool=g.move>=0
	var back:bool=held[1-i].has(0 if g.face>0 else 1)
	var crouch:bool=held[1-i].has(3)
	var low:bool=not projectile and f.low
	var high:bool=not projectile and f.y>0
	var guard:bool=back and g.stun==0 and not counter and not g.dash and (crouch if low else (not crouch if high else true))
	var color:="ffcc64"
	var damage:int=MOVES[k][4]
	var special:bool=k==8
	if special: damage=[78,184,115,89,136,102,44][f.id]
	if k==9: damage+=60*(f.level-1)+(45 if f.hp<=HP[f.id]*0.25 else 0)
	if is_grab:
		if g.stun>0 or g.block>0: return
		if g.grab>0 and g.move in [-1,6]:
			label(g,"拆投")
			g.move=-1
			g.x+=f.face*52
			f.x-=f.face*38
			cue.emit("block",i)
			return
		guard=false
	elif g.parry>0 or g.counter>0:
		var perfect:bool=g.parry>=10 or g.counter>0
		label(g,"精准防御" if perfect else "格挡")
		g.energy=mini(600,g.energy+90)
		g.parry=0
		g.counter=0
		if not projectile:
			f.stun=23 if perfect else 7
			f.move=-1
			f.armor=0
		cue.emit("parry",1-i)
		freeze=10 if perfect else 4
		_effect(g,"70ffff")
		return
	elif g.armor>0 and g.move==7 and not pressure:
		g.armor-=1
		label(g,"霸体")
		_effect(g,"ff8044")
		cue.emit("block",i)
		return
	if guard:
		var against:bool=g.x<LEFT+45 or g.x>RIGHT-45
		if k==7 and against:
			label(g,"撞墙")
			g.stun=39
			guard=false
			damage=55
		else:
			color="76deff"
			g.block=12 if not g.tired else 19
			g.hp=maxi(1,g.hp-(damage/8 if pressure or special else 0))
			g.x+=f.face*21
			if not g.tired: _pay(g,mini(30,g.energy))
			cue.emit("block",i)
	if not guard:
		if counter and not is_grab:
			var late:bool=g.age>MOVES[g.move][1]
			damage+=28 if late else 13
			label(f,"破招惩罚" if late else "COUNTER")
		if not projectile: f.confirmed=true
		g.move=-1
		g.armor=0
		g.dash=0
		g.block=0
		g.parry=0
		g.counter=0
		g.stun=maxi(g.stun,MOVES[k][6])
		g.pose="hit"
		g.hp=maxi(0,g.hp-roundi(damage*maxf(0.5,1-f.combo*0.09)))
		g.x+=f.face*(56 if pressure or is_grab else 14)
		if is_grab: g.vy=12.0
		if special and f.id==6 and f.age>=23: g.vy=8.0
		if k==9: g.vy=10.0
		f.combo+=1
		if f.combo>1: label(f,"%d  HIT" % f.combo)
		f.meter=mini(300,f.meter+33)
		g.meter=mini(300,g.meter+21)
		cue.emit("heavy" if damage>=95 else "hit",i)
		shake=8 if damage>=95 else 4
	freeze=8 if pressure else 4
	_effect(g,color)

func _effect(g:Dictionary,color:String) -> void:
	sparks.append({"x":g.x+g.face*36,"y":438-g.y,"ttl":13,"color":color})

func step() -> void:
	if completed: return
	if intro>0:
		intro-=1
		if intro==28: cue.emit("fight",0)
		return
	if over>0:
		over-=1
		if over==0:
			if wins.max()==2: completed=true
			else: begin(people[0].id,people[1].id)
		return
	shake=maxi(0,shake-1)
	flash=maxi(0,flash-1)
	if freeze>0:
		freeze-=1
		return
	time-=1
	tick+=1
	if not versus: _ai()
	# 每帧轮换行动顺序，同帧抢招不会始终偏向一方。
	_update(tick%2)
	_update(1-tick%2)
	for n in range(bullets.size()-1,-1,-1):
		var b:=bullets[n]
		b.x+=b.speed
		var enemy:=people[1-b.owner]
		if absf(b.x-enemy.x)<52 and b.y>enemy.y and b.y<enemy.y+174:
			_strike(b.owner,8,false,true)
			bullets.remove_at(n)
		elif b.x<0 or b.x>1152: bullets.remove_at(n)
	for j in range(sparks.size()-1,-1,-1):
		sparks[j].ttl-=1
		if sparks[j].ttl<=0: sparks.remove_at(j)
	var p:=people[0]
	var other:=people[1]
	var d:float=other.x-p.x
	if absf(d)<81 and absf(p.y-other.y)<95:
		var shift:float=(81-absf(d))*(1 if d>=0 else -1)*0.5
		p.x-=shift
		other.x+=shift
	for f in people: f.x=clampf(f.x,LEFT,RIGHT)
	if time==0 or p.hp<=0 or other.hp<=0:
		var diff:float=float(p.hp)/HP[p.id]-float(other.hp)/HP[other.id]
		winner=-1 if is_zero_approx(diff) else (0 if diff>0 else 1)
		if winner>=0:
			wins[winner]+=1
			people[winner].pose="win"
			people[1-winner].pose="hit"
		cue.emit("ko",maxi(0,winner))
		over=106
