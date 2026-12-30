extends "res://tools/dots.gd"

const LINE="342541"
const CREAM="ffedaf"
const PINE=["244854","286257","39845c","64ad55","aed455","e6eb86"]
const MAPLE=["692f4c","a84153","d56644","ed9441","ffbf47","ffee9a"]
const SAKURA=["774361","b45176","db7990","f999a3","ffc1ac","ffe1c0"]
func lozenge(x,y,w,h,c):
	poly([x-w,y,x,y-h,x+w,y,x,y+h],c)
func block(x,y,a,b,h,top,left,right):
	poly([x-a,y-a/2,x,y,x,y-h,x-a,y-a/2-h],left)
	poly([x,y,x+b,y-b/2,x+b,y-b/2-h,x,y-h],right)
	poly([x-a,y-a/2-h,x-a+b,y-a/2-b/2-h,x+b,y-b/2-h,x,y-h],top)
	l(x-a,y-a/2-h,x,y-h,CREAM)
	l(x+b,y-b/2-h,x,y-h,CREAM)
func tuft(x,y,w,h,colors):
	oval(x,y,w,h,colors[0])
	for i in 12:
		var u=rng(-w+2,w-2)
		var v=rng(-h+2,h-1)
		var k=clampi(roundi((h-v)*1.8/h)+rng(-1,1),1,4)
		var u2=roundi(u*(1-.42*absf(float(v)/h)))
		oval(x+u2,y+v,rng(3,5),rng(2,4),colors[k-1])
		oval(x+u2+1,y+v-1,3,2,colors[k])
		r(x+u2+1,y+v-3,2,1,colors[k+1])
	for i in 15:
		var a=rng(-w,w)
		var b=rng(-h,h)
		if a*a+b*b<w*h: r(x+a,y+b,2,1,colors[clampi(2-b/3+rng(-1,2),0,5)])
func tree(x,y,kind):
	var colors=[PINE,SAKURA,MAPLE][kind]
	oval(x,y-1,16,4,"345447")
	r(x-4,y-26,9,26,"493441")
	l(x+3,y-17,x+8,y-22,"543746",3)
	l(x-3,y-2,x-8,y+1,"492c37",2)
	r(x,y-19,3,18,"a85937")
	r(x+1,y-7,1,5,"ef9555")
	for a in [[-8,-19],[7,-19],[-14,-24],[13,-25],[1,-26],[-8,-32],[9,-34],[0,-39]]:
		tuft(x+a[0],y+a[1],7,6,colors)
func meadow():
	begin(864,486)
	var stops=[[13,230],[106,230],[206,230],[292,276],[432,276],[531,216],[634,267],[705,267],[842,335]]
	for y in 486:
		var rim=roundi(16+6*sin(y*.042))
		for x in 864:
			var field=sin(x*.02+y*.02)+sin(x*.034-y*.06)+.4*cos(x*.11+y*.15)+.2*sin(x*.21)
			var index=clampi(roundi(2+field*.85+seedling.randf_range(-.23,.23)),0,4)
			p(x,y,["6ca761","86b95d","9cc460","abd069","c6d874"][index])
			if x<rim or x>=864-rim or y<12 or y>475:p(x,y,"498b7f")
	for k in 15900:
		var x=rng(14,848)
		var y=rng(8,480)
		var c=pick(["79b058","8cbc55","b3d765","cbdc7a","eee590"])
		r(x,y,rng(1,4),1,c)
		if k%4==0:
			p(x+1,y-1,c)
			r(x-1,y+1,4,1,"7eb558")
		if k%11==0:
			l(x,y+2,x+2,y+1,"508b54")
			r(x,y,2,1,pick(["fff9ac","ffc289","f19371","ffda49","fff7d2"]))
	# 浅砂石步道，深浅路沿分层，路砖全部沿着斜轴铺。
	var roads=[stops,[[172,130],[304,195],[380,195],[438,225],[463,225],[547,173],[610,173],[706,125]],[[303,36],[303,136],[354,163],[354,247],[271,288],[269,337],[151,396],[35,396]],[[431,277],[431,361],[506,399],[658,399],[749,444]],[[605,262],[605,331],[544,362],[431,362]],[[392,243],[506,186],[545,165]],[[304,195],[224,235]],[[422,362],[382,382]]]
	for b in range(4):
		for path in roads:
			for n in range(1,path.size()):
				var a=path[n-1]
				var z=path[n]
				var count=maxi(abs(a[0]-z[0]),abs(a[1]-z[1]))
				for i in range(0,count+1):
					var x=roundi(lerpf(a[0],z[0],i/float(count)))
					var y=roundi(lerpf(a[1],z[1],i/float(count)))
					var k=[22,20,19,17][b]
					var color=["719f56","ad8556","ffe393","e6b96c"][b]
					oval(x,y,k,k/2,color)
	for y in range(486):
		for x in range(864):
			if im.get_pixel(x,y)!=col("e6b96c"):continue
			var a=x+2*y
			var b=x-2*y+1024
			var joint=b%10
			var u=posmod(a+int(b/10)*10,20)
			if joint<=1 or u==0:p(x,y,"dca566")
			elif joint<=3:p(x,y,"f6ce82")
			elif rng(0,10)==0:p(x,y,pick(["ffd98a","dbad65"]))
	# 公司广场、白色斑马线与清运区。
	for i in range(0,89,8):
		for j in range(0,57,8):lozenge(551+i-j,88+(i+j)/2,8,4,pick(["bfb198","c4b79c","d3c7ad"]))
	for j in 6:l(479+j*5,203-j*3,491+j*5,209-j*3,"ffedc4",3)
	for x in range(0,865,12):
		var y=22+int(5*sin(x*.1))
		tuft(x,y,11,7,PINE)
		tuft(x,483+rng(-4,5),12,7,PINE)
	for y in range(0,486,10):
		tuft(7,y,10,7,PINE)
		tuft(857,y,10,7,PINE)
	finish("riverside")
