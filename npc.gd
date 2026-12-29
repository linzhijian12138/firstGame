extends StaticBody2D

## 只有读完最后一页再确认时才发出，按 Esc 离开不会触发。
signal dialogue_completed

## 显示在对话框上方的称呼。
@export var speaker_name := "巡林员 · 小栗"
@export var portrait: Texture2D
@export var last_action := "结束"
## 每一项是一页对话，按 E 依次阅读。
@export_multiline var lines: Array[String] = [
	"咦，一棵会走路的小树苗！\n啊，原来是你的帽子呀。我叫小栗，在这儿巡林。",
	"顺着路牌往东走，池塘里有两条锦鲤。\n一条叫泡泡。你猜另一条叫什么？",
	"也叫泡泡！这样我喊一声，两条都会游过来。\n走累了就去西边的松林吧，橙色帐篷旁有篝火。",
]

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sprite_offset_x := sprite.position.x
@onready var player: Node2D = get_tree().get_first_node_in_group(&"player")
@onready var hint: Node2D = $TalkHint


func show_prompt(nearby: bool, talking: bool = false) -> void:
	$Bubble.visible = not nearby and not talking
	hint.visible = nearby and not talking
	sprite.play("talk" if talking else "idle")


func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	var relative := player.global_position - global_position
	# 从背后靠近时，把按键提示抬到玩家头顶上方。
	var under_bubble := absf(relative.x) < 80 and relative.y > -210 and relative.y < -98
	$Bubble.self_modulate.a = 0.0 if under_bubble else 1.0
	if not hint.visible:
		return
	hint.position.y = minf(-146, relative.y - 128) if absf(relative.x) < 110 else -146.0
	if absf(relative.x) > 8.0:
		sprite.flip_h = relative.x > 0
		# 不同角色的脚底中心不同，翻转时让双脚留在原地。
		sprite.position.x = -sprite_offset_x if sprite.flip_h else sprite_offset_x
