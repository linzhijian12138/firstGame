extends CanvasLayer

signal progress_changed
signal accepted
signal collected(id: String)

const NPC = preload("res://npc.gd")
const Pickup = preload("res://pickup.gd")
const Inventory = preload("res://inventory.gd")
const RETURN_ICON = preload("res://assets/case_quest/return.png")
const CHAT_ICON = preload("res://assets/dialogue/chat.png")

enum Stage { OFFER, SEARCH, READY, CARRY, DONE }

# 《问个路》单独结算。0 尚未答应，1 到 3 是三段山路，4 已经在后山埋好箱子。
const BURIED := 4
const WELL := Vector2(960, 954)
var clinic_step := 0
@onready var clinic_door: StaticBody2D = $"../ClinicDoor"
@onready var lvti: StaticBody2D = $"../Lvti"
var video_watched := false

@export var giver: NPC
@export var guide: NPC
@export var inventory: Inventory

var stage := Stage.OFFER
var return_side := -1
var tracked := ""
var indoor_exit: Node2D:
	set(value):
		indoor_exit = value
		_update_journal()
var pickups: Dictionary[String, Pickup] = {}
var fade: Tween
@onready var offer_lines := giver.lines
@onready var offer_icon: Texture2D = giver.get_node("Bubble").texture
@onready var guide_lines := guide.lines
@onready var journal: Control = $Journal
@onready var objective: Label = $Journal/Objective
@onready var pointer: TextureRect = $Journal/Pointer


func _ready() -> void:
	for pickup: Pickup in get_tree().get_nodes_in_group(&"pc_parts"):
		pickups[pickup.item_id] = pickup
		pickup.picked_up.connect(_on_part_found.bind(pickup.item_id))
	giver.dialogue_completed.connect(_on_conversation_completed)
	restore_progress(Stage.OFFER, -1)


func _on_conversation_completed() -> void:
	match stage:
		Stage.OFFER:
			restore_progress(Stage.SEARCH, -1, "ram")
			accepted.emit()
		Stage.CARRY:
			if Inventory.COMPUTER not in inventory.items:
				return
			inventory.items.erase(Inventory.COMPUTER)
			var side := 1 if giver.player.global_position.x < giver.global_position.x else -1
			restore_progress(Stage.DONE, side)
			journal.show()
			fade = create_tween()
			fade.tween_interval(2.5)
			fade.tween_property(journal, "modulate:a", 0.0, 0.4)
			fade.tween_callback(journal.hide)
		_:
			return
	progress_changed.emit()


func _on_part_found(id: String) -> void:
	if id not in ["case","cooler","ram"] or (id == "ram" and clinic_step != BURIED):
		return
	_collect(id)


# 看完和点赞是两个独立动作。收下硬盘之后，装机进度本身就能说明已点过赞。
func video_liked() -> bool:
	return "ssd" in inventory.items or stage in [Stage.READY, Stage.CARRY, Stage.DONE]


func finish_video() -> void:
	if stage != Stage.SEARCH or video_watched or video_liked():
		return
	video_watched = true
	tracked = "ssd"
	_update_journal()
	progress_changed.emit()


func like_video() -> bool:
	if stage != Stage.SEARCH or not video_watched or video_liked():
		return false
	return _collect("ssd")


func _collect(id: String) -> bool:
	if stage != Stage.SEARCH or not inventory.collect(id):
		return false
	if tracked == id:
		tracked = ""
	if id == "gpu":
		guide.lines = guide_lines
	if inventory.has_all_parts():
		restore_progress(Stage.READY, -1)
	else:
		_update_journal()
	progress_changed.emit()
	collected.emit(id)
	return true


func install_part(part: String, slot: String) -> bool:
	if stage != Stage.READY or not inventory.has_all_parts():
		return false
	if not inventory.build.install(part, slot):
		return false
	if inventory.build.complete():
		if not inventory.assemble():
			return false
		restore_progress(Stage.CARRY, -1)
	else:
		_update_journal()
	progress_changed.emit()
	return true


func track(id: String) -> void:
	if stage != Stage.SEARCH or id not in Inventory.PARTS or id in inventory.items:
		return
	tracked = "" if tracked == id else id
	_update_journal()
	progress_changed.emit()


func clue_for(id: String) -> String:
	if id == "psu" and $"../Errands".asked:
		return "南孚五号，买两节。\n便利店在水井东北边。"
	if id == "board" and $"../Errands".box_seen:
		return "盒子是空的，床下有张贴纸。\n靠近床按 F 翻找。"
	if id == "ssd" and video_watched:
		return "视频看完了，还差一个赞。\n去西边路牌旁找驴踢。"
	if id == "ram":
		if clinic_step == BURIED:
			return "从井边往诊所走，第二盏灯\n右边长红果子的草丛。"
		if clinic_step > 0:
			return "回红顶诊所找干医生，\n接着抬箱子去后山。"
	return Inventory.CATALOG[id].clue


func mark_clinic(step: int) -> void:
	if stage != Stage.SEARCH or "ram" in inventory.items or step <= clinic_step or step > BURIED:
		return
	clinic_step = step
	tracked = "ram"
	if step == BURIED:
		pickups["ram"].set_available(true)
	_update_journal()
	progress_changed.emit()


