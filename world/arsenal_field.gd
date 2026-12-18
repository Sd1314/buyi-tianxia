extends RefCounted
## Optional finds, separate from the story props and their staged settlement.
## Main alone banks a receipt: a full bag, a missed turn or a retry costs nothing.
const Routes = preload("res://world/arsenal_routes.gd")
const Armor = preload("res://systems/arcade_arsenal.gd")
const Bag = preload("res://systems/arcade_satchel.gd")
const Icons = preload("res://ui/arcade_arsenal_panel.gd")
const Parley = preload("res://systems/arcade_parley.gd")
const COUNTERS := {"winch":"winches","shield":"shield_breaks","elite":"elite_breaks"}
const REACH := 49.0
const INK := Color("#271c20")
const GOLD := Color("#ffd888")
const MINT := Color("#9fead1")
const COPPER := Color("#c27e39")
const RED := Color("#ff9b71")
const PIN := Rect2(237,311,166,29)
var stage_id := ""
var points := []
var rule := ""

func begin(level_id: String, stage: Dictionary, state: Dictionary) -> void:
	stage_id = level_id
	points = []
	rule = "winch" if level_id=="p2ridge" else ""
	# A prior edition may resume on a shorter road with different objects.
	# Never move its exit, squeeze two interactions together or modify its waves.
	var end := float(stage.get("width",0))-36.0
	if float(stage.get("exit",0))>0: end = minf(end,float(stage.exit)-1.0)
	for p in Routes.points(stage_id):
		if _spent(p,state) or p.x<36 or p.x>end or p.y<204 or p.y>297: continue
		if _overlap(p,stage.get("props",[]),true): continue
		var field: Dictionary = stage.get("field",{})
		if _overlap(p,field.get("anchors",[]),false): continue
		if p.rule=="shade" and field.get("kind","")!="bamboo": continue
		if p.rule=="winch" and field.get("kind","")!="winch" and not Parley.helps(state,stage_id): continue
		if p.kind=="secret": rule = p.rule
		points.append(p)

static func _overlap(p: Dictionary, objects: Array, story: bool) -> bool:
	for obj in objects:
		if story and obj.get("kind","")!="chest": continue
		if Vector2(obj.x-p.x,obj.y-p.y).length_squared()<4.0*REACH*REACH: return true
	return false

static func _spent(p: Dictionary, state: Dictionary) -> bool:
	return Bag.claimed(state,p.key) or (p.gear!="" and Armor.owns(state,p.gear))

func observe(event: Dictionary, battle) -> void:
	# A direct hit on a cart isn't an interaction. Likewise a guard break on
	# another unit never counts, even when both events arrive on the same tick.
	var kind := str(event.get("type",""))
	if kind!="break" and kind!="terrain": return
	var target := str(event.get("id",""))
	if target=="winch" and kind!="terrain": return
	if target!="winch" and kind!="break": return
	if COUNTERS.has(target):
		var key: String = COUNTERS[target]
		battle.stats[key] = int(battle.stats.get(key,0))+1

func snapshot(battle, cp: Dictionary) -> void:
	# Archive the timer of the actual safe point, not a later story-pickup
	# frame. Only the current route's optional fact travels with this wave.
	if rule!="timed" and not COUNTERS.has(rule): return
	var path := {"stage":stage_id}
	if rule=="timed":
		path.elapsed = float(battle.stats.get("arsenal_elapsed",0.0)) + float(cp.get("time",battle.clock))
	else:
		path.count = int(battle.stats.get(COUNTERS[rule],0))
	cp.arsenal_path = path

func resume(battle, cp: Dictionary) -> void:
	if cp.is_empty() or cp.get("stage",{}).get("id","")!=stage_id: return
	var path: Variant = cp.get("arsenal_path",{})
	if not path is Dictionary or path.get("stage",stage_id)!=stage_id: return
	if rule=="timed":
		var saved: Variant = path.get("elapsed",cp.get("arcade_time",cp.get("time",0.0)))
		if saved is int or saved is float:
			battle.stats.arsenal_elapsed = maxf(0.0,float(saved))
	elif COUNTERS.has(rule):
		var count: Variant = path.get("count",0)
		if count is int or count is float:
			battle.stats[COUNTERS[rule]] = maxi(0,int(count))

func _blocked(p: Dictionary, battle, state: Dictionary) -> String:
	if p.x>battle.right_bound: return "先清场，再开匣"
	if not Routes.eligible(p,battle) and not (p.kind=="secret" and Parley.helps(state,stage_id)):
		if p.rule=="timed": return "错过时辰，重走此路"
		if p.rule=="shade" and battle.field.route=="road": return "下次在岔口走上路"
		return p.hint
	if p.item!="" and Bag.amount(state,p.item)>=Bag.CAP: return "行囊已满，先用一件"
	return ""

func near(battle, state: Dictionary) -> Dictionary:
	if points.is_empty() or battle.won or battle.lost or battle.player.is_empty(): return {}
	if battle.field.near: return {} # The existing winch keeps priority.
	var feet := Vector2(battle.player.x,battle.player.y)
	for p in points:
		if feet.distance_squared_to(Vector2(p.x,p.y))>=REACH*REACH or _spent(p,state): continue
		var result: Dictionary = p.duplicate()
		var reason := _blocked(p,battle,state)
		result.ready = reason.is_empty()
		if not result.ready: result.hint = reason
		elif p.kind=="secret" and not Routes.eligible(p,battle):
			result.helper = Parley.helper_name(state,stage_id)
		return result
	return {}

