extends StaticBody2D

## 和对话、拾取共用玩家身上的 TalkRange。门和电脑各自连接 activated。
signal activated

@export var action := "进屋":
	set(value):
		action = value
		if is_node_ready():
			$Hint/Label.text = value
@export var hint_offset := Vector2(0, -158)
@export var marker := false
@export var front_only := false
## 室内交互点可额外限制玩家所在的房间。
var room_test: Callable
var edge := PackedVector2Array()

func distance_to_surface(point: Vector2) -> float:
	var local := to_local(point)
	var nearest := local.length()
	for i in edge.size():
		nearest = minf(nearest, local.distance_to(Geometry2D.get_closest_point_to_segment(local, edge[i - 1], edge[i])))
	return nearest


func _ready() -> void:
	preload("res://ui.gd").prompt($Hint)
	$Hint/Label.text = action
	$Hint.position = hint_offset
	show_prompt(false)
	set_process(marker or $Hint.visible)


func can_reach(point: Vector2) -> bool:
	if room_test.is_valid() and not room_test.call(point):
		return false
	# 玩家绕到屋后时，即使和门的直线距离很近，也不能隔墙进屋。
	return not front_only or point.y >= global_position.y - 36


func show_prompt(nearby: bool) -> void:
	$Hint.visible = nearby
	$Marker.visible = marker and not nearby
	set_process(marker or nearby)


func _process(_delta: float) -> void:
	if $Hint.visible and get_viewport().get_camera_2d():
		var zoom := get_viewport().get_camera_2d().zoom.x
		$Hint.scale = Vector2.ONE * maxf(1.0,0.77/zoom)
	$Marker.position.y = -12 + roundf(4 * sin(Time.get_ticks_msec() * 0.004))
