extends Node2D

const SHEET = preload("res://assets/town/crew.png")
const YUZU := 9
const AVATAR := preload("res://assets/town/yuzu.png")
const NAMES := ["罐头","阿橘","干医生","驴踢","龙师傅","大老吴","玛茜","小乔","小栗","柚子"]
var who := 0
var direction := Vector2.DOWN
var walking := false
var blink := false
var mirror := false
var step := 0.0

static func frame(person:int, facing:int, tick:int) -> AtlasTexture:
	var cut:=AtlasTexture.new()
	cut.atlas=SHEET
	cut.region=Rect2((tick%12)*32,(person*5+mini(facing,8-facing))*36,32,36)
	return cut

static func face(person:int) -> AtlasTexture:
	if person==YUZU:
		# 原图是相片查看器截图。只显示正方形头像，不显示上面的工具栏。
		var photo:=AtlasTexture.new()
		photo.atlas=AVATAR
		var width:=minf(AVATAR.get_width(),AVATAR.get_height()-42)
		photo.region=Rect2((AVATAR.get_width()-width)/2,AVATAR.get_height()-width,width,width)
		photo.filter_clip=true
		return photo
	var cut:=frame(person,1,0)
	cut.region=Rect2(2,person*180+36,28,28)
	return cut

static func set_npc(actor:AnimatedSprite2D,who_id:int):
	var poses:=SpriteFrames.new()
	for action in ["idle","talk","walk"]:
		poses.add_animation(action)
		poses.set_animation_speed(action,11 if action=="walk" else 5)
		for f in ([4,5,6,7,8,9,10,11] if action=="walk" else [0,1,0,2,0]):
			poses.add_frame(action,frame(who_id,1,f),5.0 if f==0 else 1.0)
	actor.sprite_frames=poses
	actor.scale=Vector2(4,4)
	actor.play("idle")
func _draw():
	var dir:=posmod(roundi(atan2(direction.x,direction.y)/(PI/4)),8)
	var f:=4+int(step)%8 if walking else (2 if blink else int(sin(step*1.9)>0.8))
	draw_set_transform(Vector2.ZERO,0,Vector2(-1 if (dir>4)!=mirror else 1,1))
	draw_texture_rect_region(SHEET,Rect2(-16,-34,32,36),Rect2(f*32,(who*5+mini(dir,8-dir))*36,32,36))
