extends RefCounted
## Concrete room devices shared by the six remastered acts. A room is keyed by
## its absolute gate and optionally first authored spawn, not renumbered waves.
const TYPES := ["barrage","winch","supplies","beacon","ice","ward"]
const COLOR := {"barrage":"#ff9d5f","winch":"#ffc16d","supplies":"#a8db83","beacon":"#ffd077","ice":"#9bdef2","ward":"#c7aafa"}
const GLOSS := {"barrage":"关闭机关","winch":"拉索破势","supplies":"取用补给","beacon":"点火召援","ward":"击响镇阵"}
const WARD_KINDS := ["seal","storm","fire","spikes","coin"]
const INK := Color("#252428")
var points: Array = []
var used := {}
var timers := {}
var wards := []
var live: Array = []
var clock := 0.0
var on_ice := false

func begin(level: Dictionary) -> void:
	points.clear()
	live.clear()
	used.clear()
	timers.clear()
	wards.clear()
	clock = 0.0
	on_ice = false
	var src: Variant = level.get("stagecraft",[])
	if not src is Array: return
	var raw_used: Variant = level.get("craft_used",{})
	for i in src.size():
		var s: Variant = src[i]
		if not s is Dictionary or s.get("kind","") not in TYPES or not s.has_all(["x","y","gate","label"]): continue
		var p: Dictionary = s.duplicate()
		p.key = "device_%d" % i
		points.append(p)
		if raw_used is Dictionary and raw_used.get(p.key,false)==true: used[p.key] = true

func enter(gate: int, batch: Array) -> void:
	live.clear()
	timers.clear()
	wards.clear()
	on_ice = false
	var leader_x: int = -1 if batch.is_empty() else int(batch[0].get("x",-1))
	for p in points:
		if int(p.gate)!=gate or (p.has("first_x") and int(p.first_x)!=leader_x): continue
		live.append(p)
		if p.kind=="barrage": timers[p.key]=1.30

func current(b) -> Array:
	return live if b.active and not b.won and not b.lost else []

func near(b) -> Dictionary:
	if live.is_empty() or b.player.is_empty(): return {}
	var best := 49.0
	var result := {}
	for p in current(b):
		if p.kind=="ice" or used.has(p.key): continue
		var distance := Vector2(float(p.x)-float(b.player.x),float(p.y)-float(b.player.y)).length()
		if distance>=best or float(p.x)>b.right_bound+4: continue
		best=distance
		result=p
	return result

static func _color(p: Dictionary) -> Color:
	return Color(str(COLOR.get(p.kind,"#ffc16d")))

static func _point(p: Dictionary) -> Vector2:
	return Vector2(float(p.x),float(p.y))

static func _zone(p: Dictionary) -> Vector2:
	return Vector2(float(p.get("zone_x",p.x)),float(p.get("zone_y",p.y)))

static func _shape(p: Dictionary) -> Vector2:
	return Vector2(clampf(float(p.get("rx",70)),22,180),clampf(float(p.get("ry",18)),11,37))

func stride(b, actor: Dictionary) -> float:
	if live.is_empty() or actor.get("z",0.0)>0 or actor.get("vz",0.0)>0 or actor.get("rolling",0.0)>0 or actor.get("slow_time",0.0)>0 or actor.get("arsenal_frost",0.0)>0: return 1.0
	for p in current(b):
		if p.kind=="ice" and ((_point(actor)-_zone(p))/_shape(p)).length_squared()<=1.0:
			return .62/.75 if actor.get("arsenal_chill",0.0)>0 else .62
	return 1.0

func warded(x: float, y: float) -> bool:
	for p in wards:
		if float(p.until)>clock and absf(float(p.x)-x)<=float(p.radius) and absf(float(p.y)-y)<=83:
			return true
	return false

static func gloss(p: Dictionary) -> String:
	if p.kind=="barrage": return str(p.get("action_label",{"quake":"停落石","fire":"熄火盆","seal":"断鸣阵","spikes":"收机关"}.get(p.get("hazard","quake"),"关闭机关")))
	return str(p.get("action_label",GLOSS.get(p.kind,"操作")))

func _notice(b,p: Dictionary,msg: String,noop := false) -> void:
	b._signal("terrain",float(p.x),float(p.y),msg,0,"craft_noop" if noop else "craft_"+str(p.kind))

func _use(b,p: Dictionary) -> bool:
	match str(p.kind):
		"barrage":
			var owner: String = "craft_"+str(p.key)
			for i in range(b.hazards.size()-1,-1,-1):
				if b.hazards[i].source==owner: b.hazards.remove_at(i)
		"winch":
			var changed := false
			for e: Dictionary in b.enemies:
				if e.hp<=0 or e.static or e.inv>0 or absf(float(p.x)-e.x)>float(p.get("radius",220)): continue
				var before: float = e.guard
				if e.broken<=0 and before>0.0:
					e.guard=maxf(0.0,e.guard-e.max_guard*(.45 if e.boss else .74))
					if e.guard<=0: b._break(e)
					else: e.recover=maxf(e.recover,.38)
					changed=true
				elif not e.boss and e.broken<=0:
					e.wind=.0
					e.stun=maxf(e.stun,.70)
					changed=true
			if not changed:
				_notice(b,p,"引敌入圈再拉索",true)
				return false
		"supplies":
			var change: bool = b.player.hp<b.player.max_hp or (not b.escort.is_empty() and b.escort.hp>0 and b.escort.hp<b.escort.max_hp)
			if not change:
				_notice(b,p,"体力充足 · 补给留待稍后",true)
				return false
			b.player.hp=mini(b.player.max_hp,b.player.hp+ceili(b.player.max_hp*.12))
			if not b.escort.is_empty() and b.escort.hp>0:
				b.escort.hp=mini(b.escort.max_hp,b.escort.hp+ceili(b.escort.max_hp*.24))
		"beacon":
			b.player.energy=minf(100,b.player.energy+26)
			b.player.assist_cd=maxf(0.0,b.player.assist_cd-3.0)
			b.player.bond=minf(100,b.player.bond+14)
		"ward":
			var radius := clampf(float(p.get("radius",194)),90,280)
			var mark := {"x":p.x,"y":p.y,"radius":radius,"until":clock+6.5}
			wards.append(mark)
			for i in range(b.hazards.size()-1,-1,-1):
				var h: Dictionary = b.hazards[i]
				if not h.friendly and h.kind in WARD_KINDS and warded(h.x,h.y): b.hazards.remove_at(i)
		_: return false
	used[p.key]=true
	_notice(b,p,str(p.label)+" · "+gloss(p))
	return true

