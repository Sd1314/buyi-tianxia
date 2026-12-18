extends RefCounted

## A soldier may answer pressure, not every single hit. The step and the
## warning both play in world time; the attack itself is a normal Battle move.
## A retreat never grants invincibility. No profile or save holds these timers.
const Data = preload("res://combat/catalog.gd")
const NIMBLE := ["scout","assassin","duelist","wolf"]
const LINE := ["spear","lancer","rider","guard","monk"]
const STOUT := ["brute","hammer","raider"]
const REAR := ["archer","crossbow","fire","healer","frost"]
# Retaliatory guard is a taught defensive move, not a global hit counter.
const GUARDS := ["shield","guard"]
const DEFENDERS := ["shield","guard","elite","duelist","hammer"]
const ARMOR_TELLS := {
	"brute":["slam","sweep"], "hammer":["quake","slam","bash"],
	"rider":["ride"], "lancer":["ride","flurry"], "raider":["slam"],
	"elite":["counter"], "duelist":["counter"], "guard":["counter","bash"],
}

static func is_committed(f: Dictionary) -> bool:
	if f.get("static",false) or f.get("boss",false) or float(f.get("guard",0))<=0: return false
	if float(f.get("broken",0))>0 or float(f.get("sealed",0))>0 or float(f.get("stun",0))>0: return false
	if float(f.get("wind",0))<=0 and float(f.get("swing",0))<=0 and float(f.get("follow",0))<=0: return false
	return str(f.get("action","")) in ARMOR_TELLS.get(str(f.get("id","")),[])

static func can_flinch(f: Dictionary) -> bool:
	return not (f.get("static",false) or f.get("boss",false) or f.get("riposte",false) or is_committed(f))

static func can_chain(f: Dictionary) -> bool:
	return can_flinch(f)


static func init(f: Dictionary, tutorial: bool) -> void:
	f.merge({"tutorial":tutorial, "answers":f.id in DEFENDERS and not (tutorial or f.boss or f.static),
		"riposte":false, "wake":false, "brace":0.0, "brace_max":0.0, "brace_x":0.0,
		"answer_at":0.0, "press_until":0.0, "press_hits":0, "press_dmg":0,
		"press_last":-1, "opening":0.0})

static func clear(f: Dictionary) -> void:
	f.press_hits = 0
	f.press_dmg = 0
	if not f.riposte: return
	f.riposte = false
	f.brace = .0
	f.wake = false
	f.wind = .0
	f.shielded = false

## A paid art, a deliberate heavy (not a fourth light), a rear attack or a
## support's control effect beats a brace. A regular follower tap alone does
## not steal the player's chance to parry. Normal chip and guard still apply.
static func resist(b, f: Dictionary, source: String, hit: Dictionary, force: bool, rear: bool) -> bool:
	var light: bool = hit.get("action","")=="attack"
	if f.sealed<=0 and ((source=="hero" and light and not rear) or (source=="ally" and not force)):
		return true
	clear(f)
	f.grace = .0
	f.stagger = .0
	f.stun = .21
	f.cool = .36
	f.opening = b.clock + 1.04
	b._pose(f,"hit",true)
	b.stats.interrupts += 1
	b._signal("interrupt",f.x,f.y,"截招",0,f.id,{"target":f.uid,"face":f.face})
	return false

static func contact(b, f: Dictionary, hit: Dictionary, rear: bool, damage: int) -> void:
	# Only an already active frontal guard can read repeated blocked taps.
	# A clean string on a soldier never buys the soldier a free armour window.
	if f.id not in GUARDS or f.guard<=0 or f.riposte or f.broken>0 or f.sealed>0 or b._aloft(f) or f.swing>0 or f.follow>0:
		return
	if rear or f.recover>0 or f.exposed>0:
		f.opening = b.clock + 1.08
		f.press_hits = 0
		return
	if b.clock<f.opening or b.clock<f.answer_at or hit.get("action","")!="attack" or hit.swing_id==f.press_last:
		return
	if b.clock>f.press_until:
		f.press_hits = 0
		f.press_dmg = 0
		f.press_until = b.clock+.78
	f.press_last = hit.swing_id
	f.press_hits += 1
	f.press_dmg += damage
	if f.press_hits>=3: begin(b,f,false)

