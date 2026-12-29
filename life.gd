extends Node

signal changed
signal activity(kind: String)
const UI = preload("res://ui.gd")
const Goods = preload("res://goods.gd")
var stores: Dictionary = Goods.INITIAL.duplicate(true)
var storage := ""
var view := CanvasLayer.new()
var hud := CanvasLayer.new()
var toast: Control
var note: Label
var remaining := 0.0
var clock := preload("res://day_cycle.gd").new()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hud.layer = 8
	view.layer = 17
	add_child(hud)
	add_child(view)
	toast = UI.panel(hud, Rect2(351, 528, 450, 56))
	note = UI.label(toast, Rect2(12, 6, 426, 44), "", 18, UI.PAPER, true)
	toast.hide()
	view.hide()
	add_child(clock)
	activity.connect(_on_activity)

func _on_activity(action: String) -> void:
	if action == "睡觉":
		clock.sleep()

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	remaining -= delta
	toast.visible = remaining > 0 and not $"../Player/TalkRange/DialogueBox".visible

func say(message: String, duration := 2.0) -> void:
	note.text = message
	remaining = duration
	toast.show()

func snapshot() -> Dictionary:
	return {"minutes": clock.total, "stores": stores.duplicate(true)}

func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var minutes: Variant = data.get("minutes", clock.START)
	if typeof(minutes) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(minutes) or minutes < 0 or minutes > 1e10:
		return false
	var stock: Variant = data.get("stores", Goods.INITIAL)
	if not stock is Dictionary or not stock.has("bag"):
		return false
	for id in stock:
		if not Goods.valid(stock[id]):
			return false
	return true

func restore(data: Dictionary) -> void:
	remaining = 0
	clock.total = data.get("minutes", clock.START)
	clock.refresh()
	toast.hide()
	stores = data.get("stores", Goods.INITIAL).duplicate(true)

func _input(event: InputEvent) -> void:
	if view.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("backpack")):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	UI.clear(view)
	view.hide()
	get_tree().paused = false
	storage = ""

func open_storage(id: String) -> void:
	storage = id
	if not stores.has(id):
		stores[id] = {}
	view.show()
	get_tree().paused = true
	_draw_storage()
	var page := view.get_child(1) as Control
	page.position.y += 24
	create_tween().tween_property(page, "position:y", 65.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _draw_storage() -> void:
	UI.clear(view)
	UI.fill(view, Rect2(0, 0, 1152, 648), "19152ac5")
	var cold := storage == "Fridge"
	var page := UI.panel(view, Rect2(142, 65, 868, 518))
	UI.label(page, Rect2(36, 14, 660, 48), ("冰箱   /   食品冷藏" if cold else "收纳柜   /   " + str(get_parent().get_node("House").room.actions.zone(storage))), 25, UI.GOLD)
	UI.button(page, Rect2(718, 18, 125, 42), "关闭   E", close)
	for side in 2:
		var x := 28 + side * 416
		UI.fill(page, Rect2(x, 76, 396, 366), "133639")
		UI.label(page, Rect2(x + 12, 78, 350, 36), "随身物品   →   存入" if side == 0 else "柜内物品   →   取出", 18, UI.MINT)
		var source: Dictionary = stores.bag if side == 0 else stores[storage]
		var n := 0
		for id in Goods.LIST:
			if not source.has(id):
				continue
			var rect := Rect2(x + 10 + (n % 2) * 191, 119 + floori(n / 2.0) * 45, 185, 41)
			UI.button(page, rect, "%s  × %d" % [Goods.LIST[id][0], source[id]], transfer.bind(id, side))
			n += 1
		if n == 0:
			UI.label(page, Rect2(x, 182, 396, 80), "空空的", 20, "82b29f", true)
	UI.label(page, Rect2(28, 453, 806, 40), "点击移动一件    ·    按住 Shift 移动整叠    ·    " + ("冰箱只收食物和食材" if cold else "电脑配件单独保管"), 17, UI.PAPER, true)

func transfer(id: String, side: int) -> void:
	var src: Dictionary = stores.bag if side == 0 else stores[storage]
	var dst: Dictionary = stores[storage] if side == 0 else stores.bag
	if not src.has(id):
		return
	if storage == "Fridge" and side == 0 and Goods.LIST[id][1] in ["用品", "礼物"]:
		var hint: Label = view.get_child(1).get_child(-1)
		hint.text = "冰箱里只放吃的，试试卧室的柜子吧。"
		return
	var count := int(src[id]) if Input.is_key_pressed(KEY_SHIFT) else 1
	count = mini(count, 9999 - int(dst.get(id, 0)))
	Goods.change(src, id, -count)
	Goods.change(dst, id, count)
	changed.emit()
	_draw_storage()
