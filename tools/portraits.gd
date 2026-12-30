extends "res://tools/dots.gd"
# 每行从呼吸、眨眼开始，接一整圈交替迈步。右侧三种朝向在运行时镜像。
const INK="281f40"
const FACE="ffdab2"
const WHITE="fff6df"
const SHADES=[
	["534b93","7f78d0","c1b4ff","254260","378488","91dfc4"],
	["7b3938","cc6443","ffb468","463060","735989","d99ac3"],
	["c27525","ffd745","fff0a2","2b538e","fbf1de","ffffff"],
	["87849e","e6deeb","fffdf2","a83052","de4660","ffefd7"],
	["bd5a79","ff97ae","ffd6c8","834368","ef7d97","fff3dc"],
	["62779c","addeeb","fffbef","324065","f7e9cf","fffff7"],
	["9b493f","e08756","ffc484","5f3147","9a4c63","ffd671"],
	["423146","795772","c48a86","134b59","2b9488","b3ecb8"],
	["80412e","c07136","ffbc61","9c4d2a","ed9d36","ffe577"],
	["7e5041","b87b4c","f4cf8f","947566","fff4dc","fffef7"]]
func paint():
	begin(12*32,SHADES.size()*5*36)
	for who in SHADES.size():
		for side in 5:
			for f in 12:
				at(f*32+15,(who*5+side)*36+34)
				person(who,side,f)
	finish("crew")
	begin(36,36)
	at(17,34)
	person(0,1,0)
	finish("can")
