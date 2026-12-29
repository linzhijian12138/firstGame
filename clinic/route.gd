extends RefCounted

# 坐标为山路原画的像素。摄像头的照射范围和画面用同一份多边形。
const PATH := [
	Vector2(0,258), Vector2(110,258), Vector2(216,205), Vector2(299,205),
	Vector2(371,169), Vector2(443,169), Vector2(519,207), Vector2(564,207),
	Vector2(674,152), Vector2(720,152), Vector2(800,112), Vector2(848,112)
]
const POSTS := [184.0, 415.0, 648.0]
const REST := [57.0, 301.0, 538.0]
const GOAL := Vector2(789,117)
const SPEED := 53.0
const DIG_SECONDS := 1.65
const DETECT_SECONDS := 0.82
var position := Vector2.ZERO
var checkpoint := 0
var facing := 2
var moving := false
var motion := 0.0
var time := 0.0
var digging := 0.0
var exposure := 0.0
var lit := false
var caught := 0.0
var saved_flash := 0.0
var beams: Array[PackedVector2Array] = []
var failures := 0
var release_keys := false

static func height(x: float) -> float:
	for i in range(1, PATH.size()):
		var b: Vector2 = PATH[i]
		if x <= b.x:
			var a: Vector2 = PATH[i - 1]
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
	return PATH[-1].y

func start(index: int) -> void:
	checkpoint = clampi(index, 0, REST.size() - 1)
	time = 0.0
	failures = 0
	release_keys = false
	_respawn()
	_scan()

func _respawn() -> void:
	var x: float = REST[checkpoint]
	position = Vector2(x, height(x))
	caught = 0
	exposure = 0
	_reset_motion()
	facing = 2
	# 检查点不在任何探头覆盖范围内，允许原地观察节奏。
	saved_flash = 0.0

func _reset_motion() -> void:
	lit = false
	digging = 0.0
	moving = false
	motion = 0.0

func at_goal() -> bool:
	return position.distance_to(GOAL) <= 19.0

func origin(i: int) -> Vector2:
	var x: float = POSTS[i]
	return Vector2(x, height(x) - 35.0)

func angle(i: int) -> float:
	return sin(time * (1.03 + 0.06 * i) + i * 2.1) * 1.21

func _scan() -> void:
	beams.clear()
	for i in POSTS.size():
		var center := origin(i)
		var arc := PackedVector2Array([center])
		var width := 0.34 + 0.03 * i
		var axis := angle(i)
		for k in 13:
			arc.append(center + Vector2.DOWN.rotated(axis - width + 2.0 * width * k / 12.0) * 86.0)
		beams.append(arc)

func _seen() -> bool:
	for arc in beams:
		# 两人和箱子都需要避开光束，不能只检查领头的玩家。
		for offset in [-23, -12, 0, 12, 23]:
			if Geometry2D.is_point_in_polygon(position + Vector2(offset, 0), arc):
				return true
	return false

func advance(input: Vector2, holding: bool, dt: float) -> void:
	time += dt
	_scan()
	saved_flash = maxf(saved_flash - dt, 0.0)
	if caught > 0:
		caught -= dt
		if caught <= 0:
			_respawn()
			release_keys = not input.is_zero_approx()
		return
	# 被发现后要松开方向键才能重新出发，防止长按方向键时反复撞进同一道光。
	if release_keys:
		release_keys = not input.is_zero_approx()
		return
	if holding and at_goal():
		moving = false
		digging = minf(1.0, digging + dt / DIG_SECONDS)
		return
	digging = 0.0
	var old := position
	position.x = clampf(position.x + input.x * SPEED * dt, 41, 801)
	var center := height(position.x)
	# 窄桥比普通山路少一点活动余地。两端可以自由停步、调整位置。
	var margin := 15.0 if position.x >= 296 and position.x <= 362 else 20.0
	# 终点向石碑收窄，沿路走到尽头时自然落在交互圈内。
	margin = lerpf(margin, 11.0, smoothstep(746.0, 781.0, position.x))
	position.y = clampf(position.y + input.y * SPEED * dt, center - margin, center + margin)
	var travel := position - old
	moving = travel.length() > 0.001
	if moving:
		motion += travel.length() / 4.4
		facing = posmod(roundi(atan2(travel.x, travel.y) / (PI / 4.0)), 8)
	lit = _seen()
	exposure = clampf(exposure + dt * (1.0 if lit else -1.55) / DETECT_SECONDS, 0, 1)
	if exposure >= 1.0:
		caught = 1.12
		failures += 1
		moving = false
		return
	if checkpoint + 1 < REST.size() and position.x >= REST[checkpoint + 1]:
		checkpoint += 1
		saved_flash = 1.8
