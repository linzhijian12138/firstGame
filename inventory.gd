extends Node

const ComputerBuild = preload("res://computer_build.gd")
# 用固定的物品 ID 存档。改中文名、线索和图标，都不会影响旧背包。
const ICONS = preload("res://assets/backpack/items.png")
const COMPUTER_ICON = preload("res://assets/case_quest/glass_case.png")
const PARTS := ["case", "board", "cpu", "cooler", "ram", "gpu", "ssd", "psu"]
const COMPUTER := "computer"
const CAPACITY := 8
const CATALOG := {
	"case": {"name": "海景房机箱", "place": "东边 · 锦鲤池", "clue": "锦鲤池北岸，\n开粉花的树下。", "info": "两面都是玻璃，\n贴膜还没撕。"},
	"board": {"name": "主板", "place": "蓝顶屋 · 卧室", "clue": "罐神说昨晚在卧室拆过。\n进屋靠近家具，按 F 翻找。", "info": "处理器、内存和显卡\n都装在这块板上。"},
	"cpu": {"name": "处理器", "place": "北边 · 龙师傅", "clue": "蜂箱旁的粉头发捡到了。\n他说拿张照片换。", "info": "小小一块，\n比机箱还贵。"},
	"cooler": {"name": "散热器", "place": "西南 · 松林路牌", "clue": "营地往南走，\n松树下有块向左的路牌。", "info": "压在处理器上散热，\n底部已经涂好了硅脂。"},
	"ram": {"name": "内存条", "place": "南边 · 红顶诊所", "clue": "干医生早上好像见过。\n去井边的红顶诊所问问。", "info": "一对内存条，\n金手指上没沾土。"},
	"gpu": {"name": "显卡", "place": "西边 · 玛茜", "clue": "营地找玛茜，赢下剧情赛。\n用 J 出拳、O 踢腿，H 看招。", "info": "两个大风扇。\n难怪罐神拎不动。"},
	"ssd": {"name": "固态硬盘", "place": "西边路牌找驴踢", "clue": "驴踢在路边捡了块固态。\n他就在营地东边的路牌旁。", "info": "给驴踢点了个赞换来的。\n他已经在翻下一条了。"},
	"psu": {"name": "电源", "place": "东南 · 大爷", "clue": "井往东走，找唱歌的大爷。\n手里拿着话筒那个。", "info": "把线都接好，\n再按机箱上的开关。"},
	"computer": {"name": "海景房主机", "info": "风扇转起来了！\n回路口交给悲伤的罐神。"},
}

var items: Array[String] = []
var build := ComputerBuild.new()


static func icon(id: String) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = COMPUTER_ICON if id == COMPUTER else ICONS
	var index := 0 if id == COMPUTER else (8 if id == "bag" else PARTS.find(id))
	frame.region = Rect2(index * 32, 0, 32, 32)
	return frame


func collect(id: String) -> bool:
	if id not in PARTS or id in items or items.size() >= CAPACITY or COMPUTER in items:
		return false
	items.append(id)
	return true


func has_all_parts() -> bool:
	for id in PARTS:
		if id not in items:
			return false
	return true


func assemble() -> bool:
	if not has_all_parts() or not build.complete():
		return false
	# 一次性换成主机，避免存到少了配件却还没拿到主机的中间状态。
	for id in PARTS:
		items.erase(id)
	items.append(COMPUTER)
	build = ComputerBuild.new()
	return true
