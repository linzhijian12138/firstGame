extends Area2D

signal talk_started(speaker_position: Vector2)
signal talk_finished

const NPC = preload("res://npc.gd")
const Pickup = preload("res://pickup.gd")
const UsePoint = preload("res://use_point.gd")

var speaker: StaticBody2D
var page := 0
var locked := false
var choices: Array[StaticBody2D] = []
var chosen: StaticBody2D
var picked_at: Vector2

@onready var box: CanvasLayer = $DialogueBox
@onready var panel: Control = $DialogueBox/Panel


func _physics_process(_delta: float) -> void:
	if locked:
		return
	# 交谈途中锁定当前角色。场景移除角色时也要恢复玩家控制。
	if box.visible:
		if not is_instance_valid(speaker) or not overlaps_body(speaker):
			_close()
		return

	# 同一个 E 键只交互一次。人物和物品都在范围内时选最近的目标。
	var nearest: StaticBody2D
	choices.clear()
	for body in get_overlapping_bodies():
		# 拾取后，物理查询可能还会短暂返回上一帧的对象。
		if not body.get_collision_layer_value(3):
			continue
		if body is UsePoint and not body.can_reach(global_position):
			continue
		if body is not UsePoint and body is not Pickup and (body is not NPC or body.lines.is_empty()):
			continue
		choices.append(body)
		if nearest == null or _distance_squared(body) < _distance_squared(nearest):
			nearest = body

	# 同处一个狭小房间时，Tab 可以明确选中椅子旁的住户或床头灯。
	if is_instance_valid(chosen) and chosen in choices and picked_at.distance_to(global_position)<28:
		nearest = chosen
	else:
		chosen = null
	if speaker != nearest:
		if is_instance_valid(speaker):
			speaker.show_prompt(false)
		speaker = nearest
		if speaker != null:
			speaker.show_prompt(true)


func _distance_squared(target: StaticBody2D) -> float:
	if target is UsePoint and target.name in ["Door","Exit","SideExit"] and global_position.distance_to(target.global_position) < 85:
		# NPC 进出门的短暂重叠不应抢走门把手。需要交谈仍然可以按 Tab。
		return 0
	if target is NPC and global_position.distance_to(target.global_position) < 80:
		return global_position.distance_squared_to(target.global_position) * 0.45
	if target is UsePoint and target.name == "Switch":
		# 显示器比椅背更靠后。站在桌旁时优先触及开关，坐椅前方仍然能坐下。
		var offset := global_position - target.global_position
		return offset.length_squared() * (0.36 if offset.y < 50.0 else 1.0)
	if target is UsePoint and not target.edge.is_empty():
		var distance: float = target.distance_to_surface(global_position) + 32.0
		return distance * distance
	return global_position.distance_squared_to(target.global_position)


func _unhandled_input(event: InputEvent) -> void:
	if not locked and not box.visible and event is InputEventKey and event.keycode==KEY_TAB and event.pressed and not event.echo and choices.size()>1:
		get_viewport().set_input_as_handled()
		picked_at = global_position
		chosen = choices[(choices.find(speaker)+1)%choices.size()]
		if is_instance_valid(chosen) and is_instance_valid(speaker):
			speaker.show_prompt(false)
			speaker = chosen
			speaker.show_prompt(true)
		return
	if box.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
	elif event.is_action_pressed("interact") and is_instance_valid(speaker):
		get_viewport().set_input_as_handled()
		if speaker is UsePoint:
			speaker.activated.emit()
			return
		if speaker is Pickup:
			speaker.pick_up()
			speaker = null
			return
		if not box.visible:
			page = 0
			speaker.meeting.emit()
			speaker.show_prompt(false, true)
			talk_started.emit(speaker.global_position)
			panel.get_node("Name").text = speaker.speaker_name
			panel.get_node("Portrait").texture = speaker.portrait
			box.show()
		else:
			page += 1
		if page >= speaker.lines.size():
			var npc := speaker as NPC
			_close()
			npc.dialogue_completed.emit()
		else:
			_show_page()


func clear_target() -> void:
	choices.clear()
	chosen = null
	if is_instance_valid(speaker):
		speaker.show_prompt(false)
	speaker = null


func _show_page() -> void:
	var count: int = speaker.lines.size()
	panel.get_node("Text").text = speaker.lines[page]
	var who := 0 if speaker.name == "Roommate" else 1
	var social = get_node("../../Life").neighbours
	panel.get_node("Page").text = "%d / %d    好感 %d" % [page + 1, count, social.friends[who].bond]
	Settings.fx("ui",1.0 + page * 0.06)
	panel.get_node("Next").text = speaker.last_action if page == count - 1 else "继续"


func _close() -> void:
	box.hide()
	var nearby := is_instance_valid(speaker) and overlaps_body(speaker)
	if is_instance_valid(speaker):
		speaker.show_prompt(nearby)
	if not nearby:
		speaker = null
	talk_finished.emit()
