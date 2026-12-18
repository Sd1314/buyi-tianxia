extends SceneTree
## Controls only. No scripted damage, teleportation or direct state writes.
## godot --headless --path . -s combat/test_routes.gd -- [id] [difficulty] [Hz] [weapon] [policy]
const EngineScript = preload("res://combat/battle.gd")
var failures := 0
var cleared := 0
var sim_time := .0
var details := false

func _initialize():
	var params = OS.get_cmdline_user_args()
	var id: String = params[0] if params.size()>0 else "all"
	var difficulty := int(params[1]) if params.size()>1 else 1
	var hz := float(params[2]) if params.size()>2 else 60.0
	var weapon: String = params[3] if params.size()>3 else "blade"
	var tactic: String = params[4] if params.size()>4 else "mixed"
	details = params.has("trace")
	var stages = JSON.parse_string(FileAccess.get_file_as_string("res://world/levels.json"))
	for stage in stages:
		if stage.id==id or id=="all" or id=="boss" and stage.objective=="boss":
			_battle(stage,difficulty,hz,weapon,tactic)
	print("RESULT: %d cleared; %d failed; %.1f active seconds. %s %dhz %s %s" % [cleared,failures,sim_time,difficulty,hz,weapon,tactic])
	quit(1 if failures>0 or cleared==0 else 0)

func _battle(level: Dictionary,difficulty: int,hz: float,weapon: String,tactic: String) -> void:
	var b := EngineScript.new()
	var profile := {"difficulty":difficulty,"level":int(level.chapter)*5+1,
	"weapons":[weapon,"bow" if weapon!="bow" else "blade"],"companion":"" if level.id=="p1" else "1",
	"reserve":"2" if level.chapter>=2 or level.id=="c1m4" else "","auto_attack":false}
	b.setup(level,profile)
	var frames := 0
	var prev := {}
	while not b.won and not b.lost and frames<140*hz:
		var input := decide(b,frames,hz,tactic)
		b.step(1.0/hz,input)
		if details:
			for ev in b.events:
				if ev.type not in ["swing","ally","slash","shot"]:
					print("%06.3f %04d:%03d hp%-3d %s(%s) %03d %s" % [b.clock,b.player.x,b.player.y,b.player.hp,ev.type,ev.id,ev.amount,ev.text])
		prev=input
		frames+=1
	if b.won:
		cleared+=1
	else:
		failures+=1
	sim_time+=b.clock
	var failures_diag := ""
	if not b.won:
		failures_diag = " @ "+str(int(b.player.x))+","+str(int(b.player.y))+" "+b.reason
		for e in b.enemies:
			failures_diag += " %s[%d,%d;%d]"%[e.id,e.x,e.y,e.hp]
	print("%s %-6s W%02d %05.1fs HP%03d/%03d H%02d D%03d P%02d B%02d S%02d%s" % ["OK" if b.won else "NG",level.id,b.wave+1,b.clock,b.player.hp,b.player.max_hp,b.stats.hits,b.stats.taken,b.stats.parries,b.stats.breaks,b.stats.skills,failures_diag])

func decide(b, frame: int, hz: float, policy: String) -> Dictionary:
	var p: Dictionary = b.player
	var target := {}
	var dist := 99999.0
	var dodge := false
	var parry := false
	var evade_y := 0
	for e in b.enemies:
		if e.hp<=0: continue
		var diff := absf(p.x-e.x)+1.5*absf(p.y-e.y)
		if e.id=="banner":
			diff *= .61
		if diff<dist:
			target=e
			dist=diff
		if e.wind>0 and e.wind<.145 and absf(e.x-p.x)<e.reach+7 and absf(e.y-p.y)<=e.lane+3:
			if e.red and p.parry_cd<=0:
				parry=true
			elif e.action not in ["mend","volley","arrow","rally","storm","coin","seal","retreat","altar","walls","ember"]:
				dodge=true
	for h in b.hazards:
		if h.friendly: continue
		if h.delay < .138 and h.delay>0 and absf(h.x-p.x)<h.rx and absf(h.y-p.y)<h.ry:
			evade_y = 1 if p.y<251 else -1
			dodge=true
	for s in b.shots:
		if not s.friendly and absf(s.x-p.x)<25 and absf(s.y-p.y)<s.lane+3 and (p.x-s.x)*s.vx>0:
			dodge=true
	if target.is_empty():
		return {"x":1.0,"y":signf(254-p.y) if absf(p.y-254)>4 else .0}
	var dx: float = target.x-p.x
	var dy: float = target.y-p.y
	var side := signf(dx)
	var range_x: float = p.reach
	var in_range: bool = absf(dx)<range_x-3 and absf(dy)<24
	var cmd := {"x":side if absf(dx)>range_x*.71 else 0,"y":signf(dy) if absf(dy)>7 else .0}
	if policy=="guard" or policy=="mixed":
		if parry: return {"parry":true}
		if dodge and p.dodges>0:
			return {"dodge":true, "x":side if evade_y==0 else 0,"y":evade_y}
	if policy=="mixed" and not b.ally.is_empty() and p.assist_cd<=0 and dist<147:
		cmd.assist = (frame%3)==0
	elif policy=="mixed" and p.bond>=100 and dist<215:
		cmd.combo = (frame%3)==0
	elif in_range:
		if policy=="mixed" and p.energy>=42 and p.skill_b_cd<=0:
			cmd.skill_b = (frame%5)==0
		elif policy=="mixed" and p.energy>=25 and p.skill_a_cd<=0:
			cmd.skill_a = (frame%5)==0
		else:
			cmd.attack = (frame%maxi(3,roundi(hz*.154))) < maxi(1,roundi(hz*.083))
		if target.broken>0:
			cmd.attack = (frame%4)==1
	return cmd
