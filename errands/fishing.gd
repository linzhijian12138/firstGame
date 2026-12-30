extends "res://story/people.gd"

# 大老吴、钓凳和收音机共用东岸的交互点。以角色脚下为原点，每格一个像素。
const INK := "28213b"
var powered := false

func block(x:int,y:int,w:int,h:int,c:String):
	draw_rect(Rect2(x,y,w,h),Color(c))

func thread(a:Vector2,b:Vector2,c:String,width:=1):
	# 整格采样，细鱼线在远景也能留下连续像素。
	var n:=ceili(maxf(absf(a.x-b.x),absf(a.y-b.y)))
	for i in n+1:
		draw_rect(Rect2(a.lerp(b,float(i)/maxi(1,n)).round(),Vector2.ONE*width),Color(c))

func _draw():
	var wave:=roundi(sin(step*1.25))
	var lift:=roundi(sin(step*0.55))
	var bob:=Vector2(-54,10+wave)
	var tip:=Vector2(-41,-23+lift)
	# 鱼漂、波纹和垂到水面的鱼线。
	for side in [-1,1]:
		block(-56+side*(6+wave),11,4,1,"a0f8df")
		block(-55+side*3,12,3,1,"fffbc1")
	thread(tip,bob, "fff5cee0")
	block(-55,6+wave,3,5,INK)
	block(-54,5+wave,1,2,"ffda65")
	block(-55,7+wave,3,2,"f34f3e")
	block(-55,9+wave,3,1,"fff9dd")

	# 凳子下面的电源在交付后消失。
	block(-13,-1,25,2,"361b4390")
	block(-8,-8,18,3,INK)
	block(-7,-7,16,1,"e18a46")
	for i in [-6,7]:block(i,-5,2,5,INK)
	if not powered:
		block(-2,-5,9,5,INK)
		block(-1,-4,7,3,"49506b")
		block(0,-4,2,2,INK)
		block(4,-4,1,1,"ff684a")
	for x in [-10,-5]:
		block(x-1,-7,5,7,INK)
		block(x,-6,3,4,"595675")
		block(x-3,-3,6,3,INK)
		block(x-2,-2,4,1,"eeb268")
	var f:=2 if blink else int(sin(step*1.9)>0.8)
	draw_set_transform(Vector2(0,2),0,Vector2(-1,1))
	draw_texture_rect_region(SHEET,Rect2(-16,-34,32,27),Rect2(f*32,who*180+36,32,27))
	draw_set_transform(Vector2.ZERO)
	thread(Vector2(-4,-8),Vector2(-24,-18+lift),INK,2)
	thread(Vector2(-25,-18+lift),tip,INK)
	thread(Vector2(-8,-10),Vector2(-23,-18+lift),"eb9947")
	block(-15,-14,2,2,"fff1ae")
	block(-10,-12,7,4,INK)
	block(-9,-11,3,2,"ffce95")
	block(-6,-11,3,2,"f6ebe1")
	radio()

func radio():
	block(14,-1,19,2,"361b4390")
	thread(Vector2(27,-9),Vector2(32,-19),INK)
	block(32,-20,2,2,"fff4c8")
	block(18,-14,10,4,INK)
	block(19,-13,8,3,"9ebc92")
	block(14,-11,18,11,INK)
	block(15,-10,16,9,"af5130")
	block(15,-10,16,7,"f9a543")
	block(16,-9,7,7,INK)
	for j in 3:
		block(17,-8+j*2,5,1,"806066")
	block(24,-9,6,3,INK)
	block(25,-8,4,1,"96f7ac" if powered else "7b807d")
	block(26,-8,1,1,"fff4b8")
	for x in [24,28]:
		block(x,-5,2,2,INK)
		block(x,-5,1,1,"ffe4bb")
	if powered:
		var y:=-15-int(fmod(step*2,7))
		block(34,y,3,2,INK)
		block(36,y-4,1,5,INK)
		block(37,y-4,2,2,INK)
		block(34,y,2,1,"ffed7e")