func person(who,d,f):
	var a=SHADES[who]
	var walking=f>=4
	var tick=(f+4)%8
	var lift=[0,1,2,1,0,1,2,1][tick] if walking else int(f==1)
	if who==9: lift=mini(lift,1)
	var lean=int(walking and d>0 and d<4)
	var flank=d==2
	var back=d>=3
	var brow= [0,3,6,3,0][d]
	var h0=a[0]
	var h=a[1]
	var hi=a[2]
	var t=a[3]
	var coat=a[4]
	var light=a[5]
	var stroke=[0,1,2,1,0,-1,-2,-1][tick] if walking else 0
	oval(0,-1,9,1,"211b4355")
	for j in [-1,1]:
		var dist=j*stroke
		var boot=j*(1 if flank else 3)+(dist if d in [1,3] else 2*dist if flank else 0)
		var z=-absi(dist) if flank else mini(0,dist*(1 if back else -1))
		l(j*2-2,-9-lift,boot-2,-4+z,INK,5)
		l(j*2-1,-8-lift,boot-1,-4+z,"454367",3)
		r(boot-2,-4+z,6,4,INK)
		r(boot-1,-4+z,4,2,"91505a")
		r(boot-1,-2+z,5,1,"ffda99")
		p(boot+2,-4+z,WHITE)
	y0-=lift
	x0+=lean
	if who in [3,4,7]:
		for j in [-1,1]:
			box(j*8-3,-22,6,13+stroke*j, h0,INK,h)
			r(j*8-2,-18,3,7,h)
	if who==6 or who==7:
		oval(-9,-19+stroke,6,6,INK)
		oval(-9,-20+stroke,5,5,h0)
		oval(-10,-21+stroke,3,3,h)
	box(-6,-16,13,11,t,INK,light)
	r(-4,-15,9,7,coat)
	r(-4,-8,9,1,light)
	if not back:
		var mid=brow/2
		# 衣服在角色小比例显示时依然要能辨认职业。
		if who in [0,7]:
			r(mid-2,-14,5,7,WHITE)
			l(mid-3,-14,mid,-9,"ee8531")
			l(mid+3,-14,mid,-9,"ee8531")
			r(mid-1,-10,3,3,"9f4a3c")
			r(mid-1,-10,3,2,"ffc54c")
			p(mid,-9,WHITE)
		elif who==2:
			l(mid-3,-13,mid,-9,t)
			l(mid+3,-13,mid,-9,t)
			r(mid,-9,1,3,t)
			r(mid-4,-9,2,2,"de6650")
		elif who==3:
			r(-5,-14,11,2,WHITE)
			oval(mid,-10,2,2,WHITE)
			r(mid-1,-9,3,1,"d7c4da")
		elif who==4:
			l(mid-3,-14,mid,-10,light)
			l(mid+3,-14,mid,-10,light)
			r(mid,-10,1,3,light)
		elif who==5:
			l(mid+3,-14,mid-2,-8,t,2)
			r(-4,-8,9,2,"ce3f4d")
		elif who==6:
			l(mid+3,-14,mid-3,-8,INK,2)
			r(mid-1,-11,2,2,"ffce68")
		else:
			r(-4,-10,9,2,light)
			p(mid,-8,t)
	else:
		l(-4,-13,4,-9,t,2)
		if who==0:
			box(0,-12,7,6,"ae5837",INK,"ffc665")
			r(3,-10,2,1,"ffde97")
	for j in [1,-1]:
		var arm=j*(1 if flank else 6)-stroke*j*(2 if flank else 1)
		var z= -11-int(absi(stroke)==2)
		if flank and j>0: continue
		l(j*4-2,-15,arm-2,z,INK,5)
		l(j*4-1,-15,arm-1,z,coat,3)
		r(arm-2,z,5,4,INK)
		r(arm-1,z,3,3,"e68c72")
		r(arm-1,z,3,2,FACE)
		r(arm-1,z-1,3,1,light)
	if who==9:
		tabby_hood(d,f)
		return
	# 三层发束，耳侧留一点反光和腮红。
	oval(0,-22,11,9,INK)
	oval(0,-23,10,8,h0)
	for j in [-1,1]:
		poly([j*10,-24,j*12,-18,j*10,-19,j*9,-13,j*7,-17],INK)
		poly([j*8,-25,j*11,-19,j*9,-20,j*9,-16,j*6,-19],h0)
	oval(-1,-25,9,6,h)
	if not back:
		var cx=mini(brow,4)
		var w=8 if d!=2 else 6
		oval(cx,-19,w,6,INK)
		oval(cx,-19,w-1,5,"ef966f")
		oval(cx+1,-19,w-2,5,FACE)
		r(cx-4,-15,9,2,FACE)
		p(cx+1,-15,"b75a51")
		for j in [-1,1]:
			if flank and j>0:continue
			var eye=(7 if flank else brow+(3 if d==1 else 4)*j)
			r(eye-2,-22,4,1,"843e48")
			if f==2 or (who==3 and not walking):
				r(eye-1,-19,3,1,INK)
			else:
				r(eye-1,-20,3,4,WHITE)
				r(eye,-20,2,4,INK)
				r(eye-1,-20,3,1,INK)
				r(eye,-17,2,1,"a74636")
				p(eye,-19,"ffffff")
			r(eye-1,-16,2,1,"ff997d")
		if d>0:
			oval(cx-w,-18,2,2,INK)
			oval(cx-w+1,-18,2,1,"ffb186")
		for j in [-6,-2,3,6]:
			var u=j+mini(3,brow)
			var depth= -20 if j in [-6,6] else -21 if j==-2 else -22
			poly([u-4,-26,u+3,-27,u,depth],INK)
			poly([u-4,-26,u+2,-27,u,depth-1],h0)
			l(u-2,-26,u,-24,h)
	else:
		for i in range(-8,9,3):l(i,-19,i-1,-16-abs(i)%3,h,2)
		if d==3:
			oval(9,-18,1,2,"ef986e")
			p(10,-17,FACE)
	oval(-2,-27,7,3,h)
	for line in [[-9,-26,3],[-6,-27,4],[-1,-28,3],[4,-28,2],[7,-26,2]]:
		r(line[0],line[1],line[2],1,hi)
	r(-7,-26,2,1,WHITE)
	if who in [0,1,5,8]:
		l(-1,-29,-4,-33,INK,2)
		l(-4,-33,-7,-32,INK,2)
		l(-1,-29,-4,-32,h)
		l(-4,-32,-6,-32,hi)
		l(0,-30,3,-32,INK)
	if who==0:
		# 青绿色包耳监听耳机，三个侧向分别调整耳罩位置。
		for j in [-1,1]:
			if j>0 and d in [1,2,3]:continue
			var ear=(10 if d in [0,4] else 8 if d in [1,3] else 3)*j
			l(ear,-20,ear+j,-25,INK,2)
			oval(ear,-18,3,4,INK)
			oval(ear,-18,2,3,"306276")
			r(ear-1,-19,3,3,"50c0b3")
			r(ear-1,-20,2,1,"c8ffe7")
			p(ear,-18,"f6ce68")
	if who==2:
		for j in [-1,1]:
			oval(8*j,-27,4,4,INK)
			oval(8*j,-27,3,3,h)
			r(8*j-1,-29,3,1,hi)
		r(-5,-30,11,5,WHITE)
		r(-1,-28,4,1,"d34445")
		r(0,-29,2,3,"d34445")
	if who==3:
		for j in [-1,1]:
			poly([j*12,-32,j*11,-23,j*4,-28],INK)
			poly([j*11,-30,j*10,-24,j*5,-27],WHITE)
		box(-5,-33,11,5,"cb3156",INK,"ff987d")
	if who==4:
		box(-10,-27,5,5,"30badd",INK,"80fbff")
		box(-9,-23,4,4,"ffb735",INK,"ffed82")
	if who==5:
		for j in [-10,-6,5,8]:
			l(j,-26,j+3,-31,INK,2)
			l(j,-26,j+3,-30,h,2)
	if who==6:
		r(-10,-16,3,2,"ffbd58")
		r(-7,-14,13,2,"ee7743")
	if who==7 and not back:
		l(brow-4,-19,brow+4,-19,"582f44")
		for e in [-4,3]:
			if flank and e>0: continue
			r(e+brow-2,-20,5,4,"514163")
			r(e+brow-1,-19,3,2,"a2d6da")
			p(e+brow,-19,INK)
	if who==8:
		box(-10,-31,21,8,"f3ae3d",INK,"ffe781")
		r(-10,-26,20,2,"d96438")
		r(-10,-24,22,2,"ffdc79")
		l(0,-31,3,-34,"22856d",2)

