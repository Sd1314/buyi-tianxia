extends RefCounted

const Liu = preload("res://systems/liu_route.gd")
const EXPECTED = [3,4,5,5,6,5,4]
const SIDE_COUNTS = [0,2,3,4,4,4,3]
const CHAPTERS = ["野火","乱世微尘","县邑立足","郡城风云","州域争锋","逐鹿中原","天下归一"]
const PLACES = ["柳溪村","黑风山","安平县","临河郡","朔州","中原","旧都"]
const COMPANIONS = ["石大牛","柳青禾","顾怀安","苏宛","秦铁","马六","阿蛮","周重山","沈青","裴元","墨羽","鹿鸣"]
const ARMORY = {"blade":"刀剑","spear":"长枪","heavy":"重兵","bow":"弓弩"}
var levels: Dictionary = {}
var endings: Dictionary = {}
var issues: Array = []
var loaded := false

static func read_json(path: String, fallback: Variant) -> Variant:
	if not FileAccess.file_exists(path):
		return fallback
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return fallback if data == null else data

func _init() -> void:
	for packed in read_json("res://world/levels.json", []):
		if not packed is Dictionary or not packed.has("id") or levels.has(packed.id):
			issues.append("无效或重复的关卡配置")
			continue
		levels[packed.id] = packed.duplicate(true)
	# A remaster keeps every preexisting identity, quest and story record.
	for chapter in range(1,7):
		var updates: Variant = read_json("res://world/remake/c%d.json" % chapter,{})
		if not updates is Dictionary: continue
		for id in updates:
			if not levels.has(id) or int(levels[id].chapter)!=chapter or not updates[id] is Dictionary:
				issues.append("无效的战场重制："+str(id))
				continue
			var patch: Dictionary = updates[id]
			for key in patch:
				if key not in ["id","chapter","side","opening","closing","choice","recruits"]:
					levels[id][key]=patch[key]
	for file in ["res://story/early.json", "res://story/late.json"]:
		for beat in read_json(file, []):
			if not beat is Dictionary or not beat.has("id"): continue
			if not levels.has(beat.id):
				issues.append("缺少关卡配置：" + str(beat.id))
				continue
			levels[beat.id].merge(beat, true)
	for level in levels.values():
		if not level.has("opening") or not level.has("closing"):
			issues.append("缺少对白：" + str(level.id))
	endings = read_json("res://story/endings.json", {})
	loaded = levels.has("p1")

static func main_ids(c: int) -> Array:
	var result: Array = []
	for i in range(1, EXPECTED[c] + 1):
		result.append("p%d" % i if c == 0 else "c%dm%d" % [c,i])
	return result

static func side_ids(c: int) -> Array:
	var result: Array = []
	for i in range(1, SIDE_COUNTS[c] + 1):
		result.append("c%ds%d" % [c,i])
	return result

func requirement(id: String, state: Dictionary) -> Dictionary:
	if not levels.has(id): return {"ok":false,"reason":"未安装关卡"}
	var level: Dictionary = levels[id]
	var clear: Array = state.get("cleared",[])
	var ch: int = int(level.chapter)
	if id in Liu.INTERNAL:
		return {"ok":Liu.allowed(state,id),"reason":"随第一章行军进入"}
	if id=="p3" and state.get("active","")!=id and state.get(Liu.SOURCE,"")=="p2" and state.get(Liu.ROUTE) in [Liu.RIDGE,Liu.FORD]:
		return {"ok":false,"reason":"须先穿过竹岗或河滩"}
	if id in clear: return {"ok":true,"reason":"可重战"}
	if ch > 0 and main_ids(ch-1).back() not in clear:
		return {"ok":false,"reason":"请先完成上一章"}
	if level.get("side",false):
		var req: Dictionary = {
			"c1s1":["p3"],"c1s2":["c1m3"],"c2s1":["c2m1"],"c2s2":["c2m4"],"c2s3":["c2m4"],
			"c3s1":["c3m1"],"c3s2":["c3m2"],"c3s3":["c3m2"],"c3s4":["c3m3"],
			"c4s1":["c4m3"],"c4s2":["c4m2"],"c4s3":["c4m3"],"c4s4":["c4m2"],
			"c5s1":["c5m1"],"c5s2":["c5m2"],"c5s3":["c5m3"],"c5s4":["c5s1","c5m3"],
			"c6s1":["c6m1"],"c6s2":["c6m2"],"c6s3":["c6m3"],
		}
		for k in req.get(id,[]):
			if k not in clear: return {"ok":false,"reason":"继续推进本章剧情"}
		if id == "c5s4" and (state.get("people",0) < 52 or state.get("fame",0) < 18):
			return {"ok":false,"reason":"民心需达 52，声望需达 18"}
		return {"ok":true,"reason":"支线"}
	var ids := main_ids(ch)
	var pos: int = ids.find(id)
	var prev := []
	if ch == 2:
		if id in ["c2m2","c2m3"]: prev = ["c2m1"]
		elif id == "c2m4": prev = ["c2m2","c2m3"]
		elif pos > 0: prev = [ids[pos-1]]
	elif pos > 0:
		prev = [ids[pos-1]]
	for k in prev:
		if k not in clear: return {"ok":false,"reason":"尚未拔取前置据点"}
	return {"ok":true,"reason":"可出战"}

func unlocked_chapter(state: Dictionary) -> int:
	var clear: Array = state.get("cleared",[])
	for c in range(6,-1,-1):
		if c == 0 or main_ids(c-1).back() in clear: return c
	return 0

func script_for(level: Dictionary, phase: String, flags: Dictionary) -> Array:
	var out: Array = []
	for key in level.get(phase+"_echo", {}):
		if flags.get(key,false): out.append_array(level[phase+"_echo"][key])
	out.append_array(level.get(phase,[]))
	return out
