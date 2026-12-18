extends RefCounted
## A same-act scene change is a travelling cut, not a second victory panel.
## Keep the existing handoff token authoritative. Optional relay data must
## never select a route, issue a reward, or invalidate an older save.
const Acts = preload("res://systems/arcade_acts.gd")
const Flow = preload("res://systems/campaign_flow.gd")
const Liu = preload("res://systems/liu_route.gd")
const World = preload("res://world/catalog.gd")
const Ribbon = preload("res://ui/flow_interlude.gd")
const DURATION := 0.30
const ENTRY := "act_entry"
const SCORES := "act_sections"
const PATH_SCORE := "liu_score_rooms"

static func _quantity(value: Variant, hi: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0 and value <= hi

static func linked(next: Dictionary) -> bool:
	return next.get("kind") == "next" and Acts.same_act(str(next.get("from","")), str(next.get("next","")))

# The aggregate never reads personal bests. A replay must not replace a
# first-clear score and an old save with missing scenes gets no invented total.
static func record(state: Dictionary, id: String, result: Dictionary) -> void:
	if Acts.number_for(id) == 0: return
	if not state.get(SCORES) is Dictionary: state[SCORES] = {}
	if state[SCORES].has(id): return
	state[SCORES][id] = {"score":int(result.score), "chain":int(result.chain), "grade":str(result.grade)}
	if id=="p3" and state.get(Liu.ROUTE) in [Liu.RIDGE,Liu.FORD] and state[SCORES].has(state[Liu.ROUTE]):
		var rooms := ["p1","p2",str(state[Liu.ROUTE])]
		if state.get(Liu.VISIT)==true and state[SCORES].has(Liu.CELLAR): rooms.append(Liu.CELLAR)
		rooms.append("p3")
		state[PATH_SCORE] = rooms

static func total(state: Dictionary, id: String) -> Dictionary:
	if not Acts.is_end(id) or not state.get(SCORES) is Dictionary: return {}
	var ids := World.main_ids(Acts.number_for(id)-1)
	if id=="p3":
		var rooms: Variant = state.get(PATH_SCORE)
		if rooms is Array and rooms.size() in [4,5] and rooms[0]=="p1" and rooms[1]=="p2" and rooms[2] in [Liu.RIDGE,Liu.FORD] and rooms.back()=="p3":
			if rooms.size()==4 or rooms[3]==Liu.CELLAR: ids=rooms
	var score := 0
	var chain := 0
	var all_s := true
	for key in ids:
		var entry: Variant = state[SCORES].get(key)
		if not entry is Dictionary: return {}
		if not _quantity(entry.get("score"),9999) or not _quantity(entry.get("chain"),9999): return {}
		if entry.get("grade") not in ["S","A","B","C"]: return {}
		score += int(entry.score)
		chain = maxi(chain,int(entry.chain))
		all_s = all_s and entry.grade == "S"
	var grade := "S" if all_s else ("A" if score >= 1150*ids.size() else ("B" if score >= 660*ids.size() else "C"))
	return {"grade":grade,"score":score,"chain":chain}

static func carry(state: Dictionary, handoff: Dictionary, hero: Dictionary) -> void:
	state.erase(ENTRY)
	if handoff.get("kind") not in ["next","branch"] or not state.get(Flow.MARKER) is Dictionary: return
	if Acts.is_end(str(handoff.get("from",""))): return
	var max_hp := maxf(1.0,float(hero.get("max_hp",1)))
	var hp := clampf(float(hero.get("hp",max_hp))/max_hp,0.0,1.0)
	var diff := clampi(int(state.get("difficulty",1)),0,2)
	var ratio := clampf(hp+[1.0,.20,.12][diff],[1.0,.80,.65][diff],1.0)
	# Integer storage avoids a one-HP drift after JSON serialisation. A fresh
	# section's invested starting energy is a floor, not a penalty for spending.
	state[Flow.MARKER].relay = {"v":1,"hp":roundi(ratio*10000),"energy":clampi(roundi(float(hero.get("energy",0))),0,100)}

static func select(state: Dictionary, id: String, handoff: Dictionary) -> void:
	# Reloading an opening does not have a handoff token any more.
	if state.get("active") == id and state.get("battle_checkpoint",{}) == {}: return
	state.erase(ENTRY)
	if id not in handoff.get("routes",[]) or not Acts.same_act(str(handoff.get("from","")),id): return
	var token: Variant = state.get(Flow.MARKER)
	if not token is Dictionary or not token.get("relay") is Dictionary: return
	var relay: Dictionary = token.relay
	if relay.get("v") != 1 or not _quantity(relay.get("hp"),10000) or not _quantity(relay.get("energy"),100): return
	if relay.hp < 6500: return
	state[ENTRY] = {"id":id,"hp":clampi(int(relay.hp),6500,10000),"energy":clampi(int(relay.energy),0,100)}

static func apply_entry(state: Dictionary, id: String, hero: Dictionary) -> void:
	var entry: Variant = state.get(ENTRY)
	if not entry is Dictionary or entry.get("id") != id or state.get("active") != id: return
	if not _quantity(entry.get("hp"),10000) or not _quantity(entry.get("energy"),100) or entry.hp < 6500: return
	hero.hp = maxi(1,roundi(float(hero.max_hp) * clampf(float(entry.hp)/10000.0,.65,1.0)))
	hero.energy = maxf(float(hero.energy),clampf(float(entry.energy),0.0,100.0))

static func render(n, current: Dictionary, dest: Dictionary, remaining: float, go_map: Callable) -> void:
	if remaining <= 0.0: return
	var p := clampf(1.0 - remaining / DURATION,0.0,1.0)
	var scene := current if p<0.5 else dest
	var theme := str(scene.get("theme","village"))
	var motion := bool(n.settings_data().get("shake",true))
	var x := roundf(p*76.0) if motion and p<0.5 else 0.0
	if n.scenery != null:
		n.scenery.render(n,x,theme,n.t,float(scene.get("width",960)),str(scene.get("id","")),scene.get("props",[]))
	else: n.fallback_scenery(theme,x)
	# The incoming backdrop replaces the outgoing one under the ink, so the
	# palette never cuts from e.g. snow to fire in the middle of a bare frame.
	n.block(Rect2(0,0,640,360),Color(.09,.09,.08,.20))
	if motion:
		var lead := roundi(p*1664.0)-160
		for row in 30:
			var edge := lead + row*4 + (row*17)%23
			var left := maxi(0,edge-864)
			var right := mini(640,edge)
			if right>left: n.block(Rect2(left,row*12,right-left,12),Color("#24261e"))
			if edge>0 and edge<640: n.block(Rect2(edge-4,row*12,4,12),Color("#c38c52"))
	else:
		n.block(Rect2(0,0,640,360),Color(.08,.09,.07,1.0-absf(2.0*p-1.0)))
	n.but(Ribbon.MAP_RECT,"回行军图",go_map,go_map.is_valid())
