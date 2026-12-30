extends "res://tools/scenery.gd"
func rug(u,v,w,h,c):
	for pad in range(5):
		var x=288+u-v
		var y=90+(u+v)/2+pad
		w-=int(pad>0)*2
		h-=int(pad>0)*2
		poly([x,y,x+w,y+w/2,x+w-h,y+(w+h)/2,x-h,y+h/2],["964e42",CREAM,c,CREAM,c][pad])
func plant(x,y):
	block(x,y,7,7,9,"523546","ead491","b36945")
	l(x,y-12,x+1,y-28,"257061",2)
	for i in 9:
		var u=rng(-7,7)
		var v=rng(13,26)
		oval(x+u,y-v,3,2,"1e6153")
		oval(x+u+1,y-v-1,3,1,pick(["549c55","a3c448","7bbb53"]))
func panel(x,y,k):
	for j in 38:
		var v=y+j/2
		r(x+j*k,v-44,1,39,"7b4441")
		if j in [0,1,2,19,20,36,37]:continue
		for t in range(36):
			p(x+j*k,v-43+t,Color("65abc4").lerp(Color("ffe3a1"),t/35.0))
		r(x+j*k,v-16-int(sin(j*.25)*2),1,8+int(sin(j*.25)*2),pick(["609178","44817b","4e897d"]))
		r(x+j*k,v-22,1,1,"ffeda6")
		if j%16 in [4,5]:r(x+j*k,v-41,1,27,"fbfbd24c")
		l(x+j*k,v-5,x+j*k,v-4,CREAM)
	for j in [0,37]:
		for u in range(0,24,4):
			r(x+(j+(-1 if j else 1)*int(u<12))*k-1,y+j/2+u-44,4,5,"c86744")
func office():
	begin(576,324)
	for y in 324:
		r(0,y,576,1,Color("172e54").lerp(Color("695677"),y/278.0))
	for i in 350:p(rng(0,575),rng(0,125),pick(["967c8d","567390","ffc890"]))
	for z in 3:
		for i in range(-1,577,19):
			var y=rng(82,157)+z*49
			var w=rng(18,37)
			r(i,y,w,330,["34456a","262f52","181e3b"][z])
			if rng(0,2)==0:r(i+7,y-10,2,11,"34456a")
			for v in range(y+4,322,7):
				for h in range(3,w-4,6):
					r(i+h,v,3,3,pick(["4c5975","34465c","455574","e68a68","ffd486","302e54"]))
	for x in range(0,575,12):
		tuft(x,301+int(sin(x*.09)*17),16,10,PINE)
	block(288,303,200,200,14,"98624f","73364a","492e41")
	for u in range(0,200,10):
		for v in range(0,200,10):
			var x=288+u-v
			var y=90+(u+v)/2
			lozenge(x,y+5,10,5,pick(["ecad6c","df995d","e8a565","f5b871"]))
			l(x-10,y+5,x,y,"ffcf8c")
			if v%40==0 or u%30==0:l(x+9,y+5,x,y,"c37c55")
			r(x-2,y+4,4,1,"ffca86")
	for k in [-1,1]:
		poly([288,90,288+k*200,190,288+k*200,134,288,34],"ffdf99" if k<0 else "ffa569")
		for i in [0,52,100,148,197]:
			r(286+i*k,32+i/2,5,59,"793c3c")
			r(288+i*k,34+i/2,2,54,"ffbb65")
		for i in [33,39,82,88]:
			l(288,i,288+199*k,i+100,"693640",3)
			l(288,i,288+199*k,i+100,CREAM)
		for i in [57,106,154]:panel(288+i*k,90+i/2,k)
		for i in [46,95,143,191]:
			oval(288+i*k,50+i/2,2,4,"fff7a6")
	# 片场场记板和剪辑时间线各占一面墙。
	for j in 36:
		for side in [1,-1]:
			var x=288+(8+j)*side
			var y=54+j/2
			r(x,y-2,1,27,"753547")
			if j==0 or j==35:continue
			r(x,y-1,1,24,"22445b")
			r(x,y-1,1,3,CREAM if side<0 and (j/4)%2==0 else "37283f")
			if side<0:
				for t in [9,14,19]:p(x,y+t,"87caba")
				if j in [11,26]:r(x,y+6,1,12,"87caba")
				r(x,y-5-j/6,1,3,CREAM if (j/4)%2 else "37283f")
			else:
				if j<19:r(x,y+3,1,8,"5dbcaf" if j<11 else "ea8c60")
				else:r(x,y+6,1,rng(1,5),"d9ab49")
				for t in range(3):
					if (j+t*3)%11>0:r(x,y+13+t*3,1,2,["7acee1","ec87a6","93bb56"][t])
				if j==16:r(x,y+11,1,10,CREAM)
	plant(289,101)
	plant(466,190)
	plant(111,188)
	plant(235,135)
	rug(99,10,74,62,"327178")
	rug(7,88,49,91,"af4950")
	rug(165,156,32,36,"be5737")
	for i in range(0,30,6):
		l(291+i,256+i/2,280+i,262+i/2,CREAM)
	# 器材室隔断，中间留通道，出门口铺红垫。
	for i in [0,1]:
		block(231+i*15,190+i*7,14,5,16,"e5b87c","935047","613543")
		tuft(226+i*15,165+i*7,7,4,PINE)
	block(385,231,9,37,8,"f58254","8e4350","bd533a")
	block(381,225,9,37,10,"fca15b","b44f43","d8693e")
	block(380,227,5,5,9,"ffe4a1","9d5340","ca8053")
	plant(397,232)
	# 矮柜上放着渲染盘与外拍器材。
	for j in range(4):
		block(381+j*8,222-j*4,6,6,3,"ffda87","703947","41304a")
		r(382+j*8,220-j*4,2,1,"70eed2")
	block(402,212,9,6,8,"45384f","322740","272237")
	oval(397,206,4,4,LINE)
	oval(397,206,3,3,"4988a4")
	p(398,205,CREAM)
	finish("floor")
