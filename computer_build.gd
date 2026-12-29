extends RefCounted

# 机箱已经摆在桌上。主板与电源都能直接装，散热器要盖在处理器上。
const PARTS := ["board", "cpu", "ram", "cooler", "ssd", "gpu", "psu"]
const REQUIRES := {
	"cpu": "board",
	"ram": "board",
	"ssd": "board",
	"gpu": "board",
	"cooler": "cpu",
}

var installed: Array[String] = []


func missing_support(part: String) -> String:
	var support: String = REQUIRES.get(part, "")
	return "" if support in installed else support


func install(part: String, slot: String) -> bool:
	if part != slot or part not in PARTS or part in installed:
		return false
	if not missing_support(part).is_empty():
		return false
	installed.append(part)
	return true


func complete() -> bool:
	return installed.size() == PARTS.size()


# 沿原顺序检查旧记录，拒绝重复、未知或跳过前置步骤的配件。
func load_partial(parts: Variant) -> bool:
	if not parts is Array or parts.size() >= PARTS.size():
		return false
	installed.clear()
	for id in parts:
		if not id is String or not install(id, id):
			installed.clear()
			return false
	return true
