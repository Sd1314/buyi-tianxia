extends RefCounted

## 野火 · 场内提示。只观察战斗真正结算的动作，不把按键当命中或用倒计时充当进度。
## The field remains playable at all times. Only durable facts are kept with the slot;
## reaction windows, currently lit keys and barks never survive a retry.
const STAGES := ["p1","p2","p3"]
const KEYS := {
	"move":["移动","WASD","左摇杆"], "attack":["普攻","J","X"],
	"dodge":["闪避","L","RT"], "jump":["跳跃","空格","A"], "interact":["交互","E","按左杆"],
	"assist":["援护","I","RB"], "parry":["弹反","Q","LB"],
	"skill_a":["武技","K","B"], "skill_b":["武技","U","Y"]
}
const COLOURS := {"gold":Color("#ffda8e"),"green":Color("#aee6bd"),"red":Color("#ff9485"),"amber":Color("#ffb373")}
var stage_id := ""
var lessons: Dictionary = {}
var first_pass := false
var source: Dictionary = {}
var attack_kind := ""
var near: Dictionary = {}
var focus := ""
var message := ""
var shade := "gold"
var response := ""
var remaining := 0.0
var support_until := -1.0
var red_thread := false
var active := false
# The first tell is owned by CounterHint. Subsequent lessons follow the
# attacker's uid, not their archetype (two bandits may act on the same line).
var counter_after := -1.0
var watched: Dictionary = {}
var counter_seen: Dictionary = {}

static func prepare(stage: Dictionary) -> void:
	# No enemy chases a player trying to locate the stick or the sewing box.
	# `stage` is the run's deep copy; preserve the catalogue and pre-update checkpoints.
	if stage.get("id","") == "p1" and stage.get("triggers",[]).size()>0:
		stage.triggers[0] = maxf(246.0,float(stage.triggers[0]))
		if not stage.waves[0].is_empty():
			stage.waves[0][0].x = maxf(385.0, float(stage.waves[0][0].x))

	# At the fork there should actually be time to pick up Xiao Man's bowl.
	# The next pair used to spawn before the player reached the item.
	if stage.get("id","")=="p2" and stage.get("triggers",[]).size()>1:
		stage.triggers[1] = maxf(560.0, float(stage.triggers[1]))
		if not stage.waves[1].is_empty():
			stage.waves[1][0].x = maxf(688.0, float(stage.waves[1][0].x))

func begin(id: String, state: Dictionary, replay: bool, props: Array, b) -> void:
	stage_id = id
	source = state
	first_pass = id in STAGES and not replay
	active = id in STAGES
	lessons = {}
	if first_pass:
		if not state.get("field_lessons") is Dictionary: state.field_lessons = {}
		if not state.field_lessons.get(id) is Dictionary: state.field_lessons[id] = {}
		lessons = state.field_lessons[id]
	counter_after = -1.0
	watched = {}
	counter_seen = {}
	if first_pass:
		for prior in STAGES:
			var record = state.field_lessons.get(prior,{})
			if record is Dictionary:
				for key in ["tip_intercept","tip_flank"]:
					if record.has(key): counter_seen[key] = true
	attack_kind = ""
	response = ""
	remaining = 0.0
	support_until = -1.0
	near = {}
	red_thread = "针线匣" in state.get("notes",[])
	for obj in props:
		if obj.get("opened",false) and obj.get("label","")=="针线匣": red_thread = true
	refresh(b,props)

func enabled() -> bool:
	return first_pass and bool(source.get("settings",{}).get("guide",true))

func _complete(key: String, reply := "", duration := 1.22) -> bool:
	if not first_pass or lessons.has(key): return false
	lessons[key] = true
	if not reply.is_empty() and enabled():
		response = reply
		remaining = duration
	return true

func picked(label: String) -> bool:
	if not active: return false
	if stage_id == "p1" and label=="针线匣":
		red_thread = true
		return _complete("find","阿母：袖口系块红布，就走不丢了。",2.0) and enabled()
	if stage_id == "p2" and label=="豁口瓷碗":
		return _complete("find","小满：碗给我，盐给大伙儿！",1.7) and enabled()
	return false

