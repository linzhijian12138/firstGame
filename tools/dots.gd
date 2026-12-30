extends RefCounted
# 按原生像素绘制贴图，运行时只需要加载一次成品。
var im:Image
var x0:int
var y0:int
var seedling:=RandomNumberGenerator.new()
var palette:={}
func begin(w:int,h:int):
	im=Image.create(w,h,false,Image.FORMAT_RGBA8)
	x0=0
	y0=0
	seedling.seed=787
func finish(id:String):
	var status=im.save_png("res://assets/town/"+id+".png")
	assert(status==OK)
func pick(a):return a[seedling.randi_range(0,a.size()-1)]
func rng(a,b):return seedling.randi_range(a,b)
func at(x,y):
	x0=roundi(x)
	y0=roundi(y)
func col(c):
	if c is Color: return c
	if not palette.has(c):palette[c]=Color(c)
	return palette[c]
func r(x,y,w,h,c):
	if w>0 and h>0:im.fill_rect(Rect2i(roundi(x)+x0,roundi(y)+y0,roundi(w),roundi(h)),col(c))
func p(x,y,c):
	r(x,y,1,1,c)
func oval(x,y,rx,ry,c):
	for j in range(-ry,ry+1):
		var a=floori((rx+.35)*sqrt(maxf(0,1-pow(float(j)/(ry+.38),2))))
		r(x-a,y+j,2*a+1,1,c)
func l(x,y,x2,y2,c,w=1):
	var n=maxi(absi(x-x2),absi(y-y2))
	for i in n+1:
		r(lerpf(x,x2,float(i)/maxi(1,n)),lerpf(y,y2,float(i)/maxi(1,n)),w,w,c)
func poly(a,c):
	var low=9999
	var high=-9999
	for i in range(1,a.size(),2):
		low=mini(low,a[i])
		high=maxi(high,a[i])
	for j in range(low,high+1):
		var xs=[]
		for i in range(0,a.size(),2):
			var y=a[i+1]
			var v=a[i-1]
			if j<mini(v,y) or j>=maxi(v,y):continue
			xs.append(roundi(lerpf(a[i],a[i-2],(j-y+.5)/float(v-y))))
		xs.sort()
		for i in range(1,xs.size(),2):r(xs[i-1],j,xs[i]-xs[i-1]+1,1,c)
func box(x,y,w,h,c,shade,rim):
	r(x+1,y,w-2,h,shade)
	r(x,y+1,w,h-2,shade)
	r(x+1,y+1,w-2,h-3,c)
	r(x+2,y+1,w-4,1,rim)
