extends SceneTree

## Focused integration checks. Targets and equipment set through setup.
## No rendering, direct damage calls or privileged game commands.
const Battle = preload("res://combat/battle.gd")
const Catalog = preload("res://combat/catalog.gd")
var errors: Array = []
var checks := 0
var total_ticks := 0
var events := {}
var events_list := []

func _initialize() -> void:
	contracts()
	controls()
	armor()
	windows()
	weapons()
	team()
	objectives()
	for_each_fighter()
	invariants()
	print("COMBAT: %s checks, %s frames, %s failures" % [checks,total_ticks,errors.size()])
	quit(0 if errors.is_empty() else 1)

func expect(pass_: bool,label: String) -> void:
	checks+=1
	if not pass_:
		errors.append(label)
		push_error(label)

func fight(id := "trap", x := 123, y :=255, profile := {}, hp := 1800):
	var b := Battle.new()
	var level := {"id":"tests","waves":[[{"id":id,"x":x,"y":y,"hp":hp}]],"triggers":[0],"exit":834,"width":899,"chapter":1}
	b.setup(level,profile)
	events = {}
	events_list = []
	return b

func record(b, input: Dictionary = {}, n :=1, hz :=120.0) -> void:
	for i in range(n):
		b.step(1.0/hz,input)
		total_ticks+=1
		for ev in b.events:
			events[ev.type] = int(events.get(ev.type,0))+1
			events_list.append(ev.duplicate())

func contracts() -> void:
	var b := Battle.new()
	var originals := {"width":960,"waves":[[{"id":"bandit","x":333,"y":241}],[{"id":"poqi","x":615,"y":243}]],"triggers":[0,474],"boss":"跛脚七","exit":910.0}
	var immutable := JSON.stringify(originals)
	b.setup(originals,{})
	expect(JSON.stringify(originals)==immutable and b.total_waves==2,"pure input")
	expect(b.wave==0 and b.enemies.size()==1 and b.player.x==75 and b.player.y==255,"start and trigger")
	expect(b.right_bound<474,"prevent sequence bypass")
	record(b,{"x":1},180)
	expect(b.player.x<=b.right_bound and b.wave==0,"first fight stays gated")
	b.setup({"width":864,"waves":[[{"id":"qian"},{"id":"tugang"}]],"boss":"钱满仓","start":520},{})
	expect(b.enemies.size()==2 and b.player.x==520,"twin bosses not duplicated, read checkpoint")
	b.setup({"width":650,"boss":"梁崇","chapter":6},{})
	expect(b.enemies.size()==1 and b.enemies[0].id=="final","boss shorthand")
	b.setup({"width":1100,"exit":999,"waves":[]},{})
	expect(not b.won and b.ready_exit,"no free win before exit")
	record(b,{"x":1},850)
	expect(b.won and not b.lost,"exit by walking")
	record(b,{"attack":true},4)
	expect(b.events.is_empty(),"result emits once")
	b.setup({"width":990,"waves":[[{"id":"archer","x":489}]],"triggers":[339]}, {"companion":1,"reserve":2})
	expect(not b.won and not b.lost and b.wave==-1 and not b.ready_exit and b.stats.kills==0,"fresh battle state")

func controls() -> void:
	var b = fight()
	record(b,{"attack":true})
	expect(b.player.pose=="attack" and b.player.combo==1,"immediate attack")
	record(b,{},42)
	record(b,{"attack":true})
	expect(b.player.combo==2,"second hit")
	record(b,{},42)
	record(b,{"attack":true})
	expect(b.player.combo==3,"third hit")
	record(b,{},18)
	expect(b.stats.hits==3 and events.get("swing",0)==3,"three attack impacts")
	b=fight()
	record(b,{"attack":true},67)
	expect(b.player.charge>.12 and b.player.pose=="charge","hold charges after first slash")
	record(b,{},41)
	var has_heavy := false
	for e in events_list:
		if e.type=="swing" and e.action=="heavy": has_heavy=true
	expect(has_heavy,"release heavy")
	b=fight("trap",127,255,{"auto_attack":true})
	record(b,{"attack":true},201)
	expect(events.get("swing",0)>=4 and b.player.charge<=0,"accessible continuous combo")
	b=fight("trap",320)
	record(b,{"dodge":true})
	record(b,{},42)
	record(b,{"dodge":true})
	record(b,{},42)
	record(b,{"dodge":true})
	expect(events.get("dodge",0)==2 and b.player.dodges==0,"two dodge charges")
	record(b,{},155)
	expect(b.player.dodges==1,"first dodge refill")
	record(b,{},230)
	expect(b.player.dodges==2 and b.player.dodge_cd==0,"second dodge refill")
	b=fight("trap",620)
	record(b,{"y":-1.0},120)
	expect(b.player.y==204,"far lane limit")
	record(b,{"y":1.0},120)
	expect(b.player.y==297,"near lane limit")
	b=fight("trap",118,205)
	record(b,{"attack":true})
	record(b,{},25)
	expect(not events.has("hit"),"off-lane swing misses")
	b=fight("trap",118,255,{"weapons":["blade","bow"]})
	record(b,{"swap":true},61)
	expect(b.player.weapon=="bow" and b.player.alt_weapon=="blade" and events.get("swap",0)==1,"one swap per press")

