extends RefCounted
## A grounded, committed running opener. Arm by *travelling* at full tilt;
## short thumb corrections, holding into a wall and standing A don't count.
## No camera warp, teleport, target suction, armour or free dodge frames.
const Data = preload("res://combat/catalog.gd")
const RUN_SECONDS := .165
const RUN_DISTANCE := 18.0
const TRAVEL := {"blade":43.0, "spear":48.0, "heavy":35.0}
const LABEL := {"blade":"踏风斩", "spear":"逐影刺", "heavy":"冲山击"}

static func reset(p: Dictionary) -> void:
	if p.is_empty(): return
	p.rush_dir = 0
	p.rush_time = 0.0
	p.rush_origin = p.x
	p.rush_ready = false

static func _room(battle, p: Dictionary, direction: int, reach: float, lane: float) -> bool:
	if battle==null: return true
	if (float(battle.right_bound)-p.x if direction>0 else p.x-float(battle.left_bound))<16: return false
	for f in battle.enemies:
		if f.hp<=0 or f.z>38 or absf(f.y-p.y)>lane+5: continue
		var dx := float(f.x-p.x)*direction
		if dx>=-6 and dx<=reach+9: return false
	return true

static func track(p: Dictionary, move: Vector2, d: float, battle = null) -> void:
	if p.get("rush",false) and p.pose!="attack": p.rush=false
	if p.pose!="run" or p.lock>0 or p.stun>0 or p.z>0 or p.rolling>0 or p.slow_time>0 \
			or absf(move.x)<.78 or absf(move.y)>.48 or not TRAVEL.has(p.weapon):
		if p.get("rush_dir",0)!=0: reset(p)
		return
	var direction := 1 if move.x>0 else -1
	if int(p.get("rush_dir",0))!=direction:
		reset(p)
		p.rush_dir = direction
		return
	p.rush_time=minf(.25,float(p.rush_time)+d)
	var school: Array = Data.SCHOOLS[p.weapon]
	p.rush_ready = p.rush_time>=RUN_SECONDS and (float(p.x)-float(p.rush_origin))*direction>=RUN_DISTANCE \
			and (p.next_combo<=d or p.combo==4) and _room(battle,p,direction,school[0],school[1])

static func begin(p: Dictionary, move: Vector2, atk: Dictionary, battle = null) -> void:
	p.rush = false
	if not p.get("rush_ready",false): return
	var direction := int(p.rush_dir)
	reset(p)
	if atk.action!="attack" or p.combo!=1 or not TRAVEL.has(p.weapon) or p.face!=direction or move.x*direction<.78: return
	if not _room(battle,p,direction,atk.reach,atk.lane): return
	# Keep the original contact frame and the normal on-hit chain. A miss
	# means riding out the extra recovery instead of a free movement exploit.
	atk.rush = true
	atk.name = LABEL[p.weapon]
	atk.rush_origin = float(p.x)
	atk.rush_distance = TRAVEL[p.weapon]
	atk.advance = 0.0
	atk.recovery += .075
	atk["break"] *= 1.22
	atk.push = 104.0
	p.rush = true
	if battle!=null:
		battle._signal("rush_in",p.x,p.y,"",0,p.weapon,{"face":p.face,"distance":atk.rush_distance})

static func advance(battle, p: Dictionary, atk: Dictionary, d: float) -> void:
	if not atk.get("rush",false): return
	var progress := clampf(1.0-(float(atk.delay)-d)/maxf(float(p.wind_max),.001),0.0,1.0)
	var delta_x := float(atk.rush_distance)*progress*(1.55-.55*progress)
	var direction := int(atk.face)
	var step_x := maxf(0,delta_x-(float(p.x)-float(atk.rush_origin))*direction)
	for f in battle.enemies:
		if f.hp<=0 or f.z>38 or absf(f.y-p.y)>float(atk.lane): continue
		var dx := float(f.x-p.x)*direction
		if dx>=0: step_x = minf(step_x,maxf(0,dx-26.0))
	p.x += step_x*direction
	battle._clamp_player()
