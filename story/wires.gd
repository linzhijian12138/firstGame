extends Node2D
var lines=[]
var active:int
var colors=[]
func layout(data,selected,palette):
	lines=data
	active=selected
	colors=palette
func _draw():
	for i in 8:
		var y=147+i*46
		var t=lines[i]
		var y2=(136+38*t) if t>=0 else y
		var end=816 if t>=0 else 293
		var k=320+i*57
		var pts=PackedVector2Array([Vector2(234,y),Vector2(end,y)]) if t<0 else PackedVector2Array([Vector2(234,y),Vector2(k-19,y),Vector2(k,y+sign(y2-y)*13),Vector2(k,y2-sign(y2-y)*13),Vector2(k+19,y2),Vector2(end,y2)])
		draw_polyline(pts,Color("08182d"),12)
		draw_polyline(pts,Color(colors[i]),7 if i==active else 4)
		draw_rect(Rect2(end-17,y2-9,16,18),Color("0a192e"))
		for j in 3:draw_rect(Rect2(end-13,y2-6+j*5,12,3),Color(colors[i]))
