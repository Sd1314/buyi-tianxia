extends RefCounted

## Deterministic read-only view model for a lane-based beat 'em up.
## The scene supplies input and draws state; this script never touches the tree.
const Data = preload("res://combat/catalog.gd")
const Stronghold = preload("res://combat/stronghold.gd")
const Counter = preload("res://combat/counter_rules.gd")
const Pressure = preload("res://combat/pressure.gd")
const Rush = preload("res://combat/rush_rules.gd")
const Arsenal = preload("res://combat/arsenal_effects.gd")
const SkyRoute = preload("res://combat/sky_routes.gd")
const Forms = preload("res://combat/weapon_forms.gd")
const Craft = preload("res://world/stagecraft.gd")
const Ford = preload("res://world/chapter_one_events.gd")
const TICK := 1.0 / 120.0
const Y_MIN := 204.0
const Y_MAX := 297.0
const DASH_REFILL := 1.85
const SKILL_A_COST := 25.0
const SKILL_B_COST := 42.0
const BINDINGS := ["interact","assist","combo","skill_a","skill_b","swap","parry","dodge","heal","heavy","jump"]
const GRAVITY := 1660.0
const TAKEOFF := 446.0
const NORMAL_LINK_WINDOW := .22
# Each entry is in 120 Hz simulation ticks: wind-up, confirmed recovery,
# full recovery. The first strike retains its old contact frame. The
# second and third have distinct beats; the fourth must finish normally
# unless a deliberate chase, skill, timed guard or dodge takes priority.
# A blocked attack/whiff never gets the early normal-attack cancel.
const STRING_TIMING := {
	"blade":[Vector3i(8,16,25), Vector3i(12,19,28), Vector3i(16,23,32), Vector3i(21,47,47)],
	"spear":[Vector3i(11,17,28), Vector3i(14,20,31), Vector3i(18,24,34), Vector3i(24,47,47)],
	"heavy":[Vector3i(19,18,33), Vector3i(21,21,36), Vector3i(25,25,39), Vector3i(30,52,52)],
	"bow":[Vector3i(10,18,27), Vector3i(13,20,29), Vector3i(16,23,34), Vector3i(21,46,46)]
}
const NORMAL_WEIGHTS := [.72,.78,.86,1.18]
# Heavy keeps its stance damage, reach and full-power charged/skill attacks.
# Its old 1.62 school power should not turn every quick tap into a heavy blow.
const HEAVY_NORMAL_POWER := 1.07
# Radii of the extra shock wave at full energy, in ground-plane pixels.
const BURST_SIZE := {
	"blade":Vector2(145,66), "spear":Vector2(175,53),
	"heavy":Vector2(159,84), "bow":Vector2(128,70)
}
const FORMATS := {"清剿":"clear","护送":"escort","防守":"defend","守村":"defend","追击":"chase","破营":"destroy","限时":"timed","首领":"boss"}
const GOALS := {"clear":"清退敌兵","escort":"护送","defend":"守住","chase":"追上敌将","destroy":"摧毁器械","timed":"限时突围","boss":"击退首领"}
const EFFECT_RULES := {
	"blade":["斩","连斩","回风","挑月","劈岳"],
	"spear":["探","点","荡","惊鸿","贯阵"],
	"heavy":["砸","撼","裂","拔山","摧山"],
	"bow":["弦","追羽","疾雨","飞隼","贯云"]
}

var field := Stronghold.new()
var player: Dictionary = {}
var ally: Dictionary = {}
var escort: Dictionary = {}
var enemies: Array = []
var shots: Array = []
var hazards: Array = []
var events: Array = []
var won := false
var lost := false
var reason := ""
var clock := 0.0
var hitstop := 0.0
var slow := 0.0
var remaining := 0.0
var width := 960.0
var wave := -1
var total_waves := 0
var left_bound := 36.0
var right_bound := 924.0
var objective := "clear"
var objective_label := ""
var exit_x := 0.0
var kills := 0
var reserve_name := ""
var bond_name := ""
var champion := ""
var stats := {}
var scene_time := 0.0
var chapter := 0
var difficulty := 1
var active := false
var ready_exit := false
var combo_time := 0.0
var cue := ""
var cue_time := 0.0
var _level := {}
var _profile := {}
var _waves := []
var _triggers := []
var _pressed := {}
var _held := false
var _attack_axis := Vector2.ZERO
var _link_target := 0
var _link_target_distance := INF
var _normal_live_swing := 0
var _normal_confirmed_swing := 0
var _normal_press_swing := 0
var _dodge_axis := Vector2.ZERO
var _repeat_pending := false
var _down_time := 0.0
var _moves := {}
var _slot := 0
var _arms := []
var _next_id := 0
var _acc := 0.0
var _next_wave := 0.0
var _limit := 0.0
var _chase_uid := 0
var _archive := {}
var _auto := false
var _power := 16.0
var _defense := 0.0
var _break_bonus := 1.0
var _speed := 1.0
var _tempo := 1.0
var _toughness := 1.0
var _hit_factor := 1.0
var _threat_wait := 0.0
var _weapon_rank := 0
var _forge_rank := 0
var _nodes := []
var _outgoing := {}
var _ally_power := 1.0

var craft := Craft.new()

func setup(level: Dictionary, profile: Dictionary = {}) -> void:
	_level = level.duplicate(true)
	field.reset(_level)
	craft.begin(_level)
	_profile = profile.duplicate(true)
	width = maxf(400.0,float(level.get("width",960)))
	chapter = clampi(int(level.get("chapter",0)),0,6)
	var diff = profile.get("difficulty",1)
	if str(diff).is_valid_int() or diff is float:
		difficulty = clampi(int(diff),0,2)
	else:
		difficulty = 0 if diff in ["剧情","story","easy"] else (2 if diff in ["困难","hard"] else 1)
	objective = str(level.get("objective","clear"))
	objective = FORMATS.get(objective,objective)
	exit_x = clampf(float(level.get("exit",0)),0.0,width-36.0)
	_limit = maxf(0.0,float(level.get("limit",110.0 if objective in ["chase","timed"] else 0)))
	if _limit > 0.0:
		_limit *= [1.40,1.0,.91][difficulty]
	remaining = _limit
	won = false
	lost = false
	reason = ""
	events = []
	stats = {"kills":0, "hits":0, "max_chain":0, "damage":0, "taken":0, "perfect":0, "parries":0, "breaks":0, "executions":0, "skills":0, "assists":0, "bonds":0, "revives":0, "objects":0, "defeated":[]}
	stats.merge({"braces":0,"ripostes":0,"interrupts":0,"launches":0, "air_hits":0, "juggles":0, "slams":0, "cancels":0, "arcade_bursts":0, "forms":0,"sky_arts":0,"sky_hits":0,"art_links":0,"landing_links":0})
	enemies = []
	shots = []
	hazards = []
	_clock_reset()
	_archive = {}
	_pressed = {}
	_held = false
	_repeat_pending = false
	_down_time = 0.0
	_moves = {}
	_slot = 0
	_auto = bool(profile.get("auto_attack",false))
	_next_id = 0
	_chase_uid = 0
	_acc = 0.0
	left_bound = 36.0
	right_bound = width-36.0
	wave = -1
	active = false
	ready_exit = false
	cue = ""
	kills = 0
	champion = ""
	_outgoing = {}
	_configure_fighters()
	_prepare_waves()
	_try_wave()
	field.arrived(self)
	_update_goal()
	_archive = _safe_point()

## Called just after step(), before the scene dispatches events. Only a true
## result may consume a charge from the caller's (save-backed) satchel.
func arsenal_item_block(id: String) -> String:
	return Arsenal.item_block(self,id)

func can_use_arsenal_item(id: String) -> bool:
	return arsenal_item_block(id).is_empty()

func use_arsenal_item(id: String) -> bool:
	return Arsenal.use_item(self,id)

## Pause settings apply immediately, including on retry. A held charge must
## never leak into the new mode as a surprise heavy attack.
func set_auto_attack(enabled: bool) -> void:
	_auto = enabled
	_profile.auto_attack = enabled
	_down_time = .0
	_held = false
	_repeat_pending = false
	if not player.is_empty():
		player.charge = .0
		_clear_normal_link(player)
	_moves.erase("attack")
	_moves.erase("heavy")

## Losing focus is neither an attack release nor a queued skill. Already
## committed swings and their hit frames are intentionally left untouched.
func cancel_input() -> void:
	_pressed.clear()
	_moves.clear()
	_down_time = .0
	_held = false
	_repeat_pending = false
	if not player.is_empty():
		player.charge = .0
		_clear_normal_link(player)
		player.form_window = .0
		player.form_target = 0
		_clear_sky(player)
		Rush.reset(player)

func _clock_reset() -> void:
	_normal_live_swing = 0
	_normal_confirmed_swing = 0
	_normal_press_swing = 0
	_link_target = 0
	_link_target_distance = INF
	hitstop = 0.0
	slow = 0.0
	clock = 0.0
	scene_time = 0.0
	cue_time = 0.0
	combo_time = 0.0
	_next_wave = 0.0
	_threat_wait = 0.0

func _configure_fighters() -> void:
	var lv := clampi(int(_profile.get("level",chapter*5+1)),1,50)
	_power = maxf(3.0,float(_profile.get("attack",_profile.get("atk",16.0 + (lv-1)*.5))))
	_power *= 1.0 + clampf(float(_profile.get("atk_bonus",0.0)),-.4,2.0)
	_defense = float(_profile.get("defense",0.0))
	if _defense > 1.0:
		_defense = _defense / (140.0 + _defense)
	_defense = clampf(_defense,0.0,.68)
	_break_bonus = maxf(.1,float(_profile.get("break_mult",1.0)))
	_speed = clampf(float(_profile.get("speed_mult",1.0)),.65,1.7)
	_tempo = [.87,1.0,1.12][difficulty]
	_toughness = [.73,1.0,1.19][difficulty] * (1.0 + .151*chapter)
	_hit_factor = [.57,1.0,1.32][difficulty] * (1.0 + .121*chapter)
	var affix := str(_level.get("affix",_profile.get("affix","")))
	if affix in ["rush","haste","疾行","急袭"]:
		_tempo *= 1.21
	elif affix in ["armor","guard","铁壁","重甲"]:
		_toughness *= 1.2
	elif affix in ["rage","fury","背水","狂怒"]:
		_hit_factor *= 1.3
	_arms = []
	var chosen = _profile.get("weapons",[_profile.get("weapon","blade"),_profile.get("weapon2","spear")])
	if not (chosen is Array):
		chosen = [chosen]
	for v in chosen:
		var w := Data.arm(v)
		if not _arms.has(w) and _arms.size() < 2:
			_arms.append(w)
	if _arms.is_empty():
		_arms.append("blade")
	for school in _arms: Forms.data(str(school))
	var hp := maxi(20,int(_profile.get("max_hp",_profile.get("hp",100+(lv-1)*3))))
	var worn := Arsenal.armor(_profile)
	var hero_hp := roundi(hp*1.12) if worn=="armor_4" else hp
	player = _actor("hero",str(_profile.get("name","陈野")),clampf(float(_level.get("start",75.0)),36,width-36),clampf(float(_level.get("start_y",255.0)),Y_MIN,Y_MAX),hero_hp,1)
	player.merge({"arsenal_armor":worn,"arsenal_cd":.0,"level":lv,"energy":clampf(float(_profile.get("energy",52)),0,100),"max_energy":100,
		"air_combo":0,"jump_window":0.0,"jump_target":0,"jump_time":0.0,
		"wind_max":0.0,"link_at":0.0,"confirmed":false,"swing_id":0,"arcade":false,
		"bond":0.0,"max_bond":100,"dodges":2,"dodge_cd":0.0,"assist_cd":0.0,"skill_a_cd":0.0,
		"skill_b_cd":0.0,"parry_cd":0.0,"swapping":0.0,"parry":0.0,"rolling":0.0,"roll_x":0.0,
		"roll_y":0.0,"perfect":false,"charge":0.0,"chain":0,"chain_time":0.0,"next_combo":0.0,"form_window":0.0,"form_target":0,"form_active":"","sky_uid":0,"sky_land":0,"bridge_uid":0,"bridge_time":0.0,"bridge_kind":"","air_a":false,
		"hit_count":0,"hurt_time":0.0,"slow_time":0.0,"haste":0.0,"ward":0.0,"surge":0.0,
		"pots":maxi(0,int(_profile.get("pots",_profile.get("potions",0)))),"pot_cd":0.0,
		"skill_a_cost":SKILL_A_COST,"skill_b_cost":SKILL_B_COST,"attack":_power})
	_pick_weapon()
	var name_ally := Data.partner(_profile.get("companion",_profile.get("ally","")))
	reserve_name = Data.partner(_profile.get("reserve",_profile.get("backup","")))
	if name_ally == reserve_name:
		reserve_name = ""
	ally = {}
	_ally_power = maxf(.2,float(_profile.get("ally_mult",1.0)))
	if not name_ally.is_empty():
		var ai: Array = Data.FRIEND[name_ally]
		ally = _actor(name_ally,name_ally,maxf(36,player.x-26),237.0,hp,1)
		ally.merge({"weapon":ai[0],"assist":ai[1],"cool":.8,"active_cd":7.0,"aided":false})
		_ally_power *= 1.0+.055*clampi(int(_profile.get("talent",0)),0,3)
	bond_name = Data.bond_name(name_ally,reserve_name)
	if not bool(_profile.get("bond_unlocked",true)):
		bond_name = ""
	if not str(_profile.get("bond_name","")).is_empty() and not name_ally.is_empty() and not reserve_name.is_empty():
		bond_name = str(_profile.bond_name)
	var helper := reserve_name if not reserve_name.is_empty() else name_ally
	player.assist_name = Data.FRIEND[helper][1] if Data.FRIEND.has(helper) else ""
	player.combo_name = bond_name
	escort = {}
	if objective in ["escort","defend"]:
		var is_guard := objective == "defend"
		var escort_tag := str(_level.get("guard_name","义军营旗")) if is_guard else str(_level.get("escort_name","柳氏"))
		var supply_x := clampf(float(_level.get("guard_x",width*.5)),36,width-36) if is_guard else maxf(36,player.x-33)
		var guard_hp := int(_level.get("guard_hp",180+chapter*22 if is_guard else 128+chapter*18))
		escort = _actor("supply" if is_guard else "mother",escort_tag,supply_x,244.0,guard_hp,1)
		escort.merge({"moving":not is_guard,"weapon":""})
		if _level.get("id","")=="p2ford":
			var saved: Variant = _level.get("ford_escort_hp")
			if (saved is int or saved is float) and is_finite(float(saved)):
				escort.hp = clampi(int(saved),1,guard_hp)

