extends "res://use_point.gd"

const UI = preload("res://ui.gd")
const SHEET := preload("res://assets/lvti/lvti.png")
const TILE := Vector2(36,32)
const WALK := [Vector2(-34,17),Vector2(24,-12)]
@onready var hero := get_node("../Player") as Node2D
@onready var quest := get_node("../CaseQuest")
@onready var home := position
var sprite := AnimatedSprite2D.new()
var badge := Node2D.new()
var idle := 0.0
var stop := 3.0
var destination := 0
var direction := 1
var stride := 0.0

static func art(facing: int, step: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = SHEET
	tex.region = Rect2(Vector2(step,facing)*TILE,TILE)
	return tex

func _ready() -> void:
	super()
	var frames := SpriteFrames.new()
	for i in 8:
		for j in 12:
			frames.add_frame("default",art(i,j))
	sprite.sprite_frames = frames
	sprite.scale = Vector2(4,4)
	sprite.position = Vector2(0,-56)
	sprite.add_to_group(&"occluding_sprites")
	add_child(sprite)
	add_child(badge)
	badge.scale = Vector2(4,4)
	badge.draw.connect(_draw_badge)
	UI.prompt(badge)
	set_process(true)

func show_prompt(nearby: bool) -> void:
	super(nearby)
	set_process(true)

func _draw() -> void:
	draw_rect(Rect2(-35,-6,70,12),Color("24172d55"))
	draw_rect(Rect2(-24,6,48,4),Color("24172d55"))

func _draw_badge() -> void:
	badge.draw_rect(Rect2(-8,-6,16,11),Color(UI.INK))
	badge.draw_rect(Rect2(-9,-5,18,9),Color(UI.INK))
	badge.draw_rect(Rect2(-7,-5,14,9),Color(UI.PAPER))
	badge.draw_rect(Rect2(-8,-4,16,7),Color(UI.PAPER))
	badge.draw_rect(Rect2(-6,-4,12,7),Color("d83a53"))
	for i in 3:
		badge.draw_rect(Rect2(i-1,-3+i,1,5-2*i),Color(UI.PAPER))
		badge.draw_rect(Rect2(-2+i,5+i,5-2*i,1),Color(UI.INK))

func _process(delta: float) -> void:
	super(delta)
	idle += delta
	var toward := hero.global_position-global_position
	var nearby := toward.length_squared() < 190.0*190.0
	var step := 2 if fposmod(idle,3.2)<0.23 else (1 if fposmod(idle,2.3)>1.65 else 0)
	# 他只在路牌旁的空地踱步。玩家靠近时立刻停步，等人走远再往下走。
	if nearby:
		if toward.length_squared()>64:
			direction = posmod(roundi(atan2(toward.x,toward.y)/(PI/4)),8)
		if $Hint.visible:
			step = 3
			$Hint.position.y = minf(hint_offset.y,toward.y-126)
	elif stop>0:
		stop -= delta
		direction = 1 if destination==0 else 0
	else:
		var next: Vector2 = home+WALK[destination]
		var motion := next-position
		direction = 7 if motion.x<0 else 3
		position = position.move_toward(next,41*delta)
		stride += 8*delta
		step = 4+int(stride)%8
		if position.is_equal_approx(next):
			stop = 4.5
			destination = 1-destination
	sprite.frame = direction*12+step
	badge.position.y = -153 + roundf(5*sin(idle*3.5))
	badge.visible = not $Hint.visible and quest.stage==quest.Stage.SEARCH and not quest.video_liked()
