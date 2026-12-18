extends RefCounted

## A lane director, not a second combat simulation. Only free actors ask to
## steer/start a tell. Windups, hit reactions, hurtboxes, target selection and
## travel are still owned by Battle. Transient route state lives on the actor
## so retries, other rooms and simultaneous battles never share a ticket.
const Data = preload("res://combat/catalog.gd")
const RUNNERS := ["bandit","fanatic","scout","wolf","assassin","duelist"]
const BACKLINE := ["archer","crossbow","healer","fire","frost"]
const VOLLEYS := ["arrow","volley","frost","ballista","ember","seal","coin","walls","storm"]
const FAR_ATTACK := ["arrow","volley","frost","ember","seal","mend","rally"]

static func _crossing(b, f: Dictionary) -> bool:
	return f.get("pass_until",0.0)>b.clock and f.get("pass_side",0)!=0 and not f.get("riposte",false)

static func _approach(diff: float) -> float:
	return clampf(diff*.24,-1.0,1.0) if absf(diff)>1.4 else 0.0

static func steer(b, f: Dictionary, target: Dictionary, action: String, base: Vector2) -> Vector2:
	if f.boss or f.static or f.uid_leader or b.enemies.size()<2 or f.get("tutorial",false):
		f.pass_side = 0
		return base
	# Never divert a mission attacker, taunted foe or an earned riposte.
	if target.id!="hero" or f.taunted>0 or f.get("riposte",false):
		f.pass_side = 0
		return base
	# A bamboo fork can be narrower than the detour itself. Use the
	# authored lane there instead of trying to pass through the divider.
	if b.field.kind=="bamboo" and not b.field.route.is_empty():
		var along := float(target.x-b.field.spec.gate)
		if along>=-40.0 and along<=b.field.spec.length+40.0:
			f.pass_side = 0
			return base
	var dx := float(f.x-target.x)
	var side := 1.0 if dx>=0.0 else -1.0
	var dist := absf(dx)
	if dist>254.0:
		f.pass_side = 0
		return base
	var leader := INF
	var covered := false
	var other_lane := false
	for a in b.enemies:
		if a.uid==f.uid or a.hp<=0 or a.static or a.uid_leader or a.id in BACKLINE: continue
		if _crossing(b,a):
			other_lane = true
			continue
		var ahead := float(a.x-target.x)*side
		if ahead< -8.0 and ahead> -168.0:
			other_lane = true
		elif ahead>=0 and ahead<dist+20 and ahead<220.0:
			covered = true
			if ahead<dist-1.0 or (absf(ahead-dist)<=1 and a.uid<f.uid):
				leader = minf(leader,ahead)
	# Ranged support steps up under cover rather than idling at maximum
	# range. Offsetting its line leaves a recognizable gap behind the screen.
	if action in FAR_ATTACK:
		if covered and dist>108.0:
			var move: Array = Data.move_for(f.id,action)
			var desired := minf(float(move[0])-24,169.0+float(f.uid%3)*14)
			var offset := minf(27.0,float(move[1])*.56)
			var lane := clampf(target.y+offset*(1 if f.uid%2 else -1),206,295)
			return Vector2(-side if dist>desired else 0.0,_approach(lane-f.y))
		return base
	# Only the second file may take a long way round. It must be a real path:
	# no teleport, no immunity, room for the flank and a deadline if kited.
	if _crossing(b,f):
		var origin := float(f.pass_side)
		if dx*origin<=-38 or (target.x-36 if origin>0 else b.width-36-target.x)<38 or (not covered and not other_lane and dist>74):
			f.pass_side = 0
			return base
		return Vector2(-origin,_approach(f.pass_y-f.y))
	f.pass_side = 0
	if leader==INF or f.id in BACKLINE or action=="retreat": return base
	var room: float = target.x-36 if side>0 else b.width-36-target.x
	var flanker: bool = f.id in RUNNERS and not other_lane and room>46 and f.get("pass_after",0.0)<=b.clock
	if flanker and dist>=56 and dist<=minf(197.0,f.speed*2.6) and (b.chapter>0 or b.wave>0):
		f.pass_side = side
		f.pass_y = clampf(target.y+(43.0 if target.y<250 else -43.0),206,295)
		f.pass_until = b.clock+minf(3.6,(dist+58.0)/maxf(36.0,f.speed)+.24)
		f.pass_after = f.pass_until+4.5
		return Vector2(-side,_approach(f.pass_y-f.y))
	# A third melee unit approaches half a lane away, then commits rather
	# than waiting for the player to kill the first two.
	if dist>83 and dist<195 and dist-leader<88 and f.id not in ["rider","lancer"]:
		var wing := clampf(target.y+(30 if target.y<250 else -30),206,295)
		return Vector2(-side*.85,_approach(wing-f.y))
	return base

## At most two live calls (one on story), and only one ranged salvo.
## Stagger close releases too: a slow warning followed by a quick attack
## must not turn into two hits arriving on the same simulation tick.
static func allow(b, f: Dictionary, target: Dictionary, action: String) -> bool:
	if b._threat_wait>0.0 or _crossing(b,f): return false
	var count := 0
	for a in b.enemies:
		if a.uid==f.uid or a.hp<=0: continue
		if a.get("riposte",false): return false
		if a.wind<=0 and a.swing<=0 and a.follow<=0: continue
		count += 1
		if count>=2 or b.difficulty==0: return false
		if a.action in VOLLEYS and action in VOLLEYS: return false
		if a.aim!=target.id: continue
		if target.id!="hero": return false
		var wind := maxf(.255,float(Data.move_for(f.id,action)[2])/b._tempo*(.88 if f.boss and f.phase==2 else 1.0))
		if a.wind>0 and absf(a.wind-wind)<(.165 if b.difficulty==2 else .205): return false
	return true

static func gap(b, f: Dictionary, action: String) -> float:
	var pause: float = [.39,.27,.22][b.difficulty]
	if f.boss or action in VOLLEYS: pause+=.055
	return pause