func step(b, props: Array, controls: Dictionary, dt: float) -> void:
	if not active: return
	remaining = maxf(0.0, remaining-dt)
	var p: Dictionary = b.player
	if first_pass:
		if stage_id=="p1" and float(controls.get("x",0))>0.08 and p.x>=103.0 and b.escort.get("moving",false):
			_complete("move")
		if stage_id=="p2" and red_thread and p.x>=310 and p.x<395 and not b.active:
			_complete("knot","阿母：都认准这根红布，往山上走。",1.6)
		for event in b.events:
			var kind := str(event.get("type",""))
			if enabled() and (not watched.is_empty() or counter_seen.size()<2):
				_watch_counter(event,b)
			match kind:
				"swing":
					attack_kind = str(event.get("action",""))
				"hit","block":
					if event.get("source","")!="hero" or float(event.get("amount",0))<=0: continue
					if stage_id=="p1":
						if attack_kind=="attack": _complete("strike")
						if attack_kind=="attack" and int(p.combo)>=2: _complete("chain")
					if stage_id=="p2" and float(b.clock)<support_until and float(p.ward)>0:
						_complete("link","大牛：对喽，我顶上，你收尾！",1.42)
						support_until = -1.0
					if stage_id=="p3" and attack_kind=="heavy": _complete("heavy")
				"dodge":
					if stage_id=="p1": _complete("roll","躲开后，再贴近出手。" if watched.is_empty() else "",1.05)
				"perfect":
					if stage_id=="p1": _complete("perfect","踩准了！完美闪避能回气。" if watched.is_empty() else "")
				"assist":
					if stage_id=="p2" and event.get("id","")=="石大牛" and not event.get("auto",false):
						# Manual support only teaches a follow-up if Da Niu drew a
						# real target; calling into empty air grants protection only.
						for foe in b.enemies:
							if float(foe.get("taunted",0))>0:
								support_until = float(b.clock)+2.7
								_complete("assist")
								break
				"break":
					if stage_id=="p3": _complete("stagger")
				"execute":
					if stage_id=="p3": _complete("follow","破防后第一次命中，追击会更重。",1.52)
				"parry":
					if stage_id=="p3" and event.get("id","")=="poqi": _complete("return")
				"wind":
					if stage_id=="p3" and event.get("id","")=="poqi":
						var move: String = str(event.get("action",""))
						if move in ["rush","sweep"]: _complete("read_"+move)
	refresh(b,props)

func _watch_counter(e: Dictionary, b) -> void:
	var target = e.get("target",0)
	match e.type:
		"wind":
			if e.get("riposte",false) and counter_after<0:
				# Let the first warning AND its recovery banner finish.
				counter_after = b.clock+1.9
		"brace":
			watched = {}
			if counter_seen.size()<2 and counter_after>=0 and b.clock>=counter_after:
				watched = {"uid":target,"start":Vector2(b.player.x,b.player.y),"rolled":false,"released":false,"lit":false}
		"enemy":
			if e.get("riposte",false) and watched.get("uid",-1)==target:
				watched.released = true
		"dodge":
			if not watched.is_empty(): watched.rolled = true
		"hurt":
			if e.get("target","")=="hero": watched = {}
		"parry":
			watched = {}
		"interrupt":
			if watched.get("uid",-1)==target: watched = {}

func _counter_tip(p: Dictionary, f: Dictionary, danger: Dictionary) -> bool:
	if f.is_empty() or p.stun>0 or p.z>0: return false
	if not danger.is_empty() and danger.uid!=f.uid: return false
	var dx: float = (p.x-f.x)*f.face
	var dy := absf(p.y-f.y)
	if f.riposte and not watched.rolled and p.rolling<=0 and dx>=-12 and dx<=90 and dy<=27:
		# Do not suggest an unavailable art, or start prompting too late for
		# its startup. A single cue lasts only for this live, cancellable tell.
		if not counter_seen.has("tip_intercept") and (f.brace>0 or f.wind>.35) and p.skill_a_cd<=0 and p.energy>=p.skill_a_cost:
			counter_seen.tip_intercept = _complete("tip_intercept")
			watched.lit = true
		if watched.lit and p.skill_a_cd<=0 and p.energy>=p.skill_a_cost and (f.brace>0 or f.wind>.15):
			_prompt("skill_a","抢在反击前，用武技截招","amber")
			return true
	if not watched.released or f.swing>0 or f.recover<=0 or counter_seen.has("tip_flank"): return false
	# A dash can still connect after the release event. Only credit a real
	# roll or positional escape once its last active frame has passed.
	var slipped: bool = Vector2(p.x,p.y).distance_to(watched.start)>10 and (dy>f.lane or dx < -12)
	if not watched.rolled and not slipped:
		watched = {}
		return false
	var line := "绕到背后，转身接连斩！" if dx < -12 and dy<=25 else "躲过反击，绕到背后再出手"
	counter_seen.tip_flank = _complete("tip_flank",line,1.46)
	_prompt("",line,"green")
	watched = {}
	return true

func _prompt(key: String, text: String, colour := "gold") -> void:
	focus = key
	message = text
	shade = colour

