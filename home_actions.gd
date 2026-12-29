extends Node2D

const POINT = preload("res://use_point.tscn")
const Plan = preload("res://floor_plan.gd")
const UI = preload("res://ui.gd")
const GROUPS := {
	"坐下": ["Sofa", "Seat", "GamingChair", "BalconyChair"],
	"躺下": ["Bed", "SpareBed"],
	"冷藏": ["Fridge"],
	"收纳": ["Wardrobe", "Dresser", "Shoes", "Coats", "EntryChest", "Boxes", "Cartons", "Tools", "Basket"],
	"洗手": ["Basin", "Sink"], "冲澡": ["Shower"], "泡澡": ["Tub"], "如厕": ["Toilet"],
	"洗衣": ["Washer"], "烘干": ["Dryer"], "看书": ["Books"],
	"采摘": ["Garden"], "喝茶": ["Terrace", "Coffee"], "用餐": ["Dining"]
}
const MESSAGES := {"如厕":"冲过水了。记得洗手。", "冲澡":"洗了个热水澡。", "泡澡":"泡得手指都起皱了。", "洗手":"洗干净了。", "烘干":"毛巾还热着呢。", "洗衣":"衣服洗好了。", "喝茶":"茶还烫，慢慢喝。", "看书":"看到哪一页了？先夹张书签。", "用餐":"开饭啦。", "采摘":"摘下一把新鲜小葱。"}
@onready var room := get_parent()
@onready var player: CharacterBody2D = room.player
@onready var life: Node = room.life
@onready var sprite: AnimatedSprite2D = player.get_node("AnimatedSprite2D")
var spots := {}
var using := ""
var kind := ""
var elapsed := 0.0
var resting := false
var anchor := Vector2.ZERO
var origin := Vector2.ZERO
var end_time := 0.0
var effect_time := 0.0
var effect := ""
var sleeping := false

func _ready() -> void:
	z_index = 5
	for body in room.get_node("Furnishings").get_children():
		var id := str(body.name)
		var action := action_for(id)
		if action.is_empty():
			continue
		# 沿用家具自己的菱形碰撞区，长床两侧和床尾都能摸到。
		var shape: CollisionPolygon2D = body.get_node("Footprint")
		var center := (shape.polygon[0] + shape.polygon[2]) * 0.5
		var spot := POINT.instantiate()
		spot.name = id
		spot.position = body.position + center
		spot.action = action
		spot.hint_offset = Vector2(0, -162)
		spot.edge = shape.polygon
		for i in spot.edge.size():
			spot.edge[i] -= center
		var reach := CollisionPolygon2D.new()
		reach.polygon = spot.edge
		spot.add_child(reach)
		spots[id] = spot
		add_child(spot)
		spot.room_test = room._in_room.bind(zone(id))
		spot.activated.connect(begin.bind(id))
	var sink := POINT.instantiate()
	sink.name = "Sink"
	sink.action = "洗手"
	sink.position = Vector2(3879,1716)
	sink.room_test = room._in_room.bind("厨房")
	spots.Sink = sink
	add_child(sink)
	sink.activated.connect(begin.bind("Sink"))
	for id in ["Television", "Stove", "Switch", "LightA", "LightB", "LightC", "LightD"]:
		room.get_node(id).activated.connect(pulse.bind(id))

func action_for(id: String) -> String:
	for key in GROUPS:
		for prefix in GROUPS[key]:
			if id.begins_with(prefix):
				return key
	return ""

func zone(id: String) -> String:
	return Plan.room_at(Plan.to_plan(spots[id].position))

func pulse(id: String) -> void:
	var site: Node2D = room.get_node(id)
	player._update_facing(site.global_position - player.global_position)
	player._update_animation(0.0)
	effect = id
	anchor = site.position + Vector2(0, -80)
	effect_time = 0.48
	life.activity.emit(id)

func begin(id: String) -> void:
	if not using.is_empty() or get_tree().paused:
		return
	var site: Node2D = spots[id]
	var action := action_for(id)
	player._update_facing(site.global_position - player.global_position)
	player._update_animation(0.0)
	life.activity.emit(id)
	if action in ["冷藏", "收纳"]:
		life.open_storage(id)
		return
	using = id
	kind = action
	elapsed = 0.0
	effect_time = 0
	origin = sprite.position
	resting = kind in ["坐下", "躺下"]
	end_time = 2.65 if kind in ["冲澡", "泡澡", "洗衣", "烘干"] else 1.45
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	player.get_node("TalkRange").locked = true
	player.get_node("TalkRange").clear_target()
	# 只移动画面上的精灵，脚底碰撞体和存档位置留在家具外面。
	anchor = site.position
	if kind in ["坐下", "躺下", "泡澡", "如厕", "冲澡"]:
		sprite.z_index = 3
		player._update_facing(Vector2(1, 1) if id in ["Seat1", "Seat2", "Sofa"] else Vector2(1, -1))
		player._update_animation(0.0)
		match kind:
			"坐下":
				anchor += Vector2(12, -57) if id == "Sofa" else Vector2(0, -52)
			"躺下":
				anchor += Vector2(-34, -79) if id != "SpareBed" else Vector2(13, -65)
				player._update_facing(Vector2.DOWN)
				player._update_animation(0.0)
			"泡澡": anchor += Vector2(-15, -55)
			"冲澡": anchor += Vector2(0, -52)
			"如厕": anchor += Vector2(0, -40)
	else:
		anchor = room.to_local(sprite.global_position)
	if resting:
		life.say("空格  电脑工作     ·     E  起身" if using == "GamingChair" and room.powered else "空格  睡觉     ·     E  起床" if kind == "躺下" else "E  起身     ·     方向键也能站起来", 86400)
	else:
		life.say(kind + "中     ·     Esc  取消", end_time)

