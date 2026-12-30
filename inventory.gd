extends Node

const ComputerBuild = preload("res://computer_build.gd")
# 用固定的物品 ID 存档。改中文名、线索和图标，都不会影响旧背包。
const ICONS = preload("res://assets/backpack/items.png")
const COMPUTER_ICON = preload("res://assets/case_quest/glass_case.png")
const PARTS := ["case", "board", "cpu", "cooler", "ram", "gpu", "ssd", "psu"]
const COMPUTER := "computer"
const CAPACITY := 8
const CATALOG := {
	"case": {"name": "海景房机箱", "place": "东边 · 锦鲤池", "clue": "群里那张图拍的是锦鲤池北岸。\n白机箱就在粉花树底下。", "info": "玻璃没碎。\n工位号还贴在上面。"},
	"board": {"name": "主板", "place": "公司 · 器材区", "clue": "主板前两天送修了。\n去公司器材架翻翻单子。", "info": "还好送修了。\n要不还得多跑一趟。"},
	"cpu": {"name": "处理器", "place": "北边 · 龙师傅", "clue": "蜂箱边上找龙师傅。\n听说他捡了块 U。", "info": "拿张照片换的。\n他又问我还有没有。"},
	"cooler": {"name": "散热器", "place": "公司东边 · 回收箱", "clue": "出公司往右走。\n纸箱旁边露出来个大风扇。", "info": "底下还贴着层膜。\n装上去之前得撕掉。"},
	"ram": {"name": "内存条", "place": "南边 · 红顶诊所", "clue": "干医生说上班路上见过。\n去井边那家红顶诊所问他。", "info": "两根都在。\n下回问路换个人问。"},
	"gpu": {"name": "显卡", "place": "西边 · 玛茜", "clue": "玛茜早上捡了张显卡。\n去西边营地问问他。", "info": "背面贴着 07。\n柚子还在群里问谁有原声。"},
	"ssd": {"name": "固态硬盘", "place": "西边路牌 · 驴踢", "clue": "驴踢捡着块固态。\n他在营地东边的路牌底下。", "info": "看了十三秒，点了个赞。\n他又发了一条。"},
	"psu": {"name": "电源", "place": "锦鲤池 · 大老吴", "clue": "大老吴在锦鲤池东岸钓鱼。\n他凳子底下放了个电源。", "info": "两节南孚换来的。\n还粘着两根草。"},
	"computer": {"name": "海景房主机", "info": "总算能剪片子了。\n文件夹叫「招聘片_素材」。"},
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