func _actor(id: String, name_: String, x: float, y: float, hp: int, face: int) -> Dictionary:
	return {"id":id,"kind":id,"name":name_,"x":x,"y":y,"hp":hp,"max_hp":hp,"face":face,"pose":"idle","t":0.0,
		"z":0.0,"vz":0.0,"pose_len":0.0,"slam":false,
		"flash":0.0,"inv":0.0,"vx":0.0,"vy":0.0,"stun":0.0,"lock":0.0,"combo":0,"dead":false}

func _pick_weapon() -> void:
	player.weapon = _arms[_slot]
	player.alt_weapon = _arms[1-_slot] if _arms.size()>1 else ""
	var school: Array = Data.SCHOOLS[player.weapon]
	player.skill_a = school[7]
	player.skill_b = school[8]
	player.passive = school[9]
	player.reach = school[0]
	Arsenal.select(player,_profile)
	player.combo = 0
	_clear_normal_link(player)
	player.form_window = 0.0
	player.form_active = ""
	player.form_target = 0
	_clear_sky(player)
	_weapon_rank = 0
	_forge_rank = 0
	_nodes.clear()
	var forge = _profile.get("forge",{})
	if forge is Dictionary:
		_forge_rank = clampi(int(forge.get(player.weapon,0)),0,4)
	var nodes = _profile.get("nodes",{})
	if nodes is Dictionary and nodes.get(player.weapon,[]) is Array:
		for n in nodes.get(player.weapon,[]):
			_nodes.append(int(n))
	player.skill_a_cost = SKILL_A_COST-(3 if 1 in _nodes else 0)
	player.skill_b_cost = SKILL_B_COST-(5 if 2 in _nodes else 0)
	player.attack = _power*(1.0+.02*_forge_rank)
	var ranks = _profile.get("mastery",{})
	if ranks is Dictionary and (ranks.get(player.weapon,0) is int or ranks.get(player.weapon,0) is float):
		_weapon_rank = clampi(int(ranks.get(player.weapon,0)),0,8)

func _prepare_waves() -> void:
	_waves = []
	_triggers = []
	var supplied = _level.get("waves",[])
	var found := false
	var boss_name = _level.get("boss","")
	if boss_name == null or boss_name is bool:
		boss_name = ""
	var boss_id := Data.enemy_id(boss_name,chapter)
	for i in range(supplied.size()):
		var raw = supplied[i]
		var entries: Array = raw if raw is Array else raw.get("enemies",[]) if raw is Dictionary else [raw]
		var batch := []
		for item in entries:
			var spec: Dictionary = item.duplicate(true) if item is Dictionary else {"id":item}
			spec.id = Data.enemy_id(spec.get("id",spec.get("kind","bandit")),chapter)
			if spec.id == boss_id:
				found = true
			batch.append(spec)
		if batch.is_empty():
			continue
		_waves.append(batch)
		var triggers = _level.get("triggers",[])
		var tx: float = float(triggers[i]) if i<triggers.size() else float(raw.get("trigger",0.0)) if raw is Dictionary else 0.0
		_triggers.append(clampf(tx,0,width-36))
	if not str(boss_name).is_empty() and not found and boss_id != "bandit":
		if _waves.is_empty():
			_waves.append([])
			_triggers.append(0.0)
		_waves.back().append({"id":boss_id,"x":width-132,"y":254})
	total_waves = _waves.size()

func _spawn(spec: Dictionary, index: int) -> Dictionary:
	var id := str(spec.id)
	var data: Array = Data.FIGHTERS[id]
	var boss := data.size()>7
	var px := clampf(float(spec.get("x",minf(width-52,player.x+210+index*61))),36,width-36)
	var py := clampf(float(spec.get("y",226+((index*23+27)%67))),Y_MIN,Y_MAX)
	# Difficulty raises the need to read attacks, not just the enemy HP bar.
	var extra := .0 if chapter==0 else .12 + chapter*.016
	if boss:
		extra += .27 if id=="poqi" else .63
	if id=="final": extra += .29
	var hp := maxi(1,roundi(float(spec.get("hp",data[2]))*_toughness*(1.0+extra)))
	var a := _actor(id,str(spec.get("name",data[0])),px,py,hp,1 if px<player.x else -1)
	_next_id += 1
	var guard := float(data[4]) * (1.0 + .053*chapter) * (1.42 if boss else 1.0)
	a.merge({"uid":_next_id,"boss":boss,"weapon":data[1],"speed":float(data[3])*_tempo,
		"damage":float(data[5])*_hit_factor,"guard":guard,"max_guard":guard,"wind":0.0,
		"wind_max":0.0,"broken":0.0,"reach":0.0,"lane":0.0,"phase":1,"red":false,"target_x":px,
		"target_y":py,"action":"","action_name":"","cool":.25+.15*(index%4),"sequence":0,
		"recover":0.0,"rally":0.0,"exposed":0.0,"sealed":0.0,"aim":"hero","follow":0.0,
		"uid_leader":false,"taunted":0.0,"leap":0.0,"leap_speed":0.0,"retreated":false,
		"elite":guard>0,"static":int(data[3]) == 0,"stagger":0.0,"grace":0.0,
		"swing":0.0,"swing_dmg":0.0,"swing_to":0.0,"swing_done":false,"shielded":false,
		"arsenal_chill":.0,"arsenal_frost":.0,"juggle_cd":0.0,"lift_weapon":"","lift_face":1})
	# A checkpoint can start on a later wave renumbered to zero. Only
	# the original solo prologue encounter and the dojo keep classic rules.
	var lesson: bool = _level.get("id","")=="p1" and wave==0 and index==0 and id=="bandit" and _waves[wave].size()==1
	Counter.init(a,lesson or _level.get("id","")=="arc_practice")
	enemies.append(a)
	if boss:
		champion = a.name
	return a

func _try_wave() -> void:
	if active or _next_wave > .0001 or won or lost or ready_exit:
		return
	if wave+1>=total_waves:
		ready_exit = true
		right_bound = width-36.0
		shots.clear()
		hazards.clear()
		if exit_x <= 0 or player.x >= exit_x-1.0:
			_win()
		else:
			_signal("exit",exit_x,255,"前路已开")
		return
	if player.x + .01 < _triggers[wave+1]:
		return
	wave += 1
	craft.enter(int(_triggers[wave]),_waves[wave])
	var batch: Array = field.enter(self,int(_triggers[wave]),_waves[wave])
	var max_x: float = player.x + 125
	champion = ""
	for i in range(batch.size()):
		var foe := _spawn(batch[i],i)
		max_x = maxf(max_x,foe.x+55)
		if i==0 and wave==total_waves-1 and objective=="chase":
			foe.uid_leader = true
			_chase_uid = foe.uid
	if wave+1<total_waves and _triggers[wave+1] > player.x+75:
		max_x = minf(max_x,_triggers[wave+1]-10)
	right_bound = clampf(max_x,minf(player.x+48,width-36),width-36)
	active = true
	_signal("wave",player.x,player.y,"第 %d 波" % (wave+1),wave+1)
	_archive = _safe_point()

func _wave_clear() -> void:
	active = false
	shots.clear()
	hazards.clear()
	_threat_wait = .0
	player.energy = minf(100.0,player.energy + 6)
	player.hp = mini(player.max_hp,player.hp + maxi(1,roundi(player.max_hp*[.15,.063,.025][difficulty])))
	if not escort.is_empty() and escort.hp>0:
		# On the ford, patch up between crossings but judge the final rescue
		# before granting any more healing. This is an optional cellar, not a gate.
		var rest := .17
		if _level.get("id","")=="p2ford": rest = .04 if wave+1<total_waves else .0
		escort.hp = mini(escort.max_hp,escort.hp+roundi(escort.max_hp*rest))
	right_bound = width-36.0
	if wave+1==total_waves:
		_next_wave = .0
		_try_wave()
	else:
		_next_wave = .54
		field.arrived(self)
		_signal("clear",player.x,player.y,"去下一处",wave+1)
		_archive = _safe_point()

func _win() -> void:
	if lost or won:
		return
	won = true
	_signal("win",player.x,player.y,"守住了！" if objective=="defend" else "前路已通")

func _lose(message: String) -> void:
	if won or lost:
		return
	lost = true
	reason = message
	if player.hp<=0:
		_pose(player,"down",true)
	_signal("lose",player.x,player.y,message)

func _update_goal() -> void:
	if won or lost:
		objective_label = "前路已通" if won else reason
	elif ready_exit:
		objective_label = "向右走，离开此地 →"
	elif not active:
		objective_label = "向右前行 →"
	else:
		var title: String = GOALS.get(objective,"击退敌兵")
		if not escort.is_empty():
			var percent := 100.0*float(escort.hp)/float(escort.max_hp)
			# 83/128 is just below the 65% cellar mark: never round it up.
			title += " " + str(escort.name) + " %d%%" % (floori(percent) if _level.get("id","")=="p2ford" else roundi(percent))
		if not champion.is_empty():
			title = "迎战 " + champion
		objective_label = "%s　%d/%d" % [title, wave+1, total_waves]
	if not field.kind.is_empty(): objective_label = field.goal(self,objective_label)
	if _limit>0 and not won and not lost:
		objective_label += "　%ds" % ceili(remaining)

func _signal(type: String, x: float, y: float, text: String = "", amount: float = 0, id = "", extra: Dictionary = {}) -> void:
	var e := {"type":type,"x":x,"y":y,"text":text,"amount":roundi(amount),"id":id}
	e.merge(extra,true)
	events.append(e)
	if type in ["perfect","parry","break","execute","phase","combo","assist","heal","exit","error","rally","mend"]:
		cue = text
		cue_time = 1.04 if type!="combo" else 1.65

func _pose(a: Dictionary, p: String, force: bool = false) -> void:
	if a.get("id","")=="hero":
		if p!="skill_a": a.form_active=""
		if p not in ["attack","idle","walk","run"]:
			_clear_normal_link(a)
			a.form_window=0.0
			a.form_target=0
	if force or a.pose!=p:
		a.pose = p
		a.t = 0.0
		if a.id=="hero" and p!="skill_b":
			a.arcade = false
		if a.id=="hero" and p not in ["attack","heavy","air_attack","skill_a","skill_b"]:
			a.confirmed = false

func _tick_actor(a: Dictionary,d: float) -> void:
	a.t += d
	a.flash = maxf(0,a.flash-d)
	a.inv = maxf(0,a.inv-d)
	a.stun = maxf(0,a.stun-d)
	a.lock = maxf(0,a.lock-d)
	if absf(a.vx)>.5 or absf(a.vy)>.5:
		a.x = clampf(a.x+a.vx*d,36,width-36)
		a.y = clampf(a.y+a.vy*d,Y_MIN,Y_MAX)
		a.vx = move_toward(a.vx,0.0,1800*d)
		a.vy = move_toward(a.vy,0.0,900*d)

func _dist(a: Dictionary, b: Dictionary) -> float:
	return absf(a.x-b.x)+absf(a.y-b.y)*1.45

func _nearest(a: Dictionary, max_d: float = 99999.0, limit_y: float = 999.0) -> Dictionary:
	var near := {}
	var best := max_d
	for f in enemies:
		if f.hp <= 0 or absf(a.y-f.y)>limit_y:
			continue
		var score := _dist(a,f)
		if score < best:
			near = f
			best = score
	return near

func _turn(a: Dictionary,target: Dictionary) -> void:
	if not target.is_empty() and absf(target.x-a.x)>1:
		a.face = 1 if target.x>a.x else -1

func _gain(energy: float, bond: float) -> void:
	player.energy = clampf(player.energy+energy,0,100)
	if not bond_name.is_empty():
		player.bond = clampf(player.bond+bond,0,100)

func _drop_timer(d: Dictionary, key: String, dt: float) -> void:
	d[key] = maxf(0.0,d[key]-dt)

## Store a single edge, not a queue. A tap in the confirmed window can
## wait for the next beat to become actionable; an earlier tap cannot
## be turned into a confirmation. Guard and roll can buffer in wind-up.
func _buffer_time(key: String) -> float:
	var p := player
	if key=="skill_a" and _aloft(p): return .23
	if key=="skill_b" and (_aloft(p) or p.get("bridge_time",0)>0): return .28
	if key=="attack":
		if p.pose=="attack" and p.combo<4 and (p.confirmed or not _outgoing.is_empty()):
			return clampf(p.link_at-p.t+2*TICK,.22,.38)
		if p.pose=="attack" and p.combo<4:
			# A *new* tap after the block can still commit at full
			# recovery. It never cancels the shield's counter window.
			return clampf(p.lock+TICK,.22,.31)
		return .22
	if key in ["parry","dodge"] and not _outgoing.is_empty() and not _aloft(p):
		return clampf(_outgoing.delay+3*TICK,.18,.32)
	if key=="jump" and p.pose=="attack" and p.combo<4:
		return clampf(p.link_at-p.t+2*TICK,.24,.38)
	return .54 if key=="combo" else .24 if key=="jump" else .18

