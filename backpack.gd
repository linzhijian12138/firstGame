extends CanvasLayer

const Inventory = preload("res://inventory.gd")
const Quest = preload("res://case_quest.gd")
const SLOT = preload("res://item_slot.tscn")
const FRAMES = preload("res://assets/backpack/slots.png")
const BUTTONS = preload("res://assets/save/buttons.png")
const AssemblyGame = preload("res://assembly_game.gd")

@export var quest: Quest
@export var dialogue: CanvasLayer

@onready var inventory := quest.inventory
@onready var overlay: ColorRect = $Overlay
@onready var page: TextureRect = $Overlay/Page
@onready var slots: GridContainer = $Overlay/Page/Slots
@onready var meter: HBoxContainer = $Overlay/Page/Meter
@onready var action: TextureButton = $Overlay/Page/Action
@onready var preview: TextureRect = $Overlay/Page/Preview
@onready var assembly: AssemblyGame = $Overlay/AssemblyGame
@onready var toast: TextureRect = $Toast

var selected := 0
var toast_time := 0.0



func _ready() -> void:
	preload("res://ui.gd").button(page, Rect2(519,29,208,54), "生活物品    I", _open_items, true)
	$Shortcut/Icon.texture = Inventory.icon("bag")
	$Overlay/Page/Bag.texture = $Shortcut/Icon.texture
	$Shortcut.pressed.connect(_open)
	$Overlay/Page/Close.pressed.connect(_close)
	action.pressed.connect(_act)
	assembly.leave.connect(_on_assembly_closed)
	quest.accepted.connect(_on_accepted)
	quest.collected.connect(_on_collected)
	for index in Inventory.CAPACITY:
		var slot := SLOT.instantiate() as TextureButton
		slots.add_child(slot)
		slot.pressed.connect(_select.bind(index))
		var segment := ColorRect.new()
		segment.custom_minimum_size = Vector2(25, 15)
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.add_child(segment)


func _process(delta: float) -> void:
	var exploring := not dialogue.visible and not get_tree().paused
	$Shortcut.visible = exploring
	if toast_time > 0.0:
		toast_time -= delta
		toast.modulate.a = clampf(toast_time * 4.0, 0.0, 1.0)
		toast.position.y = 505.0 + 15.0 * maxf(0, (toast_time - 1.45) / 0.15)
	toast.visible = toast_time > 0.0 and exploring


func _on_accepted() -> void:
	$Toast/Icon.texture = Inventory.icon("bag")
	$Toast/Text.text = "按 B 可以换一条线索"
	toast_time = 3.0


func _on_collected(id: String) -> void:
	$Toast/Icon.texture = Inventory.icon(id)
	$Toast/Text.text = Inventory.CATALOG[id].name + "  已放入背包"
	toast_time = 1.6


func _unhandled_input(event: InputEvent) -> void:
	if assembly.visible:
		return
	if overlay.visible and event is InputEventKey and event.pressed and event.keycode == KEY_I:
		get_viewport().set_input_as_handled()
		_open_items()
		return
	if overlay.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("backpack"):
			_close()
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			_act()
		elif event.is_action_pressed("move_left"):
			_select(wrapi(selected - 1, 0, Inventory.CAPACITY))
		elif event.is_action_pressed("move_right"):
			_select(wrapi(selected + 1, 0, Inventory.CAPACITY))
		elif event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
			_select((selected + slots.columns) % Inventory.CAPACITY)
		else:
			return
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("backpack") and not get_tree().paused and not dialogue.visible:
		get_viewport().set_input_as_handled()
		_open()


func _open_items() -> void:
	_close()
	get_node("../Life").open_bag()

func _open() -> void:
	if get_tree().paused or dialogue.visible:
		return
	Settings.fx("ui",0.96)
	get_tree().paused = true
	toast_time = 0.0
	overlay.show()
	selected = 0
	if quest.stage == Quest.Stage.SEARCH:
		selected = Inventory.PARTS.find(quest.tracked) if quest.tracked != "" else _first_missing()
	elif quest.stage == Quest.Stage.READY:
		selected = -1
	_refresh()


func _close() -> void:
	overlay.hide()
	get_tree().paused = false


func _first_missing() -> int:
	for i in Inventory.PARTS.size():
		if Inventory.PARTS[i] not in inventory.items:
			return i
	return 0


func _select(index: int) -> void:
	if quest.stage not in [Quest.Stage.SEARCH, Quest.Stage.READY]:
		return
	selected = index
	_refresh()


