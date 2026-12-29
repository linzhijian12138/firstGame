extends CanvasLayer

signal progress_changed
signal accepted
signal collected(id: String)

const NPC = preload("res://npc.gd")
const Pickup = preload("res://pickup.gd")
const Inventory = preload("res://inventory.gd")
const RETURN_ICON = preload("res://assets/case_quest/return.png")
const CHAT_ICON = preload("res://assets/dialogue/chat.png")

# CASE_RETURNED 给上节课已经还过空机箱的玩家续接新任务。
enum Stage { OFFER, SEARCH, READY, CARRY, DONE, CASE_RETURNED }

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
		Stage.OFFER, Stage.CASE_RETURNED:
			if stage == Stage.CASE_RETURNED:
				inventory.collect("case")
			restore_progress(Stage.SEARCH, -1)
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
	if stage != Stage.SEARCH or not inventory.collect(id):
		return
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
	if stage != Stage.SEARCH or id not in pickups or id in inventory.items:
		return
	tracked = "" if tracked == id else id
	_update_journal()
	progress_changed.emit()


func _process(_delta: float) -> void:
	if not pointer.visible:
		return
	var target: Node2D = giver if stage == Stage.CARRY else pickups[tracked]
	var at_home := giver.global_position.x > 4000 and stage == Stage.CARRY
	if indoor_exit and not at_home:
		target = indoor_exit
	elif not indoor_exit and at_home:
		target = get_node("../House/Door")
	if stage == Stage.CARRY:
		objective.text = "进蓝顶屋找罐神" if at_home and not indoor_exit else ("出门找罐神" if indoor_exit and not at_home else "交给罐神  ·  按住 J")
	pointer.rotation = (target.global_position - giver.player.global_position).angle() + PI / 2.0


func _update_journal() -> void:
	$Journal/Title.text = "罐神的海景房"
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
			objective.text = "从门厅出门" if indoor_exit else Inventory.CATALOG[tracked].place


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
		pickups[id].set_available(stage == Stage.SEARCH and id not in inventory.items)
	if stage == Stage.CASE_RETURNED:
		pickups["case"].display_at(giver.global_position + Vector2(96 * side, 8), false)

	match stage:
		Stage.OFFER:
			giver.lines = offer_lines
			giver.last_action = "帮忙"
			giver.get_node("Bubble").texture = offer_icon
			objective.text = "还没有接到委托"
		Stage.CASE_RETURNED:
			giver.lines = [
				"你上次帮我找回来的机箱还在这儿。\n我刚想装电脑，打开另一个纸箱一看……",
				"这箱也漏了。\n能帮我找回另外七件，装好再交给我吗？",
			]
			giver.last_action = "帮忙"
			giver.get_node("Bubble").texture = offer_icon
			objective.text = "回路口问问罐神"
		Stage.SEARCH:
			giver.lines = ["我把今天去过的地方写在清单上了。\n放你背包里了，按 B 就能看。"]
			guide.lines = ["他刚才还特意让我捏了捏他的胳膊。\n要找显卡的话，我在西边的帐篷旁见过。"]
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