func normal_link_progress() -> float:
	if won or lost or player.is_empty() or player.swing_id!=_normal_confirmed_swing: return 0.0
	return clampf(player.next_combo/NORMAL_LINK_WINDOW,0.0,1.0)

func _stamp_normal_press() -> void:
	_normal_press_swing = _normal_confirmed_swing if player.next_combo>0.0 else 0

func _clear_normal_link(p: Dictionary) -> void:
	p.next_combo = 0.0
	_normal_live_swing = 0
	_normal_confirmed_swing = 0
	_normal_press_swing = 0
	_link_target = 0
	_link_target_distance = INF

func _has_normal_press() -> bool:
	return _normal_press_swing>0 and _normal_press_swing==player.swing_id and _normal_press_swing==_normal_confirmed_swing

## Edges may arrive between simulation ticks or during hit-stop. They
## remember a quick direction flick even if the thumb has recentered.
func step(dt: float, input: Dictionary) -> void:
	events.clear()
	if won or lost or player.is_empty():
		return
	var axis := Vector2(float(input.get("x",0)),float(input.get("y",0))).limit_length()
	var holding := bool(input.get("attack_held",input.get("attack",false)))
	for key in BINDINGS:
		if input.get(key,false) and not _pressed.get(key,false):
			_moves[key] = _buffer_time(key)
			if key=="skill_a": player.air_a=_aloft(player)
			if key=="dodge": _dodge_axis = axis
		_pressed[key] = input.get(key,false)
	if not holding and _repeat_pending:
		_moves.erase("attack")
		_repeat_pending = false
	if (holding and not _held) or input.get("attack_pressed",false):
		_repeat_pending = false
		_attack_axis = input.get("attack_axis",axis)
		_moves.attack = _buffer_time("attack")
		_stamp_normal_press()
		_down_time = .0
	if input.get("cancel_charge",false):
		_down_time = .0
		player.charge = .0
		_moves.erase("heavy")
		if not holding: _moves.erase("attack")
	if not holding and _held:
		if _down_time>=.39 and not _auto and player.stun<=0 and not _aloft(player):
			_moves.heavy = .26
		_down_time = .0
		player.charge = 0.0
	_held = holding
	_acc += clampf(dt,0.0,.25)
	while _acc + .0000001 >= TICK and not won and not lost:
		_acc -= TICK
		_tick(axis)
	_update_goal()

func _tick(move: Vector2) -> void:
	scene_time += TICK
	cue_time = maxf(0,cue_time-TICK)
	if cue_time<=0:
		cue = ""
	if hitstop>0:
		hitstop = maxf(0,hitstop-TICK)
		return
	slow = maxf(0,slow-TICK)
	combo_time = maxf(0,combo_time-TICK)
	var d := TICK * (.31 if slow > 0 else 1.0)
	var hero_dt := TICK * (.82 if slow > 0 else 1.0)
	if combo_time>.12:
		d *= .28
	clock += d
	_threat_wait = maxf(0,_threat_wait-d)
	if _limit>0.0:
		remaining = maxf(.0,_limit - clock)
		if remaining<=0:
			_lose("敌将已脱身" if objective=="chase" else "未能及时赶到")
			return
	if _held:
		if not _aloft(player):
			_down_time += hero_dt
		if _auto and player.air_combo<2 and (player.lock<.045 or player.confirmed) and not _moves.has("attack"):
			_repeat_pending = true
			_attack_axis = Vector2.ZERO
			_moves.attack = .15
			_stamp_normal_press()
		if not _auto and _down_time > .39:
			player.charge = clampf((_down_time-.39)/.37,0,1)
			if _down_time>=.79:
				_moves.heavy = .17
				player.charge = .0
				_down_time = .0
	_player_tick(hero_dt,move)
	if not field.kind.is_empty(): field.tick(self,d)
	craft.tick(self,d)
	for key in _moves.keys():
		_moves[key]-=hero_dt
		if _moves[key] <= .0:
			_moves.erase(key)
	if not escort.is_empty():
		_escort_tick(d)
	if not ally.is_empty():
		_ally_tick(hero_dt)
	for a in enemies:
		if a.hp>0:
			_enemy_tick(a,d)
		else:
			a.t += d
			if _aloft(a):
				_enemy_flight(a,d)
	if lost:
		return
	_tick_shots(d)
	_tick_hazards(d)
	if lost:
		return
	for i in range(enemies.size()-1,-1,-1):
		var a: Dictionary = enemies[i]
		if a.hp<=0 and a.t>.34 and not _aloft(a):
			enemies.remove_at(i)
	if active:
		if enemies.is_empty():
			_wave_clear()
		elif wave==total_waves-1 and objective in ["boss","chase","destroy"]:
			_check_rout()
	else:
		_next_wave = maxf(0,_next_wave-d)
		_try_wave()
	if ready_exit and player.x >= exit_x-1:
		_win()

func _check_rout() -> void:
	var marked := false
	var down := false
	if objective=="boss":
		marked = not champion.is_empty()
	elif objective=="chase":
		marked = _chase_uid>0
	elif objective=="destroy":
		for item in _waves[wave]:
			if item.id in ["cart","banner","trap"]:
				marked = true
				break
	if not marked:
		return
	for f in enemies:
		if (objective=="boss" and f.boss) or (objective=="chase" and f.uid==_chase_uid) or (objective=="destroy" and f.id in ["cart","banner","trap"]):
			if f.hp>0:
				return
			down = true
	if not down:
		return
	for f in enemies:
		if f.hp>0:
			_signal("flee",f.x,f.y,"溃逃",0,f.id)
			f.hp = 0
			f.dead = true
			_pose(f,"dead",true)

## x/y stay on the belt (including the footprint). Height alone decides
## whether a low attack connects. Flight uses the same fixed clock as stun.
func _aloft(a: Dictionary) -> bool:
	return a.z>0.0 or a.vz>0.0

func _flight_step(a: Dictionary, d: float) -> bool:
	a.z += (a.vz - .5*GRAVITY*d)*d
	a.vz -= GRAVITY*d
	if a.z>0.0:
		return true
	a.z = .0
	a.vz = .0
	return false

func _clear_sky(p: Dictionary) -> void:
	p.sky_uid=0
	p.sky_land=0
	p.bridge_time=0.0
	p.bridge_uid=0
	p.bridge_kind=""
	p.air_a=false

func _jump(move: Vector2) -> void:
	var p := player
	_clear_sky(p)
	if p.jump_window<=0:
		p.jump_target = 0
	p.jump_window = .0
	p.jump_time = .0
	p.air_combo = 0
	p.combo = 0
	p.next_combo = .0
	p.charge = .0
	p.slam = false
	p.confirmed = false
	p.vz = TAKEOFF
	p.lock = .042
	p.pose_len = 2*TAKEOFF/GRAVITY
	_down_time = .0
	_moves.erase("jump")
	_moves.erase("heavy")
	if absf(move.x)>.15:
		p.face = 1 if move.x>0 else -1
	_pose(p,"jump",true)
	_signal("jump",p.x,p.y,"",0,p.weapon,{"face":p.face,"z":0,"air_combo":0,"target":p.jump_target})

func _air_move(d: float, move: Vector2) -> void:
	var p := player
	p.jump_time += d
	if not _flight_step(p,d):
		# A late buffered second strike must land its hit before clearing its
		# identity. An interrupted strike was already discarded by _melee.
		if not _outgoing.is_empty() and _outgoing.action=="air_attack":
			var hit := _outgoing
			_outgoing = {}
			_strike(hit)
		_signal("slam" if p.slam else "land",p.x,p.y,"",0,p.weapon,
			{"target":0,"face":p.face,"z":0,"air_combo":p.air_combo})
		if p.stun<=0:
			if p.sky_land>0:
				p.bridge_uid=p.sky_land
				p.bridge_time=SkyRoute.LAND_WINDOW
				p.bridge_kind="landing"
			p.lock = .117 if p.slam else .075
			p.pose_len = p.lock
			_pose(p,"land",true)
		p.slam = false
		p.sky_uid=0
		p.sky_land=0
		if p.air_a: _moves.erase("skill_a")
		p.air_a=false
		p.air_combo = 0
		p.confirmed = false
		p.jump_target = 0
		p.jump_time = .0
		_clamp_player()
		return
	if p.stun>0 or p.slam:
		_clamp_player()
		return
	# With neutral stick, the jump pursues only the enemy actually lifted.
	# Reverse the stick to disengage. A plain jump never snaps to a target.
	var chased := false
	if p.jump_target:
		for f in enemies:
			if f.uid!=p.jump_target or f.hp<=0 or not _aloft(f):
				continue
			var dx := float(f.x-p.x)
			if dx*move.x < -6.0 or absf(move.y)>.65:
				p.jump_target = 0
				break
			_turn(p,f)
			if absf(dx)>31:
				p.x = move_toward(p.x,f.x-31*p.face,365*d)
			p.y = move_toward(p.y,f.y,157*d)
			chased = true
			break
	if not chased:
		var speed := 180.0*_speed*(.6 if p.slow_time>0 else 1.0)
		p.x += move.x*speed*d
		p.y += move.y*speed*.71*d
		if absf(move.x)>.2 and _outgoing.is_empty():
			p.face = 1 if move.x>0 else -1
	_clamp_player()

func _enemy_flight(f: Dictionary, d: float) -> void:
	if _flight_step(f,d):
		if f.hp>0:
			_pose(f,"launched")
		return
	if player.jump_target==f.uid and not _aloft(player):
		player.jump_window = .0
		player.jump_target = 0
	if f.slam:
		stats.slams += 1
		hitstop = maxf(hitstop,.053)
		_signal("slam",f.x,f.y,"",0,f.lift_weapon,{"face":f.lift_face,"target":f.uid,"z":0,"air_combo":2})
	if f.hp>0:
		f.juggle_cd = .90 if f.get("sky_slam",false) else .48
		f.stun = .17 if f.slam else .117
		f.pose_len = f.stun
		_pose(f,"land",true)
		if f.answers:
			Counter.begin(self,f,true)
	f.slam = false
	f.erase("sky_slam")

func form_offer() -> Dictionary:
	var p := player
	if p.is_empty() or p.get("form_window",0.0)<=0.0 or p.combo not in [2,3] or p.stun>0 or p.rolling>0 or p.parry>0 or _aloft(p):
		return {}
	if p.skill_a_cd>0 or p.energy+.00001<p.skill_a_cost: return {}
	for f in enemies:
		if f.uid==p.form_target and f.hp>0: return Forms.data(str(p.weapon))
	return {}

func sky_offer() -> Dictionary:
	var p := player
	if p.is_empty() or not _aloft(p) or p.z<15.0 or p.air_combo!=1 or p.sky_uid<=0 or p.sky_uid!=p.jump_target or p.stun>0 or p.energy<SkyRoute.COST: return {}
	for f in enemies:
		if f.uid==p.sky_uid and f.hp>0 and _aloft(f) and not f.slam:
			return SkyRoute.ARTS.get(p.weapon,{})
	return {}

func bridge_offer() -> String:
	var p := player
	if p.is_empty() or _aloft(p) or p.bridge_time<=0 or p.stun>0 or p.rolling>0 or p.parry>0 or p.skill_b_cd>0 or p.energy<p.skill_b_cost: return ""
	if p.pose not in ["skill_a","land","idle","run"]: return ""
	for f in enemies:
		if f.uid==p.bridge_uid and f.hp>0 and not f.static:
			return str(p.bridge_kind)
	return ""

func _can_link() -> bool:
	var p := player
	if _moves.has("skill_b") and _outgoing.is_empty() and not bridge_offer().is_empty():
		if (p.pose=="skill_a" and p.t>=p.wind_max+.065) or (p.pose=="land" and p.t>=.051): return true
	if not p.confirmed or not _outgoing.is_empty() or p.t<p.wind_max+.024:
		return false
	if _moves.has("jump") and not _aloft(p):
		if p.jump_window>0 and (p.pose in ["attack","heavy","skill_b"] or (p.pose=="skill_a" and p.form_active=="spear")):
			return true
		# A normal jump out of a landed string gets no enemy tracking.
		return p.pose=="attack" and p.combo<4 and p.t>=p.link_at
	if p.pose=="air_attack":
		return p.air_combo==1 and p.t>=p.link_at and (_moves.has("attack") or (_moves.has("skill_a") and not sky_offer().is_empty()))
	if p.pose!="attack":
		return false
	if _moves.has("combo") and p.bond>=99.9 and not bond_name.is_empty():
		return true
	for skill in ["skill_a","skill_b"]:
		if _moves.has(skill) and p[skill+"_cd"]<=0 and p.energy>=p[skill+"_cost"]:
			return true
	return p.combo<4 and _moves.has("attack") and _has_normal_press() and p.t>=p.link_at