func _process(_delta: float) -> void:
	if not pointer.visible:
		return
	var target: Node2D = giver
	if stage == Stage.SEARCH:
		if tracked in ["board","cpu","psu","gpu"]:
			target = $"../Errands".target(tracked)
		else:
			target = lvti if tracked == "ssd" else pickups[tracked]
	var at_home := giver.global_position.x > 4000 and stage == Stage.CARRY
	if indoor_exit and tracked == "board":
		objective.text = "靠近家具按 F 翻找"
		pointer.modulate.a = 0.0
		$Journal/Icon.show()
	elif indoor_exit and not at_home:
		target = indoor_exit
	elif not indoor_exit and at_home:
		target = get_node("../House/Door")
	if stage == Stage.CARRY:
		objective.text = "进蓝顶屋找罐神" if at_home and not indoor_exit else ("出门找罐神" if indoor_exit and not at_home else "交给罐神  ·  按住 J")
	if tracked == "psu" and not indoor_exit and $"../Errands".asked:
		objective.text = "回去给大爷送电池" if $"../Errands".cells[1] >= 2 else "便利店买南孚五号"
	var aim := target.global_position
	if tracked == "ram" and not indoor_exit:
		# 医生只给线索。先引导去井边，进入搜索区后让玩家自己辨认灯和果丛。
		aim = WELL if clinic_step == BURIED else clinic_door.global_position
		var searching := clinic_step == BURIED and giver.player.global_position.distance_to(WELL) < 570.0
		pointer.modulate.a = 0.0 if searching else 1.0
		$Journal/Icon.visible = searching
		if clinic_step == BURIED:
			objective.text = "第二盏灯右侧果丛" if searching else "回井边找内存条"
	pointer.rotation = (aim - giver.player.global_position).angle() + PI / 2.0


func _update_journal() -> void:
	$Journal/Title.text = "罐神的海景房"
	pointer.modulate.a = 1.0
	pointer.visible = not tracked.is_empty() or stage == Stage.CARRY
	$Journal/Icon.visible = not pointer.visible
	if stage == Stage.CARRY:
		objective.text = "出门找罐神" if indoor_exit else "交给" + giver.speaker_name
	if stage == Stage.READY and not inventory.build.installed.is_empty():
		objective.text = "继续装机  %d / 7" % inventory.build.installed.size()
	if stage == Stage.SEARCH:
		var count := "%d / %d" % [inventory.items.size(), Inventory.PARTS.size()]
		if tracked.is_empty():
			objective.text = "寻找配件  " + count
		else:
			$Journal/Title.text = Inventory.CATALOG[tracked].name + "  " + count
			objective.text = "从玄关出门" if indoor_exit else Inventory.CATALOG[tracked].place
			if tracked == "ssd" and not indoor_exit and video_watched:
				objective.text = "回驴踢那儿点赞"
			if tracked == "ram":
				$Journal/Title.text = ("内存条  ·  " if clinic_step == BURIED else "问个路  ·  ") + count
				if not indoor_exit and clinic_step > 0:
					objective.text = "回井边找内存条" if clinic_step == BURIED else "回诊所继续抬箱"


## 正常游玩、读档和重置共用这里。背包决定地图上还剩哪些配件。
func restore_progress(saved_stage: Stage, side: int, tracking := "") -> void:
	stage = saved_stage
	return_side = side
	tracked = tracking
	if fade:
		fade.kill()
		fade = null
	journal.modulate.a = 1.0
	journal.visible = stage in [Stage.SEARCH, Stage.READY, Stage.CARRY]
	guide.lines = guide_lines
	giver.last_action = "结束"
	giver.get_node("Bubble").texture = CHAT_ICON
	for id in pickups:
		var unlocked := id != "ram" or clinic_step == BURIED
		pickups[id].set_available(stage == Stage.SEARCH and id not in inventory.items and unlocked)

	match stage:
		Stage.OFFER:
			giver.lines = offer_lines
			giver.last_action = "帮忙"
			giver.get_node("Bubble").texture = offer_icon
			objective.text = "还没有接到委托"
		Stage.SEARCH:
			giver.lines = ["我把今天去过的地方写在清单上了。\n放你背包里了，按 B 就能看。"]
			guide.lines = ["他刚才还特意让我捏了捏他的胳膊。\n找显卡？去西边营地问玛茜。"]
			if "gpu" in inventory.items:
				guide.lines = guide_lines
		Stage.READY:
			giver.lines = ["你会装吧？说明书我垫桌脚了。\n我就记得，散热器得盖在处理器上面。"]
			objective.text = "按 B 组装电脑"
		Stage.CARRY:
			giver.get_node("Bubble").texture = RETURN_ICON
			giver.last_action = "归还"
			giver.lines = [
				"就是它！谢谢你。\n来，我试试一只手能不能……",
				"别松手！放我家主卧那张桌子上。\n你顺手试试能开机不？",
			]
		Stage.DONE:
			giver.lines = ["蓝屋顶，门上有个月亮，就是我家。\n电脑在主卧。找不着就按住 M 看一眼。"]
			objective.text = "已归还  ·  蓝顶小屋"
	_update_journal()
