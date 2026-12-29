extends RefCounted

# 生活物品与唯一的任务物件分开存放，取放食物不会影响装机进度。
const LIST := {
	"rice": ["大米", "食材", 0, 0],
	"tomato": ["番茄", "食材", 8, 1],
	"egg": ["鸡蛋", "食材", 0, 0],
	"herb": ["小葱", "食材", 0, 0],
	"apple": ["苹果", "水果", 18, 5],
	"milk": ["牛奶", "饮品", 14, 10],
	"fried": ["葱花蛋炒饭", "主食", 56, 25],
	"soup": ["番茄蛋汤", "汤品", 34, 18],
	"porridge": ["牛奶粥", "早餐", 44, 22],
	"juice": ["苹果奶昔", "饮品", 30, 32],
	"towel": ["棉毛巾", "用品", 0, 0],
	"soap": ["香皂", "用品", 0, 0],
	"flower": ["雏菊", "礼物", 0, 0],
}
const INITIAL := {"bag": {"apple": 2, "towel": 1}, "Fridge": {"egg": 4, "milk": 3, "tomato": 3, "rice": 4, "herb": 2}, "WardrobeC": {"soap": 2}, "Cartons": {"flower": 1}}

static func valid(stock: Variant) -> bool:
	if not stock is Dictionary:
		return false
	for id in stock:
		if id not in LIST or typeof(stock[id]) not in [TYPE_INT, TYPE_FLOAT]:
			return false
		if not is_finite(stock[id]) or stock[id] < 1 or stock[id] > 9999 or int(stock[id]) != stock[id]:
			return false
	return true

static func change(stock: Dictionary, id: String, amount: int) -> void:
	var n := int(stock.get(id, 0)) + amount
	if n <= 0:
		stock.erase(id)
	else:
		stock[id] = mini(n, 9999)