func _player_tick(d: float, move: Vector2) -> void:
	var p := player
	_tick_actor(p,d)
	Rush.track(p,move,d,self)
	for key in ["hurt_time","assist_cd","parry_cd","swapping","skill_a_cd","skill_b_cd","parry","rolling","next_combo","chain_time","slow_time","haste","ward","surge","pot_cd","jump_window","arsenal_cd","form_window","bridge_time"]:
		_drop_timer(p,key,d)
	if _aloft(p):
		_air_move(d,move)
	if p.chain_time<=0:
		p.chain = 0
	if p.hurt_time<=0:
		p.hit_count = 0
	if p.dodges<2:
		p.dodge_cd -= d
		if p.dodge_cd<=0:
			p.dodges += 1
			p.dodge_cd = DASH_REFILL if p.dodges<2 else 0.0
	if p.energy<100:
		p.energy = minf(100,p.energy+d*(2.7 if active else 4.0))
	if p.stun>0:
		_clamp_player()
		return
	if p.rolling>0:
		p.x += p.roll_x*401*d
		p.y += p.roll_y*299*d
		_clamp_player()
		return
	# A roll or timed guard can interrupt the recovery of a swing after impact.
	if not _aloft(p) and combo_time<=0 and p.parry<=0 and (p.pose!="combo" or p.lock<=0) and _outgoing.is_empty():
		if _moves.has("dodge") and p.dodges>0:
			_moves.erase("dodge")
			_moves.erase("attack")
			_dodge(move if move.length_squared()>.04 else _dodge_axis)
			return
		if _moves.has("parry") and p.parry_cd<=0:
			_moves.erase("parry")
			_moves.erase("attack")
			p.parry = .244
			p.parry_cd = .67
			p.lock = .36
			_turn(p,_nearest(p,228))
			_pose(p,"parry",true)
			_signal("guard",p.x,p.y,"",0,p.weapon)
			return
	if not _outgoing.is_empty():
		_attack_step(_outgoing,d)
		Rush.advance(self,p,_outgoing,d)
		_outgoing.delay -= d
		if _outgoing.delay<=0:
			var hit := _outgoing
			_outgoing = {}
			_strike(hit)
	if p.lock>0 and _can_link():
		p.lock = .0
		stats.cancels += 1
	if p.lock>0:
		# The feet can recover before the next blow can start. This gives a
		# landed 1–3 room for a small sidestep without shortening the timer
		# or granting invulnerability. A miss/finisher must still settle.
		if p.pose=="attack" and p.confirmed and p.combo<4 and p.t>=p.wind_max+.05 \
				and not _moves.has("attack") and move.length_squared()>.04:
			var stride := _walk_speed() * d * .64
			p.x += move.x*stride
			p.y += move.y*stride*.78
		_clamp_player()
		return
	if _aloft(p):
		_moves.erase("jump")
		var aerial := sky_offer() if _moves.has("skill_a") else {}
		if not aerial.is_empty():
			var target: int = p.sky_uid
			p.energy -= SkyRoute.COST
			_moves.erase("skill_a")
			_moves.erase("attack")
			_start_attack("air_attack",move,false,{},aerial,target)
			stats.sky_arts+=1
		elif p.air_combo<2 and _moves.has("attack"):
			_moves.erase("attack")
			_start_attack("air_attack",move)
		elif p.pose!="jump":
			p.pose_len = maxf(.01,2*TAKEOFF/GRAVITY-p.jump_time)
			_pose(p,"jump")
		return
	if _moves.has("jump"):
		_jump(move)
		return
	if _moves.has("heal") and p.pot_cd<=0:
		_moves.erase("heal")
		if p.pots>0 and p.hp<p.max_hp:
			p.pots -= 1
			p.pot_cd = 2.5
			_heal(.38,"药汤")
	if _moves.has("swap") and p.swapping<=0:
		_moves.erase("swap")
		if _arms.size()>1:
			_slot = 1-_slot
			# The old bow projectile may land, but no longer owns this swing.
			p.swing_id += 1
			_pick_weapon()
			p.swapping = .23
			_signal("swap",p.x,p.y,["刀剑","长枪","重兵","弓弩"][Data.SCHOOLS.keys().find(p.weapon)],0,p.weapon)
	if _moves.has("combo"):
		_moves.erase("combo")
		if p.bond>=99.9 and not bond_name.is_empty():
			_bond()
			return
		_signal("error",p.x,p.y,"先结羁绊" if bond_name.is_empty() else "合击尚未蓄满")
	if _moves.has("assist"):
		_moves.erase("assist")
		if p.assist_cd<=0:
			var helper: String = reserve_name if not reserve_name.is_empty() else str(ally.get("name",""))
			if not helper.is_empty():
				_support(helper,false)
				p.assist_cd = 11.0 if helper=="苏宛" else 8.0
				p.lock = .26
				_pose(p,"assist",true)
				stats.assists+=1
				return
			_signal("error",p.x,p.y,"暂无伙伴随行")
	for key in ["skill_a","skill_b"]:
		if _moves.has(key):
			_moves.erase(key)
			var cost: float = p[key+"_cost"]
			if p.energy>=cost and p[key+"_cd"]<=0:
				var form := form_offer() if key=="skill_a" else {}
				var bridge := bridge_offer() if key=="skill_b" else ""
				var burst: bool = key=="skill_b" and p.energy>=99.9
				p.energy = .0 if burst else p.energy-cost
				p[key+"_cd"] = 1.23 if key=="skill_a" else 2.48
				_moves.erase("attack")
				_start_attack(key,move,burst,form,{},0,bridge)
				if not bridge.is_empty():
					stats.art_links+=1
					if bridge=="landing": stats.landing_links+=1
					_signal("terrain",p.x,p.y,"落地接技" if bridge=="landing" else "收招衔接",0,"chain_link")
				stats.skills+=1
				return
			elif p.energy<cost:
				_signal("error",p.x,p.y,"气力不足")
	if _moves.has("heavy"):
		_moves.erase("heavy")
		_moves.erase("attack")
		_start_attack("heavy",move)
		return
	if _moves.has("attack"):
		_moves.erase("attack")
		_start_attack("attack",move)
		return
	var charging := _held and _down_time>=.27 and not _auto
	if move.length_squared()>.01:
		if absf(move.x)>.07:
			p.face = 1 if move.x>0 else -1
		var v := _walk_speed() * (.6 if charging else 1.0)
		p.x += move.x*v*d
		p.y += move.y*v*.78*d
		_pose(p,"charge" if charging else "run")
	else:
		_pose(p,"charge" if charging else "idle")
	_clamp_player()

func _walk_speed() -> float:
	var v := float(Data.SCHOOLS[player.weapon][6])*_speed
	v *= .57 if player.slow_time>0 else 1.0
	if _level.get("id","")=="p2ford": v *= Ford.stride(player,clock)
	if not craft.live.is_empty(): v *= craft.stride(self,player)
	return v*(1.24 if player.haste>0 else 1.0)

func _clamp_player() -> void:
	player.x = clampf(player.x,left_bound,right_bound)
	player.y = clampf(player.y,Y_MIN,Y_MAX)
	if field.kind=="bamboo" and not field.route.is_empty(): field.guide(player)

func _dodge(move: Vector2) -> void:
	var p := player
	_clear_sky(p)
	if move.length_squared()<.04:
		move = Vector2(p.face,0)
	else:
		move = move.normalized()
	if absf(move.x)>.1:
		p.face = 1 if move.x>0 else -1
	if p.dodges==2:
		p.dodge_cd = DASH_REFILL
	p.dodges-=1
	p.rolling = .256
	p.lock = .31
	p.roll_x = move.x
	p.roll_y = move.y
	p.inv = .292
	p.parry = 0.0
	p.perfect = false
	_pose(p,"dodge",true)
	_signal("dodge",p.x,p.y,"",0,p.weapon,{"face":p.face})
	# Check the telegraphed swept lane before moving. A real near miss counts.
	for f in enemies:
		if f.hp<=0 or f.wind<=0 or f.wind>.142 or not f.aim=="hero" or f.action in ["rally","retreat","mend","altar","seal","ember","coin","storm","walls","arrow","frost","volley","ballista","shadow"]:
			continue
		if _in_arc(f,p,f.reach,f.lane,f.action in ["sweep","spikes","quake"]):
			_perfect()
			break
	for h in hazards:
		if not h.friendly and h.delay>0 and h.delay<.145 and _in_hazard(h,p):
			_perfect()
			break

func _perfect() -> void:
	if player.perfect:
		return
	player.perfect = true
	stats.perfect += 1
	slow = .66
	var energy := 34 if player.arsenal_armor=="armor_3" else 24
	_gain(energy,18)
	_signal("perfect",player.x,player.y,"踏隙 · 回气",energy,player.weapon)

## Start-up aim is fixed once. Neutral presses favour the current line;
## an explicit left/right press never turns around to a closer enemy.
func _aim_strike(atk: Dictionary, move: Vector2) -> void:
	var p := player
	var directed := absf(move.x)>.34
	if directed:
		p.face = 1 if move.x>0 else -1
	var air: bool = atk.action=="air_attack"
	var follow := int(atk.get("follow_uid",0))
	var best := INF
	var target := {}
	var target_follows := false
	for f in enemies:
		if f.hp<=0: continue
		var dx := float(f.x-p.x)
		var dy := float(f.y-p.y)
		if directed and dx*p.face<0: continue
		if air and f.uid==p.jump_target:
			target = f
			break
		if atk.action=="attack" and p.combo!=4 and f.z>38: continue
		var following: bool = follow>0 and f.uid==follow and dx*p.face>0 and not f.boss and not _aloft(f)
		var extra := 8.0 if following and p.weapon!="bow" else 0.0
		if absf(dx)>atk.reach+atk.advance+extra or absf(dy)>atk.lane+(.0 if air else 12.0):
			continue
		if absf(move.y)>.45 and move.y*dy<0 and absf(dy)>atk.lane:
			continue
		var score := absf(dx)+1.45*absf(dy)+(.0 if dx*p.face>=0 else 24.0)
		if following: score -= 32.0
		if score<best:
			best = score
			target = f
			target_follows = following
	if target.is_empty(): return
	if not directed: _turn(p,target)
	if air: return
	if target_follows and p.weapon!="bow":
		# Follow the same foe via real footwork, never a longer hit box.
		atk.advance += clampf(absf(target.x-p.x) - atk.reach + 5.0,0.0,8.0)
	# Match a nearby lane by physically closing the gap, not by changing
	# the collision box. Never pull opposite a deliberate depth input.
	var gap := float(target.y-p.y)
	if absf(gap)<36 and (absf(move.y)<=.45 or move.y*gap>=0):
		atk.align_y = clampf(gap,-12.0,12.0)
	if p.weapon=="bow" and atk.action=="skill_b":
		atk.aim = target.uid

## Ease the existing root motion through the wind-up. Previously even
## a long lunge teleported all 58 px on the impact tick. The target is
## not tracked after commitment: the slash still tests the real lane.
func _attack_step(atk: Dictionary, d: float) -> void:
	var back: float = float(atk.get("step_back",0.0))
	if atk.advance<=0 and back<=0.0 and not atk.has("align_y"): return
	var p := player
	var t := float(p.wind_max-atk.delay)
	var part := smoothstep(.0,p.wind_max,t+d)-smoothstep(.0,p.wind_max,t)
	if back>0.0: p.x -= atk.face*back*part
	p.y += float(atk.get("align_y",.0))*part
	if atk.advance>0:
		var dx := float(atk.advance)*part
		for f in enemies:
			if f.hp<=0 or absf(f.y-p.y)>atk.lane: continue
			var ahead: float = (f.x-p.x)*atk.face
			if ahead>=0: dx = minf(dx,maxf(.0,ahead-25.0))
		p.x += dx*atk.face
	_clamp_player()

