extends RefCounted
## Main story encounters are scenes inside seven arcade acts.
## Historic mission IDs remain the keys of saves, script, flags and unlocks.
const World = preload("res://world/catalog.gd")
const Liu = preload("res://systems/liu_route.gd")
const TITLES := [
	"柳溪野火", "黑风拔寨", "安平立足", "临河争渡",
	"朔州压阵", "中原逐鹿", "旧都决战",
]

static func number_for(id: String) -> int:
	if id in Liu.INTERNAL: return 1
	for chapter in World.EXPECTED.size():
		if id in World.main_ids(chapter): return chapter + 1
	return 0

static func title_for(id: String) -> String:
	var act := number_for(id)
	return TITLES[act - 1] if act > 0 else ""

static func size_for(id: String) -> int:
	var act := number_for(id)
	return World.EXPECTED[act - 1] if act > 0 else 0

static func section_for(id: String) -> int:
	if id in Liu.INTERNAL: return 2
	var act := number_for(id)
	return World.main_ids(act - 1).find(id) + 1 if act > 0 else 0

static func is_end(id: String) -> bool:
	var count := size_for(id)
	return count > 0 and section_for(id) == count

static func same_act(from_id: String, to_id: String) -> bool:
	var act := number_for(from_id)
	return act > 0 and act == number_for(to_id)
