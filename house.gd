extends Node2D

signal progress_changed

const Player = preload("res://player.gd")
const Quest = preload("res://case_quest.gd")
const Room = preload("res://room.gd")
const INTERIOR = preload("res://room.tscn")
# 房间放在村子碰撞范围之外。只有进屋时才实例化，玩家和背包始终是同一份。
const HOME_NAME := preload("res://floor_plan.gd").HOME_NAME
const ROOM_ORIGIN := Vector2(4096, 0)
const LAYOUT := 3

@export var player: Player
@export var quest: Quest
@onready var doorstep: Marker2D = $Doorstep
@onready var foundation: CollisionPolygon2D = $Building/Base
var room: Room
var computer_on := false
var switches := {}


func _ready() -> void:
	$Door.activated.connect(Travel.through_door)
	var sign=preload("res://ui.gd").label($Door,Rect2(-106,-273,212,36),HOME_NAME,21,"fff2c5",true)
	sign.add_theme_color_override("font_outline_color",Color("281e37"))
	sign.add_theme_constant_override("outline_size",8)
	sign.z_index=3
	preload("res://ui.gd").prompt(sign)
	Travel.location_changed.connect(_on_location_changed)


func _on_location_changed() -> void:
	set_room(Travel.indoors)
	if room:
		player.stand_at(room.entry.global_position, "up_right", false)
	else:
		player.stand_at(doorstep.global_position, "down_right", true)
	progress_changed.emit()


## 读档、重置也经过这里，避免多生成一套房间或相机。
func set_room(inside: bool) -> void:
	Travel.indoors = inside
	player.get_node("TalkRange").clear_target()
	if inside:
		if not room:
			room = INTERIOR.instantiate()
			room.player = player
			room.life = get_node("../Life")
			room.switches = switches
			room.position = to_local(ROOM_ORIGIN)
			add_child(room)
			room.power_pressed.connect(_on_power_pressed)
			room.switch_changed.connect(progress_changed.emit)
		room.update_desk(quest.stage == Quest.Stage.DONE, computer_on)
		quest.indoor_exit = room.exit
	else:
		quest.indoor_exit = null
		if room:
			player.get_node("Camera2D").make_current()
			remove_child(room)
			room.queue_free()
			room = null


func _on_power_pressed() -> void:
	if not room or quest.stage != Quest.Stage.DONE:
		return
	computer_on = not computer_on
	room.update_desk(true, computer_on)
	progress_changed.emit()


func safe_position(point: Vector2) -> Vector2:
	if room:
		if not room.can_stand_at(point):
			return room.entry.global_position
	elif Geometry2D.is_point_in_polygon(foundation.to_local(point), foundation.polygon):
		# 旧存档可能刚好站在新房子的地基上。
		return doorstep.global_position
	return point