func _start_attack(what: String, move: Vector2, arcade := false, form := {}, aerial := {}, sky_target := 0, bridge := "") -> void:
	var p := player
	var s: Array = Data.SCHOOLS[p.weapon]
	var live_move := move
	if what in ["attack","air_attack"] and not _repeat_pending:
		# Neutral is also an intentional press; drifting the stick afterwards
		# must not turn a buffered strike away from its original line.
		move = _attack_axis
	var chain: bool = what=="attack" and _has_normal_press() and p.combo in [1,2,3]
	var follow_uid := _link_target if chain else 0
	_clear_normal_link(p)
	var keep_air_press: bool = what=="air_attack" and p.air_a and _moves.has("skill_a")
	p.swing_id += 1
	_clear_sky(p)
	p.air_a = keep_air_press
	p.confirmed = false
	p.form_window = 0.0
	p.form_target = 0
	p.form_active = ""
	p.arcade = arcade
	var atk: Dictionary = {"action":what,"reach":float(s[0]),"lane":float(s[1]),"delay":float(s[2]),"recovery":float(s[3]),"power":float(s[4]),"break":float(s[5]),"push":69.0,"sweep":false,"advance":8.0,"heavy":false,"name":"","pierce":false}
	p.combo = (int(p.combo)+1 if chain else 1) if what=="attack" else 0
	if what=="attack": _normal_live_swing = p.swing_id
	var link_delay := .0
	if what=="attack":
		atk.name = EFFECT_RULES[p.weapon][p.combo-1]
		atk.follow_uid = follow_uid
		var timing: Vector3i = STRING_TIMING[p.weapon][p.combo-1]
		# A tiny margin avoids an extra simulation tick from float rounding
		# when repeatedly subtracting TICK from an integer-frame duration.
		atk.delay = timing.x*TICK - .000001
		link_delay = timing.y*TICK
		atk.recovery = timing.z*TICK
		atk.power = (HEAVY_NORMAL_POWER if p.weapon=="heavy" else float(atk.power)) * NORMAL_WEIGHTS[p.combo-1]
		atk.advance = [9.0,7.0,11.0,16.0][p.combo-1]
		if p.combo==3:
			atk["break"]*=1.25
			atk.push = 99.0
			atk.sweep = p.weapon in ["blade","heavy"]
			atk.lane += 7.0
			atk.reach += 6.0
			atk.pierce = true
			if p.weapon=="blade":
				_gain(5,2)
		elif p.combo==4:
			atk["break"] *= 1.78
			atk.push = 192.0
			atk.lane += 10.0
			atk.reach += 12.0
			atk.pierce = true
			atk.heavy = true
	elif what=="air_attack":
		p.air_combo += 1
		var drop: bool = p.air_combo==2
		atk.name = "落星" if drop else "飞燕"
		atk.advance = .0
		atk.delay = .101 if drop else .072
		link_delay = .105
		atk.recovery = .195 if drop else .153
		atk.reach = 91.0 if p.weapon=="spear" else 77.0
		atk.lane = 41.0 if drop else 33.0
		atk.sweep = drop
		atk.heavy = drop
		atk.push = 186.0 if drop else 72.0
		atk.power = (1.50 if drop else 1.02)*(1.25 if p.weapon=="heavy" else 1.0)
		atk["break"] = 26.0 if drop else 9.0
	elif what=="heavy":
		atk.name = EFFECT_RULES[p.weapon][4]
		atk.power *= 2.48
		atk["break"] = 55.0 if p.weapon=="heavy" else 42.0
		atk.push = 340.0
		atk.reach += 21.0
		atk.lane += 7.0
		atk.delay = .152 if p.weapon!="heavy" else .202
		atk.recovery = .35 if p.weapon!="heavy" else .397
		atk.advance = 21.0
		atk.heavy = true
		atk.pierce = true
	else:
		var a := what=="skill_a"
		atk.name = p[what]
		atk.delay = .126 if a else .216
		atk.recovery = .26 if a else .32
		atk.power = 1.78 if a else 2.52
		atk["break"] = 29.0 if a else 42.0
		atk.heavy = true
		atk.push = 203.0 if a else 295.0
		if form.is_empty(): p.inv = maxf(p.inv,.08 if a else .12)
		match p.weapon:
			"blade":
				atk.sweep = true
				atk.reach = 94.0 if a else 117.0
				atk.lane = 46.0 if a else 72.0
				atk.advance = 28.0 if a else 9.0
			"spear":
				atk.reach = 172.0 if a else 147.0
				atk.lane = 28.0 if a else 46.0
				atk.advance = 58.0 if a else 17.0
			"heavy":
				atk.reach = 102.0 if a else 144.0
				atk.lane = 44.0 if a else 82.0
				atk.sweep = not a
				atk.power *= 1.22
				atk["break"] *= 1.4
				atk.delay += .077
				atk.recovery += .078
			"bow":
				atk.pierce = true
				atk.lane = 31.0 if a else 66.0
				atk.reach = 408.0
				atk.advance = .0
		if arcade:
			atk.delay *= .86
			p.inv = maxf(p.inv,atk.delay+.18)
			stats.arcade_bursts += 1
	if not form.is_empty() and what=="skill_a":
		for key in ["name","delay","recovery","power","break","reach","lane","push","advance","sweep","pierce","step_back","fan"]:
			if form.has(key): atk[key]=form[key]
		p.form_active=p.weapon
		atk.form = p.weapon
		stats.forms += 1
	if not aerial.is_empty():
		for key in ["name","power","reach","lane","break","sweep","fall"]: atk[key]=aerial[key]
		atk.delay=.087 if p.weapon!="heavy" else .117
		atk.recovery=.218
		atk.sky_target=sky_target
		_signal("skill",p.x,p.y,atk.name,0,p.weapon,{"action":"air_attack","face":p.face,"arcade":false})
	if not bridge.is_empty(): atk.bridge=bridge
	Arsenal.swing(p,atk)
	_aim_strike(atk,move)
	if what in ["skill_a","skill_b"]:
		_signal("skill",p.x,p.y,atk.name,0,p.weapon,{"action":what,"face":p.face,"arcade":arcade,"form":p.form_active,"duration":atk.delay})
	if p.weapon=="bow" and what!="air_attack":
		atk.advance = 0
		if what=="attack" and p.combo==4:
			p.vx = -p.face*92
	Rush.begin(p,live_move,atk,self)
	if p.haste>0:
		atk.delay *= .82
		atk.recovery *= .82
		link_delay *= .82
	# Snapshot haste at swing commitment, not again when a press arrives.
	p.link_at = atk.delay + link_delay
	p.lock = atk.delay + atk.recovery
	p.pose_len = p.lock
	p.wind_max = atk.delay
	_pose(p,what,true)
	atk.merge({"combo":p.combo,"air_combo":p.air_combo,"z":p.z,"face":p.face,"front_x":p.x,"swing_id":p.swing_id,
		"weapon":p.weapon,"arcade":arcade,"launcher":p.combo==4 or what=="heavy" or form.get("launcher",false)})
	_outgoing = atk
	_signal("swing",p.x,p.y,"",p.combo,p.weapon,{"action":what,"face":p.face,"z":p.z,"combo":p.combo,"air_combo":p.air_combo,
		"arcade":arcade,"rush":atk.get("rush",false),"swing_id":atk.swing_id,"arsenal_weapon":atk.arsenal_weapon,"form":p.form_active,"duration":p.wind_max})
	if arcade:
		var size: Vector2 = BURST_SIZE[p.weapon]
		_signal("arcade_burst",p.x,p.y,atk.name,0,p.weapon,{"face":p.face,"z":p.z,
			"duration":p.wind_max,"reach":size.x,"lane":size.y})

func _in_arc(a: Dictionary, b: Dictionary, r: float, lane: float, sweep: bool = false) -> bool:
	var dx: float = (b.x-a.x)*a.face
	return absf(b.y-a.y)<=lane and absf(dx)<=r and (sweep or dx>=-12)

func _strike(hit: Dictionary) -> void:
	var p := player
	var school := str(p.weapon)
	var power: float = p.attack * hit.power * (1.18 if p.surge>0 else 1.0) * (1.0+_weapon_rank*.028)
	var breaker: float = hit["break"] * _break_bonus * (1.19 if school=="heavy" else 1.0)
	if hit.action=="attack" and hit.combo==4 and 0 in _nodes:
		power *= 1.10
	elif hit.action=="heavy" and 3 in _nodes:
		breaker *= 1.12
	elif (hit.action=="skill_a" and 4 in _nodes) or (hit.action=="skill_b" and 5 in _nodes):
		power *= 1.12
	if school=="bow" and hit.action!="air_attack":
		if hit.get("fan",false):
			var seen := []
			for drift in [-112.0,0.0,112.0]:
				_shoot(p,p.face*455,drift,power,breaker,true,"arrow",hit.pierce,hit.lane,hit.reach,hit.heavy,hit)
				shots.back().seen=seen
			_signal("form_impact",p.x,p.y,hit.name,0,school,{"face":hit.face,"reach":hit.reach,"lane":hit.lane,"form":school,"swing_id":hit.swing_id})
		elif hit.action=="skill_b":
			var aim := {}
			for f in enemies:
				if f.uid==hit.get("aim",0) and f.hp>0 and _in_arc(p,f,hit.reach,hit.lane):
					aim = f
					break
			var tx := float(aim.get("x",p.x+131*p.face))
			var ty := float(aim.get("y",p.y))
			if hit.arcade:
				_burst_wave(hit,tx,ty)
			for i in range(3):
				_hazard(tx+i*8*p.face,ty,103,63,.18+.19*i,power*.5,"rain",true,breaker*.5)
		else:
			_shoot(p,p.face*438,0,power,breaker,true,"arrow",hit.pierce,hit.lane,hit.reach,hit.heavy,hit)
			if hit.action=="attack" and hit.combo==2:
				_shoot(p,p.face*396,-8,power*.45,breaker*.37,true,"arrow",false,hit.lane,hit.reach,false,hit)
		return
	if hit.air_combo==2:
		p.vz = float(hit.get("fall",-476.0)) if p.z>0 else .0
		p.slam = true
	var front: float = hit.front_x
	if not str(hit.get("form","")).is_empty():
		_signal("form_impact",p.x,p.y,hit.name,0,school,{"face":hit.face,"reach":hit.reach,"lane":hit.lane,"form":school,"swing_id":hit.swing_id})
	for f in enemies:
		if f.hp<=0 or not _in_arc(p,f,hit.reach,hit.lane,hit.sweep):
			continue
		if hit.has("sky_target") and (p.z<=0 or f.uid!=hit.sky_target or not _aloft(f)): continue
		if hit.action=="attack" and not hit.launcher and f.z>38:
			continue
		var scale := 1.0
		if school=="spear" and absf(f.x-front)>75:
			scale = 1.16
		if p.weapon=="spear" and hit.action=="skill_b":
			scale *= .58
		_deal(f,power*scale,breaker,hit.push,hit.heavy,"hero",hit)
	if hit.arcade:
		_burst_wave(hit,p.x+(66*p.face if school=="spear" else 0),p.y)
	if school=="spear" and hit.action=="skill_b":
		for i in range(2):
			_hazard(p.x+p.face*73,p.y,80,45,.114*(i+1),power*.38,"pierce",true,breaker*.38)
	if school=="heavy" and hit.action=="skill_b":
		_hazard(p.x,p.y,167,77,.16,power*.31,"smash",true,18)
	_signal("slash",p.x,p.y,"",hit.combo,p.weapon,{"face":p.face,"reach":hit.reach,"action":hit.action,
		"sweep":hit.sweep,"combo":hit.combo,"air_combo":hit.air_combo,"z":p.z,"arcade":hit.arcade,
		"rush":hit.get("rush",false),"swing_id":hit.swing_id,"form":hit.get("form","")})

## A full meter super retains the school's second art and adds one distinct
## pulse. The event gives the renderer the exact ellipse used for collision.
func _burst_wave(hit: Dictionary, x: float, y: float) -> void:
	var size: Vector2 = BURST_SIZE[hit.weapon]
	var wave_hit := hit.duplicate()
	wave_hit.action = "arcade"
	wave_hit.launcher = not hit.has("bridge")
	_signal("burst",x,y,"",0,"arcade",{"weapon":hit.weapon,"face":hit.face,"friendly":true,
		"arcade":true,"reach":size.x,"lane":size.y,"z":0})
	for f in enemies:
		if f.hp<=0 or Vector2((f.x-x)/size.x,(f.y-y)/size.y).length_squared()>1.0:
			continue
		_deal(f,player.attack*1.51,34.0*_break_bonus,185.0,true,"hero",wave_hit)

## Each projectile carries a snapshot of its originating attack. A delayed
## arrow can deal damage but must never confirm a newer swing's cancel.
func _current_swing(hit: Dictionary) -> bool:
	return hit.swing_id==player.swing_id and player.pose in ["attack","heavy","air_attack","skill_a","skill_b"]

## Only the actual displacement earns an aerial accent. A commander,
## planted target or lethal toss must not advertise a jump follow-up.
func _contact(f: Dictionary, hit: Dictionary, direction: int, had_guard := false) -> String:
	var p := player
	var committed := _current_swing(hit)
	if committed:
		p.confirmed = true
		if hit.action=="attack" and hit.combo in [1,2,3] and not f.boss and not f.static and f.hp>0 and not _aloft(f) and (f.x-p.x)*p.face>0:
			var distance := _dist(p,f)
			if distance<_link_target_distance:
				_link_target = f.uid
				_link_target_distance = distance
	# A current bow arrow may arrive after the drawn pose settles. It can
	# offer the form, never retroactively cancel a different attack.
	var late_bow: bool = p.weapon=="bow" and p.pose in ["attack","idle","walk","run"] and hit.swing_id==p.swing_id and hit.swing_id==_normal_live_swing
	# Only the first clean contact opens the window. Multiple
	# victims and straggling shots cannot grant extra time or steal a tap.
	if (committed or late_bow) and hit.action=="attack" and hit.combo in [1,2,3] and hit.swing_id==_normal_live_swing and hit.weapon==p.weapon and hit.swing_id!=_normal_confirmed_swing:
		_normal_confirmed_swing = hit.swing_id
		p.next_combo = NORMAL_LINK_WINDOW
		# An edge from before impact was never a confirmation. A fresh
		# press during frozen impact frames is accepted on the next step.
		_moves.erase("attack")
		_repeat_pending = false
	if (committed or late_bow) and hit.action=="attack" and hit.combo in [2,3] and p.combo==hit.combo and hit.weapon==p.weapon and f.hp>0 and not f.static and not _aloft(p):
		p.form_window=Forms.WINDOW
		p.form_target=f.uid
	if (committed or (p.weapon=="bow" and hit.swing_id==p.swing_id and p.pose in ["idle","run"])) and hit.action=="skill_a" and hit.weapon==p.weapon and f.hp>0 and not _aloft(f) and not f.static:
		p.bridge_uid=f.uid
		p.bridge_time=SkyRoute.ART_WINDOW
		p.bridge_kind="ground"
	if hit.action=="air_attack":
		stats.air_hits += 1
		if _aloft(f):
			stats.juggles += 1
			if hit.air_combo==2:
				f.vz = float(hit.get("fall",-542.0))-45.0 if hit.has("sky_target") else -542.0
				f.slam = true
				f.lift_face = direction
				if hit.has("sky_target"):
					f.sky_slam=true
					stats.sky_hits+=1
					_signal("sky_hit",f.x,f.y,"",0,hit.weapon,{"face":direction,"z":f.z})
					if f.hp>0: p.sky_land=f.uid
				return "slam"
			elif not f.slam and f.hp>0:
				f.vz = clampf(f.vz,100.0,278.0)
				f.vx = direction*66.0
				if committed and p.jump_target==f.uid and _aloft(p): p.sky_uid=f.uid
		return ""
	# Commanders, intact armor and siege engines stay planted. The final
	# strike still inflicts full poise damage and can open a shield first.
	if not hit.launcher or f.boss or f.static or f.guard>0 or f.juggle_cd>0 or _aloft(f) or (had_guard and hit.get("form","")=="spear"):
		return ""
	f.vx = direction*164.0
	if f.hp<=0:
		# A lethal launcher tosses a body but never offers a phantom chase.
		f.vz = 214.0
		return ""
	f.wind = .0
	f.swing = .0
	f.follow = .0
	f.recover = .0
	f.stun = .0
	f.stagger = .0
	f.slam = false
	f.vz = 468.0
	f.pose_len = 2*f.vz/GRAVITY
	f.lift_face = direction
	f.lift_weapon = hit.weapon
	_pose(f,"launched",true)
	stats.launches += 1
	if not _aloft(p) and absf(f.x-p.x)<154 and absf(f.y-p.y)<57:
		if p.jump_window<=0 or p.jump_target==0 or _dist(p,f)<p.get("jump_dist",999.0):
			p.jump_target = f.uid
			p.jump_dist = _dist(p,f)
		p.jump_window = .415
	_signal("launch",f.x,f.y,"",hit.combo,hit.weapon,{"target":f.uid,"face":direction,"z":f.z,
		"action":hit.action,"combo":hit.combo,"air_combo":0,"arcade":hit.arcade,"swing_id":hit.swing_id})
	return "launch"

