extends RefCounted

## Hand-authored stage rules, not an alternate combat simulator.
## No SceneTree, random timers, damage copies or per-frame view mutations.
## Gate keys refer to absolute road positions, not wave indices: a resumed
## encounter can be any suffix of the original list.
var spec := {}
var kind := ""
var gate := -1
var route := ""
var fork_open := false
var anchor := {}
var release := 0.0
var near := false
var drops := []
var embers := 0
var fire_due := -1.0
var scorches := []
var order := {}
var rope := "ready"
var hint := ""
var hint_left := 0.0

func reset(level: Dictionary) -> void:
	spec = level.get("field",{})
	kind = str(spec.get("kind",""))
	gate = -1
	route = str(level.get("bamboo_route",""))
	if route not in ["shade","road"]: route = ""
	fork_open = false
	anchor = {}
	release = 0.0
	near = false
	drops = []
	embers = 0
	fire_due = -1.0
	scorches = []
	order = {}
	rope = "ready"
	hint = ""
	hint_left = 0.0

## The fork is decided by the player's actual feet when crossing the marker.
## The level and its untouched wave list remain available for restarts.
func enter(b, tx: int, source: Array) -> Array:
	gate = tx
	anchor = {}
	release = 0.0
	near = false
	drops = []
	hint_left = 0.0
	order = {}
	match kind:
		"orders":
			# Several attacks on a defended point share a gate. The first
			# enemy's authored x identifies the room even on a saved suffix.
			for callout in spec.calls:
				if int(callout.gate)==gate and not source.is_empty() and int(source[0].get("x",-1))==int(callout.first_x):
					order = callout
					break
		"rockfall":
			for entry in spec.traps:
				if int(entry.gate) == gate:
					drops.append(entry.duplicate())
		"bamboo":
			if gate != int(spec.gate): return source
			fork_open = false
			if route.is_empty():
				route = "shade" if b.player.y < spec.split else "road"
			var batch := source.duplicate(true)
			if route == "shade":
				for j in range(batch.size()-1,-1,-1):
					if batch[j].id=="fire" and batch.size()>1:
						batch.remove_at(j)
				_notice(b,str(spec.get("shade_text","竹影小径 · 避开掷火贼")),"shade")
			else:
				# The roadside shelter is the tradeoff for facing the fire thrower.
				if not b.escort.is_empty(): b.escort.inv = maxf(b.escort.inv,4.0)
				_notice(b,str(spec.get("road_text","棚下歇脚 · 村民受护四秒")),"road")
			return batch
		"winch":
			for link in spec.anchors:
				if int(link.gate)==gate:
					anchor = link.duplicate()
					break
	return source

func arrived(b) -> void:
	if kind=="bamboo" and route.is_empty():
		fork_open = not b.active and not b.ready_exit and b.wave+1<b._triggers.size() and int(b._triggers[b.wave+1])==int(spec.gate)
		if fork_open: b.right_bound = minf(b.right_bound,spec.gate)

func save_at(b, stage: Dictionary, index: int) -> void:
	if kind!="bamboo": return
	if not route.is_empty():
		stage.bamboo_route = route
	# A failure/quit either preserves the chosen path or affords the user
	# another full approach, rather than choosing "road" after a 15 px run.
	if index < b._triggers.size() and int(b._triggers[index])==int(spec.gate):
		if route.is_empty() and index>0:
			stage.start = minf(stage.start, spec.gate-148.0)
		elif not route.is_empty():
			stage.start_y = float(spec.split) + (-21.0 if route=="shade" else 29.0)
	else:
		stage.erase("start_y")

func _notice(b, msg: String, id: String, length := 1.85) -> void:
	hint = msg
	hint_left = length
	b._signal("terrain",b.player.x,b.player.y,msg,0,id)

func _cart(b) -> Dictionary:
	for e in b.enemies:
		if e.id=="cart" and e.hp>0 and absf(e.x-anchor.cart)<2.0: return e
	return {}

func _near(p: Dictionary) -> bool:
	var v := Vector2((p.x-anchor.x)/42.0,(p.y-anchor.y)/24.0)
	return v.length_squared()<=1.0