static func begin(b, f: Dictionary, wake: bool) -> void:
	if not f.get("answers",false) or f.riposte or f.broken>0 or f.sealed>0 or f.recover>0 or b.clock<f.answer_at:
		return
	var dist := absf(b.player.x-f.x)
	if dist>128 or absf(b.player.y-f.y)>33 or (f.id in REAR and dist>60):
		return
	# One answer at a time. A boss's tell and mission attacks get priority.
	var active := 0
	for other in b.enemies:
		if other.uid==f.uid or other.hp<=0: continue
		if other.riposte: return
		if other.wind>0 or other.swing>0 or other.follow>0:
			active += 1
			if active>=2 or other.boss or b.difficulty==0 or other.aim!="hero" or b._threat_wait>.10:
				return
	var quick: bool = f.id in NIMBLE
	var heavy: bool = f.id in STOUT
	var retreat := 25.0 if quick else 5.0 if heavy else 13.0
	var action := "cut"
	if quick or f.id=="fanatic":
		action = "rush"
	elif f.id in LINE:
		action = "stab"
	elif heavy:
		action = "slam"
	if dist+4.0>float(Data.move_for(f.id,action)[0]) and f.id not in REAR:
		action = "rush"
	var move: Array = Data.move_for(f.id,action)
	b._turn(f,b.player)
	# Don't leave the advertised lane, snap behind someone, or retreat out
	# of reach of an idle attacker. Walls shorten a step rather than warping.
	var room := float(f.x-b.left_bound) if f.face>0 else float(b.right_bound-f.x)
	var step := maxf(.0,minf(room,minf(retreat,float(move[0])-dist-2.0)))
	f.brace_x = f.x-step*f.face
	f.brace_max = (.18 if wake else .12 if quick else .15) + (.025 if b.difficulty==0 else .0)
	f.brace = f.brace_max
	f.riposte = true
	f.wake = wake
	f.aim = "hero"
	f.action = action
	f.action_name = move[6]
	f.reach = float(move[0])
	f.lane = float(move[1])
	f.red = true
	f.shielded = true
	f.pass_side = 0
	f.wind = .0
	f.follow = .0
	f.swing = .0
	f.vx = .0
	f.vy = .0
	f.stun = .0
	f.stagger = .0
	f.grace = .0
	f.pose_len = f.brace_max
	b._pose(f,"land" if wake else "parry",true)
	var startup := .64 if heavy else .44 if quick else .51
	f.wind_max = maxf(.39,startup / b._tempo)
	f.answer_at = b.clock+f.brace_max+f.wind_max+[2.8,2.15,1.75][b.difficulty]
	b._threat_wait = maxf(b._threat_wait,f.brace_max+.1)
	b.stats.braces += 1
	b._signal("brace",f.x,f.y,"起身" if wake else "卸身",0,f.id,
		{"duration":f.brace_max, "target":f.uid, "wake":wake, "face":f.face,
		"action":action, "riposte":true, "reach":f.reach, "lane":f.lane})

static func step(b, f: Dictionary, d: float) -> void:
	f.x = move_toward(f.x,f.brace_x,210.0*d)
	f.brace = maxf(.0,f.brace-d)
	if f.brace>0: return
	f.wind = f.wind_max
	f.target_x = b.player.x
	f.target_y = b.player.y
	b._pose(f,"wind",true)
	b._signal("wind",f.x,f.y,"",0,f.id,{"action":f.action,"duration":f.wind_max,
		"red":true,"face":f.face,"target":f.uid,"riposte":true,"wake":f.wake,
		"reach":f.reach,"lane":f.lane})