## Stop is a shared contact beat in 120 Hz ticks, not a tax per victim.
## Echoes and already-released projectiles still deal their normal damage
## but cannot keep catching the player in the middle of another move.
func _impact_ticks(quality: String, hit: Dictionary, boss_kill: bool) -> int:
	if boss_kill: return 11
	if quality=="execute": return 10
	if quality=="break": return 9
	if hit.is_empty(): return 0
	if hit.weapon=="bow" and hit.action!="air_attack":
		if not _current_swing(hit) or player.get("bow_stop_id",0)==hit.swing_id:
			return 0
		player.bow_stop_id = hit.swing_id
		if quality!="launch": return 1 if quality=="block" else 2
	match quality:
		"block": return 2
		"launch": return 8
		"slam": return 9
		"heavy": return 7
	if hit.action=="air_attack" or hit.get("rush",false): return 5
	return clampi(hit.combo+1,2,4) + (1 if hit.weapon=="heavy" else 0)

## A clean normal bridges the confirmed link plus the next start-up.
## Start this timer at real contact: stop freezes everyone, so it is not
## part of the stun. Releasing attack lets the enemy resume its own AI.
func _flinch_time(hit: Dictionary, force: bool) -> float:
	if force: return .30
	if hit.get("action","")!="attack" or hit.combo not in [1,2,3] or not _current_swing(hit):
		return .138
	var next: Vector3i = STRING_TIMING[hit.weapon][hit.combo]
	var link := maxf(.0,player.link_at-player.wind_max)
	var startup := next.x*TICK*(.82 if player.haste>link else 1.0)
	# The bow's light push also adds up to two ticks of travel to its next shot.
	return maxf(.138,link + startup + TICK*(7 if hit.weapon=="bow" else 6))

func _deal(f: Dictionary, amount: float, impact: float, push: float, force: bool, source: String, hit: Dictionary = {}) -> void:
	if f.hp<=0 or f.inv>0:
		return
	var p := player
	var blocked := false
	var execution := false
	var had_guard: bool = f.guard>0
	var armored: bool = had_guard and (f.boss or Counter.is_committed(f))
	var broke := false
	var hero := source=="hero"
	var trait_id := str(hit.get("arsenal_trait","")) if hero else ""
	if trait_id=="last_duel" and f.boss and p.hp*100<=p.max_hp*40:
		amount *= 1.20
	var rear: bool = (p.x-f.x)*f.face< -7
	if f.riposte and Counter.resist(self,f,source,hit,force,rear):
		# Fourth auto-combo strikes are launchers, not user-commanded heavies.
		# They still do chip and poise damage but cannot reset a readied tell.
		blocked = true
		amount *= [.24,.18,.15][difficulty] if hero else .52
		impact *= .22
	if f.broken>0:
		amount*=1.33
		if hero and not f.executed:
			f.executed = true
			execution = true
			amount += _power*(3.10 if trait_id=="execute" else 2.10)
			p.inv = maxf(p.inv,.22)
			stats.executions+=1
			_signal("execute",f.x,f.y,"追击",amount,f.id,{"z":f.z})
	elif f.max_guard>0 and f.guard>0:
		if not blocked and hero and not rear and not force and f.wind>0 and f.action=="counter":
			if not f.answers: f.wind = minf(.119,f.wind)
			impact *= .5
			amount*=.31
			blocked = true
		elif field.kind=="watch" and f.id=="poqi" and f.wind>0 and f.action in ["rush","sweep"] and not rear and not force:
			# Brace against frontal light taps during the two teaching tells.
			# Damage and poise still land. Heavy finishes, rear hits, parries
			# and an already-earned break stay fully effective.
			amount *= .60
			impact *= .30
			blocked = true
		elif not rear and not force and f.recover<=0 and not blocked and (f.id in ["shield","guard","tugang","xiongba","xiangmeng"] \
				or (f.id in ["brute","hammer"] and armored)):
			amount*= .39
			blocked = true
		if rear and not f.static:
			amount *= 1.08
		f.guard = maxf(0,f.guard-impact)
		if f.guard<=.001:
			_break(f)
			broke = true
			blocked = false
	if f.exposed>0:
		amount *= 1.24
	if f.id=="hanbao" and _alive("banner"):
		amount *= .47
		blocked = true
	if f.id=="qian" and _alive("tugang"):
		amount *= .63
		blocked = true
	if f.id=="final" and f.phase==1 and f.hp-amount<=f.max_hp*.5:
		amount = maxf(0,f.hp-floor(f.max_hp*.5))
	var n := maxi(1,roundi(amount))
	var real_dmg := mini(f.hp,n)
	f.hp = maxi(0,f.hp-n)
	f.flash_surface = "guard" if blocked else "object" if f.static else "armor" if armored or broke else "body"
	f.flash = .044 if blocked else .094 if force else .086
	stats.damage += real_dmg
	if hero:
		if trait_id=="chill" and hit.action!="air_attack" and not blocked:
			Arsenal.cold(self,f,false)
		stats.hits += 1
		p.chain += 1
		p.chain_time = 1.74
		stats.max_chain = maxi(stats.max_chain,p.chain)
		_gain(5.8 if not force else 1.7,3.6 if not force else 4.2)
	elif source=="ally":
		_gain(.7,1.5)
	var direction := 1 if f.x>p.x else -1
	if f.x==p.x or (hit.get("weapon","")=="bow" and hit.action!="air_attack"):
		direction = int(hit.get("face",p.face))
	if not f.static and f.broken<=0 and not blocked:
		# Poise is not passive armour. Only a real committed move can
		# resist a light, and an intentional heavy or rear hit beats it.
		var deliberate: bool = force and hit.get("action","")!="attack"
		var flinch: bool = not f.boss and (rear or deliberate or Counter.can_flinch(f))
		if flinch or (f.boss and f.recover>0):
			# Small stepped recoil keeps the string within follow-up range.
			if hero and not force and flinch and not _aloft(f) and hit.get("action","")=="attack" \
					and hit.weapon!="bow" and not hit.get("rush",false):
				push = maxf(push,69.0 + 13.0*clampi(hit.combo,1,3))
			f.vx = push * direction * (.36 if f.boss else .83 if f.max_guard>0 else 1.0)
		if flinch:
			f.stun = maxf(f.stun,_flinch_time(hit,force))
			f.pose_len = f.stun
			f.wind = .0
			f.follow = .0
			f.swing = .0
			f.cool = maxf(.13,f.cool)
			_pose(f,"hit",true)
	if f.id=="fanatic" and f.hp<f.max_hp*.45 and f.phase==1 and f.hp>0:
		f.phase = 2
		f.speed *= 1.39
		f.damage *= 1.23
		f.rally = 12
		_signal("rally",f.x,f.y,"奋起",0,f.id)
	if hero and f.id=="hanbao" and f.phase==2 and f.hp>0 and f.hp < f.max_hp*.22 and not f.get("last_stand",false):
		f.last_stand = true
		for x in [-69,69]:
			_hazard(f.x+x,p.y,45,35,.8,f.damage,"seal",false,.0,.22,f.id)
	if f.boss and f.phase==1 and f.hp<=f.max_hp*.5 and f.hp>0:
		f.phase = 2
		f.sequence = 0
		# A threshold changes the next selection, not an opening already earned.
		f.cool = maxf(f.cool,.28)
		# Phase changes should not erase a readable wind-up. Only the final
		# transformation supersedes the move with its own floor pulse.
		f.damage *= 1.13
		f.speed *= 1.11
		if f.id=="cuixuan":
			# A staggered fan closes from the outside in. There is always a
			# gap near the back line; moving blindly left is no longer safe.
			for j in range(4):
				_hazard(p.x+(j-1.5)*83,p.y,42,22,.95+.126*j,f.damage,"storm",false,.0,.16,f.id)
		elif f.id=="xiongba" or f.id=="xiangmeng":
			for side in [-1,1]:
				_hazard(f.x+side*94,f.y,68,27,.91,f.damage,"quake",false,.0,.18,f.id)
		elif f.id=="qian" and _alive("tugang"):
			_signal("rally",f.x,f.y,"屠刚护主",0,f.id)
			for e in enemies:
				if e.id=="tugang" and e.hp>0:
					e.rally = 5.8
					e.taunted = 3.6
		if f.id=="final":
			f.inv = .64
			f.recover = .0
			f.wind = .0
			f.follow = .0
			f.swing = .0
			f.broken = .0
			f.guard = f.max_guard
			f.cool = .67
			f.t = .0
			_pose(f,"parry",true)
			_hazard(f.x,f.y,105,49,.97,f.damage,"quake")
			shots.clear()
		field.phase(self,f)
		_signal("phase",f.x,f.y,("梁崇 · 困兽" if f.id=="final" else f.name+" · 变招"),2,f.id)
	var aerial := ""
	if hero and not blocked and not hit.is_empty():
		aerial = _contact(f,hit,direction,had_guard)
	if hero and f.hp>0 and f.answers and not hit.is_empty():
		var was_ready: bool = f.riposte
		Counter.contact(self,f,hit,rear,real_dmg)
		if not was_ready and f.riposte and hit.get("swing_id",-1)==p.swing_id:
			# Don't execute a queued tap from *before* the warning at the
			# expense of a player's new response. A fresh press or held
			# auto-attack after the tell still commits to the next strike.
			_moves.erase("attack")
	if f.hp<=0:
		Counter.clear(f)
		f.dead = true
		f.wind = .0
		f.swing = .0
		f.guard = .0
		kills+=1
		stats.kills+=1
		if not stats.defeated.has(f.id):
			stats.defeated.append(f.id)
		if f.static:
			stats.objects+=1
		_pose(f,"dead",true)
		_gain(3,2.1)
		if f.boss:
			slow = maxf(.28,slow)
		if p.jump_target==f.uid:
			p.jump_target = 0
			p.jump_window = .0
		_signal("kill",f.x,f.y,f.name if f.boss else "",n,f.id,{"z":f.z})
	var quality := "heavy" if force else "light"
	if blocked: quality = "block"
	elif execution: quality = "execute"
	elif broke: quality = "break"
	elif not aerial.is_empty(): quality = aerial
	# Render-only contact metadata: use the same authoritative result as the
	# event, never touch position, stun, combo timing or enemy armour here.
	f.impact_face = direction
	f.impact_weapon = hit.get("weapon","")
	f.impact_kind = quality
	f.impact_combo = hit.get("combo",0)
	f.impact_source = source
	var ticks := _impact_ticks(quality,hit,f.boss and f.dead)
	# Roundoff must never spill an integer beat into an extra tick.
	hitstop = maxf(hitstop,ticks*TICK-.000001)
	_signal("block" if blocked else "hit",f.x,f.y,"卸力" if blocked else "",n,f.id,
		{"face":direction,"source":source,"heavy":force,"lethal":f.dead,"critical":execution,"z":f.z,
		"action":hit.get("action",""),"combo":hit.get("combo",0),"air_combo":hit.get("air_combo",0),
		"surface":f.flash_surface,"impact":quality,"stop_ticks":ticks,"swing_id":hit.get("swing_id",0),
		"weapon":hit.get("weapon",""),"arsenal_weapon":hit.get("arsenal_weapon",""),"form":hit.get("form",""),
		"rush":hit.get("rush",false),"target":f.uid,"arcade":hit.get("arcade",false)})

func _alive(id: String) -> bool:
	for e in enemies:
		if e.id==id and e.hp>0:
			return true
	return false

func _break(f: Dictionary) -> void:
	Counter.clear(f)
	f.broken = 3.0
	if f.boss:
		f.recover = .0  # The guard break replaces the shorter attack opening.
	f.wind = .0
	f.stun = .0
	f.knock = .0
	f.lock = .0
	f.follow = .0
	f.swing = .0
	f.cool = .0
	f.executed = false
	f.grace = .0
	f.vx = .0
	f.guard = .0
	_pose(f,"broken",true)
	_gain(6,5.0)
	stats.breaks += 1
	hitstop = maxf(hitstop,.067)
	_signal("break",f.x,f.y,"破绽 · 追击",0,f.id,{"z":f.z})

