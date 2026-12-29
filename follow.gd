extends Camera2D

# 两台镜头共用四档。室外素材 4 倍，室内 3 倍，停止缩放后按屏幕像素对齐。
@export var inside := false
const VILLAGE := [0.5, 0.75, 1.0, 1.25]
const HOME := [1.0 / 3.0, 0.5, 2.0 / 3.0, 1.0]
var level := 1
var target: Node2D
var bounds: Rect2
var pan := Vector2.ZERO
var scaling: Tween

func _ready() -> void:
	var host := get_parent()
	target = host.player if inside else host
	if inside:
		var floor_art: Sprite2D = host.get_node("Interior")
		bounds = Rect2(floor_art.global_position, floor_art.texture.get_size() * floor_art.scale)
	else:
		bounds = Rect2(limit_left, limit_top, limit_right - limit_left, limit_bottom - limit_top)
	position_smoothing_enabled = false
	top_level = true
	zoom = Vector2.ONE * (HOME if inside else VILLAGE)[level]
	follow(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if not is_current() or event is not InputEventMouseButton or not event.pressed:
		return
	if event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	if Input.is_action_pressed("floor_map"):
		return
	get_viewport().set_input_as_handled()
	var index := clampi(level + (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, 3)
	if level == index:
		return
	level = index
	if scaling:
		scaling.kill()
	scaling = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	scaling.tween_method(_scale_view, zoom.x, float((HOME if inside else VILLAGE)[level]), 0.23).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _scale_view(value: float) -> void:
	zoom = Vector2.ONE * value
	_place()

func _physics_process(delta: float) -> void:
	if is_current():
		follow(delta)

func follow(delta: float) -> void:
	var goal := target.global_position + Vector2(0, -72 if inside else -40)
	pan = goal if delta == 0.0 or pan.distance_to(goal) > 350.0 else pan.lerp(goal, 1.0 - exp(-12.0 * delta))
	_place()

func _place() -> void:
	var half_view := get_viewport_rect().size * 0.5
	# 缩放过渡期间也逐帧重新计算边缘，取整后仍然留在底图内。
	var low := (bounds.position * zoom + half_view).ceil()
	var high := (bounds.end * zoom - half_view).floor()
	global_position = (pan * zoom).round().clamp(low, high) / zoom
	force_update_scroll()
