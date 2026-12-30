extends StaticBody2D

## 只有读完最后一页再确认时才发出，按 Esc 离开不会触发。
signal dialogue_completed
signal meeting

var pose := ""
var walk_time := 0.0
var motion := 0.0
var walking := false
var meal: Texture2D

## 显示在对话框上方的称呼。
@export var speaker_name := "巡林员 · 小栗"
@export var portrait: Texture2D
@export var last_action := "结束"
## 每一项是一页对话，按 E 依次阅读。
@export_multiline var lines: Array[String] = [
	"又去上班啊？我今天巡林。",
	"顺着路牌往东走，池塘里有两条锦鲤。\n一条叫泡泡。你猜另一条叫什么？",
	"也叫泡泡！这样我喊一声，两条都会游过来。\n走累了就去西边的松林吧，橙色帐篷旁有篝火。",
]

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sprite_offset_x := sprite.position.x
@onready var player: Node2D = get_tree().get_first_node_in_group(&"player")
@onready var hint: Node2D = $TalkHint


func _ready() -> void:
	var person:=1 if name=="Roommate" else 8
	preload("res://story/people.gd").set_npc(sprite,person)
	portrait=preload("res://story/people.gd").face(person)
	sprite.position=Vector2(0,-64)
	sprite_offset_x=0
	preload("res://ui.gd").prompt(hint)
	preload("res://ui.gd").prompt($Bubble)

func show_prompt(nearby: bool, talking: bool = false) -> void:
	$Bubble.visible = not nearby and not talking
	hint.visible = nearby and not talking
	sprite.play("talk" if talking else "idle")


func _process(_delta: float) -> void:
	motion += _delta
	if pose != "":
		sprite.position.y = rest_y + roundf(sin(motion * 3) * 1.8)
		if int(motion*5) != int((motion-_delta)*5):
			queue_redraw()
	if not is_instance_valid(player):
		return
	var relative := player.global_position - global_position
	# 从背后靠近时，把按键提示抬到玩家头顶上方。
	var under_bubble := absf(relative.x) < 80 and relative.y > -210 and relative.y < -98
	$Bubble.self_modulate.a = 0.0 if under_bubble else 1.0
	if hint.visible and get_viewport().get_camera_2d():
		var zoom := get_viewport().get_camera_2d().zoom.x
		hint.scale = Vector2.ONE * maxf(1.0,0.77/zoom)
	if pose != "" and hint.visible:
		hint.position.y = sprite.position.y - 90
		return
	if not hint.visible:
		return
	hint.position.y = minf(-146, relative.y - 128) if absf(relative.x) < 110 else -146.0
	if absf(relative.x) > 14.0 and not walking and pose == "":
		sprite.flip_h = relative.x < 0
		# 不同角色的脚底中心不同，翻转时让双脚留在原地。
		sprite.position.x = -sprite_offset_x if sprite.flip_h else sprite_offset_x

var rest_y := 0.0
var turn_time := 0.0

func stride(target: Vector2, delta: float) -> void:
	walking = true
	sprite.play("walk")
	var offset := target - position
	# 小幅横向绕障不立即翻身，持续换向时再转头。
	if absf(offset.x) > 0.5 and (offset.x < 0) != sprite.flip_h:
		turn_time += delta
		if turn_time > 0.09:
			sprite.flip_h = offset.x < 0
			sprite.position.x = -sprite_offset_x if sprite.flip_h else sprite_offset_x
			turn_time = 0
	elif absf(offset.x) > 0.5:
		turn_time = 0
	position = position.move_toward(target,delta*117.0)
	walk_time += delta
	sprite.position.y = -64 - absf(roundf(6*sin(walk_time*13)))
	sprite.rotation = 0.035 * sin(walk_time*13)

func stop_pose() -> void:
	pose = ""
	walking = false
	sprite.play("idle")
	sprite.position = Vector2(-sprite_offset_x if sprite.flip_h else sprite_offset_x,-64)
	sprite.rotation = 0
	sprite.scale = Vector2(4,4)
	sprite.z_index = 0
	$Bubble.position = Vector2(0,-146)
	hint.position = Vector2(0,-146)
	queue_redraw()

func rest(action: String, at: Vector2) -> void:
	if pose == action:
		return
	stop_pose()
	pose = action
	var indoor := action not in ["营地","帐篷"]
	sprite.z_index = 3 if indoor else 0
	sprite.position = at-global_position + Vector2(0,-69 if indoor else -64)
	if action in ["睡觉","帐篷"]:
		sprite.rotation = -1.107 if indoor else -1.4
		sprite.position += Vector2(-23,-13) if indoor else Vector2(0,24)
	else:
		sprite.scale.y = 3.65
	rest_y = sprite.position.y
	$Bubble.position = sprite.position - Vector2(0,95)
	hint.position.x = sprite.position.x
	meal = preload("res://kitchen_art.gd").icon("apple" if action == "营地" else "fried")
	queue_redraw()

func _draw() -> void:
	if pose in ["睡觉","帐篷"]:
		draw_string(preload("res://ui.gd").FONT.default_font,sprite.position+Vector2(-54,-53+roundf(sin(motion)*8)),"z Z",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color.WHITE)
	if pose in ["营地","吃饭"]:
		draw_texture_rect(meal,Rect2(sprite.position+Vector2(-42,16+roundf(sin(motion*4)*8)),Vector2(42,42)),false)
