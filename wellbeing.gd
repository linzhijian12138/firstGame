extends Control

const UI = preload("res://ui.gd")
const DEFAULT := [84.0, 92.0, 88.0]
const TAGS := ["饱腹", "体力", "清洁"]
const COLORS := ["ffa85e","9be477","6fdaf5"]
const PRODUCE := {"GardenA1":"herb","GardenA2":"tomato","GardenB1":"apple","GardenB2":"flower","GardenC":"herb","GardenD":"tomato","GardenE":"herb","Market":"rice","Camp":"egg"}
var values: Array = DEFAULT.duplicate()
var harvested := {}
var life: Node
var actor: CharacterBody2D
var last_values := Vector3i.ZERO

func setup(owner_node: Node) -> void:
	life = owner_node
	actor = life.get_node("../Player")
	life.clock.advanced.connect(_advance)
	UI.attach(self, life.hud, Rect2(780,580,350,49))
	UI.panel(self,Rect2(0,0,350,49))
	var bars := Control.new()
	bars.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bars)
	bars.draw.connect(_draw_stats.bind(bars))
	for i in 3:
		UI.label(self,Rect2(17+i*109,6,42,35),TAGS[i],15)
	_add_basket("Market", Vector2(867, 910))
	_add_basket("Camp", Vector2(-486, 386))

func _add_basket(id: String, at: Vector2) -> void:
	var box := preload("res://use_point.tscn").instantiate()
	box.name = id
	box.action = "领菜"
	box.position = at
	box.hint_offset = Vector2(0,-123)
	box.draw.connect(_basket.bind(box))
	box.activated.connect(pick.bind(id))
	life.get_parent().add_child.call_deferred(box)

func _basket(box: Node2D) -> void:
	for layer in [[-36,-34,72,34,"542536"],[-32,-30,64,25,"b3552e"],[-28,-38,56,12,"512230"],[-36,-28,72,8,"ffbe61"],[-32,-12,64,4,"ef9543"]]:
		box.draw_rect(Rect2(layer[0],layer[1],layer[2],layer[3]),Color(layer[4]))
	var index := 0
	for id in (["herb","rice","milk"] if box.name=="Market" else ["apple","egg","tomato"]):
		var left := -42 + index*22
		box.draw_texture_rect(preload("res://kitchen_art.gd").icon(id),Rect2(left,-57,36,36),false)
		index += 1

func _draw_stats(bars: Control) -> void:
	for i in 3:
		var x := 57 + i*109
		bars.draw_rect(Rect2(x,18,57,14),Color("0c3336"))
		bars.draw_rect(Rect2(x+2,20,roundf(53.0*values[i]/100.0),10),Color(COLORS[i] if values[i] > 20 else "ff7161"))

func _advance(minutes: float, slept: bool) -> void:
	var moving := actor.velocity.length() > 1.0 and actor.get_position_delta().length() > 0.25
	var seated: bool = Travel.indoors and life.get_node("../House").room.actions.resting
	if slept:
		adjust(-minf(26, minutes*0.04), 95, -6)
	else:
		adjust(-minutes*0.054, minutes*(0.62 if seated else -0.022), -minutes*0.031)
		if moving:
			adjust(-minutes*0.048, -minutes*0.10, -minutes*0.072)

func adjust(food: float, energy: float, clean: float) -> void:
	values[0] = clampf(values[0]+food,0,100)
	values[1] = clampf(values[1]+energy,0,100)
	values[2] = clampf(values[2]+clean,0,100)
	var rounded := Vector3i(roundi(values[0]),roundi(values[1]),roundi(values[2]))
	if rounded == last_values:
		return
	last_values = rounded
	get_child(1).queue_redraw()
	# 状态低时稍微走慢些，始终可以走回家恢复。
	actor.speed = actor.WALK_SPEED * (0.82 if values[0]<12 or values[1]<10 else 1.0)

func apply(action: String) -> void:
	match action:
		"洗手":
			if life.stores.bag.has("soap"):
				life.Goods.change(life.stores.bag,"soap",-1)
				adjust(0,0,42)
				life.say("用了香皂，手上还有柠檬味。")
			else:
				adjust(0,0,18)
		"如厕": adjust(0,5,-4)
		"泡澡", "冲澡": adjust(-1,15,100)
		"洗衣","烘干": adjust(-1,-2,12)
		"喝茶": adjust(0,7,0)
		"看书": adjust(-1,4,0)
		"下厨","工作": adjust(-4,-6,-3)
		"用餐": life.open_bag()
		_: return
	life.changed.emit()

func pick(id: String) -> void:
	if harvested.get(id,-1) == life.clock.day:
		life.say("今天已经拿过了，明早再来吧。")
		return
	harvested[id] = life.clock.day
	var items: Dictionary = {PRODUCE[id]:2}
	if id == "Market":
		items = {"rice":3,"milk":2,"herb":2}
	elif id == "Camp":
		items = {"egg":3,"tomato":2,"apple":2}
	var text := PackedStringArray()
	for key in items:
		life.Goods.change(life.stores.bag,key,items[key])
		text.append("%s × %d" % [life.Goods.LIST[key][0],items[key]])
	life.say("   ".join(text))
	adjust(-1,-2,-1)
	life.changed.emit()

func valid(data: Dictionary) -> bool:
	var saved: Variant = data.get("needs", DEFAULT)
	if not saved is Array or saved.size()!=3:
		return false
	for n in saved:
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n < 0 or n > 100:
			return false
	var days: Variant = data.get("harvest",{})
	if not days is Dictionary:
		return false
	for id in days:
		if not id in PRODUCE or typeof(days[id]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(days[id]):
			return false
	return true
