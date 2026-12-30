extends Node

const Player = preload("res://player.gd")
const CaseQuest = preload("res://case_quest.gd")
const SaveMenu = preload("res://save_menu.gd")
const Inventory = preload("res://inventory.gd")
const ComputerBuild = preload("res://computer_build.gd")
const House = preload("res://house.gd")
const SAVE_PATH := preload("res://travel.gd").SAVE_PATH
const VERSION := 5
@onready var job=$"../FirstDay"
const SAVE_INTERVAL := 1.0

@export var player: Player
@export var quest: CaseQuest
@export var bounds: CollisionPolygon2D
@export var house: House

@onready var menu: SaveMenu = $Menu
@onready var life := get_node("../Life")
@onready var dialogue: CanvasLayer = player.get_node("TalkRange/DialogueBox")

var starting_state: Dictionary
var previous_position: Vector2
var walking_time := 0.0
var unreadable := false


func _ready() -> void:
	# 先记住编辑器里的出生点和初始任务，重置时可以直接用。
	Travel.indoors = false
	starting_state = _snapshot()
	previous_position = player.global_position
	quest.progress_changed.connect(_on_progress_changed)
	house.progress_changed.connect(_on_progress_changed)
	life.changed.connect(_save)
	menu.opened.connect(_on_menu_opened)
	menu.reset_requested.connect(_on_reset_requested)
	dialogue.visibility_changed.connect(_on_dialogue_changed)
	if not FileAccess.file_exists(SAVE_PATH):
		return

	var json := JSON.new()
	var result := json.parse(FileAccess.get_file_as_string(SAVE_PATH))
	if result != OK or not _valid(json.data):
		# 保留无法识别的文件，避免自动存档覆盖旧版本或损坏的进度。
		unreadable = true
		menu.notify_player("读取失败", true)
		return
	_restore(json.data)
	menu.notify_player("已读档")


func _snapshot() -> Dictionary:
	return {
		"version": VERSION,
		"job":job.snapshot(),
		"bench":quest.inventory.build.snapshot(),
		"life": life.snapshot(),
		"errands": $"../Errands".snapshot(),
		"indoors": Travel.indoors,
		"home_layout": House.LAYOUT,
		"computer_on": house.computer_on,
		"switches": house.switches.duplicate(),
		"x": player.global_position.x,
		"y": player.global_position.y,
		"facing": player.facing,
		"flip_h": player.sprite.flip_h,
		"case_stage": CaseQuest.Stage.keys()[quest.stage],
		"case_side": quest.return_side,
		"items": quest.inventory.items.duplicate(),
		"installed": quest.inventory.build.installed.duplicate(),
		"tracked": quest.tracked,
		"clinic": quest.clinic_step,
		"video_watched": quest.video_watched,
	}


func _valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["version", "x", "y", "case_side"]:
		if typeof(data.get(key)) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(data[key]):
			return false
	if data.version != VERSION or absf(data.case_side) != 1.0:
		return false
	if not data.get("case_stage") is String or not CaseQuest.Stage.has(data.case_stage):
		return false
	if not data.get("flip_h") is bool or not data.get("facing") is String:
		return false
	if not data.get("indoors", false) is bool or not data.get("computer_on", false) is bool:
		return false
	if not job.valid(data.get("job"),data.case_stage,data.get("indoors",false)):return false
	if data.get("computer_on", false) and data.case_stage != "DONE":
		return false
	var switches: Variant = data.get("switches", {})
	if not switches is Dictionary:
		return false
	for id in switches:
		if not switches[id] is bool:
			return false
	if not player.sprite.sprite_frames.has_animation("idle_" + data.facing):
		return false
	return $"../Errands".valid(data.get("errands", {})) and _valid_inventory(data) and life.valid(data.get("life", {}))


