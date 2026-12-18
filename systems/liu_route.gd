extends RefCounted
## Chapter-one paths describe this trip, never rewrite narrative decisions.
const Ford = preload("res://world/chapter_one_events.gd")
const RIDGE := "p2ridge"
const FORD := "p2ford"
const CELLAR := "p2store"
const INTERNAL := [RIDGE,FORD,CELLAR]
const CHAPTER := ["p1","p2",RIDGE,FORD,CELLAR,"p3"]
const ROUTE := "liu_route"
const VISIT := "liu_cellar"
const OFFER := "liu_cellar_open"
const REPLAY := "liu_replay"
const SOURCE := "liu_from"

static func reset(state: Dictionary) -> void:
	for key in [ROUTE,VISIT,OFFER,REPLAY,SOURCE]: state.erase(key)

static func enter(id: String, state: Dictionary) -> void:
	if id not in CHAPTER:
		reset(state)
	elif id==CELLAR:
		state[VISIT] = true

static func record(state: Dictionary, id: String, run, enabled: bool) -> void:
	if not enabled or id not in CHAPTER: return
	state[SOURCE] = id
	if id=="p2":
		state[ROUTE] = RIDGE if run.field.route=="shade" else FORD
		state[VISIT] = false
		state[OFFER] = false
	elif id==RIDGE:
		state[OFFER] = int(run.stats.get("winches",0))>0
	elif id==FORD:
		# Compare with the actual health remaining, after normal recovery.
		state[OFFER] = Ford.cellar(run.escort)

static func choices(state: Dictionary, source: String) -> Array:
	if state.get(SOURCE,"")!=source: return []
	match source:
		"p1": return ["p2"]
		"p2":
			var route: String = str(state.get(ROUTE,""))
			return [route] if route in [RIDGE,FORD] else []
		RIDGE,FORD:
			if source!=state.get(ROUTE): return []
			return [CELLAR,"p3"] if state.get(OFFER,false)==true else ["p3"]
		CELLAR:
			return ["p3"] if state.get(VISIT,false)==true and state.get(ROUTE) in [RIDGE,FORD] else []
	return []

static func allowed(state: Dictionary, id: String) -> bool:
	if id not in INTERNAL: return false
	if state.get("active","")==id: return true
	return id in choices(state,str(state.get(SOURCE,"")))
