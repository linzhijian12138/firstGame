extends CharacterBody2D

# 行走动画以这个移动速度为基准，走得越快，步频越高。
const WALK_SPEED := 220.0

## 每秒移动的像素数，可以在检查器里调整。
@export_range(0, 600, 10, "or_greater") var speed := WALK_SPEED

# 保存最后的朝向，松开按键后也能面向刚才行走的方向。
var foot_time := 0.0
var facing := "down"
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func stand_at(point: Vector2, direction: String, left: bool) -> void:
	global_position = point
	velocity = Vector2.ZERO
	facing = direction
	sprite.flip_h = left
	_update_animation(0.0)
	# 远距离读档时，镜头也要立即到达新位置。
	get_viewport().get_camera_2d().follow(0.0)


func _on_talk_started(speaker_position: Vector2) -> void:
	# 只暂停玩家的移动，镜头、NPC 和对话框依然可以正常更新。
	set_physics_process(false)
	velocity = Vector2.ZERO
	_update_facing(speaker_position - global_position)
	_update_animation(0.0)


func _on_talk_finished() -> void:
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# velocity 的单位是像素/秒，move_and_slide 会处理时间步长和碰撞。
	velocity = direction * speed
	var collided := move_and_slide()

	# 松键后，物理引擎可能微调角色位置。忽略这点位移，保留原朝向。
	if direction == Vector2.ZERO:
		_update_animation(0.0)
		return

	# 卡在夹角时，两侧碰撞体可能轮流把角色推开一点。忽略这点修正，避免反复转身。
	var blocked := collided and get_position_delta().length() <= safe_margin * 2.0
	var motion := get_real_velocity()
	var actual_speed := motion.length()
	var walking := not blocked and actual_speed > 0.5
	# 沿障碍物滑动时跟随实际速度，被挡住时面向按键方向站定。
	_update_facing(motion if walking else direction)
	_update_animation(actual_speed if walking else 0.0)
	if walking:
		foot_time += _delta * actual_speed / WALK_SPEED
		if foot_time >= 0.30:
			foot_time = 0
			Settings.fx("step",randf_range(1.06,1.22) if Travel.indoors else randf_range(0.88,1.05),-7)
	else:
		foot_time = 0.18


func _update_facing(motion: Vector2) -> void:
	# 栅栏有斜度，将滑动方向对齐到最近的 45 度。
	var direction := Vector2.from_angle(snappedf(motion.angle(), PI / 4.0)).round()
	# 左侧三个方向共用右侧的画面，通过水平翻转得到。
	sprite.flip_h = direction.x < 0
	if direction.x == 0:
		facing = "up" if direction.y < 0 else "down"
	elif direction.y == 0:
		facing = "right"
	else:
		facing = "up_right" if direction.y < 0 else "down_right"


func _update_animation(actual_speed: float) -> void:
	var walking := actual_speed > 0.0
	var next_animation := ("walk_" if walking else "idle_") + facing
	sprite.speed_scale = actual_speed / WALK_SPEED if walking else 1.0
	if sprite.animation == next_animation:
		return

	# 转弯时延续原来的步伐，避免反复从第一帧抬起同一只脚。
	var keep_step := walking and sprite.animation.begins_with("walk_")
	var old_frame := sprite.frame
	var old_progress := sprite.frame_progress
	sprite.play(next_animation)
	if keep_step:
		sprite.set_frame_and_progress(old_frame, old_progress)