func refresh(b, props: Array) -> void:
	_prompt("","")
	near = {}
	if not enabled() or b.won or b.lost: return
	var p: Dictionary = b.player
	var nearest: Dictionary = {}
	var target: Dictionary = {}
	var danger: Dictionary = {}
	var stagger: Dictionary = {}
	var shortest := INF
	var reachable_air := false
	for f in b.enemies:
		if f.hp<=0: continue
		if not watched.is_empty() and watched.uid==f.uid: target = f
		var dist := absf(f.x-p.x)+1.5*absf(f.y-p.y)
		if dist<113 and float(f.get("z",0))>8.0: reachable_air = true
		if dist<shortest:
			shortest = dist
			nearest = f
		if f.broken>0 and not f.get("executed",false): stagger = f
		if f.wind>0 and str(f.get("aim",""))=="hero" and (danger.is_empty() or f.wind<danger.wind):
			danger = f
	if not watched.is_empty() and (target.is_empty() or (not target.riposte and (not watched.released or target.recover<=0))):
		watched = {}
	var chest: Dictionary = {}
	for obj in props:
		if obj.get("kind","")!="chest" or obj.get("opened",false): continue
		chest = obj
		if Vector2(obj.x,obj.y).distance_to(Vector2(p.x,p.y))<49.0: near = obj
		break
	if stage_id=="p3" and not danger.is_empty() and danger.id=="poqi":
		if danger.action=="rush" and danger.red:
			if (p.parry_cd>0 and p.parry<=0) or p.rolling>0:
				_prompt("move","红光奔袭，往上或往下让开","red")
			else:
				_prompt("parry","红光奔袭，读条将满时弹反","red")
			return
		if danger.action=="sweep" and not danger.red:
			if p.dodges>0: _prompt("dodge","横扫不能弹反，向外翻滚","amber")
			else: _prompt("move","横扫不能弹反，走出橙色范围","amber")
			return
	if stage_id=="p3" and not stagger.is_empty():
		_prompt("attack","金条打空了！趁破绽贴近追击","green")
		return
	if stage_id=="p1" and not danger.is_empty() and not danger.get("riposte",false) and not lessons.has("roll") and p.dodges>0:
		_prompt("dodge","敌人抬手了，往旁边闪！","red")
		return
	if stage_id=="p2" and float(b.clock)<support_until and not lessons.has("link") and not nearest.is_empty():
		_prompt("attack","大牛顶住了，靠近接一刀！","green")
		return
	# Once the boss starts a tell, don't flicker a pickup prompt across it
	# whenever an evasion passes the token. It can still be taken at any time.
	var occupied: bool = stage_id=="p3" and b.active and lessons.has("read_rush")
	if not occupied and not near.is_empty() and (nearest.is_empty() or shortest>119.0):
		_prompt("interact","替阿母收好针线匣" if stage_id=="p1" else "收起"+str(near.label)+"，打完带回去")
		return
	if remaining>0 and danger.is_empty():
		_prompt("",response,"green")
		return
	if b.ready_exit:
		_prompt("move",{"p1":"阿母跟上了，往右出村","p2":"领乡亲们往右走，上竹岗或下河滩","p3":"往右进哨棚，找崔伯"}[stage_id])
		return
	if stage_id in ["p1","p2"] and reachable_air and float(p.get("z",0))<=6.0:
		_prompt("jump","敌人被挑飞，跳起来追斩！","green")
		return
	if stage_id in ["p1","p2"] and reachable_air and float(p.get("z",0))>6.0:
		_prompt("attack","在空中接两刀，最后一刀砸落！","green")
		return
	if not watched.is_empty() and _counter_tip(p,target,danger): return
	var auto: bool = source.get("settings",{}).get("auto_attack",false)
	match stage_id:
		"p1":
			if not lessons.has("move") and not b.active:
				_prompt("move","向右走，带阿母离开灶屋")
			elif not b.active:
				if not chest.is_empty() and p.x < chest.x+44.0:
					_prompt("move","先靠近闪光的针线匣")
				elif not lessons.has("roll") and p.x>=246.0:
					_prompt("dodge","下一拨来了，试试朝前翻滚")
				else:
					_prompt("move","往右走，护着阿母过巷口")
			elif not nearest.is_empty():
				if absf(nearest.y-p.y)>35.0 and absf(nearest.x-p.x)<120.0:
					_prompt("move","上下走位，和敌人站到同一排")
				elif shortest>114.0 and not lessons.has("strike"):
					_prompt("move","靠近拦路的山贼再出手")
				elif not lessons.has("strike"):
					_prompt("attack","按住普攻，连斩拦路的敌人" if auto else "靠近后点按普攻，试试连斩")
				elif not lessons.has("roll"):
					_prompt("dodge","按方向翻滚，躲开敌人的攻击")
				elif not lessons.has("chain") and shortest<114.0:
					_prompt("attack","按住普攻，最后一式能挑飞敌人" if auto else "连续点按，最后一式能挑飞敌人")
		"p2":
			if not nearest.is_empty() and p.assist_name!="" and p.assist_cd<=0 and not lessons.has("link"):
				if absf(nearest.x-p.x)<186.0: _prompt("assist","喊大牛来，把敌人拦住！")
				else: _prompt("move","等敌人靠近，再喊大牛援护")
			elif not chest.is_empty() and p.x>=352 and p.x<chest.x+15 and shortest>119:
				_prompt("move","往路下边找，小满的碗掉了")
			elif not lessons.has("assist") and p.x<120.0:
				_prompt("move","沿山道往右走，大牛在身后")
		"p3":
			if not nearest.is_empty() and nearest.max_guard>0 and nearest.guard>0:
				if auto:
					if p.energy>=p.skill_a_cost and p.skill_a_cd<=0:
						_prompt("skill_a","用武技打空金色韧性条")
					elif p.energy>=p.skill_b_cost and p.skill_b_cd<=0:
						_prompt("skill_b","用武技打空金色韧性条")
					else:
						_prompt("attack","按住连斩回气，再用武技破防")
				elif p.charge>0 or (p.pose=="heavy" and p.lock>0):
					_prompt("attack","现在松手，打出蓄力重击","green")
				elif not lessons.has("heavy") or not lessons.has("follow"):
					_prompt("attack","长按再松手，重击能削掉金条")
			elif p.x<200.0 and not lessons.has("heavy") and not auto:
				_prompt("attack","长按再松手，试试蓄力重击")