func _act() -> void:
	Settings.fx("ui",1.14)
	if assembly.visible:
		return
	match quest.stage:
		Quest.Stage.SEARCH:
			var id: String = Inventory.PARTS[selected]
			if id in inventory.items:
				_select(_first_missing())
				return
			quest.track(id)
			_close()
		Quest.Stage.READY:
			var job=get_node("../FirstDay")
			if not job.inside or job.places.desk.global_position.distance_to(job.hero.global_position)>140:
				_close()
				get_node("../Life").say("回公司，靠近 07 号工位按 E。",4)
				return
			work()
		Quest.Stage.DONE:
			page.hide()
			assembly.start(quest, quest.stage != Quest.Stage.READY)
		_:
			_close()


func _refresh() -> void:
	var checklist := quest.stage in [Quest.Stage.SEARCH, Quest.Stage.READY]
	$Overlay/Page/Heading.text = "装机清单" if checklist else "任务物品"
	$Overlay/Page/Counter.text = "%d / %d" % [inventory.items.size(), Inventory.CAPACITY]
	$Overlay/Page/Hint.text = "方向键或点击选择配件     ·     B 关闭背包" if checklist else "按 B 或 Esc 返回地图"
	for i in Inventory.CAPACITY:
		var id: String = ""
		if checklist:
			id = Inventory.PARTS[i]
		elif i < inventory.items.size():
			id = inventory.items[i]
		var owned := id in inventory.items
		var active := selected == i and not id.is_empty()
		var slot: TextureButton = slots.get_child(i)
		slot.disabled = not checklist
		slot.texture_normal = _frame(FRAMES, Rect2((int(owned) + 2 * int(active)) * 42, 0, 42, 46))
		slot.texture_hover = _frame(FRAMES, Rect2((int(owned) + 2) * 42, 0, 42, 46))
		slot.get_node("Icon").texture = Inventory.icon(id) if id != "" else null
		slot.get_node("Icon").modulate = Color.WHITE if owned else Color(0.59, 0.47, 0.34, 0.34)
		slot.get_node("Title").text = Inventory.CATALOG[id].name if id != "" else ""
		slot.get_node("Title").modulate.a = 1.0 if owned or active else 0.7
		meter.get_child(i).color = Color("23836a") if i < inventory.items.size() else Color("e5c280")
	_update_detail()


func _update_detail() -> void:
	match quest.stage:
		Quest.Stage.OFFER:
			_detail("bag", "新员工报到", "去流影传媒领工牌，\n再看看靠窗的工位。", "返回地图")
		Quest.Stage.SEARCH:
			var id: String = Inventory.PARTS[selected]
			var part: Dictionary = Inventory.CATALOG[id]
			if id in inventory.items:
				_detail(id, part.name + "  ·  已找到", part.info, "查看缺件")
			else:
				var caption := "取消追踪" if id == quest.tracked else "追踪配件"
				_detail(id, part.name + "  ·  未找到", quest.clue_for(id), caption)
		Quest.Stage.READY:
			if selected < 0:
				var count := inventory.build.installed.size()
				if count > 0:
					_detail("case", "已安装 %d / 7" % count, "装到一半，进度还在。\n回 07 号工位接着装。", "继续装机")
				else:
					_detail("case", "配件已集齐", "回公司，到靠窗的 07 号工位。\n走近按 E 装机。", "开始装机")
			else:
				var id: String = Inventory.PARTS[selected]
				_detail(id, Inventory.CATALOG[id].name, Inventory.CATALOG[id].info, "组装电脑")
		Quest.Stage.DONE:
			_detail("computer", "海景房已点亮", "招聘片的素材到了。\n练习装机不影响这台电脑。", "装机练习")


func work():
	if quest.stage!=Quest.Stage.READY:return
	get_tree().paused=true
	selected=-1
	overlay.show()
	page.hide()
	assembly.start(quest,false)


func _detail(id: String, title: String, description: String, caption: String) -> void:
	preview.texture = Inventory.icon(id)
	$Overlay/Page/Name.text = title
	$Overlay/Page/Detail.text = description
	action.texture_normal = _frame(BUTTONS, Rect2(0, 0, 78, 22))
	action.texture_hover = _frame(BUTTONS, Rect2(0, 22, 78, 22))
	$Overlay/Page/Action/Text.text = "E    " + caption


func _frame(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = texture
	part.region = region
	return part



func _on_assembly_closed(to_map: bool) -> void:
	page.show()
	if to_map:
		_close()
	else:
		selected = -1 if quest.stage == Quest.Stage.READY else 0
		_refresh()