func _melee(f: Dictionary, victim: Dictionary, damage: float, red: bool = false) -> void:
	if victim.is_empty() or victim.hp<=0 or lost or won:
		return
	var hero: bool = victim.id=="hero"
	if hero and victim.z>34 and f.get("action","") in ["cut","nip","bash","sweep","rush","stab","ride","spikes"]:
		return
	if hero and player.parry>0 and red and not f.is_empty() and f.hp>0:
		player.parry = .0
		player.parry_cd = .23
		player.lock = .109
		player.inv = .41
		stats.parries+=1
		_turn(player,f)
		_gain(42 if player.arsenal_trait=="parry_energy" else 32,18)
		slow = .43
		hitstop = .071
		_signal("parry",player.x,player.y,"弹反 · 乘隙",0,f.id,{"face":player.face})
		f.follow = .0
		f.swing = .0
		f.cool = .8
		f.stun = .64
		f.wind = .0
		_deal(f,_power*1.9,58,256,true,"parry")
		return
	if victim.inv>0:
		if hero and player.rolling>.148:
			_perfect()
		return
	var hit := damage
	if hero:
		hit *= (1.0-_defense) * (.47 if player.ward>0 else 1.0) * Arsenal.defense(player,f)
		if player.weapon=="bow":
			hit *=1.08
	else:
		hit *= .76 if chapter>0 else .56
	var n := maxi(1,roundi(hit))
	victim.hp = maxi(0,victim.hp-n)
	victim.flash = .127
	victim.inv = .52 if hero else .71
	var id := str(f.get("id","fire"))
	_signal("hurt",victim.x,victim.y,("" if hero else victim.name),n,id,
		{"target":victim.id,"z":victim.z,"face":int(f.get("face",-player.face))})
	if not hero:
		if victim.hp<=0:
			_lose(victim.name+"未能守住")
		return
	stats.taken += n
	_gain(6,8)
	var p := player
	_clear_sky(p)
	_moves.erase("skill_a")
	_moves.erase("skill_b")
	p.chain_time = .0
	p.hit_count += 1
	p.hurt_time = 2.45
	if id=="frost":
		p.slow_time = 1.73*(.4 if p.arsenal_armor=="armor_5" else 1.0)
	if p.hit_count>=3:
		p.hit_count = 0
		p.stun = .58
		p.inv = 1.31
		_pose(p,"down",true)
		_signal("down",p.x,p.y,"起身护体",0,id,{"z":p.z})
	else:
		p.stun = .182 if p.ward<=0 else .09
		_pose(p,"hit",true)
	p.lock = .0
	p.parry = .0
	p.combo = 0
	p.next_combo = .0
	p.jump_target = 0
	p.jump_window = .0
	p.confirmed = false
	p.slam = false
	if _aloft(p):
		p.air_combo = 2
		p.vz = minf(-298,p.vz)
	_moves.erase("jump")
	_moves.erase("attack")
	_moves.erase("heavy")
	p.charge = 0.0
	_down_time = .0
	_outgoing.clear()
	var face := int(f.get("face",-p.face))
	p.vx = 203*face
	if f.get("action","")=="hook":
		p.vx = -309*face
	hitstop = maxf(.043,hitstop)
	if p.hp<=0:
		_lose("在第 %d 处失守" % (wave+1))

func _heal(fraction: float, label: String) -> void:
	var amount := mini(player.max_hp-player.hp,maxi(1,roundi(player.max_hp*fraction)))
	player.hp+=amount
	player.slow_time = .0
	_signal("heal",player.x,player.y,label,amount)

func _escort_tick(d: float) -> void:
	_tick_actor(escort,d)
	if not escort.moving:
		return
	var dx: float = player.x-escort.x
	var target: float = maxf(36,player.x-48)
	if dx>59 or dx< -25:
		escort.face = 1 if target>=escort.x else -1
		escort.x = move_toward(escort.x,target,d*(212.0 if absf(dx)>106 else 162.0))
		escort.y = move_toward(escort.y,clampf(player.y-11,207,288),d*66)
		_pose(escort,"run")
	else:
		_pose(escort,"idle")

func _ally_tick(d: float) -> void:
	var a := ally
	_tick_actor(a,d)
	_drop_timer(a,"cool",d)
	_drop_timer(a,"active_cd",d)
	if a.lock>0:
		return
	var who := str(a.name)
	var type: Array = Data.FRIEND[who]
	var target := _nearest(player,315)
	var x: float = player.x-43*player.face
	var y: float = clampf(player.y+14,208,293)
	var range_x := float(type[2])
	if not target.is_empty():
		if a.active_cd<=0 and (who!="苏宛" or player.hp<player.max_hp*.8):
			_support(who,true)
			a.active_cd = 13.0 if who=="苏宛" else 10.7
			a.lock = .39
			_pose(a,"assist",true)
			return
		var dir := 1 if target.x>=player.x else -1
		x = target.x-dir*range_x*.64
		y = target.y
		_turn(a,target)
		if absf(target.x-a.x)<=range_x and absf(target.y-a.y)<28:
			if a.cool<=0:
				_pose(a,"attack",true)
				a.combo = (int(a.combo)%3)+1
				a.lock = .33
				a.cool = type[4]
				var damage := _power*float(type[3])*.49*_ally_power
				if a.weapon=="bow" or range_x>130:
					_shoot(a,a.face*292,0,damage,5,true,"arrow",false,27,263,false)
				else:
					_deal(target,damage,9 if who in ["秦铁","石大牛"] else 5,80,false,"ally")
				_signal("ally",a.x,a.y,"",0,who,{"face":a.face})
			else:
				_pose(a,"idle")
			return
	if absf(a.x-x)+absf(a.y-y)>8:
		_pose(a,"run")
		a.face = 1 if x>=a.x else -1
		a.x = clampf(move_toward(a.x,x,d*(205 if absf(a.x-player.x)>97 else 146)),36,right_bound)
		a.y = clampf(move_toward(a.y,y,d*107),Y_MIN,Y_MAX)
	else:
		_pose(a,"idle")

func _support(name_: String, automatic: bool) -> void:
	var nature := str(Data.FRIEND[name_][1])
	var p := player
	var focal := _nearest(p,361)
	var fx := float(focal.get("x",p.x+p.face*81))
	var fy := float(focal.get("y",p.y))
	var strength := _power*_ally_power*(.48 if automatic else .76)
	var base := float(ally.x) if automatic else float(p.x)
	_signal("assist",base,p.y,name_+" · "+nature,0,name_,{"auto":automatic,"fx":fx,"fy":fy})
	_gain(3,7)
	match name_:
		"苏宛":
			_heal(.16 if automatic else .30,"药香")
			p.ward = 2.8
			if not escort.is_empty():
				escort.hp = mini(escort.max_hp,escort.hp+roundi(escort.max_hp*.17))
		"顾怀安":
			p.surge = 5.0
			p.haste = 4.0
			_gain(22,12)
			for f in enemies: f.exposed = 3.7
		"沈青":
			for f in enemies:
				if f.hp>0 and absf(f.x-p.x)<255:
					f.sealed = 1.24 if not f.boss else .63
					f.exposed = 4.6
					_deal(f,strength*1.16,21,8,false,"ally")
			_gain(11,0)
		"石大牛","周重山":
			p.ward = 2.7 if name_=="石大牛" else 4.0
			for f in enemies:
				if f.hp>0 and absf(f.x-p.x)<186:
					f.taunted = 4.0
					_deal(f,strength*1.83,43 if name_=="石大牛" else 25,280,true,"ally")
		"柳青禾","马六":
			for f in enemies:
				if f.hp>0 and absf(f.x-fx)<113:
					f.exposed = 4.8
			for j in range(3):
				_hazard(fx+(j-1)*24,fy,75,54,.16+j*.128,strength*.82,"rain",true,11)
			if name_=="马六":
				p.haste = 5.0
				p.dodges = 2
				p.dodge_cd = .0
		"秦铁","墨羽":
			for j in range(5):
				_hazard(fx+sin(j*2.5)*24,fy,78,60,.23+j*.43,strength*.74,"turret",true,13)
		"阿蛮","裴元","鹿鸣":
			var times := 4 if name_=="阿蛮" else 2
			for j in range(times):
				_hazard(fx,fy,117 if name_=="裴元" else 77,45,.10+j*.125,strength*(3.49 if name_=="鹿鸣" else 2.96)/times,"pierce",true,42.0/times)
			if name_=="鹿鸣":
				p.inv = maxf(p.inv,.56)

func _bond() -> void:
	var p := player
	_pose(p,"combo",true)
	p.lock = 1.32
	p.inv = 1.61
	p.bond = .0
	combo_time = 1.32
	stats.bonds += 1
	_signal("combo",p.x,p.y,bond_name,0,reserve_name,{"ally":ally.name,"duration":combo_time})
	var strength: float = _power*4.5*_ally_power
	match bond_name:
		"清心曲","同甘共苦":
			_heal(.44,"平安")
			strength *= .72
		"背水阵","百工同心":
			player.ward = 6.0
			player.surge = 6.0
		"追猎","围山猎":
			for f in enemies:
				f.exposed = 5.6
		"山河归心":
			strength *= 1.25
			player.energy = 100
		"机关枪阵","百炼飞轮":
			player.assist_cd = .0
		"蛮牛冲撞":
			for f in enemies:
				if f.hp>0 and f.max_guard>0 and f.broken<=0:
					_break(f)
	for i in range(3):
		_hazard(p.x,p.y,335,138,.08+i*.128,strength*(.23 if i<2 else .54),"bond",true,28)

func _victim(f: Dictionary) -> Dictionary:
	if escort.is_empty() or f.boss or f.taunted>0 or f.static:
		return player
	if _level.get("id","")=="p2ford":
		# Only one lead interceptor chases villagers at a time. Cut across
		# his lane or draw his attention with an assist to hold him off.
		if (f.id=="raider" or (f.id=="scout" and not _alive("raider"))) and _dist(escort,f)<=338:
			if absf(player.x-f.x)>43 or absf(player.y-f.y)>19: return escort
		return player
	if _dist(player,f)<66 or _dist(escort,f)>338:
		return player
	if (f.uid+wave)%3==0 or (objective=="defend" and f.uid%2==0):
		return escort
	return player

func _enemy_tick(f: Dictionary, d: float) -> void:
	_tick_actor(f,d)
	for key in ["rally","taunted","exposed","sealed","grace","juggle_cd","arsenal_chill","arsenal_frost"]:
		_drop_timer(f,key,d)
	var flying := _aloft(f)
	if flying:
		_enemy_flight(f,d)
	if f.broken>0:
		f.broken = maxf(.0,f.broken-d)
		if f.broken<=0:
			f.guard = f.max_guard
			f.cool = .31
			if not flying: _pose(f,"idle")
		elif not flying and f.stun<=0 and f.pose=="land":
			_pose(f,"broken")
		return
	if flying:
		return
	if f.stun>0 or f.sealed>0:
		return
	if f.brace>0:
		Counter.step(self,f,d)
		return
	if f.swing>0:
		_dash_enemy(f,d)
		return
	if f.follow>0:
		f.follow -= d
		if f.follow<=0:
			f.follow = .0
			var mark := player if f.aim=="hero" or escort.is_empty() else escort
			if _in_arc(f,mark,f.reach+6, f.lane+3):
				_melee(f,mark,f.damage*.79,true)
			_signal("enemy",f.x,f.y,"",0,f.id,{"action":"flurry","face":f.face})
		return
	if f.wind>0:
		f.wind = maxf(.0,f.wind-d)
		if f.wind<=0:
			_commit(f)
		return
	_drop_timer(f,"cool",d)
	if f.recover>0:
		_drop_timer(f,"recover",d)
		if f.recover<=0:
			_pose(f,"idle")
		return
	if f.lock>0:
		return
	var target := _victim(f)
	var roster: Array = Data.FIGHTERS[f.id]
	var sequence: Array = roster[7] if f.boss and f.phase==2 else roster[6]
	var action: String = sequence[int(f.sequence)%sequence.size()]
	if field.kind=="watch" and f.id=="poqi" and f.phase==1:
		action = ["rush","cut","sweep"][int(f.sequence)%3]
	if f.id=="tugang" and _alive("qian") and f.phase==1 and f.sequence%3==0:
		for q in enemies:
			if q.id=="qian" and q.hp>0 and absf(q.x-player.x)<150:
				action="rush"
				break
	if f.id=="healer" and action=="mend":
		var wound := false
		for a in enemies:
			if a.hp>0 and a.hp<a.max_hp and a.id!="healer":
				wound = true
				break
		if not wound:
			action = "arrow"
	if f.id=="hanbao" and action=="altar" and _alive("banner"):
		action = "seal"
	if not f.tutorial:
		action = Data.action_for(f,target,action,left_bound,right_bound)
	var move: Array = Data.MOVES[action] if f.tutorial else Data.move_for(f.id,action)
	var dx := float(target.x-f.x)
	var dy := float(target.y-f.y)
	_turn(f,target)
	var distance := absf(dx)
	var allowed := float(move[0])-6.0
	var fire := float(move[1])*.79
	# Fleeing through the last gate costs the player the chase. The runner
	# turns to fight once caught; simply fighting the escort is not enough.
	if f.uid_leader and not f.boss and not f.static and not f.retreated:
		if absf(player.x-f.x)<96 or f.hp<f.max_hp or f.x>width-87:
			f.retreated = true
		else:
			f.face = 1
			f.x = minf(width-68,f.x+minf(69,f.speed*.86)*d*Arsenal.stride(f))
			_pose(f,"run")
			return
	if f.static:
		if f.id!="trap":
			fire = 120
	else:
		# Allow a small amount of separation without ejecting a staggered
		# fighter from a combo. All enemies stay on the same ground plane.
		for other in enemies:
			if other.uid==f.uid or other.hp<=0 or absf(f.x-other.x)>23 or absf(f.y-other.y)>12:
				continue
			f.y = clampf(f.y+(21 if f.uid>other.uid else -21)*d,Y_MIN,Y_MAX)
		var ranged := action in ["arrow","volley","frost","seal","ember","coin","mend","rally","walls"]
		var sx := 0.0
		var sy := 0.0
		if f.uid_leader and not f.retreated and not f.boss:
			sx = 1
		elif distance>allowed or (not ranged and f.cool>.12 and distance>allowed*.76):
			sx = signf(dx)
		elif ranged and distance<86 and f.cool>.4:
			sx = -signf(dx)*.79
		elif distance<23 and not f.static and not f.boss:
			sx = -signf(dx)*.45
		if absf(dy)>minf(fire-2,12):
			sy = signf(dy)
		if not f.tutorial:
			var steer := Pressure.steer(self,f,target,action,Vector2(sx,sy))
			sx = steer.x
			sy = steer.y
		var v := float(f.speed) * (1.14 if f.rally>0 else 1.0) * Arsenal.stride(f)
		if _level.get("id","")=="p2ford": v *= Ford.stride(f,clock)
		if not craft.live.is_empty(): v *= craft.stride(self,f)
		f.x = clampf(f.x + sx*v*d,36,width-36)
		f.y = clampf(f.y + sy*v*.79*d,Y_MIN,Y_MAX)
		_pose(f,"run" if sx!=0.0 or sy!=0.0 else "idle")
	if f.cool>0 or distance>allowed or absf(dy)>fire or _threat_wait>0 and not f.boss:
		return
	if not f.tutorial and not Pressure.allow(self,f,target,action):
		return
	f.action = action
	f.action_name = move[6]
	f.aim = target.id
	f.reach = float(move[0])
	f.lane = float(move[1])
	f.wind_max = maxf(.255, float(move[2]) / _tempo * (.88 if f.boss and f.phase==2 else 1.0))
	if field.kind=="watch" and f.id=="poqi" and f.sequence==0:
		# Keep the prologue readable on hard too. Breaking the guard still
		# cancels the attack; skilled players are never held in a cutscene.
		f.wind_max = maxf(f.wind_max,field.spec.rush if f.phase==1 else field.spec.sweep)
	f.wind = f.wind_max
	f.red = move[5]
	f.target_x = target.x
	f.target_y = target.y
	f.sequence += 1
	f.shielded = f.action=="counter"
	_threat_wait = .19 if f.tutorial else Pressure.gap(self,f,action)
	_pose(f,"wind",true)
	_signal("wind",f.x,f.y,"",0,f.id,{"action":action,"duration":f.wind_max,"red":f.red,"face":f.face,
		"target":f.uid,"riposte":false,"reach":f.reach,"lane":f.lane})
	if field.kind=="watch" and f.id=="poqi" and f.phase==2 and f.sequence==1 and action=="sweep":
		field.cut_rope(self,f)