func _winch(b, d: float) -> void:
	if anchor.is_empty(): return
	release = maxf(0.0,release-d)
	if bool(anchor.get("loose",false)): return
	var cart := _cart(b)
	if cart.is_empty():
		near = false
		anchor.loose = true
		release = .32
		return
	near = _near(b.player)
	if not near or not b._moves.has("interact") or b.player.stun>0 or b.player.rolling>0 or b.combo_time>0: return
	b._moves.erase("interact")
	anchor.loose = true
	release = .48
	near = false
	b._deal(cart,cart.hp,0,0,true,"winch")
	b._signal("burst",cart.x,cart.y,"",0,"quake",{"friendly":true,"reach":54.0,"lane":22.0})
	_notice(b,"脱索 · 绞盘车已毁","winch")

func _rocks(b) -> void:
	if drops.is_empty(): return
	for i in range(drops.size()-1,-1,-1):
		var at: Dictionary = drops[i]
		if b.player.x < at.x-119.0: continue
		drops.remove_at(i)
		b._hazard(at.x,at.y,56.0,25.0,at.warning,13.0*b._hit_factor,"quake",false,49.0,.18,"rockfall")
		b._signal("terrain",at.x,at.y,"山石松动",0,"rockfall")

func _brazier(b) -> void:
	# Lock the actual position on warning. The mark never follows a dodge.
	var target: Dictionary = b.player
	var x := float(target.x)
	var y := float(target.y)
	for f in b.enemies:
		if f.id!="xiongba" or f.hp<=0: continue
		x += clampf((f.x-x)*.27,-14.0,14.0)
		b._hazard(x,y,59.0,23.0,spec.warning,10.0*b._hit_factor,"fire",false,f.max_guard+1.0,spec.burn,"brazier")
		embers+=1
		fire_due = float(spec.interval) if embers<int(spec.count) else -1.0
		b._signal("terrain",x,y,"悬盆将落",0,"brazier")
		return
	fire_due = -1.0

## Only the first committed phase-II sweep cuts a grain sling. The landing
## belongs to the hero's *old* feet, not an auto-tracking mobile target.
## Sidestep from knife range to make the captain take the bag instead.
func cut_rope(b, foe: Dictionary) -> void:
	if rope!="ready" or b._level.get("id","")!="p3": return
	rope = "falling"
	var warning := maxf(.98, float(foe.wind_max)-.21)
	b._hazard(foe.target_x,foe.target_y,56.0,23.0,warning,11.0*b._hit_factor,"quake",false,foe.max_guard+1.0,.17,"watch_grain")
	b.hazards.back().caster = foe.uid
	_notice(b,"粮袋将落 · 贴身闪开，让他中招","watch_rope",warning)

func rope_active(b, h: Dictionary) -> bool:
	for foe in b.enemies:
		if foe.uid!=h.caster or foe.hp<=0: continue
		if foe.broken<=0: return true
		rope = "disarmed"
		_notice(b,"断索被破 · 趁机追击","watch_cut",1.2)
		return false
	rope = "spent"
	hint_left = 0.0
	return false

func _drop_grain(b, h: Dictionary) -> void:
	# An unguarded player in the circle catches the load. There is no
	# accidental free break from simply holding A through the warning.
	rope = "spent"
	scorches.append({"x":h.x,"y":h.y,"grain":true,"age":.0})
	if b._in_hazard(h,b.player) and b.player.rolling<=0: return
	for foe in b.enemies:
		if foe.uid!=h.caster or foe.hp<=0 or foe.broken>0 or not b._in_hazard(h,foe): continue
		b._deal(foe,12.0,h["break"],0.0,true,"watch_grain")
		_notice(b,"借粮破势 · 贴身追击" if foe.hp>0 else "自食其果","watch_hit",1.32)
		return

func phase(b, foe: Dictionary) -> void:
	if kind=="watch" and foe.id=="poqi" and foe.broken>0 and b._level.get("id","")=="p3":
		# A skilled parry/guard break skips the trap outright. Never take
		# away an earned 3-second execution window to force a phase.
		rope = "disarmed"
		_notice(b,"断索被破 · 趁机追击","watch_cut",1.2)
	if kind=="watch" and foe.id=="poqi" and foe.broken<=0:
		# He plants his sound leg and braces for a sweep. A prior break is
		# deliberately honoured: the player's 3 s punish always takes priority.
		foe.guard = foe.max_guard
		foe.cool = .0
	if kind=="brazier" and foe.id=="xiongba" and embers==0:
		_brazier(b)

