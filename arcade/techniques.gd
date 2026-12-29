extends RefCounted

# 每行依次为姿势、前摇帧、有效帧、收招帧、伤害、水平距离、命中硬直、显示名。
# 0～11 也对应旧版按键。站、蹲、跳的六键顺序始终相同。
const DATA := [
	["punch",4,3,8,37,116,15,"轻拳"],["punch",7,4,12,65,138,21,"中拳"],["punch",11,4,19,103,155,25,"重拳"],
	["kick",5,3,10,42,127,16,"轻腿"],["kick",8,4,14,75,158,21,"中腿"],["kick",14,5,20,115,180,24,"重腿"],
	["throw",5,3,25,126,102,30,"前投"],["impact",25,4,30,130,172,37,"斗气冲击"],
	["skill",10,5,19,111,166,24,"专属技"],["super",8,6,25,165,230,34,"超必杀"],
	["parry",0,2,12,0,0,0,"格挡"],["run",0,11,0,0,0,0,"斗气突进"],
	["lowp",4,2,8,31,112,14,"蹲轻拳"],["lowp",6,4,11,58,136,20,"蹲中拳"],["rise",9,5,21,94,139,28,"蹲重拳"],
	["lowk",5,3,9,32,120,14,"蹲轻腿"],["lowk",8,3,17,63,166,22,"蹲中腿"],["lowk",11,4,25,96,177,33,"扫堂腿"],
	["punch",4,5,7,38,112,15,"跳轻拳"],["punch",6,6,10,60,122,21,"跳中拳"],["dive",9,6,13,90,129,24,"跳重拳"],
	["kick",5,7,7,40,130,15,"跳轻腿"],["kick",7,6,11,65,155,20,"跳中腿"],["dive",10,8,12,93,169,27,"跳重腿"],
	["throw",5,3,27,118,100,31,"后投"],["impact",15,4,24,52,191,30,"斗气反击"],
	# 干医生的方向普通技
	["chop",18,4,16,80,155,23,"敲门诊"],["punch",13,4,18,96,159,26,"抢号肘"],
	["rise",8,5,18,85,131,31,"托下巴"],["kick",10,5,13,71,156,22,"跨步膝"],
	["lowk",14,5,21,93,178,25,"扫椅腿"],["dive",5,8,17,78,135,24,"踩刹车"],
	# 32～45 地面、空中和派生。位移技只移动，不附送命中。
	["cast",12,1,19,69,0,22,"薄荷弹"],["aircast",7,1,14,65,0,19,"斜射"],
	["rise",5,9,26,125,145,29,"起子上挑"],["spin",9,16,17,42,148,22,"转椅三连"],
	["vault",5,24,6,0,0,0,"翻过诊台"],["chop",5,10,13,86,144,26,"拍灯"],
	["dive",4,10,10,88,151,22,"急落踢"],["lowk",6,6,21,79,153,25,"贴地铲"],
	["duck",0,1,5,0,0,0,"假落地"],["run",3,12,9,0,0,0,"换位出诊"],
	["run",2,10,10,0,0,0,"退诊"],["throw",4,3,26,172,119,32,"请上椅"],
	["rise",7,5,17,85,165,30,"复诊上挑"],["lowk",8,4,16,73,169,30,"顺手放倒"],
	# 46～50 普通超必、空中超必、残血专用抓取
	["cast",6,1,19,172,0,32,"一号处方"],["spin",7,23,18,60,167,24,"转椅失控"],
	["skill",8,7,25,310,216,44,"最后一颗"],["aircast",5,1,16,178,0,34,"空投处方"],
	["throw",9,5,36,410,111,54,"下班前最后一位"]
]
const DOCTOR := 2
const CROUCH := [12,13,14,15,16,17]
const AIR := [18,19,20,21,22,23]
const OD := [8,32,33,34,35,36,41]
const SUPER := [9,46,47,48,49,50]
const THROW := [6,24,43,50]
const LOW := [15,16,17,30,39,45]
const LAUNCH := [14,28,34,44]
const HEIGHT := [18,19,20,21,22,23,26,31,37,38]
const TAG := ["轻拳","中拳","重拳","轻腿","中腿","重腿","投","冲击","专属","必杀","格挡","突进"]
const DIR := ["","↙","↓","↘","←","","→","↖","↑","↗"]