func _commit(f: Dictionary) -> void:
	var a := str(f.action)
	var move: Array = Data.MOVES[a] if f.tutorial else Data.move_for(f.id,a)
	var answer: bool = f.riposte
	var wake: bool = f.wake
	var speed := (1.24 if f.boss and f.phase==2 else 1.0)*_tempo
	f.cool = float(move[3])/speed
	f.recover = minf(.59,f.cool*.49)
	if f.boss:
		# This timer starts dropping only after dash travel and follow-up strikes.
		f.recover = maxf(f.recover,Data.boss_recovery(a,difficulty))
		f.cool = maxf(f.cool,f.recover+.12)
	if answer:
		Counter.clear(f)
		stats.ripostes += 1
		f.recover = maxf(f.recover,[.65,.54,.45][difficulty])
		f.cool = maxf(f.cool,f.recover+.20)
	f.shielded = false
	_pose(f,"attack",true)
	var damage := float(f.damage)*float(move[4])*(1.24 if f.rally>0 else 1.0)
	_signal("enemy",f.x,f.y,"",0,f.id,{"action":a,"face":f.face,"reach":f.reach,"lane":f.lane,
		"target":f.uid,"riposte":answer,"wake":wake,"duration":f.wind_max})
	if move[7]>0:
		f.swing = .16 if a!="ride" else .27
		f.swing_dmg = damage
		f.swing_done = false
		f.swing_to = clampf(f.x+float(move[7])*f.face,36,width-36)
		f.leap_speed = float(move[7])/f.swing
		if f.action=="flurry":
			f.follow = .162
		_dash_enemy(f,.0)
		return
	var tx := float(f.target_x)
	var ty := float(f.target_y)
	match a:
		"retreat":
			f.swing = .24
			f.swing_done = true
			f.swing_to = clampf(f.x-85*f.face,36,width-36)
			f.leap_speed = 352
		"arrow","frost","volley","ballista":
			var spd := 295.0 if a=="ballista" else 225.0 if a=="frost" else 204.0
			var slope := clampf((ty-f.y)/maxf(49,absf(tx-f.x)),-.63,.63)
			var count := 3 if a=="volley" else 1
			for j in range(count):
				var vy := spd*(slope + ((j-1)*.185 if count==3 else 0.0))
				_shoot(f,f.face*spd*_tempo,vy*_tempo,damage,.0,false,"frost" if a=="frost" else "arrow",false,10 if a=="ballista" else 8,451,false)
		"mend":
			var wounded := {}
			for other in enemies:
				if other.hp<=0 or other.id=="healer" or other.hp>=other.max_hp:
					continue
				if wounded.is_empty() or float(other.hp)/other.max_hp < float(wounded.hp)/wounded.max_hp:
					wounded = other
			if not wounded.is_empty():
				var amt := mini(wounded.max_hp-wounded.hp,roundi(wounded.max_hp*.18))
				wounded.hp += amt
				_signal("mend",wounded.x,wounded.y,"符水回春",amt,f.id)
		"rally":
			for other in enemies:
				if not other.static:
					other.rally = 3.7
			_signal("rally",f.x,f.y,"鼓动",0,f.id)
		"ember":
			_hazard(tx,ty,54,29,.45,damage,"fire",false,.0,1.61,f.id)
		"seal":
			_hazard(tx,ty,50,27,.43,damage,"seal",false,.0,.16,f.id)
		"coin":
			for i in [-1,0,1]:
				_hazard(tx+i*67,ty+i*11,33,20,.37+absf(i)*.16,damage,"coin",false,.0,.176,f.id)
		"altar":
			if not _alive("banner"):
				var banner := _spawn({"id":"banner","name":"符水坛","hp":54,"x":clampf(f.x-f.face*115,36,right_bound),"y":217},2)
				banner.cool = 1.8
				_signal("rally",banner.x,banner.y,"击破法坛，解除护体",0,f.id)
		"walls":
			var open_y := 220 if ty>250 else 280
			for i in [212,244,280]:
				if absf(i-open_y)>20:
					_hazard(tx,i,188,16,.68,damage,"wall",false,.0,.263,f.id)
		"storm":
			for i in [-2,-1,0,1,2]:
				_hazard(tx+i*65,clampf(ty+sin(i*2.1)*23,Y_MIN,Y_MAX),42,23,.53+.134*absf(i),damage,"storm",false,.0,.21,f.id)
		"quake":
			_hazard(f.x,f.y,92,47,.182,damage,"quake",false,.0,.16,f.id)
			for side in [-1,1]:
				_hazard(f.x+side*133,f.y,48,20,.486,damage*.84,"quake",false,.0,.14,f.id)
		"shadow":
			f.x = clampf(tx+f.face*53,36,width-36)
			f.y = ty
			f.face *= -1
			_hazard(tx,ty,66,18,.228,damage,"shadow",false,.0,.125,f.id)
		_:
			var target := player if f.aim=="hero" or escort.is_empty() else escort
			if _in_arc(f,target,f.reach,f.lane,a in ["sweep","spikes"]):
				_melee(f,target,damage,f.red)
			elif target.id!="hero" and not escort.is_empty() and _in_arc(f,player,f.reach,f.lane,a in ["sweep","spikes"]):
				_melee(f,player,damage,f.red)

func _dash_enemy(f: Dictionary, d: float) -> void:
	f.swing = maxf(.0,f.swing-d)
	f.x = move_toward(f.x,f.swing_to,f.leap_speed*d)
	if f.swing_done:
		return
	var victim := player if f.aim=="hero" or escort.is_empty() else escort
	var arm := 56.0 if f.action in ["flurry","stab"] else 37.0
	if _in_arc(f,victim,arm,f.lane):
		f.swing_done = true
		_melee(f,victim,f.swing_dmg,f.red)

func _shoot(actor: Dictionary, vx: float, vy: float, amount: float, impact: float, friendly: bool, kind: String, pierce: bool, lane: float, reach: float, heavy: bool, hit: Dictionary = {}) -> void:
	var x: float = actor.x+actor.face*8
	if hit.get("arsenal_trait","")=="quick_arrow":
		vx *= 1.25
		vy *= 1.25
	if hit.get("arsenal_trait","")=="pierce" and hit.action=="attack": pierce = true
	shots.append({"x":x,"y":actor.y,"vx":vx,"vy":vy,"kind":kind,"damage":amount,"break":impact,
		"friendly":friendly,"source":"hero" if actor.id=="hero" else "ally" if friendly else actor.id,
		"face":actor.face,"pierce":pierce,"lane":lane,"travel":reach,"seen":[],"heavy":heavy,"move":hit})
	_signal("shot",x,actor.y,"",0,actor.id,{"kind":kind,"friendly":friendly,"arcade":hit.get("arcade",false),
		"combo":hit.get("combo",0),"face":actor.face,"action":hit.get("action",""),"form":hit.get("form",""),"swing_id":hit.get("swing_id",-1)})

func _tick_shots(d: float) -> void:
	for i in range(shots.size()-1,-1,-1):
		if i>=shots.size():
			continue
		var s: Dictionary = shots[i]
		s.x += s.vx*d
		s.y += s.vy*d
		s.travel -= absf(s.vx*d)
		var remove: bool = s.travel<=0 or s.x<8 or s.x>width-8 or s.y<Y_MIN-23 or s.y>Y_MAX+23
		if s.friendly:
			for f in enemies:
				if f.hp<=0 or f.z>36 or s.seen.has(f.uid) or absf(f.x-s.x)>16 or absf(f.y-s.y)>s.lane:
					continue
				s.seen.append(f.uid)
				_deal(f,s.damage,s["break"],148,s.heavy,s.source,s.move)
				if not s.pierce:
					remove = true
					break
		elif player.z<31 and absf(player.x-s.x)<14 and absf(player.y-s.y)<=s.lane+3:
			_melee({"id":s.source,"face":s.face},player,s.damage)
			remove = true
		elif not escort.is_empty() and absf(escort.x-s.x)<13 and absf(escort.y-s.y)<s.lane+3:
			_melee({"id":s.source,"face":s.face},escort,s.damage)
			remove = true
		if remove and i<shots.size():
			shots.remove_at(i)

func _hazard(x: float, y: float, rx: float, ry: float, delay: float, damage: float, kind: String, friendly := false, impact := .0, duration := .15, source := "") -> void:
	if not friendly and kind in Craft.WARD_KINDS and craft.warded(x,y): return
	hazards.append({"x":clampf(x,16,width-16),"y":clampf(y,Y_MIN,Y_MAX),"rx":rx,"ry":ry,
		"delay":delay,"delay_max":delay,"damage":damage,"kind":kind,"friendly":friendly,"break":impact,
		"duration":duration,"duration_max":duration,"source":source,"pulse":.0,"seen":[]})

func _in_hazard(h: Dictionary, target: Dictionary) -> bool:
	if target.z>18 and h.kind in ["quake","fire","seal","spikes","smash"]:
		return false
	var rel := Vector2((target.x-h.x)/h.rx,(target.y-h.y)/h.ry)
	return rel.length_squared()<=1.0

func _tick_hazards(d: float) -> void:
	for i in range(hazards.size()-1,-1,-1):
		var h: Dictionary = hazards[i]
		# The final corpse lingers briefly before wave clear. Do not let
		# a post-victory brazier land during that presentation-only delay.
		if h.source=="brazier" and not _alive("xiongba"):
			hazards.remove_at(i)
			continue
		# Check *after* all ally/item hits too. A last-frame break or kill
		# disarms the rope before its single pulse can touch the hero.
		if h.source=="watch_grain" and h.delay>0 and not field.rope_active(self,h):
			hazards.remove_at(i)
			continue
		h.delay = maxf(0,h.delay-d)
		if h.delay>0:
			continue
		h.duration -= d
		h.pulse -= d
		if h.pulse<=0:
			h.pulse = .62
			_signal("burst",h.x,h.y,"",0,h.kind,{"friendly":h.friendly,"reach":h.rx,"lane":h.ry})
			if h.friendly:
				for f in enemies:
					if f.hp>0 and _in_hazard(h,f):
						if h.source=="arsenal_flame":
							# A charm cannot count as a swing, start an aerial
							# chain, consume an execution or damage an escort.
							_deal(f,h.damage,h["break"],55,false,"arsenal")
						else:
							_deal(f,h.damage,h["break"],127,true,"hero" if h.kind in ["smash","pierce","rain"] and h["break"]>13 else "ally")
			else:
				if not field.kind.is_empty(): field.affect_enemies(self,h)
				if _in_hazard(h,player):
					_melee({"id":h.source,"hazard":h.kind,"face":1 if player.x>h.x else -1},player,h.damage)
				if not escort.is_empty() and _in_hazard(h,escort):
					_melee({"id":h.source,"face":1 if escort.x>h.x else -1},escort,h.damage)
		if h.duration<=0:
			hazards.remove_at(i)

func _safe_point() -> Dictionary:
	var clean := _level.duplicate(true)
	var index := clampi(wave if active else wave+1,0,total_waves)
	clean.waves = _waves.slice(index).duplicate(true)
	clean.triggers = _triggers.slice(index).duplicate(true)
	clean.start = maxf(36,float(player.x))
	if index>0 and index<_triggers.size() and _triggers[index]>0:
		clean.start = maxf(36,_triggers[index]-15)
	if index>=total_waves:
		clean.boss = ""
	field.save_at(self,clean,index)
	if _level.get("id","")=="p2ford" and not escort.is_empty() and escort.hp>0:
		clean.ford_escort_hp = int(escort.hp)
	if not craft.used.is_empty(): clean.craft_used=craft.used.duplicate()
	clean.checkpoints = []
	return {"stage":clean,"wave":index,"time":clock,"pots":int(player.pots)}

## Save checkpoints store the wave boundary, never a half-resolved attack.
func checkpoint() -> Dictionary:
	return _archive.duplicate(true)

func resume(data: Dictionary, profile: Dictionary = {}) -> void:
	var use_profile := _profile.duplicate(true) if profile.is_empty() else profile.duplicate(true)
	if data.has("pots"):
		use_profile.pots = maxi(0,int(data.pots))
	if data.has("stage"):
		setup(data.stage,use_profile)

func retry() -> void:
	var losses := int(stats.get("revives",0))
	var saved := checkpoint()
	if not saved.is_empty():
		resume(saved)
		stats.revives = losses+1
