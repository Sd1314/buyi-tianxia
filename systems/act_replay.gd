extends RefCounted
## A repeat run of an already completed act. It never owns story choice flags
## or first-clear receipts. Only main scenes in the saved original order apply.
const KEY := "remake_replay"
static func clear(state: Dictionary) -> void:
	state.erase(KEY)

static func begin(state: Dictionary, chapter: int, ids: Array) -> bool:
	if chapter<1 or chapter>6 or ids.is_empty() or not ids.all(func(id):return id in state.get("cleared",[])): return false
	var order := ids.duplicate()
	if chapter==2 and state.cleared.find("c2m3") < state.cleared.find("c2m2"):
		var dock := order.find("c2m2")
		var barn := order.find("c2m3")
		if dock>=0 and barn>=0:
			order[dock]="c2m3"
			order[barn]="c2m2"
	state[KEY]={"chapter":chapter,"ids":order,"at":0,"ready":false}
	return true

static func read(state: Dictionary) -> Dictionary:
	var d: Variant = state.get(KEY,{})
	if not d is Dictionary or not d.get("ids") is Array or not (d.get("at") is int or d.get("at") is float): return {}
	if not (d.get("chapter") is int or d.get("chapter") is float): return {}
	var ch: int = int(d.chapter)
	var i: int = int(d.at)
	var ids: Array = d.ids
	if ch<1 or ch>6 or i<0 or i>=ids.size() or ids.size() not in [4,5,6]: return {}
	for n in range(1,ids.size()+1):
		var id := "c%dm%d" % [ch,n]
		if id not in ids or id not in state.get("cleared",[]): return {}
	return d

static func owns(state: Dictionary, id: String) -> bool:
	var d := read(state)
	return not d.is_empty() and d.ids[int(d.at)]==id

static func settle(state: Dictionary, id: String) -> void:
	var d := read(state)
	if d.is_empty() or d.ids[int(d.at)]!=id: return
	if int(d.at)+1>=d.ids.size(): clear(state)
	else: d.ready=true

static func next(state: Dictionary, source: String) -> String:
	var d := read(state)
	if d.is_empty() or d.get("ready")!=true or int(d.at)+1>=d.ids.size() or d.ids[int(d.at)]!=source: return ""
	return str(d.ids[int(d.at)+1])

static func resume_id(state: Dictionary, chapter: int) -> String:
	var d := read(state)
	if d.is_empty() or int(d.chapter)!=chapter: return ""
	if d.get("ready")==true: return next(state,str(d.ids[int(d.at)]))
	return str(d.ids[int(d.at)])

static func enter(state: Dictionary, id: String) -> void:
	var d := read(state)
	if d.is_empty(): return
	if id!=resume_id(state,int(d.chapter)) and (state.get("active","")!=id or not owns(state,id)):
		clear(state)
		return
	if d.get("ready")==true: d.at=int(d.at)+1
	d.ready=false