# 柚子的连帽衫，按正面、斜前、侧面、斜后和背面分别画出虎斑与白鼻梁。
func tabby_hood(d,f):
	var tab="945c40"
	var fur="cd925b"
	var ear="ef9984"
	var cx=[0,3,6,3,0][d]
	var side=d==2
	for j in [-1,1]:
		var x=j*(7 if side else 9)
		poly([x-5*j,-26,x+j,-33,x+3*j,-22],INK)
		poly([x-4*j,-26,x+j,-32,x+2*j,-23],tab)
		if d<3:
			poly([x-3*j,-26,x,-31,x+j,-25],ear)
	oval(0,-22,11,9,INK)
	oval(0,-22,10,8,tab)
	oval(0,-24,10,6,fur)
	for j in [-6,-2,3,7]:
		l(j-1,-29+absi(j)/3,j+1,-26+absi(j)/3,tab,2)
	for j in [-1,1]:
		l(10*j,-23,7*j,-21,"6b4541",2)
		l(9*j,-19,7*j,-18,"6b4541")
	if d>=3:
		r(-7,-16,15,2,WHITE)
		if d==3:r(7,-22,3,6,WHITE)
		return
	var mid=mini(cx,4)
	oval(mid,-19,6 if side else 8,5,"c78c71")
	oval(mid,-19,5 if side else 7,5,WHITE)
	oval(mid,-18,4 if side else 6,4,FACE)
	poly([cx-2,-23,cx,-30,cx+3,-23],WHITE)
	r(cx-2,-24,5,2,WHITE)
	r(cx-1,-23,3,2,"ad5556")
	p(cx,-23,"ffb39a")
	for j in [-1,1]:
		if side and j==1:continue
		var e=7 if side else cx+j*3
		if f==2:
			r(e-1,-18,3,1,INK)
		else:
			r(e-1,-20,3,4,INK)
			p(e,-19,"ffffff")
			p(e,-17,tab)
		r(e-1,-16,2,1,ear)
	var mouth=mini(cx,6)
	r(mouth-1,-15,2,1,"ac5544")
	r(mid-4,-13,9,2,"e47037")
	r(mid,-12,2,3,"ffc74c")
	p(mid,-12,"fff6bd")
	r(mid-2,-9,5,1,"debf97")