func interact(battle, state: Dictionary) -> Dictionary:
	var p := near(battle,state)
	if p.is_empty(): return {}
	if not p.ready: return {"hint":p.hint}
	var reward := {"key":p.key,"quantity":1}
	if p.gear!="": reward.gear = p.gear
	else: reward.item = p.item
	return reward

func render(n, battle, camera_x: float, state: Dictionary) -> void:
	if points.is_empty() or battle.won or battle.lost or battle.player.is_empty(): return
	var clock := 0.0 if state.get("settings",{}).get("low_power",false) else float(battle.clock)
	var focused := near(battle,state)
	var clue := ""
	for p in points:
		if _spent(p,state): continue
		# Give the hint before committing to the fork, not only afterwards.
		if p.rule=="shade" and battle.field.fork_open: clue = "秘匣 · "+p.hint
		var assisted: bool = p.kind=="secret" and Parley.helps(state,stage_id)
		if p.rule=="timed" and not assisted and battle.player.x<p.x-REACH:
			var left := ceili(25.0-battle.clock-float(battle.stats.get("arsenal_elapsed",0.0)))
			if left>0: clue = "后街秘匣 · 还剩 %d 秒" % left
		var x := roundi(p.x-camera_x)
		if x < -24 or x>664: continue
		var ready := _blocked(p,battle,state).is_empty()
		_coffer(n,x,int(p.y),p.item!="",ready,clock)
		if x>0 and x<580 and p.kind=="secret":
			if assisted: clue = Parley.helper_name(state,stage_id)+" · 可帮开匣"
			elif not Routes.eligible(p,battle) and p.rule in ["shield","elite","winch","cargo"]:
				clue = "秘匣 · "+p.hint
	if not focused.is_empty():
		_readout(n,focused)
	elif not clue.is_empty() and state.get("settings",{}).get("guide",true):
		_pin(n,clue,GOLD)

# Bottom centre is below every lane and between both mirrored thumb layouts.
# The pin has no touch target: use the same button as for a story memento.
static func _readout(n, p: Dictionary) -> void:
	if not p.ready:
		_pin(n,p.hint,RED)
		return
	var item: bool = p.item!=""
	var id: String = p.item if item else p.gear
	var label: String = Armor.ITEMS[id].name if item else Armor.GEAR[id].name
	var badge: String = {"keyboard":"E","pad":"L3"}.get(n.input.last_device,"交互")
	if p.get("helper","")!="":
		_pin(n,p.helper+" · "+badge+" 开匣",GOLD,id)
		return
	_pin(n,badge+" 拾取 · "+label,MINT if item else GOLD,id)

static func _pin(n, text: String, tint: Color, icon := "") -> void:
	n.block(PIN,Color("#161719eb"))
	n.block(Rect2(PIN.position.x,PIN.position.y,2,PIN.size.y),tint)
	var area := PIN.grow(-3)
	if icon!="":
		Icons.icon(n,Rect2(244,313,24,24),icon)
		area.position.x += 22
		area.size.x -= 22
	n.centered(area,text,12,tint)

static func _coffer(n, x: int, y: int, supply: bool, ready: bool, clock: float) -> void:
	var trim := (MINT if supply else GOLD) if ready else RED
	var side := Color("#338077") if supply else Color("#a3422c")
	var edge := Color("#5abf9b") if supply else COPPER
	var w := 11 if supply else 15
	# Teal cloth and rope for consumables; brass-bound lacquer for permanent gear.
	n.block(Rect2(x-w-3,y-3,2*w+6,5),Color("#160e1999"))
	n.block(Rect2(x-w,y-17,2*w,17),INK)
	n.block(Rect2(x-w+2,y-15,2*w-4,13),side)
	n.block(Rect2(x-w+2,y-5,2*w-4,3),Color("#301c2e76"))
	if not supply:
		n.block(Rect2(x-12,y-20,24,4),INK)
		n.block(Rect2(x-10,y-18,20,3),side)
	for i in [-1,1]:
		var u: int = x+i*(w-5)-1
		n.block(Rect2(u,y-16,3,14),edge)
		n.block(Rect2(u,y-16,2,5),trim)
		n.block(Rect2(u,y-5,2,2),trim)
	n.block(Rect2(x-w+1,y-12,2*w-2,3),INK)
	n.block(Rect2(x-w+1,y-13,2*w-2,1),trim)
	n.block(Rect2(x-4,y-14,8,9),INK)
	n.block(Rect2(x-2,y-13,4,6),trim)
	n.block(Rect2(x-1,y-11,2,3),INK)
	if not ready:
		n.block(Rect2(x-4,y-29,8,7),INK)
		n.block(Rect2(x-3,y-28,6,5),RED)
		n.block(Rect2(x-1,y-26,2,3),INK)
		n.block(Rect2(x-5,y-24,10,6),INK)
		n.block(Rect2(x-4,y-23,8,3),RED)
		return
	var top := y-29+roundi(sin(clock*4.0)*2.0)
	n.block(Rect2(x-2,top-6,4,12),INK)
	n.block(Rect2(x-6,top-2,12,4),INK)
	n.block(Rect2(x-1,top-5,2,10),trim)
	n.block(Rect2(x-5,top-1,10,2),trim)
	n.block(Rect2(x-1,top-1,2,2),Color("#fff6d8"))