static func normal(k:int) -> bool:
	return k in range(6) or k in range(12,24) or k in range(26,32)

static func special(k:int) -> bool:
	return k==8 or k in range(32,46)

static func direction(f:Dictionary, held:Dictionary) -> int:
	var x:int=(int(held.has(1))-int(held.has(0)))*f.face
	return 5+x+3*(int(held.has(2))-int(held.has(3)))

# 方向以角色朝向为准，过身后自动镜像。允许键盘由斜方向松回正方向。
static func motion(f:Dictionary, pattern:Array, tick:int) -> bool:
	var n:=pattern.size()-1
	for j in range(f.path.size()-1,-1,-1):
		var hit:Array=f.path[j]
		if tick-hit[1]>(32 if pattern.size()>3 else 18) or (n==pattern.size()-1 and tick-hit[1]>7): return false
		if hit[0]==pattern[n]:
			n-=1
			if n<0: return true
		elif pattern.size()==6 and n==2 and hit[0]==pattern[1]:
			continue
		elif pattern==[6,2,3] and ((hit[0]==6 and n==2) or (hit[0]==3 and n==0)):
			continue
		elif hit[0]!=5:
			return false
	return false

static func resolve(f:Dictionary, keys:Dictionary, k:int, tick:int) -> int:
	var d:=direction(f,keys)
	var air:bool=f.y>0 or f.vy>0
	var doc:bool=f.id==DOCTOR
	if doc:
		if f.move==36 and f.age>=3 and f.age<=27:
			if k<3: return 37
			if k<6: return 39 if d in [1,2,3] else 38
			if k==8: return 33
			if k==6: return 40
		if f.move==41 and k==6: return 43
		if k<6:
			# 长指令要先于升龙和单次四分之一圈判定，资源不够仍能出普通必杀。
			if motion(f,[2,3,6,2,3,6],tick):
				if k<3 and f.meter>=100: return 49 if air else 46
				if k>=3 and not air and f.meter>=300: return 48
			if not air and f.meter>=200 and motion(f,[2,1,4,2,1,4],tick): return 47
		if f.move==8 and f.confirmed:
			if k==8 or (k<3 and d==6): return 44
			if k in [3,4,5]: return 45
		if k==9:
			if air: return 49
			if d==3: return 50
			if d in [1,2]: return 46
			if d==4: return 47
			if d==6: return 48
			return 46+clampi(int(f.meter/100)-1,0,2)
		if k==8:
			if air: return 33
			return {6:32,2:34,4:35,3:36,1:41}.get(d,8)
		if k==11 and d==4 and f.move<0 and not air: return 42
		if k<6:
			var punch:=k<3
			if not air and punch and motion(f,[6,2,3],tick): return 34
			if motion(f,[2,3,6],tick):
				if air: return 33 if punch else 31
				return 32 if punch else 36
			if motion(f,[2,1,4],tick):
				if not air: return 8 if punch else 35
				if not punch: return 35
			if air and k in [4,5] and d in [1,2,3]: return 31
			if not air:
				if d==6 and k in [1,2,4]: return {1:26,2:27,4:29}[k]
				if d==4 and k in [2,5]: return 28 if k==2 else 30
	if k==7 and f.block>0 and d in [3,6]: return 25
	if k==6 and d in [1,4]: return 24
	if k<6:
		if air: return 18+k
		if d in [1,2,3]: return 12+k
	return k

static func cancel(f:Dictionary,k:int) -> bool:
	var old:int=f.move
	if old==36: return f.age>=3 and f.age<=27 and k in [33,37,38,39,40]
	if old==41: return k==43 and f.age>=5 and f.age<=18
	if old==8 and k in [44,45]: return f.confirmed and f.window>0
	if f.window<=0 or not f.confirmed: return false
	if old in SUPER or old in THROW or old in [7,25]: return false
	if k in SUPER: return k!=50 or f.connected
	if not normal(old) or old in [17,26,30,31]: return false
	if old in AIR: return k==33 and f.y>0
	if k in [7,8,11,32,34,35,36,41]: return true
	if k in range(6) or k in CROUCH:
		if old in [27,28,29]: return false
		return k%3>old%3 or (k%3==0 and old%3==0 and f.links<2)
	return false
