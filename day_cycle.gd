extends Node2D

signal advanced(minutes: float, slept: bool)
const UI = preload("res://ui.gd")
const WEEK := ["一", "二", "三", "四", "五", "六", "日"]
const SEASONS := ["春", "夏", "秋", "冬"]
const RATE := 1.5
const START := 480.0
const POSTS := [Vector2(248, 472), Vector2(920, 120), Vector2(-250, 420), Vector2(435, 840), Vector2(758, 213),
	Vector2(1000, 1028), Vector2(806, 1125), Vector2(626, 1215)]
const WINDOWS := [Vector2(330,140),Vector2(575,100),Vector2(748,88)]
const SKY := [[0,"495388"], [285,"485386"], [366,"ffc892"], [475,"fff7ea"], [585,"ffffff"], [990,"ffffff"], [1090,"ffbb87"], [1150,"bb8791"], [1230,"566195"], [1320,"465389"], [1440,"495388"]]
var total := START
var minute: int:
	get: return int(total) % 1440
var day: int:
	get: return floori(total / 1440.0)
var phase: String:
	get: return "清晨" if minute >= 330 and minute < 540 else "白天" if minute >= 540 and minute < 1050 else "黄昏" if minute >= 1050 and minute < 1170 else "夜晚"
var darkness := 0.0
var glow: Texture2D
var ambient := CanvasModulate.new()
var badge: Control
var calendar: Label
var previous := -1
var last_save := 0.0
var fire := 0.0
var last_room: Node
@onready var life := get_parent()
@onready var house := get_node("../../House")

func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	z_index = 2
	add_child(ambient)
	badge = UI.panel(life.hud, Rect2(407, 16, 338, 57))
	calendar = UI.label(badge, Rect2(55, 5, 270, 45), "", 19, UI.PAPER, true)
	var ico := Control.new()
	badge.add_child(ico)
	ico.draw.connect(_draw_icon.bind(ico))
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	blend.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = blend
	# 预生成光晕纹理，复用到路灯、窗户、屏幕和火堆。
	var image := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var radius := Vector2(x - 48, y - 48).length() / 48.0
			var light := pow(maxf(0, 1.0 - radius), 2.6)
			image.set_pixel(x,y, Color(1,1,1,light))
	glow = ImageTexture.create_from_image(image)
	# 所有灯共用一张原画，参与和树、NPC 一样的 30% 遮挡判断。
	var lantern := _lamp_frames()
	for pt in POSTS:
		var post := Node2D.new()
		post.position = pt
		house.get_parent().add_child.call_deferred(post)
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = lantern
		sprite.scale = Vector2(4,4)
		sprite.position.y = -60
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.add_to_group(&"occluding_sprites")
		post.add_child(sprite)
	refresh()

func _lamp_frames() -> SpriteFrames:
	var pixels := Image.create(10,30,false,Image.FORMAT_RGBA8)
	for part in [
		[2,27,6,3,"46273a"], [3,9,4,19,"452537"], [4,12,1,15,"dd8a45"],
		[1,6,8,8,"49263a"], [2,7,6,6,"fb9f45"], [3,7,3,5,"fff2a0"],
		[0,5,10,2,"243747"], [1,4,8,1,"377779"], [2,3,6,1,"58af8e"], [4,1,2,2,"fec467"]
	]:
		pixels.fill_rect(Rect2i(part[0],part[1],part[2],part[3]),Color(part[4]))
	var frames := SpriteFrames.new()
	frames.add_frame("default",ImageTexture.create_from_image(pixels))
	return frames

func _draw_icon(ico: Control) -> void:
	var icon := ["..###..",".#####.","######.","####...","#####..",".######","..####."] if phase == "夜晚" else ["...#...",".#...#.","..###..","#.###.#","..###..",".#...#.","...#..."]
	for y in 7:
		for x in 7:
			if icon[y][x] == "#":
				ico.draw_rect(Rect2(24+4*x,14+4*y,4,4), Color("c9eaff" if phase == "夜晚" else "ffd579"))