func tick(b,d: float) -> void:
	if live.is_empty() or not b.active: return
	clock += d
	# Speak/sound once at the edge, not once per 120Hz tick. Jumping in
	# place changes stride, but must not retrigger the grounded area cue.
	var flooded := false
	for p in live:
		if p.kind=="ice" and ((_point(b.player)-_zone(p))/_shape(p)).length_squared()<=1.0:
			flooded=true
			if not on_ice and float(b.player.z)<=0:
				b._signal("terrain",b.player.x,b.player.y,str(p.label)+" · 步速减慢",0,"craft_ice")
			break
	on_ice=flooded
	if b._moves.has("interact") and b.player.z<=0 and b.player.stun<=0 and b.player.rolling<=0:
		var close := near(b)
		if not close.is_empty():
			b._moves.erase("interact")
			_use(b,close)
	for p in live:
		if p.kind!="barrage" or used.has(p.key): continue
		var place := _zone(p)
		if absf(float(b.player.x)-place.x)>218.0: continue
		var remain := float(timers.get(p.key,1.30))-d
		timers[p.key]=remain
		if remain>0.0: continue
		timers[p.key]=maxf(5.0,float(p.get("period",6.6)))
		var ext := _shape(p)
		var kind := str(p.get("hazard","quake"))
		if kind not in ["quake","fire","seal","spikes"]: kind="quake"
		b._hazard(place.x,place.y,ext.x,ext.y,1.22,clampf(float(p.get("damage",8)),3,13)*b._hit_factor,kind,false,0,.18,"craft_"+str(p.key))
		b._signal("terrain",place.x,place.y,str(p.get("warning","机关将落 · 上下避让")),0,"craft_warning")

func render(n,b,camera: float) -> void:
	var active := current(b)
	if active.is_empty(): return
	var close := near(b)
	for p in active:
		var v := (_point(p)-Vector2(camera,0)).round()
		var col := _color(p)
		if p.kind=="ice":
			var center := (_zone(p)-Vector2(camera,0)).round()
			if center.x < -188 or center.x > 828: continue
			var ext := _shape(p).round()
			var outline := PackedVector2Array()
			for j in range(17): outline.append((center+Vector2.from_angle(float(j)*TAU/16.0)*ext).round())
			n.draw_colored_polygon(outline.slice(0,16),Color(col,.19))
			n.draw_polyline(outline,Color(col,.76),1.0)
			for i in range(7):
				var at: Vector2=center+Vector2((i-3)*ext.x/4.2,((i%3)-1)*ext.y*.37)
				n.draw_line(at.round(),(at+Vector2(7,-3)).round(),Color(col,.55),1)
			continue
		if v.x < -35 or v.x > 675: continue
		var spent: bool = used.has(p.key)
		var hue := Color("#6e6862") if spent else col
		n.draw_rect(Rect2(v.x-13,v.y-3,28,6),Color("#20201d98"))
		n.draw_rect(Rect2(v.x-3,v.y-35,7,38),INK)
		n.draw_rect(Rect2(v.x-12,v.y-36,26,18),INK)
		n.draw_rect(Rect2(v.x-10,v.y-34,22,14),Color("#44382d"))
		n.draw_rect(Rect2(v.x-10,v.y-34,22,2),hue)
		match p.kind:
			"beacon": n.draw_rect(Rect2(v.x-2,v.y-31,6,9),hue)
			"winch": n.draw_line(v+Vector2(-7,-24),v+Vector2(7,-31),hue,2)
			"supplies": n.draw_rect(Rect2(v.x-1,v.y-30,4,7),hue)
			"ward": n.draw_rect(Rect2(v.x-3,v.y-32,7,9),hue,false,1.0)
			"barrage": n.draw_line(v+Vector2(-7,-29),v+Vector2(7,-29),hue,2)
		if not spent and v.x>=70 and v.x<=560:
			var tag := Rect2(v.x-49,v.y-56,100,17)
			n.block(tag,Color("#201d22ee"))
			n.centered(tag,str(p.label),11,hue)
	if not close.is_empty():
		var use_chip := Rect2(222,307,196,29)
		n.block(use_chip,Color("#201d22ed"))
		n.block(Rect2(use_chip.position,Vector2(2,29)),_color(close))
		var control: String = str({"keyboard":"E","pad":"L3"}.get(n.input.last_device,"交互"))
		n.centered(use_chip,control+"  ·  "+gloss(close),12,_color(close))