func hotkey(device: String) -> String:
	if not KEYS.has(focus): return ""
	return str(KEYS[focus][1 if device=="keyboard" else (2 if device=="pad" else 0)])

func render_heading(n, area: Rect2) -> void:
	var badge := hotkey(str(n.input.last_device))
	var colour: Color = COLOURS[shade]
	var sized: float = n.font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var key_w := 0.0 if badge.is_empty() else maxf(33.0,ceilf(n.font.get_string_size(badge,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)+14.0)
	var pad := 0.0 if badge.is_empty() else 9.0
	var total := minf(area.size.x,ceilf(sized)+key_w+pad)
	var x := floorf(area.get_center().x-total*.5)
	if key_w>0.0:
		var slot := Rect2(x,area.position.y+2,key_w,21)
		n.draw_rect(slot,Color(colour,.105))
		n.draw_rect(slot,Color(colour,.87),false)
		n.centered(slot,badge,12,colour)
	n.centered(Rect2(x+key_w+pad,area.position.y,total-key_w-pad,area.size.y),message,14,colour)

func render_focus(n, rect: Rect2) -> void:
	var tint: Color = COLOURS[shade]
	# Fixed corner brackets; no moving hit boxes or full-screen blinking.
	var r := rect.grow(-2)
	for u in [-1,1]:
		for v in [-1,1]:
			var xy := (r.get_center()+Vector2(float(u)*r.size.x/2,float(v)*r.size.y/2)).round()
			n.draw_line(xy,xy-Vector2(9*u,0),tint,2.0)
			n.draw_line(xy,xy-Vector2(0,9*v),tint,2.0)

func render_landmarks(n, props: Array, camera: float, clock: float) -> void:
	if not active: return
	for obj in props:
		if stage_id=="p2" and red_thread and obj.get("kind","")=="signal":
			var pole := Vector2(roundf(obj.x-camera),roundf(obj.y)-43)
			if pole.x>=-24 and pole.x<=664: _ribbon(n,pole,clock,1,16)
		if not enabled() or obj.get("kind","")!="chest" or obj.get("opened",false): continue
		if focus!="interact" or near.is_empty(): continue
		var at := Vector2(roundf(obj.x-camera),roundf(obj.y)-34)
		var c: Color = COLOURS.gold
		n.draw_line(at+Vector2(-5,-5),at,c,2)
		n.draw_line(at,at+Vector2(5,-5),c,2)
		n.draw_line(at+Vector2(0,-10),at,c,2)

func _ribbon(n, point: Vector2, clock: float, face: int, count: int) -> void:
	var root := point.round()
	for i in range(count):
		var wave := roundf(sin(4.0*clock-float(i)*.52)*float(i)*.18)
		var pos := root+Vector2(i*face,floorf(float(i)*.33)+wave)
		n.draw_rect(Rect2(pos,Vector2(1,3)),Color("#85232f"))
		n.draw_rect(Rect2(pos,Vector2(1,1)),Color("#ff7654"))
	n.draw_rect(Rect2(root-Vector2(2,2),Vector2(5,4)),Color("#c64037"))
	n.draw_rect(Rect2(root-Vector2(1,2),Vector2(3,1)),Color("#ffd89a"))

func render_ribbon(n, point: Vector2, face: int, clock: float) -> void:
	if red_thread and stage_id in ["p1","p2"]:
		_ribbon(n,point+Vector2(-7*face,-21),clock,-face,9)