func armor() -> void:
	var b = fight("shield",124)
	record(b,{"attack":true})
	record(b,{},36)
	expect(events.has("block") and b.enemies[0].guard<b.enemies[0].max_guard,"light attack deflected")
	record(b,{"heavy":true})
	record(b,{},33)
	expect(events.has("break") and b.enemies[0].broken>2.70,"heavy breaks guard")
	record(b,{},42)
	record(b,{"attack":true})
	record(b,{},38)
	record(b,{"attack":true})
	record(b,{},37)
	expect(events.get("execute",0)==1,"one finisher per opening")
	record(b,{},292)
	expect(b.enemies[0].broken<=0 and b.enemies[0].guard>0,"guard restored after three seconds")

func windows() -> void:
	var b = fight("bandit",121)
	while b.clock < 4.0 and (b.enemies[0].wind<=0 or b.enemies[0].wind>.116):
		record(b)
	expect(b.enemies[0].red and b.enemies[0].wind>0,"red telegraph")
	record(b,{"parry":true})
	record(b,{},26)
	expect(events.has("parry") and b.slow>0 and b.player.hp==b.player.max_hp and b.player.energy>70,"perfect guard")
	b = fight("bandit",121)
	while b.clock < 4.0 and (b.enemies[0].wind<=0 or b.enemies[0].wind>.116):
		record(b)
	record(b,{"dodge":true,"y":1})
	record(b,{},22)
	expect(events.get("perfect",0)==1 and b.slow>0 and b.player.energy>70,"perfect dodge once")
	b = fight("bandit",121)
	record(b,{"dodge":true,"x":-1})
	record(b,{},109)
	expect(not events.has("perfect"),"no free perfect")
	b = fight("bandit",121)
	record(b,{},860)
	expect(b.player.hp<b.player.max_hp and events.has("down"),"hit chain and get-up")
	b = fight("bandit",121,255,{"pots":1})
	record(b,{},150)
	record(b,{"heal":true})
	expect(b.player.hp==b.player.max_hp and b.player.pots==0,"medicine consumed after injury")

func weapons() -> void:
	for wep in Catalog.SCHOOLS:
		var names := []
		for action in ["skill_a","skill_b"]:
			var b = fight("trap",134,255,{"weapons":[wep]})
			var p: Dictionary = b.player
			var cost := float(p[action+"_cost"])
			record(b,{action:true},3)
			expect(absf(float(p.energy)-(52-cost))<1.0, "energy debit %s %s" % [wep,action])
			record(b,{},117)
			expect(events.get("skill",0)==1 and b.stats.damage>0,"ability hit %s %s" % [wep,action])
			names.append(b.player[action])
		expect(names[0]!=names[1],"independent ability names "+wep)
	for wep in ["blade","spear","bow"]:
		var b = fight("trap",175,255,{"weapons":[wep]})
		record(b,{"attack":true})
		record(b,{},53)
		expect((b.stats.hits>0)==(wep!="blade"),"reach "+wep)
	var b = fight("trap",127,255,{"energy":1})
	record(b,{"skill_b":true})
	expect(events.has("error") and not events.has("skill"),"out-of-energy warning")
	b=fight("trap",135,255,{"weapons":["bow"]})
	record(b,{"attack":true},17)
	expect(b.shots.size()==1 and b.shots[0].friendly,"physical arrows")

	b=fight("trap",120,255,{"weapons":["blade","bow"],"nodes":{"blade":[1.0,2.0,4.0]},"forge":{"blade":4}})
	expect(b.player.skill_a_cost==22 and b.player.skill_b_cost==37 and b.player.attack > 19.8,"per-school nodes and forge")
	record(b,{"swap":true})
	expect(b.player.skill_a_cost==25 and b.player.skill_b_cost==42,"swap restores independent costs")

func team() -> void:
	for i in range(1,13):
		var b = fight("trap",132,255,{"companion":str(i)})
		expect(b.ally.name==Catalog.ALLIES[i],"partner ID %d" % i)
		record(b,{"assist":true})
		record(b,{},366)
		expect(events.get("assist",0)==1 and b.player.assist_cd>0,"assist activation %d" % i)
		expect(b.stats.damage>0,"autonomous ally %d" % i)
	var f = fight("trap",132,255,{"companion":"1","reserve":"7","auto_attack":true})
	expect(f.bond_name=="蛮牛冲撞","assigned pair")
	for i in range(1650):
		record(f,{"attack":true})
		if f.player.bond>=100: break
	while f.player.stun>0 and not f.lost: record(f)
	record(f,{"combo":true})
	record(f,{},47)
	expect(events.has("combo") and f.combo_time>.8 and f.player.inv>0,"bond cinematic protection")
	record(f,{},200)
	expect(events.get("burst",0)>=3,"bond pulses")
	f=fight("trap",134,255,{"companion":"1","reserve":"7","bond_unlocked":false})
	expect(f.bond_name=="","affinity gate")
	f=fight("trap",134,255,{"companion":"1","reserve":"4"})
	record(f,{"assist":true})
	expect(events.has("heal") and f.ally.name=="石大牛","reserve triggers instead of ally")
	f=fight("trap",134,255,{"companion":"1","reserve":"1"})
	expect(f.reserve_name=="" and f.bond_name=="","one person cannot fight twice")

