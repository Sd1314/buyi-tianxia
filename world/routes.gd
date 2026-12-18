extends RefCounted
## A route is fixed when a battle is entered, including a resume/retry.
## Never mutate the catalogue: another slot may make the opposite decision.
## When both dock & warehouse have fallen, preserve their original order on replay.

static func _earlier(cleared: Array, other: String, current: String) -> bool:
	var previous: int = cleared.find(other)
	var here: int = cleared.find(current)
	return previous >= 0 and (here == -1 or previous < here)

static func _withdraw(stage: Dictionary, room: int, who: String) -> void:
	var rooms: Array = stage.get("waves",[])
	if room < 0 or room >= rooms.size(): return
	var wave: Array = rooms[room]
	if wave.size() < 2: return
	for i in range(wave.size()):
		if str(wave[i].get("id","")) == who:
			wave.remove_at(i)
			return

static func prepare(level: Dictionary, flags: Array, cleared: Array) -> Dictionary:
	var stage: Dictionary = level.duplicate(true)
	var key: String = str(stage.get("id", ""))
	stage.solo = false
	stage.route_label = ""
	var variants: Dictionary = stage.get("variants", {})
	for flag in variants:
		if flag in flags:
			stage.merge(variants[flag], true)
			break
	stage.erase("variants")
	match key:
		"c2m2":
			if _earlier(cleared,"c2m3",key):
				_withdraw(stage,1,"fire")
				stage.route_label = "南仓已稳 · 港口少一队纵火人"
		"c2m3":
			if _earlier(cleared,"c2m2",key):
				_withdraw(stage,0,"crossbow")
				stage.route_label = "渡船已收 · 县尉的弩手未能过河"
		"c3m4":
			if stage.route_label.is_empty():
				stage.route_label = "正面强攻 · 破两座绞盘车"
		"c4m4":
			if _earlier(cleared,"c4s3",key):
				stage.guard_hp = 280
				stage.route_label = "医馆已保 · 药车更耐久" + ("，骑兵援路已断" if "seize_pass" in flags else "")
		"c5m4":
			if _earlier(cleared,"c5s2",key):
				_withdraw(stage,2,"crossbow")
				stage.route_label = "敛兵场已破 · 巷口伏弩撤走"
		"c6m4":
			if _earlier(cleared,"c6s3",key):
				_withdraw(stage,1,"crossbow")
				stage.route_label = "柳溪乡勇来援 · 替你拦住近卫弩手"
	return stage
