extends RefCounted
## A handoff is written together with an already-settled victory. It describes
## *where* the story goes, never a command to replay a victory or its rewards.
const Catalog = preload("res://world/catalog.gd")
const Replay = preload("res://systems/act_replay.gd")
const Liu = preload("res://systems/liu_route.gd")
const MARKER := "campaign_handoff"

# Also used by the manual results screen. Chapter 2 has two parallel main
# objectives: use the catalogue prerequisites, not a numeric successor.
static func routes(db: Catalog, state: Dictionary, chapter: int) -> Array:
	if chapter < 0 or chapter >= Catalog.EXPECTED.size() or not state.get("cleared") is Array:
		return []
	var replay := Replay.resume_id(state,chapter)
	if not replay.is_empty() and db.requirement(replay,state).ok: return [replay]
	if chapter==0:
		var local := Liu.choices(state,str(state.get(Liu.SOURCE,"")))
		if not local.is_empty() and local.all(func(id): return db.levels.has(id) and db.requirement(id,state).ok): return local
	for n in range(chapter, mini(chapter + 2, Catalog.EXPECTED.size())):
		var choices: Array = []
		for id in Catalog.main_ids(n):
			if id in state.cleared:
				continue
			# Fail closed if an incomplete installation would turn a fork into
			# a single route or mistake a side quest for a main objective.
			if not db.levels.has(id) or db.levels[id].get("side", false):
				return []
			if db.requirement(id, state).ok:
				choices.append(id)
		if not choices.is_empty():
			return choices
	return []

static func _manual() -> Dictionary:
	return {"kind":"manual", "next":"", "routes":[], "from":""}

# Pure post-settlement decision; choices, unlocks, progression and rewards
# have already been applied. A replay must not pull the player off the map.
static func decide(db: Catalog, state: Dictionary, source: String, new_clear: bool) -> Dictionary:
	var recheck := Replay.next(state,source)
	if not recheck.is_empty() and db.levels.has(recheck) and db.requirement(recheck,state).ok:
		var prefs: Variant = state.get("settings",{})
		if not prefs is Dictionary or prefs.get("auto_continue",true)!=true: return _manual()
		if state.get("active","")!="" or state.get("battle_checkpoint",{})!={}: return _manual()
		return {"kind":"next","next":recheck,"routes":[recheck],"from":source}
	if db.levels.has(source) and (new_clear or state.get(Liu.REPLAY,false)==true):
		var local := Liu.choices(state,source)
		if not local.is_empty() and local.all(func(id): return db.levels.has(id) and db.requirement(id,state).ok):
			var prefs: Variant = state.get("settings",{})
			if not prefs is Dictionary or prefs.get("auto_continue",true)!=true: return _manual()
			if state.get("active","")!="" or state.get("battle_checkpoint",{})!={}: return _manual()
			return {"kind":"next" if local.size()==1 else "branch", "next":local[0] if local.size()==1 else "", "routes":local, "from":source}
	if not new_clear or not db.levels.has(source):
		return _manual()
	var cleared: Variant = state.get("cleared")
	if not cleared is Array or cleared.is_empty() or cleared.back() != source:
		return _manual()
	var level: Dictionary = db.levels[source]
	var chapter := int(level.get("chapter", -1))
	if chapter < 0 or chapter >= Catalog.EXPECTED.size() or level.get("side", false):
		return _manual()
	if source not in Catalog.main_ids(chapter):
		return _manual()
	if source == "c6m4":
		return {"kind":"ending", "next":"", "routes":[], "from":source}
	var settings: Variant = state.get("settings", {})
	if not settings is Dictionary or settings.get("auto_continue", true) != true:
		return _manual()
	if state.get("active", "") != "" or state.get("battle_checkpoint", {}) != {}:
		return _manual()
	var choices := routes(db, state, chapter)
	if choices.is_empty():
		return _manual()
	if choices.size() == 1:
		return {"kind":"next", "next":choices[0], "routes":choices, "from":source}
	return {"kind":"branch", "next":"", "routes":choices, "from":source}

static func clear(state: Dictionary) -> bool:
	return state.erase(MARKER)

# Call once just before saving the settled state. Clear the marker again in
# the same write that commits a new active stage (or a voluntary map exit).
static func arm(db: Catalog, state: Dictionary, source: String, new_clear: bool, result: Dictionary = {}) -> Dictionary:
	var flow := decide(db, state, source, new_clear)
	clear(state)
	if flow.kind in ["next", "branch"]:
		state[MARKER] = {"v":1, "from":source, "routes":flow.routes.duplicate()}
		if not result.is_empty():
			state[MARKER].summary = {"grade":str(result.get("grade", "B")), "score":int(result.get("score", 0)), "chain":int(result.get("chain", 0))}
	return flow

# This run's display, not a personal best and not an instruction to pay again.
static func summary(state: Dictionary) -> Dictionary:
	var token: Variant = state.get(MARKER)
	if not token is Dictionary or not token.get("summary") is Dictionary:
		return {}
	var result: Dictionary = token.summary
	return {"grade":str(result.get("grade", "B")), "score":int(result.get("score", 0)), "chain":int(result.get("chain", 0))}

# Recompute using the current catalogue; never trust arbitrary IDs or silently
# choose an alternative path if the save or installed branches have changed.
static func pending(db: Catalog, state: Dictionary) -> Dictionary:
	var token: Variant = state.get(MARKER)
	if not token is Dictionary or token.get("v") != 1 or not token.get("from") is String or not token.get("routes") is Array:
		return _manual()
	var flow := decide(db, state, token.from, true)
	if flow.kind not in ["next", "branch"] or flow.routes != token.routes:
		return _manual()
	return flow
