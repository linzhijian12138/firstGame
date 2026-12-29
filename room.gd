extends Node2D

signal power_pressed
signal switch_changed

const UsePoint = preload("res://use_point.gd")
const Plan = preload("res://floor_plan.gd")
const Player = preload("res://player.gd")

var player: Player
var switches: Dictionary
var powered := false
var elapsed := 0.0
var detail_view := false

@onready var computer: Sprite2D = $Furnishings/Computer/Art
@onready var power_switch: UsePoint = $Switch
@onready var floor_shape: CollisionPolygon2D = $Walls/Floor
@onready var exit: UsePoint = $Exit
@onready var entry: Marker2D = $Entry
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	$Exit.activated.connect(Travel.through_door)
	$SideExit.activated.connect(Travel.through_door)
	exit.room_test = _in_room.bind("门厅")
	$SideExit.room_test = _in_room.bind("厨房")
	power_switch.activated.connect(power_pressed.emit)
	power_switch.room_test = _in_room.bind("卧室 A")
	_setup_switch($Television, $Furnishings/TV/Art, "客厅", "打开", "关闭")
	_setup_switch($Stove, $Furnishings/Kitchen/Art, "厨房", "开火", "关火")
	for id in ["A", "B", "C", "D"]:
		_setup_switch(get_node("Light" + id), get_node("Furnishings/Lamp" + id + "/Art"),
				"卧室 " + id, "开灯", "关灯")
	for body: StaticBody2D in $Furnishings.get_children():
		body.add_to_group(&"home_objects")
	camera.make_current()
	# 读档和进门会在房间创建后设置小人的位置。
	_update_view.call_deferred()


func _setup_switch(point: UsePoint, art: Sprite2D, room: String, turn_on: String, turn_off: String) -> void:
	var id := str(point.name)
	# 电视和床头灯跟着存档走。离开房间时灶台自动熄火。
	if point != $Stove and switches.has(id):
		art.frame = int(switches[id])
	point.room_test = _in_room.bind(room)
	point.action = turn_on if art.frame == 0 else turn_off
	point.activated.connect(func():
		art.frame = 1 - art.frame
		point.action = turn_on if art.frame == 0 else turn_off
		if point != $Stove:
			switches[id] = art.frame == 1
			switch_changed.emit()
	)


func _in_room(point: Vector2, room: String) -> bool:
	return Plan.room_at(Plan.to_plan(to_local(point))) == room


func _physics_process(_delta: float) -> void:
	_update_view()


func _unhandled_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or not event.pressed:
		return
	if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	if not Input.is_action_pressed("floor_map"):
		detail_view = event.button_index == MOUSE_BUTTON_WHEEL_UP
		_update_view()
	get_viewport().set_input_as_handled()


func _update_view() -> void:
	if not is_instance_valid(player) or not is_inside_tree():
		return
	var feet := to_local(player.global_position)
	# 两档分别把每个家具像素放大 2 倍和 3 倍。靠近边缘时不露出底图之外的区域。
	var zoom := 1.0 if detail_view else 2.0 / 3.0
	if not is_equal_approx(camera.zoom.x, zoom):
		camera.zoom = Vector2.ONE * zoom
	var margin := get_viewport_rect().size * 0.5 / zoom
	var extent: Vector2 = $Interior.texture.get_size() * $Interior.scale
	camera.position = (feet + Vector2(0, -72)).clamp(margin, extent - margin).round()
	camera.force_update_scroll()
	$Navigation/Plan.update_player(Plan.to_plan(feet))


func can_stand_at(point: Vector2) -> bool:
	if not point.is_finite() or not Geometry2D.is_point_in_polygon(floor_shape.to_local(point), floor_shape.polygon):
		return false
	for body: StaticBody2D in $Furnishings.get_children():
		var base: CollisionPolygon2D = body.get_node("Footprint")
		if Geometry2D.is_point_in_polygon(base.to_local(point), base.polygon):
			return false
	return true


func update_desk(delivered: bool, power: bool) -> void:
	powered = delivered and power
	power_switch.collision_layer = 4 if delivered else 0
	power_switch.action = "关机" if powered else "开机"
	# 0 为空桌，1 为关机，剩下八帧是风扇动画。
	computer.frame = 2 if powered else int(delivered)
	set_process(powered)


func _process(delta: float) -> void:
	elapsed += delta
	computer.frame = 2 + int(elapsed * 10) % 8
