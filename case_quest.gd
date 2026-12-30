extends CanvasLayer

signal progress_changed
signal accepted
signal collected(id: String)

const NPC = preload("res://npc.gd")
const Pickup = preload("res://pickup.gd")
const Inventory = preload("res://inventory.gd")
const RETURN_ICON = preload("res://assets/case_quest/return.png")
const CHAT_ICON = preload("res://assets/dialogue/chat.png")

enum Stage { OFFER, SEARCH, READY, DONE }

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

	restore_progress(Stage.OFFER, -1)


func _on_part_found(id: String) -> void:
	if id not in ["case","cooler","ram"] or (id == "ram" and clinic_step != BURIED):
		return
	_collect(id)


# 看完和点赞是两个独立动作。收下硬盘之后，装机进度本身就能说明已点过赞。
func video_liked() -> bool:
	return "ssd" in inventory.items or stage in [Stage.READY, Stage.DONE]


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
		$"../Errands".queue_chapter()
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
	_update_journal()
	progress_changed.emit()
	return true

# 通电自检和系统启动都通过后才消耗配件。装满插槽不会自动算成功。
func finish_computer() -> bool:
	if stage!=Stage.READY or not inventory.build.ready_to_ship() or not inventory.assemble():return false
	inventory.items.erase(Inventory.COMPUTER)
	restore_progress(Stage.DONE,-1)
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
		var count:int = $"../Errands".cells[1]
		if count>=2: return "两节南孚五号都买好了。\n回锦鲤池东岸找大老吴。"
		return ("还差一节南孚五号。" if count==1 else "大老吴的收音机缺两节南孚五号。")+"\n便利店在井的东北边。"
	if id == "board" and $"../Errands".box_seen:
		return "器材架旁边那三个箱子。\n把 07 倒过来写就是箱号。"
	if id == "ssd" and video_watched:
		return "驴踢还等着我点赞。\n回西边路牌找他。"
	if id == "ram":
		if clinic_step == BURIED:
			return "井边往诊所走，数到第二盏灯。\n找右手边那丛红果子。"
		if clinic_step > 0:
			return "回红顶诊所找干医生，\n接着抬箱子去后山。"
	if id=="gpu":
		var hub=$"../Errands"
		if hub.yuzu_step==hub.YuzuStep.CHASE:return "便利店南边的路口，找柚子。\n空格出拳，他还手就往边上躲。"
		if hub.yuzu_step==hub.YuzuStep.REPORT:return "柚子让玛茜别走。\n回西边营地找玛茜拿显卡。"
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



func _process(_dt:float):
	if not pointer.visible:return
	var job=$"../FirstDay"
	var dest=job.destination()
	if not dest:return
	var aim:Vector2=dest.global_position
	var searching:=false
	if indoor_exit:
		objective.text="玄关按 E 出门"
	elif stage==Stage.OFFER:
		if not job.inside:objective.text="去流影传媒报到"
		else:objective.text="去前台领工牌" if job.shift<2 else "看看 07 号工位"
	elif stage==Stage.READY:
		objective.text="工位按 E 装机" if job.inside else "返回流影传媒"
	elif job.inside:
		objective.text=("查器材架上的单子" if not $"../Errands".box_seen else "找旁边的返修箱") if tracked=="board" else "电梯下楼"
	elif tracked=="ram":
		if clinic_step==BURIED:
			aim=WELL
			searching=giver.player.global_position.distance_to(WELL)<570
			objective.text="第二盏灯右侧果丛" if searching else "回井边找内存条"
		else:objective.text="南边 · 红顶诊所"
	elif tracked=="psu" and $"../Errands".asked:
		objective.text="给大老吴送电池" if $"../Errands".cells[1]>=2 else "便利店买南孚五号"
	elif tracked=="gpu":
		var hub=$"../Errands"
		objective.text=["营地找玛茜","便利店南找柚子","回营地找玛茜"][hub.yuzu_step]
	elif tracked!="":objective.text=Inventory.CATALOG[tracked].place
	pointer.modulate.a=0 if searching else 1
	$Journal/Icon.visible=searching
	pointer.rotation=(aim-giver.player.global_position).angle()+PI/2

func _update_journal():
	journal.visible=stage!=Stage.DONE
	pointer.visible=stage in [Stage.OFFER,Stage.READY] or not tracked.is_empty()
	$Journal/Icon.visible=not pointer.visible
	pointer.modulate.a=1
	match stage:
		Stage.OFFER:
			$Journal/Title.text="第一章　良心企业"
			objective.text="去流影传媒报到"
		Stage.SEARCH:
			$Journal/Title.text=("失窃清单" if tracked=="" else Inventory.CATALOG[tracked].name)+"  %d/8"%inventory.items.size()
			objective.text="B 选配件追踪" if tracked=="" else Inventory.CATALOG[tracked].place
		Stage.READY:
			$Journal/Title.text="第二章　点亮"
			objective.text="返回流影传媒"
		Stage.DONE: objective.text="第二章完成 · 已点亮"

func restore_progress(saved_stage:Stage,side:int,tracking:=""):
	stage=saved_stage
	return_side=side
	tracked=tracking
	giver.last_action="再见"
	giver.lines=["先去流影传媒领工牌。"]
	guide.lines=guide_lines
	giver.get_node("Bubble").texture=CHAT_ICON
	for id in pickups:
		pickups[id].set_available(stage==Stage.SEARCH and id not in inventory.items and (id!="ram" or clinic_step==BURIED))
	_update_journal()