func factory():
	begin(120,132)
	at(60,101)
	oval(-3,1,59,25,"24453f66")
	block(-2,25,54,58,5,"988878","596070","3c405d")
	block(0,20,48,51,65,"f6b970","c47348","8a4243")
	for floor_id in [0,1]:
		for j in [1,-1]:
			for i in range(1,47):
				var x=i*j
				var y=15-i/2-floor_id*31
				if i%15 in [0,1]:r(x,y-22,1,25,"854343")
				if floor_id==0 and j<0 and i>=15 and i<30:
					r(x,y-19,1,24,"243450" if i%7<2 else "2e6671")
					r(x,y-20,1,2,"fed98a")
					continue
				if i%15>=3:
					r(x,y-19,1,22,"633747")
					r(x,y-18,1,17,"29455c" if i%15>4 else "516480")
					r(x,y-8,1,7,"5ca4ac" if i%15>4 else "89d4ce")
					r(x,y-6,1,1,"9fdbc6")
					if i%15 in [10,11]: r(x,y-19,1,20,"533849")
			l(0,20-floor_id*31,48*j,-4-floor_id*31,"ffd590",2)
	block(0,-40,52,55,6,"fdcf84","823944","482946")
	block(0,-46,54,56,3,"716884","d37950","a6443c")
	block(0,-50,46,48,1,"4e5972","454360","313655")
	for i in [0,1]:
		block(9+15*i,-70+8*i,12,9,8,"ffe1a0","928697","5d637c")
		oval(7+15*i,-83+8*i,4,2,"4a4a65")
	for j in [0,1,2]:
		block(-23,27+j*2,18+j*2,9,3,"fcd594","c68854","8c5043")
	for i in range(11,35):
		r(-i-3,-4-i/2,1,6,"653749")
		r(-i-2,-9-i/2,1,7,"e66044" if (i/4)%2==0 else "ffe6b4")
	# 屋顶的场记板
	box(-38,-95,37,23,"24425b",LINE,"a8e7df")
	for j in range(4):
		l(-33+j*8,-93,-37+j*8,-89,CREAM,3)
	poly([-23,-86,-23,-76,-13,-81],"ffbd65")
	for a in [-34,-5]: r(a,-73,2,7,LINE)
	for i in [-44,34]:
		block(i,14,10,9,7,"583746","b45342","823847")
		tuft(i,0,8,5,PINE)
	finish("studio")
func paint():
	meadow()
	factory()
	begin(192,192)
	for i in 4:
		if i<2: tree(24+48*i,52,0)
		else:
			for j in [-6,5,0]:tuft(24+48*i+j,47-abs(j)/3,7,5,PINE)
			if i==3:
				for k in range(10):
					var x=rng(156,177)
					var y=rng(41,48)
					r(x,y,2,2,"c53943")
					p(x,y,CREAM)
	for i in 2:
		var sign=1 if i==0 else -1
		var ox=i*48+24
		for y in [-8,-3]: l(ox-16,108+y-sign*8,ox+16,108+y+sign*8,"693940",4)
		for j in range(-16,17,8):
			box(ox+j,95+j*sign/2,5,16,"bf673b","64333a","ffd681")
		var x=120+48*i
		r(x-2,100,5,18,"753947")
		box(x-13,93,27,14,"cc6f35","723535","ffd88a")
		l(x-sign*7,100,x+sign*6,100,CREAM,2)
		l(x+sign*7,100,x+sign*4,97,CREAM)
		l(x+sign*7,101,x+sign*4,104,CREAM)
	for i in 4:
		var x=24+48*i
		if i==1:
			block(x,184,11,10,9,"f8c371","9f5945","844443")
			oval(x,169,8,4,"844443")
			oval(x,169,6,3,"ffcf78")
		elif i==3:
			oval(x,179,11,4,"546174")
			oval(x,177,8,4,"918e85")
			r(x,174,6,2,CREAM)
		else:
			for j in range(6):
				var u=rng(-10,10)
				var v=rng(176,181)
				r(x+u,v,2,4,"fff6b3" if i==0 else "398158")
				oval(x+u,v-1,2,1,"d74a39" if i==0 else "ffda63")
				p(x+u,v-2,"fff0cb")
	finish("park")
	begin(144,64)
	for i in 3:tree(i*48+24,52,i)
	finish("blossom")