func _valid_inventory(data: Dictionary) -> bool:
	if not data.get("video_watched", false) is bool:
		return false
	if data.case_stage == "OFFER" and data.get("video_watched", false):
		return false
	var clinic: Variant = data.get("clinic")
	if typeof(clinic) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(clinic) or clinic != int(clinic) or clinic < 0 or clinic > CaseQuest.BURIED:
		return false
	if clinic > 0 and clinic < CaseQuest.BURIED and data.case_stage != "SEARCH":
		return false
	if not data.get("items") is Array or not data.get("tracked") is String:
		return false
	var items: Array = data.items
	if data.get("errands",{}).get("yuzu",0)!=0 and (data.case_stage!="SEARCH" or "gpu" in items):
		return false
	if data.case_stage == "OFFER" and clinic != 0:
		return false
	if (data.case_stage in ["READY", "DONE"] or "ram" in items) and clinic != CaseQuest.BURIED:
		return false
	var build := ComputerBuild.new()
	if not build.load_partial(data.get("installed", []),data.get("bench",{})):
		return false
	if data.case_stage != "READY" and not build.installed.is_empty():
		return false
	if items.size() > Inventory.CAPACITY:
		return false
	if data.tracked != "":
		if data.case_stage != "SEARCH" or data.tracked not in Inventory.PARTS or data.tracked in items:
			return false
	if data.case_stage not in ["SEARCH", "READY"]:
		return items.is_empty()
	for id in items:
		if id not in Inventory.PARTS or items.count(id) > 1:
			return false
	return (data.case_stage == "READY") == (items.size() == Inventory.PARTS.size())


func _restore(data: Dictionary) -> void:
	var point := Vector2(data.x, data.y)
	life.restore(data.get("life", {}))
	$"../Errands".restore(data.get("errands", {}))
	quest.inventory.items.assign(data.items)
	quest.inventory.build=ComputerBuild.new()
	quest.inventory.build.load_partial(data.get("installed", []),data.get("bench",{}))
	quest.clinic_step = int(data.clinic)
	quest.video_watched = data.get("video_watched", false)
	quest.restore_progress(CaseQuest.Stage[data.case_stage], int(data.case_side), data.tracked)
	# 先恢复任务，再根据任务阶段决定卧室里的电脑状态。
	house.computer_on = data.get("computer_on", false)
	house.switches = data.get("switches", {}).duplicate()
	house.set_room(data.get("indoors", false))
	job.restore(data.job)
	if Travel.indoors and data.get("home_layout", 1) != House.LAYOUT:
		point = house.room.entry.global_position
	if job.inside:
		point=job.safe(point)
	elif not Travel.indoors:
		if not point.is_finite() or not Geometry2D.is_point_in_polygon(bounds.to_local(point), bounds.polygon):
			point = Vector2(starting_state.x, starting_state.y)
	point = house.safe_position(point)
	player.stand_at(point, data.facing, data.flip_h)
	previous_position = point
	walking_time = 0.0


func _backup() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return true
	var name := "user://backup-%d-%d.json" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	return not FileAccess.file_exists(name) and DirAccess.copy_absolute(SAVE_PATH,name) == OK

func _write(data: Dictionary) -> bool:
	# 先写临时文件，写完再替换正式存档。
	var temp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	var wrote := file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var result := file.get_error()
	file.close()
	if not wrote or result != OK:
		return false
	return DirAccess.rename_absolute(temp_path, SAVE_PATH) == OK


func _save() -> bool:
	if unreadable:
		return false
	walking_time = 0.0
	previous_position = player.global_position
	if not _write(_snapshot()):
		menu.notify_player("保存失败", true)
		return false
	menu.clear_error()
	return true


func _physics_process(delta: float) -> void:
	if unreadable:
		return
	# 走动时每秒存一次，停下的第一帧再存一次。站着不动不写盘。
	if player.global_position != previous_position:
		previous_position = player.global_position
		walking_time += delta
		if walking_time >= SAVE_INTERVAL:
			_save()
	elif walking_time > 0.0:
		_save()


func _on_progress_changed() -> void:
	if _save():
		menu.notify_player("已保存")


func _on_dialogue_changed() -> void:
	menu.shortcut.visible = not dialogue.visible


func _on_menu_opened() -> void:
	var status := "原存档无法读取，自动保存已暂停"
	if _save():
		status = "进度已保存  " + Time.get_time_string_from_system()
	elif not unreadable:
		status = "保存失败，请检查磁盘空间和权限"
	menu.show_progress(status, quest.objective.text)


func _on_reset_requested() -> void:
	# 确认新存档写入成功再重置场景，写入失败时仍可继续游玩。
	if not _backup() or not _write(starting_state):
		menu.show_progress("重置失败，当前进度已保留", quest.objective.text)
		return
	unreadable = false
	_restore(starting_state)
	menu.resume_game()
	menu.notify_player("已重置")
	job.begin.call_deferred()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		if is_node_ready():
			_save()


func _exit_tree() -> void:
	if is_instance_valid(player) and is_instance_valid(quest) and not starting_state.is_empty():
		_save()
