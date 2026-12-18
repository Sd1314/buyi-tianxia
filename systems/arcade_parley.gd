extends RefCounted
## Optional surrender notes. Only finish_level records an offer; reading the
## ledger never creates a decision and a replay can repair a missed opportunity.
## A crew bypasses one *stash condition*, never the fight or the claim itself.
const Satchel := preload("res://systems/arcade_satchel.gd")

const CREWS := {
	"watch": {
		"name":"黑风巡哨", "stage":"p3", "target":"c1m3", "item":"rage",
		"condition":"「认得这道门」破防至少一次并获胜",
		"tip":"「飞不高的鹿」外门藏匣，无须拔金桩",
		"lore":"“认路！山里迷过三回，岔路全走熟了。”"
	},
	"port": {
		"name":"安平拦江营", "stage":"c2m2", "target":"c3m3", "item":"ward",
		"condition":"「涨水的契」运粮车剩余至少一半耐久时获胜",
		"tip":"「唱错的第三句」戏楼后街藏匣，不再限时",
		"lore":"“他们叫我拦粮船。可我娘也在下游领粥。”"
	},
	"bells": {
		"name":"朔州候骑", "stage":"c4m6", "target":"c5m4", "item":"frost",
		"condition":"「白马不渡」成功弹反至少一次并获胜",
		"tip":"「最后一声马铃」马道藏匣，无须破虎贲的防",
		"lore":"“马听了一辈子号令。今晚，让它听一回草响。”"
	}
}

static func status(state: Dictionary, id: String) -> String:
	if not CREWS.has(id) or not state.get("arsenal_parley") is Dictionary: return "locked"
	var value: Variant = state.arsenal_parley.get(id)
	return value if value is String and value in ["offered", "recruited", "supplied"] else "locked"

static func pending_count(state: Dictionary) -> int:
	var count := 0
	for id in CREWS:
		if status(state, id) == "offered": count += 1
	return count

static func helper_name(state: Dictionary, stage_id: String) -> String:
	for id in CREWS:
		if CREWS[id].target == stage_id and status(state, id) == "recruited":
			return CREWS[id].name
	return ""

static func helps(state: Dictionary, stage_id: String) -> bool:
	return not helper_name(state, stage_id).is_empty()

# A resumed wave rebuilds the score sheet. Carry only proof of a prior
# break/parry on this map; never carry score, XP or an escort's old health.
static func _checkpoint_crew(battle, cp: Dictionary) -> String:
	if not cp.get("stage") is Dictionary or battle == null: return ""
	var level: Variant = battle.get("_level")
	if not level is Dictionary or level.get("id") != cp.stage.get("id"): return ""
	match str(level.get("id", "")):
		"p3": return "watch"
		"c4m6": return "bells"
	return ""

static func snapshot(battle, cp: Dictionary) -> void:
	cp.erase("arsenal_deed")
	var id := _checkpoint_crew(battle, cp)
	if not id.is_empty() and _qualified(id, battle): cp.arsenal_deed = id

static func resume(battle, cp: Dictionary) -> void:
	var id := _checkpoint_crew(battle, cp)
	if not id.is_empty() and cp.get("arsenal_deed") is String and cp.arsenal_deed == id:
		battle.stats.arsenal_deed = id

static func _qualified(id: String, battle) -> bool:
	if id != "port" and battle.stats.get("arsenal_deed", "") == id: return true
	match id:
		"watch": return int(battle.stats.get("breaks", 0)) >= 1
		"port":
			var maximum := float(battle.escort.get("max_hp", 0))
			return maximum > 0.0 and float(battle.escort.get("hp", 0)) * 2.0 >= maximum
		"bells": return int(battle.stats.get("parries", 0)) >= 1
	return false

static func record(state: Dictionary, stage_id: String, battle, _first_clear: bool = true) -> String:
	if battle == null or not battle.won: return ""
	for id in CREWS:
		if CREWS[id].stage != stage_id or status(state, id) != "locked": continue
		if not _qualified(id, battle): return ""
		if not state.get("arsenal_parley") is Dictionary: state.arsenal_parley = {}
		state.arsenal_parley[id] = "offered"
		return id
	return ""

static func choose(state: Dictionary, id: String, recruit: bool) -> bool:
	if status(state, id) != "offered": return false
	# Don't resolve the offer if the satchel cannot actually receive its gift.
	if not recruit and not Satchel.add(state, CREWS[id].item): return false
	state.arsenal_parley[id] = "recruited" if recruit else "supplied"
	return true