func objectives() -> void:
	var b := Battle.new()
	b.setup({"width":700,"objective":"timed","limit":1.0,"waves":[[{"id":"trap","x":300}]]},{})
	record(b,{},144)
	expect(b.lost and not b.won and b.remaining==0,"timed loss")
	var data = JSON.parse_string(JSON.stringify(b.checkpoint()))
	b.resume(data,{"difficulty":1})
	expect(not b.lost and b.remaining>0 and b.enemies.size()==1,"JSON resume")
	b.setup({"width":1000,"objective":"defend","guard_name":"绣旗","guard_x":485,"guard_hp":4,"waves":[[{"id":"bandit","x":446},{"id":"spear","x":451,"y":245}]]},{})
	record(b,{},600)
	expect(b.lost and b.escort.hp==0 and b.reason.contains("绣旗"),"lost defended flag")
	b.setup({"width":1000,"objective":"escort","escort_name":"母亲","waves":[[{"id":"trap","x":575}]]},{})
	record(b,{"x":1},122)
	expect(b.escort.name=="母亲" and b.escort.x>73 and b.escort.x<b.player.x,"escort walk")
	b.setup({"width":900,"objective":"destroy","waves":[[{"id":"cart","x":121,"y":255,"hp":1},{"id":"guard","x":385}]]},{})
	record(b,{"attack":true})
	record(b,{},75)
	expect(b.won and b.stats.kills==1,"destroy target routs optional defenders")
	b.setup({"width":1100,"objective":"clear","waves":[[{"id":"trap","x":115,"y":255,"hp":2}],[{"id":"bandit","x":487,"y":255}]],"triggers":[0,400]}, {"max_hp":20})
	record(b,{"attack":true})
	record(b,{"x":1},334)
	expect(b.wave==1,"second encounter spawned")
	record(b,{},1300)
	expect(b.lost,"failing late encounter")
	b.retry()
	expect(not b.won and not b.lost and b.player.x>=360 and b.player.hp==b.player.max_hp and b.total_waves==1,"restart only last encounter")
	b.setup({"width":900,"objective":"boss","waves":[[{"id":"final","x":143,"y":255,"hp":50}]],"chapter":6},{"attack":2000,"weapons":["blade"]})
	record(b,{"skill_b":true})
	record(b,{},80)
	expect(b.enemies.size()==1 and b.enemies[0].phase==2 and b.enemies[0].hp>0 and events.has("phase"),"final transformation cannot be skipped by burst")

func for_each_fighter() -> void:
	var actions := {}
	for id in Catalog.FIGHTERS:
		var b = fight(id,110,249,{"max_hp":5000})
		for i in range(1300):
			record(b,{"x":signf(b.enemies[0].x-b.player.x) if absf(b.enemies[0].x-b.player.x)>39 else .0,"y":signf(b.enemies[0].y-b.player.y) if absf(b.enemies[0].y-b.player.y)>8 else .0})
			if b.won or b.lost: break
		for e in events_list:
			if e.type=="wind":
				actions[e.action] = true
		expect(events.has("wind") and events.has("enemy"),"enemy action "+id)
		if id=="hanbao": expect(events.has("rally") and b.enemies.size()>1,"Han Bao raises altar")
	expect(actions.size()>=21,"move coverage: "+str(actions.keys()))

func invariants() -> void:
	var positions := []
	for hz in [30,60,90,120]:
		var b = fight("trap",705)
		record(b,{"x":1},hz*2,hz)
		positions.append(b.player.x)
		expect(absf(b.player.x-407.0)<.01 and absf(b.clock-2.0)<.001,"consistent movement "+str(hz))
	var rng := RandomNumberGenerator.new()
	rng.seed=75027
	for hz in [30,60,90,120]:
		var b = fight("xiongba",226,284,{"companion":11,"reserve":10,"weapons":["bow","heavy"],"max_hp":10000},50000)
		for j in range(4400):
			var input := {"x":rng.randf_range(-1,1),"y":rng.randf_range(-1,1),"attack":rng.randf()<.40}
			input[Battle.BINDINGS[rng.randi_range(0,Battle.BINDINGS.size()-1)]]=rng.randf()<.36
			record(b,input,1,hz)
			var p: Dictionary = b.player
			if p.x<b.left_bound-.01 or p.x>b.right_bound+.01 or p.y<204 or p.y>297 or p.hp>p.max_hp or p.hp<0 or p.energy<0 or p.energy>100 or (b.won and b.lost):
				expect(false,"state invariant %s %s: (%s %s) bounds %s %s" % [hz,j,p.x,p.y,b.left_bound,b.right_bound])
				break
		expect(not b.won and not b.lost,"extended stress state "+str(hz))
