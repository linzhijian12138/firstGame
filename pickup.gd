extends StaticBody2D

signal picked_up

const Inventory = preload("res://inventory.gd")
const SMALL_PARTS = preload("res://assets/backpack/pieces.png")
@export var item_id := "case"

@onready var hint: Node2D = $TalkHint
@onready var player: Node2D = get_tree().get_first_node_in_group(&"player")
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var assembled_frames := sprite.sprite_frames
@onready var spawn_point := global_position
var part_frames := SpriteFrames.new()
var phase := 0.0
var height := 52.0


func _ready() -> void:
	preload("res://ui.gd").prompt(hint)
	var index := Inventory.PARTS.find(item_id)
	phase = index * 1.3
	if item_id == "case":
		part_frames.add_frame("default", Inventory.icon(item_id))
	else:
		# 地图上的小件用 20 像素原画，背包里用带更多细节的 32 像素图。
		var icon := AtlasTexture.new()
		icon.atlas = SMALL_PARTS
		icon.region = Rect2((index - 1) * 20, 0, 20, 20)
		part_frames.add_frame("default", icon)
		height = 38.0
		$Shadow.scale = Vector2(2, 2)
		$Shine.position = Vector2(23, -77)
	set_available(false)
	if item_id == "ram":
		$TalkHint/Label.text = "翻找"


func set_available(available: bool) -> void:
	global_position = spawn_point
	visible = available
	# 小配件只用交互层，玩家能走过去。大机箱仍然有实体碰撞。
	collision_layer = 0
	if available:
		collision_layer = 5 if item_id == "case" else 4
	sprite.sprite_frames = part_frames
	sprite.animation = &"default"
	sprite.position.y = -height
	$Shadow.show()
	if item_id == "ram":
		$Shadow.hide()
		sprite.hide()
	$Shine.show()
	show_prompt(false)


func display_at(point: Vector2, assembled: bool) -> void:
	global_position = point
	collision_layer = 1
	sprite.position.y = -44
	if assembled:
		sprite.sprite_frames = assembled_frames
		sprite.play("idle")
	$Shadow.visible = not assembled
	$Shine.hide()
	show()


func _process(delta: float) -> void:
	if not visible or not get_collision_layer_value(3):
		return
	phase += delta * 3.0
	sprite.position.y = -height + roundf(4.0 * sin(phase))
	$Shine.scale = Vector2.ONE * (2.4 + 0.9 * sin(phase * 1.6))
	$Shine.visible = not hint.visible
	if item_id == "ram":
		# 内存藏在红果丛里，走到面前才闪光。
		$Shine.visible = player.global_position.distance_to(global_position) < 114
	if hint.visible and is_instance_valid(player):
		var relative := player.global_position - global_position
		var top := -140.0 if item_id == "case" else -112.0
		hint.position.y = minf(top, relative.y - 128) if absf(relative.x) < 110 else top


func show_prompt(nearby: bool) -> void:
	hint.visible = nearby


func pick_up() -> void:
	# 先离开交互层，再通知任务，防止长按或连按时重复拾取。
	if not get_collision_layer_value(3):
		return
	collision_layer = 0
	show_prompt(false)
	hide()
	picked_up.emit()