func monitor(x,y,on):
	block(x,y,6,6,1,"3b4961","2b2741","251f3a")
	r(x-1,y-11,3,9,LINE)
	for i in range(-12,13):
		var top=y-16+floori(i*.5)
		r(x+i,top-2,1,17,LINE)
		if abs(i)<11:
			r(x+i,top,1,12,"1f425b" if on else "353453")
			if on:
				r(x+i,top+1,1,5,"5db2bb" if i<1 else "ffb565")
				for j in 3: r(x+i,top+7+j,1,1,["e6674f","b6d8ae","978eee"][j] if (i+j)%7 else "22344d")
		if i==9:p(x+i,top+13,"83ffd7" if on else "ffa660")
func bench(state):
	begin(104,86)
	at(52,68)
	lozenge(0,2,48,22,"6a2b3a49")
	for i in [0,-37]:
		block(15+i,i/2,9,22,16,"ffda7b","8e4540","643341")
		for j in 3:r(9+i,i/2-15+j*4,4,1,"f1af62")
	block(14,-15,50,25,4,"ffc974","9d4c33","ba6740")
	# 压在显示器脚边的脚本和便签。
	for j in range(2):
		block(-28+j*4,-42+j,6,9,1,"fff8da","e99c5a","924541")
		for u in range(3):l(-31+j*4+u*2,-46+j-u,-28+j*4+u*2,-45+j-u,"be976f")
	monitor(-4,-29,state==1)
	block(-9,-28,14,5,1,"354559","58455a","483448")
	for j in 4:r(-19+j*3,-36+j,2,1,"9aa6a1")
	oval(-3,-29,2,1,LINE)
	if state==1:
		block(22,-25,13,13,21,"fff9d4","aed8cb","679aa1")
		for j in range(3):
			oval(27,-44+6*j,3,3,"1e4165")
			oval(27,-44+6*j,2,2,["9bfff5","efabed","78fff7"][j])
			p(27,-44+6*j,"00789a")
		l(12,-43,12,-33,"5ec9e2",2)
	elif state==0:
		l(6,-29,13,-28,LINE)
		l(13,-28,13,-19,LINE)
		l(13,-19,17,-17,LINE)
		r(16,-19,4,4,LINE)
		r(20,-18,2,2,"ddddaa")
	else:
		block(20,-25,12,8,8,"fee7b1","d8863f","804031")
		r(11,-35,6,3,"fffacf")
	oval(-24,-50,3,2,CREAM)
	r(-27,-50,7,6,"d15436")
	oval(-24,-50,2,1,"8b4838")
	finish(["empty_desk","edit_desk","counter"][state])
func paint():
	office()
	for i in 3:bench(i)
	begin(94,86)
	at(45,77)
	block(10,0,35,16,44,"eea669","623744","8c4b42")
	for i in range(34):
		for k in 3:
			var v=-14-i/2-k*14
			r(10-i,v,1,11,"4f3547")
			r(10-i,v+10,1,2,"e88448")
			if i%10>0:
				r(10-i,v+3,1,7,["958398","c38150","607390"][k])
				r(10-i,v+5,1,1,CREAM)
				if i%10<3:r(10-i,v+4,1,3,LINE)
	block(-6,-52,10,9,8,"fbc177","98614f","642c43")
	finish("shelf")
	begin(86,64)
	at(43,55)
	for j in [[4,-8],[13,0],[0,-19]]:
		block(j[0],j[1],20,17,14,"ffcf87","cc7341","8b4440")
		l(j[0]-11,j[1]-19,j[0]+6,j[1]-27,"fff2b0",3)
		r(j[0]-10,j[1]-15,6,5,CREAM)
		r(j[0]-9,j[1]-14,4,2,LINE)
	finish("returns")