func _input(event: InputEvent) -> void:
	if using == "" or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if using == "GamingChair" and room.powered and event.keycode == KEY_SPACE and resting:
			resting = false
			kind = "工作"
			elapsed = 0
			end_time = 2.0
			life.say("正在整理文件……")
		elif kind == "躺下" and event.keycode == KEY_SPACE and not sleeping:
			sleeping = true
			end_time = elapsed + 1.65
			life.say("睡着了……")
		elif not sleeping and (event.is_action_pressed("ui_cancel") or (resting and (event.is_action_pressed("interact") or _is_movement(event)))):
			finish(false)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()

func _is_movement(event: InputEvent) -> bool:
	for action in ["move_left","move_right","move_up","move_down"]:
		if event.is_action_pressed(action):
			return true
	return false

func finish(completed: bool) -> void:
	sprite.position = origin
	sprite.rotation = 0
	sprite.scale = Vector2(4, 4)
	sprite.z_index = 0
	player.set_physics_process(true)
	player.get_node("TalkRange").locked = false
	life.remaining = 0
	if completed:
		life.say("早上好，睡得真香。" if sleeping else MESSAGES.get(kind, "休息好了。"))
		if kind == "采摘":
			life.needs.pick(using)
		elif kind == "工作":
			life.clock.total += 45
			life.clock.advanced.emit(45.0,false)
			life.clock.refresh()
			life.Goods.change(life.stores.bag,"milk",1)
			life.say("整理了 45 分钟文件，领到一盒牛奶。")
		life.activity.emit("睡觉" if sleeping else kind)
	sleeping = false
	using = ""
	kind = ""
	queue_redraw()

func _process(delta: float) -> void:
	if effect_time > 0:
		effect_time -= delta
		queue_redraw()
	if using.is_empty():
		return
	elapsed += delta
	if sprite.z_index > 0:
		var t := smoothstep(0.0, 0.25, elapsed)
		var target: Vector2 = anchor - room.to_local(player.global_position)
		sprite.position = origin.lerp(target, t).round() + Vector2(0, roundf(1.6 * sin(elapsed * 3.0)))
		if kind == "躺下":
			sprite.rotation = (-1.107 if using != "SpareBed" else 1.107) * t
			sprite.scale = Vector2(3.4, 4.2)
		elif kind != "冲澡":
			sprite.scale.y = 4 - t * 0.65
	else:
		sprite.position.y = origin.y + roundf(sin(elapsed * 11) * 4.0)
	queue_redraw()
	if (not resting or sleeping) and elapsed >= end_time:
		finish(true)

# 小方块按帧移动。水珠、蒸汽、翻页、开关火星都跟随动作所在的家具。
func _draw() -> void:
	if effect_time > 0:
		for i in 7:
			var v := Vector2.from_angle(i * TAU / 7.0)
			var color := "89faff" if effect == "Switch" else "ffe097"
			draw_rect(Rect2(anchor + (v * (65 - effect_time * 88)).round(), Vector2(6, 6)), Color(color))
	if using == "":
		return
	var tick := int(elapsed * 12)
	if sleeping:
		draw_string(UI.FONT.default_font, anchor + Vector2(-40, -62 - tick % 16), "z Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
	elif kind == "坐下":
		# 伸出座垫的靴子
		if elapsed > 0.24:
			for x in [-13, 7]:
				draw_rect(Rect2(anchor + Vector2(x, 23), Vector2(15, 10)), Color("48233b"))
				draw_rect(Rect2(anchor + Vector2(x + 3, 23), Vector2(9, 6)), Color("af5d35"))
	elif not resting:
		for i in 11:
			var n := (i * 7 + tick) % 16
			var offset := Vector2((i * 17 % 27 - 13) * 3, -n * 5)
			match kind:
				"冲澡", "洗手", "如厕":
					offset.y = n * 6 - 46
					draw_rect(Rect2(anchor + offset, Vector2(4, 10)), Color("a5f8ffe0"))
				"泡澡", "洗衣", "烘干", "喝茶":
					offset.x += roundf(sin(n * 0.5) * 6.0)
					draw_rect(Rect2(anchor + offset, Vector2(10, 10)), Color("dbfff8bc"), 3)
				_:
					draw_rect(Rect2(anchor + offset, Vector2(6, 6)), Color("ffeb8a"))
		draw_rect(Rect2(anchor + Vector2(-53, -99), Vector2(106, 13)), Color(UI.INK))
		draw_rect(Rect2(anchor + Vector2(-50, -96), Vector2(floorf(elapsed / end_time * 100), 7)), Color(UI.MINT))