## All hazards still expose a single ellipse. Actors on either side of the
## fight can be hurt; an enemy can never be repeatedly stun-locked by a burn.
func affect_enemies(b, h: Dictionary) -> void:
	if h.source=="watch_grain":
		_drop_grain(b,h)
		return
	if h.source not in ["rockfall","brazier"]: return
	if h.seen.is_empty() and not h.has("marked"):
		h.marked = true
		scorches.append({"x":h.x,"y":h.y,"hot":h.source=="brazier","age":.0})
	for f in b.enemies:
		if f.hp<=0 or f.inv>0 or h.seen.has(f.uid) or not b._in_hazard(h,f): continue
		h.seen.append(f.uid)
		if h.source=="rockfall":
			b._deal(f,32.0,h["break"],83.0,true,"rockfall")
			_notice(b,"借石退敌","rock_hit",1.2)
		else:
			f.exposed = maxf(f.exposed,2.4)
			b._deal(f,24.0,h["break"],0.0,true,"brazier")
			var msg := "火光照出破绽 · 伤害提高" if f.get("executed",false) else "借火破势 · 趁机追击"
			_notice(b,"火中败将" if f.hp<=0 else msg,"fire_hit",1.5)

func tick(b, d: float) -> void:
	hint_left = maxf(0,hint_left-d)
	for mark in scorches: mark.age = minf(3.0,mark.age+d)
	match kind:
		"rockfall":
			if b.active: _rocks(b)
		"bamboo":
			if not route.is_empty():
				guide(b.player)
				if not b.escort.is_empty(): guide(b.escort)
				if not b.ally.is_empty(): guide(b.ally)
				for f in b.enemies: guide(f)
		"winch": _winch(b,d)
		"brazier":
			if b.active and fire_due>0.0:
				fire_due-=d
				if fire_due<=0.0: _brazier(b)

## Taper the collision lip over 22 px so walking, dash, recoil and allies
## cannot cross the root or teleport from one branch to the other.
func guide(actor: Dictionary) -> void:
	var along := float(actor.x)-float(spec.gate)
	if along<=0.0 or along>=spec.length: return
	var u := clampf(minf(along,float(spec.length)-along)/22.0,0,1)
	if route=="shade": actor.y = minf(actor.y,lerpf(297.0,spec.split-13.0,u))
	else: actor.y = maxf(actor.y,lerpf(204.0,spec.split+13.0,u))

func goal(b, base: String) -> String:
	if b.won or b.lost or b.ready_exit: return base
	match kind:
		"watch":
			if hint_left>0: return hint
			if rope=="ready" and b._level.get("id","")=="p3" and b.champion=="跛脚七":
				return "跛脚七 · 半血时破防可阻止落粮"
		"orders":
			if b.active and not order.is_empty():
				for enemy in b.enemies:
					if enemy.hp>0 and enemy.id==order.target:
						return str(order.text)+"　·　"+base
		"rockfall":
			if hint_left>0: return hint+"　·　"+base
			for h in b.hazards:
				if h.source=="rockfall" and h.delay>0: return "落石！上下避开，也可引敌入圈"
		"bamboo":
			if fork_open:
				if b._level.get("id","")=="p2": return "岔口　上路竹岗　·　下路河滩"
				return "岔口　上路避火手　·　下路护村民"
			if hint_left>0.0: return hint
		"winch":
			if hint_left>0.0: return hint
			if not anchor.is_empty() and not anchor.get("loose",false):
				if near: return "就在这里 · 按交互拔栓松索"
				return ("靠上" if anchor.y<244 else "靠下")+"找金桩拔栓　或　直攻绞盘车"
		"brazier":
			if hint_left>0: return hint
			for h in b.hazards:
				if h.source=="brazier": return "熊霸　·　闪开火盆，引他踏火破防"
			if b.champion=="熊霸": return "熊霸　·　重击削韧，破防后追击"
	return base
