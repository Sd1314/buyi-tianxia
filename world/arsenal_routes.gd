extends RefCounted
## Optional battlefield discoveries. Coordinates are world-space foot positions,
## not camera positions or wave numbers. The campaign catalogue stays immutable:
## a checkpoint can contain a suffix of its waves without renumbering any loot.

# A chapter's final stage, not any boss-shaped enemy, awards its trophy.
const BOSS := {
	"p3":"blade_1", "c1m4":"heavy_1", "c2m5":"bow_2", "c3m5":"armor_5",
	"c4m6":"spear_3", "c5m5":"heavy_3", "c6m4":"armor_6",
}
const TROPHY_HINTS := {
	"p3":"前哨 · 胜跛脚七", "c1m4":"聚义厅 · 胜熊霸",
	"c2m5":"夜审 · 胜钱满仓", "c3m5":"符水法坛 · 胜韩宝",
	"c4m6":"白马台 · 胜吕骁", "c5m5":"前殿 · 胜梁崇",
	"c6m4":"王都宫门 · 胜梁崇",
}

# One optional deed in each act. Keep the condition and the clue together so
# the armory can give directions before a player sets out to look for it.
const SECRETS := {
	"p2":   {"x":1834, "y":223, "gear":"armor_1", "rule":"shade",
		"site":"三岔口", "hint":"岔口走上路"},
	"c1m3": {"x":790, "y":280, "gear":"armor_2", "rule":"winch",
		"site":"外门", "hint":"按交互拔金桩"},
	"c2m2": {"x":2170, "y":225, "gear":"spear_1", "rule":"cargo",
		"site":"解缆处", "hint":"粮车保住八成"},
	"c3m3": {"x":1490, "y":224, "gear":"blade_2", "rule":"timed",
		"site":"戏楼后街", "hint":"25秒内开匣"},
	"c4m3": {"x":2250, "y":224, "gear":"armor_3", "rule":"shield",
		"site":"断魂峡", "hint":"破盾役的防"},
	"c5m4": {"x":2304, "y":284, "gear":"armor_4", "rule":"elite",
		"site":"夹城马道", "hint":"破虎贲的防"},
	"c6m2": {"x":1318, "y":224, "gear":"blade_3", "rule":"turn",
		"site":"灯影巷", "hint":"面朝左按交互"},
}

# Four side paths hide permanent equipment. The other caches are one-shots:
# try them on a regular wave, or save a late find until the chapter duel.
const CACHES := {
	"c1s2":[{"x":1812, "y":282, "gear":"bow_1", "site":"织女径", "hint":"坡下灯对面"}],
	"c2s3":[{"x":1780, "y":282, "gear":"heavy_2", "site":"西山私矿", "hint":"矿筐下方"}],
	"c3s1":[{"x":1414, "y":280, "gear":"spear_2", "site":"失马湾", "hint":"断缰绳下方"}],
	"c5s4":[{"x":1110, "y":220, "gear":"bow_3", "site":"旧王陵", "hint":"石门过后靠上"}],
	"p2":  [{"x":1000, "y":278, "item":"heal", "hint":"头道弯的粥还热"}],
	"p3":  [{"x":2136, "y":272, "item":"rage", "hint":"擂鼓闯前哨"}],
	"c1m3":[{"x":1824, "y":280, "item":"ward", "hint":"守门人留下的印"}],
	"c1m4":[{"x":2408, "y":280, "item":"frost", "hint":"给熊霸降降火"}],
	"c2m2":[{"x":1204, "y":281, "item":"flame", "hint":"船家收起的火符"}],
	"c2m5":[{"x":2484, "y":227, "item":"ward", "hint":"公堂上也要护身"}],
	"c3m3":[{"x":1898, "y":279, "item":"heal", "hint":"散场前垫垫肚子"}],
	"c3m5":[{"x":1822, "y":280, "item":"flame", "hint":"随饼送一张火符"}],
	"c4m3":[{"x":874, "y":274, "item":"rage", "hint":"鼓声比雪声响"}],
	"c4m6":[{"x":1920, "y":281, "item":"frost", "hint":"叫快马慢半步"}],
	"c5m4":[{"x":1458, "y":226, "item":"flame", "hint":"马夫藏的火符"}],
	"c5m5":[{"x":1778, "y":280, "item":"rage", "hint":"前殿再擂鼓"}],
	"c6m2":[{"x":2064, "y":282, "item":"heal", "hint":"街坊留了碗粥"}],
	"c6m4":[{"x":1960, "y":222, "item":"ward", "hint":"全村的手印"}],
}

static func boss_drop(stage_id: String) -> String:
	return str(BOSS.get(stage_id, ""))

static func source_for(gear: String) -> String:
	if gear.is_empty(): return ""
	for id in BOSS:
		if BOSS[id] == gear: return str(TROPHY_HINTS[id])
	for secret in SECRETS.values():
		if secret.gear == gear: return secret.site + " · " + secret.hint
	for batch in CACHES.values():
		for cache in batch:
			if cache.get("gear","") == gear: return cache.site + " · " + cache.hint
	return ""

static func points(stage_id: String) -> Array:
	var result: Array = []
	for cache in CACHES.get(stage_id, []):
		result.append(_point(stage_id, cache, "cache"))
	if SECRETS.has(stage_id):
		result.append(_point(stage_id, SECRETS[stage_id], "secret"))
	result.sort_custom(func(a, b): return a.x < b.x)
	return result

static func _point(stage_id: String, data: Dictionary, kind: String) -> Dictionary:
	var point := data.duplicate(true)
	point.merge({"gear":"", "item":"", "rule":"free"})
	point.kind = kind
	point.key = stage_id + ":" + (point.item if point.gear.is_empty() else point.gear)
	return point

# The runtime owns proximity, interaction, spent keys and checkpoint snapshots.
# Only real shield / tiger-guard breaks count, not kills or unrelated objects.
static func eligible(point: Dictionary, battle) -> bool:
	match point.get("rule", ""):
		"free": return true
		"shade": return battle.field.route == "shade"
		"winch": return int(battle.stats.get("winches", 0)) > 0
		"cargo":
			var cart: Dictionary = battle.escort
			return not cart.is_empty() and cart.max_hp > 0 and cart.hp * 5 >= cart.max_hp * 4
		"timed": return battle.clock + float(battle.stats.get("arsenal_elapsed", 0.0)) <= 25.0
		"shield": return int(battle.stats.get("shield_breaks", 0)) > 0
		"elite": return int(battle.stats.get("elite_breaks", 0)) > 0
		"turn": return battle.player.face < 0
	return false