func date_text() -> String:
	return "%s %02d 日   周%s   %02d:%02d   %s" % [SEASONS[floori(day / 28.0) % 4], day % 28 + 1, WEEK[day % 7], floori(minute / 60.0), minute % 60, phase]

func _process(delta: float) -> void:
	fire += delta
	var amount := delta * RATE
	total += amount
	advanced.emit(amount, false)
	if previous != minute or last_room != house.room:
		refresh()
	elif int(fire * 8) != int((fire - delta) * 8) and (darkness > 0.01 or house.room):
		queue_redraw()
	last_save += delta
	if last_save >= 12.0:
		last_save = 0
		life.changed.emit()

func sleep() -> void:
	# 凌晨就寝睡到当天七点，白天或夜里就寝睡到次日七点。
	var wake := day * 1440 + 420
	if wake <= total + 30:
		wake += 1440
	var duration := wake - total
	total = wake
	advanced.emit(duration, true)
	refresh()
	life.say("一觉睡到早上七点。今天周" + WEEK[day % 7] + "。", 3)
	life.changed.emit()

func refresh() -> void:
	previous = minute
	last_room = house.room
	calendar.text = date_text()
	badge.get_child(-1).queue_redraw()
	darkness = 1.0 - smoothstep(300.0, 465.0, minute) + smoothstep(1040.0, 1215.0, minute)
	for i in range(1, SKY.size()):
		if minute > SKY[i][0]:
			continue
		var tone := Color(SKY[i-1][1]).lerp(Color(SKY[i][1]), smoothstep(SKY[i-1][0], SKY[i][0], minute))
		ambient.color = tone.lerp(Color("fff2dd"), 0.5) if house.room or (house.is_node_ready() and house.player.global_position.x < -3000) else tone
		# 暗处留一点轮廓光，避免小人在树荫下看不清。
		var rim := 0.0 if house.room else darkness
		house.player.sprite.modulate = Color(1.0 + rim * 0.96, 1.0 + rim * 0.78, 1.0 + rim * 0.35)
		break
	queue_redraw()

func _halo(at: Vector2, radius: float, strength: float, tint := "ffad4f") -> void:
	if strength <= 0.001:
		return
	var color := Color(tint)
	color.a = strength
	draw_texture_rect(glow, Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)

func _draw() -> void:
	if not glow:
		return
	var room = house.room
	if not room:
		for at in POSTS:
			_halo(at + Vector2(0,-80), 66, darkness)
			_halo(at, 218, darkness * 0.43)
		for at in [Vector2(443,29),Vector2(497,48),Vector2(630,67),Vector2(690,38),Vector2(445,956),Vector2(502,970),Vector2(641,993),Vector2(686,967),Vector2(-614,214)]:
			_halo(at, 140, darkness * 0.92)
		_halo(Vector2(-582,312), 247, darkness * (0.89 + sin(fire * 8) * 0.1), "ff8032")
		return
	for p in WINDOWS:
		var pos: Vector2 = room.global_position + Vector2(2700, 426) + Vector2(p.x - p.y - 24, (p.x+p.y-176)*0.5)*2.25
		_halo(pos, 225, darkness*0.34, "95cdff")
	for id in ["A"]:
		var art: Sprite2D = room.get_node("Furnishings/Lamp" + id + "/Art")
		if art.frame == 1:
			var center: Vector2 = art.get_parent().global_position + Vector2(0, -49)
			_halo(center, 231, 0.14 + darkness * 0.5)
			_halo(center, 80, 0.30 + darkness * 0.45)
	if room.powered:
		_halo(room.computer.get_parent().global_position + Vector2(109, -52), 214, 0.38, "46cfff")
	if room.get_node("Furnishings/TV/Art").frame:
		_halo(room.get_node("Television").global_position - Vector2(0, 128), 245, 0.28 + sin(fire * 3) * 0.05, "77affc")
	if room.get_node("Furnishings/Kitchen/Art").frame:
		_halo(room.get_node("Stove").global_position - Vector2(0, 88), 130, 0.48)
