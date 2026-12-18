extends RefCounted

const VERSION := 1
const PREFIX := "user://buyi_s%d"
const CAP := 28800

static func clean_name(value: String) -> String:
	var name := value.strip_edges().substr(0,10).replace("\n","").replace("\r","").replace("[","").replace("]","")
	return "陈野" if name.is_empty() else name

static func fresh(hero_name: String = "陈野", difficulty: int = 1) -> Dictionary:
	return {"name":clean_name(hero_name),"difficulty":clampi(difficulty,0,2),"cleared":[],"flags":{},"virtue":0,"iron":0,"people":40,"food":20,"coin":10,"iron_ore":0,"fame":0,"xp":0,"friends":{},"companion":"","reserve":"","weapons":["blade","spear"],"unlocked_weapons":["blade"],"build":{},"rel":[],"notes":[],"ending":"","settings":{"music":true,"sound":true,"shake":true,"numbers":true,"auto_attack":false,"low_power":false},"active":"","last":int(Time.get_unix_time_from_system())}

static func path(slot: int) -> String:
	return (PREFIX % slot) + ".json"

static func _read(p: String) -> Dictionary:
	if not FileAccess.file_exists(p): return {}
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(p)) != OK: return {}
	var env: Variant = reader.data
	if not env is Dictionary or env.get("version",0) > VERSION: return {}
	var data: String = str(env.get("body",""))
	if data.sha256_text() != str(env.get("sha","")): return {}
	if reader.parse(data) != OK: return {}
	var parsed: Variant = reader.data
	if not parsed is Dictionary: return {}
	var base := fresh()
	# Later versions may append keys; preserve any existing valid extension fields.
	for k in parsed:
		if base.has(k) and typeof(base[k]) != typeof(parsed[k]):
			if typeof(base[k]) == TYPE_INT and (parsed[k] is float or parsed[k] is int):
				base[k] = int(parsed[k])
			else: continue
		else: base[k] = parsed[k]
	base.name = clean_name(base.name)
	base.difficulty = clampi(int(base.difficulty),0,2)
	return base

static func load_slot(slot: int) -> Dictionary:
	var p := path(slot)
	var data := _read(p)
	return data if not data.is_empty() else _read(p+".backup")

static func write_slot(slot: int, state: Dictionary) -> Error:
	var p := path(slot)
	var data := JSON.stringify(state)
	var env := {"version":VERSION,"sha":data.sha256_text(),"body":data}
	var file := FileAccess.open(p+".new",FileAccess.WRITE)
	if file == null: return FileAccess.get_open_error()
	file.store_string(JSON.stringify(env))
	file.close()
	if _read(p+".new").is_empty(): return ERR_FILE_CORRUPT
	if FileAccess.file_exists(p) and not _read(p).is_empty():
		var cp := DirAccess.copy_absolute(p,p+".backup")
		if cp != OK: return cp
	return DirAccess.rename_absolute(p+".new",p)

static func time_bonus(state: Dictionary) -> int:
	var now := int(Time.get_unix_time_from_system())
	var then := int(state.get("last",now))
	var hours := int(float(clampi(now-then,0,CAP))/3600.0)
	var n := hours * int(state.get("build",{}).get("farm",0)) * 2
	if hours > 0 or now < then:
		state.last = now
		state.food += n
	return n
