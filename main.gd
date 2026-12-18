extends Node2D
const Catalog = preload("res://world/catalog.gd")
const Profile = preload("res://systems/profile.gd")
const Controller = preload("res://ui/player_input.gd")
const CampaignFlow = preload("res://systems/campaign_flow.gd")
const FlowInterlude = preload("res://ui/flow_interlude.gd")
const ActReplay = preload("res://systems/act_replay.gd")
const Liu = preload("res://systems/liu_route.gd")
const Ford = preload("res://world/chapter_one_events.gd")
const FoeMotion = preload("res://art/form_enemy.gd")
const Acts = preload("res://systems/arcade_acts.gd")
const ActTransition = preload("res://ui/act_transition.gd")
const ActBadge = preload("res://ui/arcade_act_badge.gd")
const AirCoach = preload("res://ui/air_coach.gd")
const CounterHint = preload("res://ui/counter_hint.gd")
const FoeDefense = preload("res://combat/counter_rules.gd")
const Arsenal = preload("res://systems/arcade_arsenal.gd")
const Satchel = preload("res://systems/arcade_satchel.gd")
const Parley = preload("res://systems/arcade_parley.gd")
const ArsenalRoutes = preload("res://world/arsenal_routes.gd")
const ArsenalField = preload("res://world/arsenal_field.gd")
const ArsenalPanel = preload("res://ui/arcade_arsenal_panel.gd")
const CombatCamera = preload("res://ui/combat_camera.gd")
const DIFF_NAMES := ["剧情","标准","困难"]
const ArcadeControls = preload("res://ui/arcade_controls.gd")
const ArcadeSet = preload("res://art/arcade_set.gd")
const ArcadeRun = preload("res://systems/arcade_run.gd")
const FieldGuide = preload("res://ui/field_guide.gd")
const PAL := {"ink":Color("#181915"),"paper":Color("#f3e8cc"),"muted":Color("#c0af8e"),"gold":Color("#e7b875"),"line":Color("#78674e"),"red":Color("#ac4936"),"green":Color("#6ea67e"),"blue":Color("#729cb4")}
const SIZE := Vector2(640,360)

var db := Catalog.new()
var input := Controller.new()
var battle: Variant
var scenery: Variant
var characters: Variant
var systems: Variant
var fx_audio: Variant
var combat_fx: Variant
var routing: Variant
var explorer: Variant
var explore_from := "map"
var font: Font
var mode := "title"
var state: Dictionary = {}
var campaigns := [{"name":"陈野"},{"name":"陈野"},{"name":"陈野"}]
var slot := 1
var ch := 0
var selected := ""
var stage: Dictionary = {}
var timeline: Array = []
var logbook: Array = []
var scene_index := 0
var script_phase := "opening"
var choice_data: Array = []
var pending_choice: Dictionary = {}
var repeat := false
var pause_for_log := ""
var t := 0.0
var time_hold := 0.0
var talking := false
var camera_x := 0.0
var stage_y := 0.0
var navigation_hint := ""
var guide := FieldGuide.new()
var stage_x := 0.0
var view_scale := 1.0
var frame_events: Array = []
var arsenal_field := ArsenalField.new()
var arsenal_page := 0
var arsenal_index := 0
var satchel_shop := false
var action_areas: Array = []
var roll_tip := ""
var tip_time := 0.0
var chapter_scroll := 0
var codex_index := 0
var companions_archive: Dictionary = {}
var checkpoint_x := 75.0
var run_checkpoint: Dictionary = {}
var rematch_count := 0
var challenge_run := false
var challenge_mode := ""
var run_props: Array = []
var loot_staged: Array = []
var result_caption := ""
var arcade_result := {}
var arcade_chain := 0
var arcade_hot := 0.0
var arcade_go := 0.0
var arcade_time := 0.0
var flow_time := 0.0
var flow_frozen := false
var counter_hint := CounterHint.new()
var air_coach := AirCoach.new()
var practice_active := false
var before_practice := {}
var practice_asset: Script = null
var form_manual: Script = null
var form_training := ""
var loaded_ok := false
var show_touch := true
var music_context := ""
var defaults: Dictionary = {"music":true,"sound":true,"numbers":true,"shake":true,"auto_attack":false,"low_power":false,"touch_large":false,"left_hand":false,"guide":true,"auto_continue":true}
var edit_name: LineEdit
var focus_id := 0
var tier_once: Array = []
var game_access_mode := "title"

func make(path: String) -> Variant:
	if ResourceLoader.exists(path):
		var script = load(path)
		if script is Script and script.can_instantiate():
			return script.new()
	return null

func _ready() -> void:
	var base_font: String = "res://art/fonts/ui.otf"
	font = load(base_font) if ResourceLoader.exists(base_font) else ThemeDB.fallback_font
	companions_archive = Catalog.read_json("res://story/chronicles.json",{})
	var start_pref: Variant = Catalog.read_json("user://options.json",{})
	if start_pref is Dictionary:
		for option in defaults:
			if start_pref.get(option) is bool: defaults[option] = start_pref[option]
	scenery = make("res://art/fields.gd")
	characters = make("res://art/actors.gd")
	if characters!=null and characters.has_method("warm"): characters.warm(["hero","mother","1","bandit"])
	systems = make("res://systems/progression.gd")
	routing = load("res://world/routes.gd") if ResourceLoader.exists("res://world/routes.gd") else null
	explorer = make("res://world/explore.gd")
	battle = make("res://combat/battle.gd")
	combat_fx = make("res://combat/vfx.gd")
	fx_audio = make("res://audio/director.gd")
	if ResourceLoader.exists("res://systems/arcade_training.gd"):
		practice_asset = load("res://systems/arcade_training.gd")
	if ResourceLoader.exists("res://ui/form_manual.gd"):
		form_manual = load("res://ui/form_manual.gd")
	if fx_audio is Node: add_child(fx_audio)
	loaded_ok = db.loaded and battle != null
	_refresh_slots()
	set_mode("title")

func _refresh_slots() -> void:
	campaigns = [Profile.load_slot(1), Profile.load_slot(2),Profile.load_slot(3)]

func toast(x: String, secs := 2.8) -> void:
	roll_tip = x
	tip_time = secs

func sfx(id: String, meta := {}) -> void:
	if fx_audio != null and fx_audio.has_method("cue"):
		fx_audio.cue(id,meta)

func set_music(theme: String) -> void:
	if fx_audio == null: return
	if fx_audio.has_method("context"):
		fx_audio.context(int(stage.get("chapter",ch)),selected)
	if fx_audio.has_method("settings"):
		fx_audio.settings(settings_data().get("music",true),settings_data().get("sound",true))
	if music_context != theme and fx_audio.has_method("theme"):
		music_context = theme
		fx_audio.theme(theme)

func save(force := false) -> void:
	if practice_active or state.is_empty(): return
	if Profile.write_slot(slot,state) != OK:
		toast("存档尚未写入，请检查剩余空间",5.0)
	elif force and slot != 0 and Profile.write_slot(0,state)!=OK:
		toast("本行旅已保存，最近自动存档未更新",5.0)

func set_mode(m: String) -> void:
	if m == mode and m == "fight": return
	if mode=="fight" and m=="pause" and battle!=null: battle.cancel_input()
	mode = m
	if m!="story":
		talking = false
		time_hold = 0.0
	action_areas.clear()
	focus_id = 0
	if m == "slots": _refresh_slots()
	if m in ["atelier","formation","town"]:
		chapter_scroll=0
		if systems != null and systems.has_method("reset_menu"): systems.reset_menu()
	input.reset()
	if edit_name != null:
		edit_name.queue_free()
		edit_name = null
	if mode == "name":
		edit_name = LineEdit.new()
		edit_name.position = Vector2(162,138)
		edit_name.size = Vector2(316,37)
		edit_name.max_length = 10
		edit_name.text = "陈野"
		edit_name.add_theme_font_override("font",font)
		edit_name.add_theme_font_size_override("font_size",18)
		edit_name.text_submitted.connect(func(_v): start_campaign(1))
		add_child(edit_name)
	if mode == "title": set_music("title")
	if mode == "results": set_music("camp")
	if mode == "explore" and explorer!=null: set_music("campnight" if explorer.is_camp else str(explorer.theme))
	if mode in ["camp","map","atelier","records"]: set_music("camp")
	if mode == "fight":
		guide.refresh(battle,run_props)
		var track := str(stage.get("theme","village"))
		if selected == "c6m4":
			track = "final"
			for foe in battle.enemies:
				if foe.get("id","")=="final" and int(foe.get("phase",1))>=2: track = "final2"
		set_music(track)
	queue_redraw()

func start_campaign(diff: int) -> void:
	var name := "陈野" if edit_name == null else edit_name.text
	state = Profile.fresh(name,diff)
	state.settings.merge(defaults,true)
	Engine.max_fps = 30 if state.settings.get("low_power",false) else 0
	logbook.clear()
	ch = 0
	save(true)
	load_level("p1")

func resume_slot(i: int) -> void:
	slot = i
	state = Profile.load_slot(i)
	if state.is_empty():
		set_mode("name")
		return
	ch = db.unlocked_chapter(state)
	var replay := ActReplay.read(state)
	if not replay.is_empty(): ch = mini(int(replay.chapter),ch)
	Engine.max_fps = 30 if state.get("settings",{}).get("low_power",false) else 0
	var grain: int = Profile.time_bonus(state)
	logbook.clear()
	if grain > 0:
		save(true)
		toast("农田带回 %d 粮草" % grain)
	if str(state.active) != "" and db.levels.has(state.active):
		selected = state.active
		stage = db.levels[selected].duplicate(true)
		set_mode("resume")
	else:
		var handoff := CampaignFlow.pending(db,state)
		if handoff.get("kind","") in ["next","branch"]:
			arcade_result = CampaignFlow.summary(state)
			selected = str(handoff.from)
			stage = db.levels.get(selected,{}).duplicate(true)
			_enter_flow(handoff)
		else: open_map()

func _enter_flow(handoff: Dictionary) -> void:
	if handoff.get("kind","")=="branch":
		if handoff.get("from") in [Liu.RIDGE,Liu.FORD] and handoff.get("routes",[]).has(Liu.CELLAR):
			set_mode("liu_fork")
			return
		var opts: Array = handoff.get("routes",[])
		ch = int(db.levels.get(str(opts[0]),{}).get("chapter",ch)) if not opts.is_empty() else ch
		set_mode("map")
		toast("前方不止一路，请选下一个据点",2.4)
		return
	flow_time = ActTransition.DURATION if ActTransition.linked(handoff) else FlowInterlude.DURATION
	flow_frozen = false
	set_mode("flow_interlude")

func _flow_next() -> void:
	if mode!="flow_interlude": return
	var next := CampaignFlow.pending(db,state)
	if next.get("kind","")=="next": load_level(str(next.next))
	else: open_map()

func open_map() -> void:
	if state.is_empty(): return
	if CampaignFlow.clear(state): save(true)
	challenge_run = false
	explore_from = "map"
	ch = clampi(ch,0,db.unlocked_chapter(state))
	set_mode("map")

func load_level(id: String) -> void:
	challenge_run = false
	if not loaded_ok or not db.requirement(id,state).ok:
		toast("该据点还未开放")
		return
	var handoff := CampaignFlow.pending(db,state)
	var from_: String = str(state.get(Liu.SOURCE,""))
	var expected: bool = id in Liu.choices(state,from_)
	var side_replay: bool = id in ["p1","p2"] and id in state.cleared and from_!="" and "p3" not in state.cleared
	if state.get("active","")!=id and not expected and not side_replay and not (id=="p1" and state.get(Liu.REPLAY,false)==true):
		Liu.reset(state)
	if id=="p1" and state.get("active","")!=id and not side_replay:
		var replaying: bool = state.get(Liu.REPLAY,false)==true
		Liu.reset(state)
		if replaying: state[Liu.REPLAY]=true
	if id=="p3" and from_!=Liu.CELLAR and state.get("active","")!=id:
		state.erase(Liu.VISIT)
	Liu.enter(id,state)
	ActReplay.enter(state,id)
	ActTransition.select(state,id,handoff)
	CampaignFlow.clear(state)
	selected = id
	stage = db.levels[id].duplicate(true)
	ch = int(stage.get("chapter",ch))
	repeat = id in state.cleared
	if routing != null:
		stage = routing.prepare(stage,state.flags.keys(),state.cleared)
	_prepare_liu_scene()
	checkpoint_x = 75.0
	run_checkpoint.clear()
	rematch_count = 0
	result_caption = ""
	arcade_result.clear()
	arcade_time = 0.0
	state.active = id
	state.battle_checkpoint = {}
	pending_choice.clear()
	save(true)
	set_music(str(stage.get("theme","village")))
	if repeat and not _story_replay(): enter_fight()
	else: play_script(db.script_for(stage,"opening",state.flags),"opening")

func _liu_full_replay() -> bool:
	return selected in Liu.CHAPTER and state.get(Liu.REPLAY,false)==true

func _story_replay() -> bool:
	return _liu_full_replay() or ActReplay.owns(state,selected)

func _start_act_replay() -> void:
	var replay := ActReplay.resume_id(state,ch)
	if replay.is_empty():
		if not ActReplay.begin(state,ch,Catalog.main_ids(ch)): return
		replay=ActReplay.resume_id(state,ch)
	load_level(replay)

func _prepare_liu_scene() -> void:
	if selected not in Liu.CHAPTER: return
	preload("res://story/liu_echo.gd").prepare(stage,state)
	if selected!="p3": return
	var skip := [str(state.get(Liu.ROUTE,""))]
	if state.get(Liu.VISIT,false)==true: skip.append(Liu.CELLAR)
	for i in range(stage.get("waves",[]).size()):
		stage.waves[i] = stage.waves[i].filter(func(foe): return not foe.has("route_without") or foe.route_without not in skip)

func _liu_replay() -> void:
	Liu.reset(state)
	state[Liu.REPLAY] = true
	load_level("p1")

func _liu_fork_ui() -> void:
	backcloth("forest",.64)
	head("柳溪野火  /  途中岔道","石门后有座粮窖")
	panel(Rect2(54,93,532,221),Color("#30291d"))
	var reason := "绞盘已拉开，石门露了出来。" if state.get(Liu.ROUTE)==Liu.RIDGE else "乡亲已平安过滩，指给你一扇石门。"
	lines(78,132,reason,480,14,21,2,PAL.gold)
	but(Rect2(74,154,492,55),"进粮窖 · 守住粮囤",func(): load_level(Liu.CELLAR),true,true,"多打一段，给逃出村的人留粮")
	but(Rect2(74,228,492,55),"直奔寨前旧哨",func(): load_level("p3"),true,false,"不绕路，先去救崔木匠")
	but(Rect2(476,13,130,51),"回行军图",open_map)

func play_script(lines: Array, phase: String) -> void:
	timeline = lines.duplicate(true)
	script_phase = phase
	scene_index = 0
	camera_x = 0.0
	if timeline.is_empty(): end_script()
	else:
		set_mode("story")
		if phase!="explore": set_music(str(stage.get("theme","village")) if phase != "ending" else str(state.get("ending","camp")))
		_write_log()

func spoken_line(raw: String) -> String:
	var hero := str(state.get("name","陈野"))
	return raw.replace("{hero}",hero).replace("{name}",hero)

func speaker(who: String) -> String:
	return str(state.get("name","陈野")) if who=="陈野" else who

func _write_log() -> void:
	if scene_index < timeline.size():
		var who: String = str(timeline[scene_index].get("who","旁白"))
		if who in Catalog.COMPANIONS and (scene_index==0 or str(timeline[scene_index-1].get("who",""))!=who):
			sfx("voice",{"id":who})
		var record: Dictionary = timeline[scene_index].duplicate(true)
		record.who = speaker(who)
		record.line = spoken_line(str(record.get("line","")))
		logbook.append(record)
		if logbook.size() > 300: logbook.pop_front()

func next_line() -> void:
	scene_index += 1
	sfx("page")
	if scene_index >= timeline.size(): end_script()
	else: _write_log()

func skip_story() -> void:
	if mode!="story": return
	talking = false
	time_hold = 0.0
	for i in range(scene_index+1,timeline.size()):
		var record: Dictionary = timeline[i].duplicate(true)
		record.who = speaker(str(record.get("who","旁白")))
		record.line = spoken_line(str(record.get("line","")))
		logbook.append(record)
		if logbook.size()>300: logbook.pop_front()
	scene_index = timeline.size()
	end_script()

func end_script() -> void:
	match script_phase:
		"opening": enter_fight()
		"closing":
			choice_data = [] if _story_replay() and repeat else stage.get("choice",[])
			if choice_data.is_empty(): finish_level()
			else: set_mode("choice")
		"choice": finish_level()
		"ending": set_mode("ending")
		"memoir": set_mode("records")
		"explore": set_mode("explore")
		"companion": set_mode("companions")

func enter_fight(retry := false, restore := {}) -> void:
	air_coach.reset()
	if retry: counter_hint.reset_feedback()
	else: counter_hint.reset_run()
	arcade_hot = 0.0
	arcade_go = 0.0
	arcade_chain = 0
	if not retry: arcade_time = float(restore.get("arcade_time",0))
	if not retry and restore.is_empty(): FieldGuide.prepare(stage)
	var b_profile: Dictionary = {"level":1,"difficulty":state.difficulty,"weapons":state.weapons,"companion":state.companion,"reserve":state.reserve,"auto_attack":state.settings.auto_attack}
	if systems != null and systems.has_method("battle_profile"):
		b_profile.merge(systems.battle_profile(state),true)
	if not practice_active and not challenge_run:
		var weapons := {}
		for school in ["blade","spear","heavy","bow"]:
			weapons[school]=Arsenal.selected_weapon(state,school)
		b_profile.arsenal_loadout={"weapons":weapons,"armor":Arsenal.selected_armor(state)}
	if characters!=null and characters.has_method("warm") and not retry:
		var roster: Array = ["hero",str(b_profile.companion),str(b_profile.reserve)]
		for group in stage.get("waves",[]):
			for foe in group:
				if str(foe.id) not in roster: roster.append(str(foe.id))
		characters.warm(roster)
		FoeMotion.warm(characters)
	if practice_active and practice_asset!=null:
		if form_training.is_empty(): practice_asset.tune(b_profile)
		else: form_manual.tune(b_profile,form_training)
	if bool(stage.get("solo",false)):
		b_profile.companion = ""
		b_profile.reserve = ""
	if not retry:
		run_props = stage.get("props",[]).duplicate(true)
		loot_staged.clear()
		# Persist only the labels of real finds. Re-read the canonical note and
		# award it once at settlement, never once per retry or resume.
		var bag: Variant = restore.get("finds",[])
		if bag is Array:
			for prop in run_props:
				if prop.get("kind","")=="chest" and prop.get("label","") in bag:
					prop.opened = true
					loot_staged.append([str(prop.label),str(prop.get("note",""))])
	if not restore.is_empty() and battle.has_method("resume"):
		battle.resume(restore,b_profile)
	elif retry and battle.has_method("retry"):
		battle.retry()
	else:
		battle.setup(stage,b_profile)
	if not retry and not challenge_run and not practice_active:
		ActTransition.apply_entry(state,selected,battle.player)
	if combat_fx != null and combat_fx.has_method("warm"):
		combat_fx.warm(not str(battle.bond_name).is_empty())
	if not challenge_run and not practice_active:
		arsenal_field.begin(selected,stage,state)
		arsenal_field.resume(battle,state.get("battle_checkpoint",{}))
		Parley.resume(battle,state.get("battle_checkpoint",{}))
	guide.begin(selected,state,repeat or challenge_run,run_props,battle)
	if battle.has_method("checkpoint") and not retry and not challenge_run:
		_store_wave(battle.checkpoint())
	frame_events.clear()
	camera_x = clampf(float(battle.player.get("x",75.0))-205.0,0.0,maxf(0.0,float(stage.get("width",900))-640.0))
	set_mode("fight")
	tip_time = 0.0
	var route_note := str(stage.get("route_label",""))
	if route_note.is_empty() and restore.is_empty(): route_note = str(stage.get("style_card",""))
	if not route_note.is_empty(): toast(route_note,4.0)
	elif not guide.active and not repeat and not retry and restore.is_empty() and state.settings.get("guide",true):
		toast(str(stage.get("tutorial","")),4.0)

func _store_wave(cp: Dictionary) -> void:
	if challenge_run: return
	# The opening checkpoint keeps the relay until the first actual advance.
	# Later checkpoints and retries keep the game's usual recovery rules.
	if int(cp.get("wave",0))>0: state.erase(ActTransition.ENTRY)
	var bag: Array = []
	for item in loot_staged:
		if item[0] not in bag: bag.append(item[0])
	cp.finds = bag
	cp.arcade_time = arcade_time
	if not challenge_run and not practice_active:
		arsenal_field.snapshot(battle,cp)
		Parley.snapshot(battle,cp)
	state.battle_checkpoint = cp
	save(true)

func _open_arsenal() -> void:
	arsenal_page=0
	arsenal_index=0
	set_mode("arsenal")

func _choose_arsenal_page(page: int) -> void:
	arsenal_page=clampi(page,0,4)
	arsenal_index=0
	queue_redraw()

func _equip_arsenal(id: String) -> void:
	if Arsenal.equip(state,id):
		save(true)
		sfx("loot")

func _open_satchel(camp_stock: bool) -> void:
	satchel_shop=camp_stock
	set_mode("satchel")

func _draw_satchel() -> void:
	backcloth("camp",.55)
	head("行囊 / 战场道具","选定一件，交战时可快速使用","铜钱 %d" % int(state.coin) if satchel_shop else "")
	panel(Rect2(27,86,586,246))
	for i in range(Satchel.ORDER.size()):
		var id: String=Satchel.ORDER[i]
		var item: Dictionary=Arsenal.ITEMS[id]
		var y:=95+38*i
		var count:=Satchel.amount(state,id)
		ArsenalPanel.icon(self,Rect2(38,y+3,29,28),id)
		label(75,y+21,str(item.name)+" ×"+str(count),13,PAL.paper,143)
		label(214,y+21,str(item.tip),11,PAL.muted,202)
		var current:=id==Satchel.selected(state)
		but(Rect2(416,y,79,32),"已选用" if current else "设快用",
			func(): _choose_arsenal_item(id),count>0 and not current,current)
		if satchel_shop:
			var cost:=int(Satchel.STOCK[id])
			but(Rect2(503,y,93,32),"买入 %d" % cost,func(): _buy_arsenal_item(id),
				count<Satchel.CAP and int(state.coin)>=cost)
	label(42,312,"每种最多 %d 件，实际生效才消耗。" % Satchel.CAP,11,PAL.muted)
	but(Rect2(495,290,99,32),"返回",func(): set_mode("arsenal" if satchel_shop else "pause"))

func _draw_parley() -> void:
	backcloth("camp",.56)
	head("收降 / 路上有人接应","收编得密报，或只收下一份道具")
	panel(Rect2(27,85,586,245))
	var i:=0
	for id_value in Parley.CREWS:
		var id:=str(id_value)
		var crew: Dictionary=Parley.CREWS[id]
		var y:=95+63*i
		var status:=Parley.status(state,id)
		var ready:=status=="offered"
		label(44,y+17,crew.name,15,PAL.gold,125)
		var clue: String = str(crew.tip) if status in ["offered","recruited"] else str(crew.condition)
		if status=="supplied": clue="已收取道具"
		label(169,y+16,clue,12,PAL.paper,422)
		label(44,y+39,str(crew.lore),11,PAL.muted,322)
		var supply := str(Arsenal.ITEMS.get(crew.item,{}).get("name","道具"))
		but(Rect2(378,y+21,99,33),"已收编" if status=="recruited" else "收编得密报",
			func(): _choose_parley(id,true),ready)
		but(Rect2(484,y+21,111,33),"收取"+supply,func(): _choose_parley(id,false),ready)
		i+=1
	but(Rect2(482,289,112,32),"回军械谱",func(): set_mode("arsenal"))

func _choose_parley(id: String, recruit: bool) -> void:
	if Parley.choose(state,id,recruit):
		save(true)
		toast("已收编 · 可凭密报开启藏匣" if recruit else "道具已放进行囊",1.8)
	else: toast("行囊已满或已作决定",1.45)

func _choose_arsenal_item(id: String) -> void:
	if Satchel.choose(state,id): save(true)

func _buy_arsenal_item(id: String) -> void:
	if Satchel.buy(state,id):
		save(true)
		sfx("loot")

func _arsenal_claim(reward: Dictionary, persist := true) -> String:
	if reward.is_empty() or practice_active or challenge_run: return ""
	var key:=str(reward.get("key",""))
	if Satchel.claimed(state,key): return ""
	if reward.has("hint") and not reward.has("gear") and not reward.has("item"):
		toast(str(reward.hint),2.0)
		return ""
	var id:=str(reward.get("gear",""))
	var name_:=""
	if Arsenal.GEAR.has(id):
		if Arsenal.grant(state,id): name_=str(Arsenal.GEAR[id].name)
		elif Arsenal.owns(state,id): Satchel.mark(state,key)
	else:
		id=str(reward.get("item",""))
		if Arsenal.ITEMS.has(id) and Satchel.add(state,id,int(reward.get("quantity",1))):
			name_=str(Arsenal.ITEMS[id].name)
		elif Arsenal.ITEMS.has(id):
			toast("行囊已满，先用一件",1.6)
	if not name_.is_empty():
		Satchel.mark(state,key)
		if persist:
			save(true)
			toast("取得 · "+name_,2.1)
			sfx("loot")
	return name_

func _quick_arsenal() -> Dictionary:
	if challenge_run or practice_active: return {}
	var id:=Satchel.selected(state)
	if not Arsenal.ITEMS.has(id): return {}
	return {"name":str(Arsenal.ITEMS[id].name),"count":Satchel.amount(state,id),
		"cool":float(battle.player.get("arsenal_cd",0))}

func _use_arsenal() -> void:
	if challenge_run or practice_active: return
	var id:=Satchel.selected(state)
	if id.is_empty() or not battle.has_method("use_arsenal_item"): return
	if not battle.use_arsenal_item(id):
		var reason: String = str(battle.arsenal_item_block(id)) if battle.has_method("arsenal_item_block") else ""
		if not str(reason).is_empty(): toast(str(reason),.9)
		return
	if Satchel.spend(state,id):
		save(true)
		toast("使用 · "+str(Arsenal.ITEMS[id].name),1.25)

func _fight(delta: float) -> void:
	var controls := input.sample()
	if controls.get("pause",false):
		set_mode("pause")
		return
	if controls.get("interact",false):
		var got_story_prop:=false
		for prop in run_props:
			if prop.get("kind","") != "chest" or prop.get("opened",false): continue
			if Vector2(prop.x,prop.y).distance_to(Vector2(battle.player.x,battle.player.y)) < 49.0:
				prop.opened = true
				loot_staged.append([str(prop.get("label","行囊")),str(prop.get("note",""))])
				var name_: String = str(prop.get("label","行囊"))
				if not guide.picked(name_): toast("拾取  ·  "+name_,1.8)
				sfx("loot")
				_store_wave(battle.checkpoint())
				got_story_prop=true
				break
		if got_story_prop: controls.interact = false
		if not got_story_prop and not practice_active and not challenge_run and battle.craft.near(battle).is_empty():
			_arsenal_claim(arsenal_field.interact(battle,state))
	arcade_time += delta
	arcade_go = maxf(0,arcade_go-delta)
	arcade_hot = maxf(0,arcade_hot-delta)
	if arcade_hot<=0: arcade_chain = 0
	var ford_previous := float(battle.clock)
	battle.step(delta,controls)
	if practice_active and form_training!="": air_coach.observe(battle)
	if selected==Liu.FORD: Ford.cue(self,battle,ford_previous)
	if controls.get("item",false) and not battle.won and not battle.lost: _use_arsenal()
	guide.step(battle,run_props,controls,delta)
	if fx_audio != null and fx_audio.has_method("travel"):
		fx_audio.travel(battle.player,str(stage.get("theme","village")),str(battle.champion),delta)
	# A checkpoint contains the scene script. Copy it only at a wave boundary,
	# not on every frame of a long chapter.
	var wave_changed := false
	for event in battle.events:
		var kind: String = str(event.get("type",""))
		counter_hint.observe(event,battle.clock,selected,bool(state.settings.get("guide",true)))
		if not challenge_run and not practice_active: arsenal_field.observe(event,battle)
		if kind=="hit" and event.get("source","")=="hero" and float(event.get("amount",0))>0:
			arcade_chain += 1
			arcade_hot = 1.45
		if kind=="player_hit" or (kind=="hurt" and event.get("target","")=="hero"):
			arcade_chain = 0
			arcade_hot = 0
		if kind=="clear": arcade_go = 1.85
		if event.get("type","") in ["wave","clear"]: wave_changed = true
		sfx(str(event.get("type","hit")),event)
		if selected == "c6m4" and str(event.get("type","")) == "phase":
			set_music("final2")
		var ev: Dictionary = event.duplicate()
		ev.age = 0.0
		frame_events.append(ev)
	counter_hint.maintain(battle.enemies,float(battle.clock))
	camera_x = CombatCamera.advance(camera_x,float(battle.player.x),float(stage.width),delta)
	if wave_changed and not challenge_run and not battle.lost and not battle.won and battle.has_method("checkpoint"):
		var cp: Dictionary = battle.checkpoint()
		var x: float = float(cp.get("stage",{}).get("start",75))
		var previous: Dictionary = state.get("battle_checkpoint",{}).get("stage",{})
		var next: Dictionary = cp.get("stage",{})
		var chose_path: bool = next.get("bamboo_route","")!=previous.get("bamboo_route","")
		var advanced: bool = next.get("waves",[]).size()<previous.get("waves",[]).size()
		if (x > checkpoint_x+125 or chose_path or advanced) and not next.get("waves",[]).is_empty():
			checkpoint_x = x
			# Saving every wave should not cover the fight with a succession of popups.
			_store_wave(cp)
	if battle.lost:
		if not challenge_run and not repeat and can_fall():
			show_ending("fall")
		else:
			set_mode("defeat")
			sfx("defeat")
	elif battle.won:
		if challenge_run:
			finish_challenge()
			return
		stage_y = battle.player.y
		stage_x = battle.player.x
		if repeat and not _story_replay(): finish_level()
		else:
			_apply_field_echo()
			play_script(db.script_for(stage,"closing",state.flags),"closing")

func _apply_field_echo() -> void:
	# The fork and the finds belong to THIS run. Prefix only its closing script,
	# never the source catalogue or another campaign's story.
	var echoes: Dictionary = stage.get("field_echo",{})
	if echoes.is_empty(): return
	var key := ""
	if selected=="c1m2": key = str(battle.field.route)
	elif selected in ["p1","p2",Liu.RIDGE,Liu.FORD,Liu.CELLAR] and not loot_staged.is_empty(): key = "find"
	if echoes.has(key) and echoes[key] is Array:
		var excerpt: Array = echoes[key].duplicate(true)
		excerpt.append_array(stage.get("closing",[]))
		stage.closing = excerpt

func accept_choice(i: int) -> void:
	if i < 0 or i >= choice_data.size(): return
	var choice: Dictionary = choice_data[i]
	var flag: String = str(choice.get("flag",""))
	if flag == "rule_retire" and not _retire_ready(): return
	if flag == "rescue_ransom" and int(state.food) < 20:
		toast("粮草不足 20；请选择另一路")
		return
	pending_choice = choice.duplicate(true)
	play_script(choice.get("lines",[]),"choice")

func apply_choice() -> void:
	if pending_choice.is_empty(): return
	var choice := pending_choice
	pending_choice = {}
	var flag := str(choice.get("flag",""))
	for stat in choice.get("effects",{}):
		if state.has(stat):
			state[stat] = maxi(0,int(state[stat])+int(choice.effects[stat]))
	state.people = clampi(int(state.people),0,100)
	if not flag.is_empty(): state.flags[flag] = true
	if flag == "save_clinic": state.flags.mother_stable = true
	if flag == "save_clinic": state.flags.erase("mother_frail")
	if flag == "seize_pass": state.flags.mother_frail = true
	if flag == "amnesty_man": add_friend("7")
	if systems != null and systems.has_method("after_choice"): systems.after_choice(state,flag)

func add_friend(id: String) -> void:
	if state.friends.has(id): return
	state.friends[id] = {"affinity":18,"talent":0,"gear":0}
	if str(state.companion) == "": state.companion = id
	elif str(state.reserve) == "": state.reserve = id

func finish_level() -> void:
	if str(state.get("active",""))!=selected: return
	apply_choice()
	state.battle_checkpoint = {}
	var new_clear: bool = not repeat and selected not in state.cleared
	Liu.record(state,selected,battle,(new_clear or _liu_full_replay()) and not practice_active and not challenge_run)
	arcade_result = ArcadeRun.score(battle.stats,arcade_time,float(battle.player.get("hp",0))/maxf(1.0,float(battle.player.get("max_hp",1))),float(battle.total_waves)*12.0)
	arcade_result.best = ArcadeRun.record(state,selected,arcade_result)
	if new_clear: ActTransition.record(state,selected,arcade_result)
	var coin := (15+int(stage.chapter)*4) if new_clear else 5+int(stage.chapter)*2
	var food_gain := 4 if new_clear else 1
	var iron_gain := loot_staged.size() + (2 if new_clear else 1)
	var xp_gain := 25 + int(stage.chapter)*9 if new_clear else 10
	# The long first act need not leave a new player several levels ahead.
	if selected in Liu.INTERNAL:
		coin = (12 if selected==Liu.CELLAR else 8) if new_clear else 3
		food_gain = (6 if selected==Liu.CELLAR else 2) if new_clear else 1
		iron_gain = loot_staged.size()+1
		xp_gain = (10 if selected==Liu.CELLAR else 12) if new_clear else 5
	state.coin += coin
	state.food += food_gain
	state.iron_ore += iron_gain
	state.xp += xp_gain
	if new_clear:
		state.cleared.append(selected)
		if selected not in Liu.INTERNAL:
			state.fame += 2
			if stage.get("side",false):
				state.fame += 1
				state.people = mini(100,int(state.people)+4)
		elif selected==Liu.CELLAR:
			state.people = mini(100,int(state.people)+2)
		for id in stage.get("recruits",[]): add_friend(str(id))
		if selected == "c4s3":
			state.flags.mother_stable = true
			state.flags.erase("mother_frail")
		if selected == "c5s4":
			state.flags.luming_quest = true
			if state.friends.has("12"): state.friends["12"].affinity = maxi(20,int(state.friends["12"].affinity))
		if selected == "c1m1":
			state.unlocked_weapons.append("spear")
		if selected == "c1m3":
			state.unlocked_weapons.append("bow")
		if selected == "c1m4":
			state.unlocked_weapons.append("heavy")
	for item in loot_staged:
		if item[0] not in state.notes: state.notes.append(item[0])
	if state.friends.has(state.companion):
		var ally: Dictionary = state.friends[state.companion]
		ally.affinity = mini(100,int(ally.affinity)+1)
	if systems != null and systems.has_method("after_clear"): systems.after_clear(state,stage,new_clear)
	var gain: Dictionary = state.get("last_rewards",{})
	state.active = ""
	result_caption = "铜钱 +%d   粮草 +%d   铁料 +%d" % [coin+int(gain.get("coin",0)),food_gain+int(gain.get("food",0)),iron_gain+int(gain.get("iron_ore",0))]
	var crew_offer:=Parley.record(state,selected,battle,new_clear)
	var news:=[]
	if not crew_offer.is_empty(): news.append("可收降 · "+str(Parley.CREWS[crew_offer].name))
	var boss_gear := ArsenalRoutes.boss_drop(selected)
	if not boss_gear.is_empty():
		var gained := _arsenal_claim({"key":"victory_"+selected,"gear":boss_gear},false)
		if not gained.is_empty():
			news.append("获军械 · "+gained)
			result_caption += "  ·  "+gained
	if not news.is_empty(): state.arsenal_news={"stage":selected,"lines":news}
	else: state.erase("arsenal_news")
	ActReplay.settle(state,selected)
	var handoff := CampaignFlow.arm(db,state,selected,new_clear,arcade_result)
	if selected=="p3" and state.get(Liu.SOURCE,"")=="p3": Liu.reset(state)
	ActTransition.carry(state,handoff,battle.player)
	if selected == "c6m4" and new_clear:
		# show_ending saves clear, branch effects and ending together.
		show_ending(ending_verdict())
		return
	save(true)
	if handoff.get("kind","") in ["next","branch"]:
		if not ActTransition.linked(handoff): sfx("stage_link")
		_enter_flow(handoff)
	else:
		if not _manual_section(): sfx("victory")
		set_mode("results")

func ending_verdict() -> String:
	if state.flags.get("rule_retire",false) and _retire_ready(): return "retire"
	if state.flags.get("rule_ren",false) and int(state.virtue) >= maxi(14,int(state.iron)+5): return "ren"
	return "ba"

func can_fall() -> bool:
	return selected == "c6m4" and state.people < 26 and state.get("deserted",[]).size() >= 3

func _retire_ready() -> bool:
	return state.flags.get("luming_quest",false) and state.people >= 65 and state.friends.has("12") and state.friends["12"].affinity >= 40

func show_ending(e: String) -> void:
	if e == "fall":
		state.active = ""
		state.battle_checkpoint = {}
	state.ending = e
	save(true)
	var d: Dictionary = db.endings.get(e,{})
	stage = {"chapter":6,"title":str(d.get("title","终卷")),"theme":"home" if e=="retire" else "capital","width":1120}
	selected = "ending_"+e
	var L: Array = d.get("lines",[]).duplicate(true)
	for key in d.get("echo",{}):
		if state.flags.get(key,false): L.append_array(d.echo[key])
	play_script(L,"ending")

func open_log() -> void:
	pause_for_log = mode
	codex_index = maxi(0,logbook.size()-4)
	set_mode("log")

func resume_current() -> void:
	var cp: Dictionary = state.get("battle_checkpoint",{})
	if cp.is_empty() or str(cp.get("stage",{}).get("id","")) != str(state.active) or not loaded_ok:
		load_level(str(state.active))
		return
	selected = str(state.active)
	stage = db.levels[selected].duplicate(true)
	ch = int(stage.get("chapter",ch))
	repeat = selected in state.cleared
	if routing != null: stage = routing.prepare(stage,state.flags.keys(),state.cleared)
	_prepare_liu_scene()
	rematch_count = 0
	checkpoint_x = float(cp.get("stage",{}).get("start",75.0))
	if stage.has("field") and not cp.stage.has("field"):
		var older_geometry := float(cp.stage.get("width",0))!=float(stage.get("width",0))
		# A same-width room may have gained a new machine or lane in
		# this edition. New snapshots already carry their own field;
		# an explicit empty legacy field must win for older snapshots.
		var explicit_no_old_field: bool = stage.has("legacy_field") and stage.legacy_field.is_empty()
		var graft: Dictionary = stage.get("legacy_field",stage.field) if older_geometry or explicit_no_old_field else stage.field
		cp.stage.field = graft.duplicate(true)
	# A live checkpoint owns its geometry. On a version upgrade let that room
	# finish in its original coordinates; newly entered stages use the longer map.
	for key in ["width","exit","props","field","theme","weather","objective","guard_x","guard_hp","guard_name","escort_name"]:
		if cp.stage.has(key):
			var keep: Variant = cp.stage[key]
			stage[key] = keep.duplicate(true) if keep is Dictionary or keep is Array else keep
	enter_fight(false,cp)

func abandon_level() -> void:
	CampaignFlow.clear(state)
	if practice_active:
		_exit_practice()
		return
	if challenge_run:
		challenge_run = false
		set_mode("challenges")
		return
	state.active = ""
	state.battle_checkpoint = {}
	state.erase(ActTransition.ENTRY)
	if selected=="p1" and state.get(Liu.SOURCE,"")=="": Liu.reset(state)
	pending_choice.clear()
	save(true)
	open_map()

func retry_current() -> void:
	rematch_count += 1
	if challenge_run:
		enter_fight(true)
		return
	state.erase(ActTransition.ENTRY)
	state.coin = maxi(0,int(state.coin)-mini(5,2+int(stage.chapter)))
	save(true)
	enter_fight(true)

func joystick_area() -> Rect2:
	return Rect2(444 if bool(state.get("settings",{}).get("left_hand",false)) else 0,202,196,158)

func fixed_stick() -> Vector2:
	return Vector2(562 if bool(state.get("settings",{}).get("left_hand",false)) else 77,283)

func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.pressed: input.last_device = "touch"
	if ev is InputEventKey and ev.pressed: input.last_device = "keyboard"
	if ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
		input.key_event(ev)
		if ev is InputEventKey and ev.pressed and not ev.echo and edit_name == null:
			match ev.physical_keycode:
				KEY_R:
					if mode == "story": open_log()
				KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN:
					if mode != "fight" and not action_areas.is_empty():
						var advance := 1 if ev.physical_keycode in [KEY_DOWN,KEY_RIGHT] else -1
						focus_id = posmod(focus_id+advance,action_areas.size())
		if mode != "fight" and ev is InputEventJoypadButton and ev.pressed:
			match ev.button_index:
				JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP:
					if not action_areas.is_empty(): focus_id = posmod(focus_id-1,action_areas.size())
				JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN:
					if not action_areas.is_empty(): focus_id = posmod(focus_id+1,action_areas.size())
				JOY_BUTTON_A:
					if mode == "story": next_line()
					elif mode!="flow_interlude" and focus_id < action_areas.size(): run_area(action_areas[focus_id])
		return
	if ev is InputEventScreenDrag and mode in ["fight","explore"]:
		input.screen_event(ev.index,ev.position,2,joystick_area())
	elif ev is InputEventScreenTouch:
		if mode in ["fight","explore"]:
			if input.screen_event(ev.index,ev.position,1 if ev.pressed else 0,joystick_area()): return
		if ev.pressed:
			if mode == "story": talking = true; time_hold = 0.0
			click(ev.position)
		else: talking = false
	elif ev is InputEventMouseMotion and mode in ["fight","explore"] and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		input.screen_event(-1,ev.position,2,joystick_area())
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if mode in ["fight","explore"]:
			if input.screen_event(-1,ev.position,1 if ev.pressed else 0,joystick_area()): return
		if ev.pressed:
			if mode == "story": talking = true; time_hold = 0.0
			click(ev.position)
		else: talking = false

func _notification(what: int) -> void:
	if mode=="flow_interlude":
		if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]: flow_frozen = true
		if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]: flow_frozen = false
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		input.reset()
		talking = false
		time_hold = 0.0
		if mode == "fight": set_mode("pause")
		if not state.is_empty(): save(true)

func run_area(area: Dictionary) -> void:
	var cb: Callable = area.callback
	if bool(area.ok) and cb.is_valid():
		sfx("select")
		cb.call()

func click(p: Vector2) -> void:
	for area in action_areas:
		if area.rect.has_point(p):
			run_area(area)
			return
	if mode == "story": next_line()

func _process(delta: float) -> void:
	t += delta
	tip_time = maxf(0.0,tip_time-delta)
	if mode == "fight":
		# Age prior frames first; this frame’s contact starts at phase zero,
		# even on a 30 Hz phone or a frame that took longer.
		for ev in frame_events: ev.age += delta
		frame_events = frame_events.filter(func(e): return float(e.age) < 0.85)
		_fight(minf(delta,0.06))
	elif mode == "explore":
		explore_update(minf(delta,0.06))
	elif mode == "flow_interlude":
		var inp := input.sample()
		if inp.get("pause",false): open_map()
		elif not flow_frozen:
			flow_time = maxf(0.0,flow_time-minf(delta,0.12))
			if flow_time<=0: _flow_next()
	else:
		var inp := input.sample()
		if inp.get("pause",false):
			match mode:
				"pause": set_mode("fight")
				"story": open_log()
				"log": set_mode(pause_for_log)
				"slots","name","form_manual": set_mode("title")
				"map": set_mode("camp") if not state.is_empty() else set_mode("title")
				"difficulty","liu_fork": open_map()
				"settings": set_mode(game_access_mode)
				"arsenal","camp","atelier","records","companions","formation","town","challenges": open_map()
				"satchel": set_mode("arsenal" if satchel_shop else "pause")
				"parley": set_mode("arsenal")
		if inp.get("confirm",false):
			if mode == "story": next_line()
			elif focus_id < action_areas.size(): run_area(action_areas[focus_id])
		if mode == "story" and talking:
			time_hold += delta
			if time_hold > 0.72:
				time_hold = 0.49
				next_line()
	queue_redraw()

func block(r: Rect2,c: Color) -> void:
	draw_rect(r,c)

func label(x: float,y: float, message: Variant, sz := 14, color := Color("#f3e8cc"), width := -1.0) -> void:
	draw_string(font,Vector2(x,y),str(message),HORIZONTAL_ALIGNMENT_LEFT,width,sz,color)

func centered(r: Rect2, message: Variant, sz := 14, color := Color("#f3e8cc")) -> void:
	var words := str(message)
	var w := font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	label(r.position.x+maxf(0.0,(r.size.x-w)*0.5),r.position.y+r.size.y*0.5+sz*0.35,words,sz,color,r.size.x)

func lines(x: float, y: float, words: String, max_w: float, sz := 16, step := 24, max_lines := 4, color := Color("#f3e8cc")) -> void:
	var cur := ""
	var line := 0
	for chr in words:
		if chr == "\n" or font.get_string_size(cur+chr,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x > max_w:
			label(x,y+line*step,cur,sz,color)
			line += 1
			if line >= max_lines: return
			cur = "" if chr == "\n" else chr
		else: cur += chr
	label(x,y+line*step,cur,sz,color)

func panel(r: Rect2, tint := Color("#27271f"), opacity := 0.98) -> void:
	block(r.grow(3),Color(0.04,0.05,0.04,0.58))
	block(r,Color(tint.r,tint.g,tint.b,opacity))
	draw_rect(r,Color("#75664c"),false)
	draw_rect(r.grow(-3),Color(0.43,0.36,0.26,0.5),false)
	for a in [r.position,r.position+Vector2(r.size.x-4,0),r.end-Vector2(4,4),Vector2(r.position.x,r.end.y-4)]:
		block(Rect2(a,Vector2(4,4)),Color("#c3a474"))

func but(r: Rect2, msg: String, callback: Callable, enabled := true, accent := false, detail := "") -> void:
	var hot := focus_id == action_areas.size() and input.last_device in ["keyboard","pad"]
	var hovered := r.has_point(get_local_mouse_position())
	draw_rect(r.grow(1),Color("#141511"))
	block(r,Color("#8e422e") if accent and enabled else (Color("#4c4938") if enabled else Color("#2f3029")))
	draw_rect(r, PAL.gold if hot or (hovered and enabled) else Color("#6e6650"),false)
	if detail == "": centered(r,msg,14,PAL.paper if enabled else PAL.muted)
	else:
		label(r.position.x+9,r.position.y+17,msg,13,PAL.paper if enabled else PAL.muted)
		label(r.position.x+9,r.position.y+31,detail,10,PAL.muted,r.size.x-12)
	action_areas.append({"rect":r,"callback":callback,"ok":enabled})

func meter(r: Rect2, n: float, total: float, c: Color) -> void:
	block(r,Color("#101612")); block(Rect2(r.position+Vector2(1,1),Vector2((r.size.x-2)*clampf(n/maxf(1.0,total),0.0,1.0),r.size.y-2)),c)
	draw_rect(r,Color("#7b735d"),false)

func backcloth(theme := "camp", opaque := 0.44) -> void:
	if scenery != null: scenery.render(self,90.0,theme,t,1040.0,"title" if mode == "title" else mode,[])
	else: fallback_scenery(theme,0.0)
	if opaque > 0: block(Rect2(Vector2.ZERO,SIZE),Color(0.055,0.061,0.046,opaque))

func fallback_scenery(_theme: String, cx: float) -> void:
	block(Rect2(0,0,640,204),Color("#58615a"))
	for i in range(8):
		var x := fposmod(float(i)*118.0-cx*0.15,780.0)-70.0
		draw_colored_polygon(PackedVector2Array([Vector2(x-115,211),Vector2(x,65+i%3*27),Vector2(x+81,177),Vector2(x+166,211)]),Color("#404e45"))
	block(Rect2(0,206,640,154),Color("#62513c"))
	for i in range(180):
		var x := fposmod(float(i)*431.0-cx,650.0)
		var y := fposmod(float(i)*17.0,148.0)+210.0
		block(Rect2(x,y,i%7+1,1),Color("#83705a") if i%2 == 0 else Color("#483d2d"))

func actor(at: Vector2,id: String,pose := "idle",elapsed := 0.0,face := 1,accent := {}) -> void:
	if characters != null:
		if not state.get("settings",{}).get("shake",true) and (accent.has("flash") or accent.has("inv")):
			var quiet: Dictionary = accent.duplicate()
			quiet.flash = 0.0
			quiet.inv = 0.0
			quiet.impact_source = ""
			characters.render(self,at,id,pose,elapsed,face,quiet)
		else: characters.render(self,at,id,pose,elapsed,face,accent)
		return
	draw_ellipse_placeholder(at,id)
func draw_ellipse_placeholder(at: Vector2, id: String) -> void:
	block(Rect2(at+Vector2(-10,-5),Vector2(20,5)),Color(0,0,0,0.4))
	block(Rect2(at+Vector2(-7,-28),Vector2(14,26)),PAL.green if id == "hero" else PAL.red)
	block(Rect2(at+Vector2(-6,-39),Vector2(12,12)),PAL.muted)

func _draw() -> void:
	if font == null: return
	action_areas.clear()
	match mode:
		"title": title_ui()
		"slots": slots_ui()
		"name": name_ui()
		"map": map_ui()
		"difficulty": difficulty_ui()
		"challenges": challenges_ui()
		"resume": modal("接着走",["上次停在「%s」。将恢复最近战斗检查点（若尚未遇敌，就从关卡开头继续）。" % stage.get("title","据点")],[["返回地图",abandon_level],["继续",resume_current]])
		"story": story_ui()
		"choice": choice_ui()
		"liu_fork": _liu_fork_ui()
		"fight": fight_ui()
		"arsenal":
			ArsenalPanel.render(self,state,arsenal_page,arsenal_index,open_map,_choose_arsenal_page,
				func(i:int): arsenal_index=i, _equip_arsenal)
			but(Rect2(482,10,126,31),"道具补给",func(): _open_satchel(true))
			var pending := Parley.pending_count(state)
			but(Rect2(350,10,122,31),"收降 %d" % pending if pending>0 else "收降",func(): set_mode("parley"),true,pending>0)
		"satchel": _draw_satchel()
		"parley": _draw_parley()
		"pause":
			fight_ui(false)
			modal("暂且歇脚",["战斗已暂停。"],[["返回据点",abandon_level],["设置",func(): game_access_mode="pause"; set_mode("settings")],["继续",func(): set_mode("fight")]],false)
			if not practice_active and not challenge_run:
				but(Rect2(474,58,118,31),"更换行囊道具",func(): _open_satchel(false))
		"defeat":
			fight_ui(false)
			modal("倒在路上",["%s。可从最近检查点再试，不扣经验。" % battle.reason],[["退回据点",abandon_level],["再试一次",retry_current]],false)
		"results": result_ui()
		"flow_interlude": _draw_flow()
		"arc_practice_result": practice_result_ui()
		"form_manual":
			if form_manual!=null: form_manual.render(self,launch_practice,func(): set_mode("title"))
		"ending": ending_ui()
		"camp": camp_ui()
		"explore": explore_ui()
		"atelier": atelier_ui()
		"formation": formation_ui()
		"town": town_ui()
		"records": records_ui()
		"companions": companions_ui()
		"log": log_ui()
		"settings": settings_ui()
	if tip_time > 0.0 and not roll_tip.is_empty() and mode not in ["pause","defeat","story","choice"]:
		var size := minf(596,font.get_string_size(roll_tip,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+26)
		var r := Rect2((640-size)*0.5,70 if mode == "fight" else 12,size,23)
		if mode=="fight" and not battle.escort.is_empty():
			r.size.x = minf(r.size.x,360.0)
			r.position.x = 320-r.size.x*.5
			if selected==Liu.FORD:
				r.size.x = minf(r.size.x,336.0)
				r.position.x = 196.0
		panel(r,Color("#24291f"),0.92)
		centered(r,roll_tip,13,PAL.gold)

func ornament(y: float) -> void:
	block(Rect2(33,y,574,1),Color("#877452"))
	for q in [33,607]:
		draw_colored_polygon(PackedVector2Array([Vector2(q-5,y),Vector2(q,y-5),Vector2(q+5,y),Vector2(q,y+5)]),PAL.gold)
func head(sub: String, title: String, right := "") -> void:
	label(30,27,sub,11,PAL.gold)
	label(30,57,title,25)
	if right != "":
		var w := minf(306,font.get_string_size(right,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)
		label(609-w,48,right,12,PAL.muted,w+2)
	ornament(69)
func title_ui() -> void:
	backcloth("village",0.06)
	draw_colored_polygon(PackedVector2Array([Vector2(302,0),Vector2(640,0),Vector2(640,360),Vector2(184,360)]),Color(.20,.085,.055,.27))
	for i in range(68):
		var alpha := 0.91*pow(1.0-float(i)/68.0,1.15)
		block(Rect2(i*6,0,6,360),Color(0.065,0.076,0.068,alpha))
	for i in range(23):
		var drift := fposmod(float(i)*131.0+t*(7+i%5),360)
		var y := 280.0-fposmod(float(i*47)+t*(9+i%7),245)
		block(Rect2(292+drift,y,1+float(i%3),1),Color(1.0,.48,.23,.18+float(i%4)*.12))
	block(Rect2(32,39,19,19),Color("#a94735"))
	centered(Rect2(32,39,19,19),"野",14,PAL.paper)
	label(60,53,"街机行旅  /  七关连战",13,Color("#f4ab62"))
	label(29,128,"布衣天下",62,PAL.paper)
	block(Rect2(33,145,234,2),Color("#d1724b"))
	label(33,173,"此去黑风山。且让他们看看柴刀。",15,PAL.paper)
	but(Rect2(33,210,178,44),"开始闯关",func(): set_mode("slots"),loaded_ok,true)
	but(Rect2(33,264,178,37),"按键与辅助",func(): game_access_mode="title"; set_mode("settings"))
	if practice_asset!=null:
		but(Rect2(222,264,137,37),"连招演练",launch_practice,loaded_ok,true)
	if form_manual!=null:
		but(Rect2(222,212,138,43),"四兵连式",func(): set_mode("form_manual"),loaded_ok,true,"练浮空和地面衔接")
	label(33,331,"原创剧情  ·  街机清版动作",11,PAL.muted)
	if not loaded_ok: label(307,337,"正在准备关卡数据",12,PAL.gold)
	actor(Vector2(543,222),"poqi","idle",t,-1,{"scale":1.25})
	actor(Vector2(437,285),"hero","heavy",fposmod(t*.45,0.48),1,{"scale":1.75})

func slots_ui() -> void:
	backcloth("camp",0.64)
	head("布衣天下   /   行旅","选择行旅记录")
	for i in range(3):
		var d: Dictionary = campaigns[i]
		var n := i+1
		var info := "空白记录 · 新旅程" if d.is_empty() else "%s  ·  主/支线已完成 %d" % [d.name,d.cleared.size()]
		but(Rect2(45,93+i*62,550,48),"行旅  %02d" % n,func(): resume_slot(n),true,i==0,info)
	but(Rect2(45,300,108,35),"返回",func(): set_mode("title"))
	var last := Profile.load_slot(0)
	if not last.is_empty():
		but(Rect2(355,300,240,35),"读取最近自动存档",func(): resume_slot(0))
func name_ui() -> void:
	backcloth("village",0.54)
	head("序章   /   野火","从柳溪村出发")
	panel(Rect2(110,85,420,212))
	label(162,121,"别人怎么叫你？",15,PAL.gold)
	label(162,205,"难度 · 影响交战压力，不改变故事",12,PAL.muted)
	var names := DIFF_NAMES
	for k in range(3):
		var i := k
		but(Rect2(158+i*111,225,104,37),names[i],func(): start_campaign(i),true,i==1)
	but(Rect2(30,305,115,32),"返回",func(): set_mode("slots"))
func map_ui() -> void:
	backcloth("camp",0.80)
	var act_id := str(Catalog.main_ids(ch)[0])
	var replay_available := ch>=1 and Catalog.main_ids(ch).all(func(id): return id in state.cleared)
	head("行军图  /  第 %02d 关  ·  %s" % [Acts.number_for(act_id),Catalog.CHAPTERS[ch]],Acts.title_for(act_id),"" if replay_available else "%s    民心 %d    %s" % [state.name,state.people,Catalog.PLACES[ch]])
	if replay_available:
		var rd := ActReplay.resume_id(state,ch)
		but(Rect2(466,13,145,51),"重走本章" if rd.is_empty() else "接着重走",_start_act_replay,true,false,"走完全部主线关段")
	but(Rect2(29,81,73,32),"上一关",func(): ch-=1, ch>0)
	but(Rect2(109,81,73,32),"下一关",func(): ch+=1, ch<db.unlocked_chapter(state))
	var current: String = DIFF_NAMES[clampi(int(state.difficulty),0,2)]
	but(Rect2(195,81,127,32),"难度 · "+current,func():set_mode("difficulty"),str(state.active).is_empty())
	but(Rect2(376,81,72,32),"城镇",func(): open_explore(false),"p3" in state.cleared and ch<=db.unlocked_chapter(state))
	but(Rect2(456,81,73,32),"记事",func(): codex_index=0; set_mode("records"))
	but(Rect2(538,81,73,32),"营地",func(): open_explore(true),"p3" in state.cleared,true)
	but(Rect2(326,81,46,32),"军械",_open_arsenal)
	if Parley.pending_count(state)>0:
		block(Rect2(367,79,7,7),PAL.gold)
	panel(Rect2(29,124,360,208))
	panel(Rect2(400,124,211,208),Color("#302d22"))
	label(42,145,"关内据点",12,PAL.gold)
	var total := ActTransition.total(state,str(Catalog.main_ids(ch).back()))
	if not total.is_empty(): label(171,145,"全关  %s  ·  %d 分  ·  %d 连" % [total.grade,total.score,total.chain],12,PAL.gold,205)
	label(413,145,"乡间支线",12,PAL.gold)
	var ix := 0
	for id_ in db.main_ids(ch):
		var id: String = id_
		if not db.levels.has(id): continue
		var d: Dictionary = db.levels[id]
		var req := db.requirement(id,state)
		var rt := Rect2(42+174*(ix%2),158+54*floori(float(ix)/2.0),162,45)
		var name: String = d.get("title",id)
		but(rt,name,func(): load_level(id),req.ok,req.ok and id not in state.cleared,str(req.reason))
		ix += 1
	ix = 0
	for id_ in db.side_ids(ch):
		var id: String = id_
		if not db.levels.has(id): continue
		var d: Dictionary = db.levels[id]
		var req := db.requirement(id,state)
		but(Rect2(413,153+42*ix,185,37),str(d.get("title",id)),func(): load_level(id),req.ok,false,str(req.reason))
		ix += 1
	if ix == 0:
		var next_choices := Liu.choices(state,str(state.get(Liu.SOURCE,"")))
		if not next_choices.is_empty():
			var dest: String = str(next_choices[0])
			var path: Dictionary = db.levels.get(dest,{})
			but(Rect2(412,158,186,51),"接续柳溪野火",func():
				if next_choices.size()>1: set_mode("liu_fork")
				else: load_level(dest),true,true,"继续此趟 · "+str(path.get("place","山道")))
		elif ch==0:
			lines(414,174,"竹岗与河滩通向同一座旧哨。",179,12,19,2,PAL.muted)
		if ch==0 and "p3" in state.cleared:
			but(Rect2(412,237,186,51),"重走第一章",_liu_replay,true,false,"可改走另一条路")
	label(32,351,"已存档   ·   已完成的据点可重战，主线选择不会被覆盖",11,PAL.muted)
	if not str(state.get("ending","")).is_empty() and state.ending != "fall":
		but(Rect2(440,336,81,21),"演武",func(): set_mode("challenges"))
	but(Rect2(529,336,81,21),"标题",func(): save(true); set_mode("title"))

func apply_difficulty(next: int) -> void:
	if mode!="difficulty" or state.is_empty() or not str(state.active).is_empty(): return
	state.difficulty=clampi(next,0,2)
	save(true)
	open_map()
	toast("已切换为"+DIFF_NAMES[int(state.difficulty)]+"，下场战斗生效")

func difficulty_ui() -> void:
	backcloth("camp",0.75)
	head("行旅设置  /  只改下一场","战斗难度")
	panel(Rect2(62,92,517,222))
	var info := ["反击间隔较长，给走位与连段留足时间。",
		"敌兵会脱身和出招，换位、闪避和破防都有用。",
		"敌群接力更紧，优先拆开夹击，少站桩连按。"]
	for i in range(3):
		var n := i
		var name := str(DIFF_NAMES[n]) + (" · 当前" if int(state.difficulty)==n else "")
		but(Rect2(85,113+53*n,468,45),name,func():apply_difficulty(n),true,int(state.difficulty)==n,info[n])
	but(Rect2(62,320,106,31),"回行军图",open_map)

func challenges_ui() -> void:
	backcloth("camp",0.58)
	head("通关后   /   延续已打下的天下","演武")
	panel(Rect2(40,93,560,216))
	label(58,121,"演武失败不扣钱，不改结局。",14,PAL.muted)
	but(Rect2(58,144,523,46),"三将连战",func(): launch_challenge("gauntlet"),true,true,"县尉、白马枪与困兽接连入阵")
	but(Rect2(58,207,523,46),"风紧 · 限时破营",func(): launch_challenge("swift"),true,false,"守军凶急，时限 55 秒")
	but(Rect2(40,317,124,35),"行军图",open_map)

func launch_challenge(id: String) -> void:
	if str(state.get("ending","")) in ["","fall"]: return
	challenge_run = true
	challenge_mode = id
	selected = "challenge"
	stage = {
		"id":"challenge","title":"三将连战" if id=="gauntlet" else "风紧 · 限时破营",
		"chapter":6,"theme":"fort" if id=="gauntlet" else "docks","width":1220,"exit":1140,
		"objective":"boss" if id=="gauntlet" else "timed","limit":0 if id=="gauntlet" else 55,"affix":"haste",
		"triggers":[135,455,790],"waves":[
			[{"id":"qian" if id=="gauntlet" else "shield","x":278,"y":252},{"id":"spear","x":334,"y":274}],
			[{"id":"lvxiao" if id=="gauntlet" else "lancer","x":597,"y":244},{"id":"rider","x":661,"y":271}],
			[{"id":"final" if id=="gauntlet" else "cart","x":960,"y":250},{"id":"elite","x":1005,"y":276}]
		]}
	stage.boss = "final" if id=="gauntlet" else ""
	enter_fight()

func launch_practice(school := "") -> void:
	if practice_asset==null or not loaded_ok: return
	form_training = school if school in ["blade","spear","heavy","bow"] and form_manual!=null else ""
	if not practice_active:
		before_practice = state
		state = Profile.fresh("陈野",1)
		state.settings = defaults.duplicate(true)
		if form_training!="":
			for key in ["left_hand","touch_large","shake","low_power","sound","music"]:
				if before_practice.get("settings",{}).has(key): state.settings[key]=before_practice.settings[key]
	practice_active = true
	challenge_run = true
	challenge_mode = "arc_practice"
	repeat = true
	selected = "arc_practice"
	stage = practice_asset.stage().duplicate(true) if form_training.is_empty() else form_manual.stage(form_training).duplicate(true)
	run_checkpoint.clear()
	enter_fight()
	if form_training.is_empty(): toast("普攻命中后再按，第四段挑空后手动跳。",4.1)

func _exit_practice() -> void:
	var destination := "title" if form_training.is_empty() else "form_manual"
	form_training = ""
	practice_active = false
	challenge_run = false
	challenge_mode = ""
	state = before_practice
	before_practice = {}
	arcade_result.clear()
	set_mode(destination)

func practice_result_ui() -> void:
	backcloth("fort",0.58)
	head("连招演练  /  不记录剧情进度","这趟练成了")
	panel(Rect2(84,93,472,208))
	var d: Dictionary = battle.stats
	label(112,135,"最高 %d 连   ·   挑飞 %d 次" % [int(d.get("max_chain",0)),int(d.get("launches",0))],22,PAL.gold)
	label(112,171,"追斩 %d 次   ·   空中武技 %d 次   ·   落地接技 %d 次" % [int(d.get("air_hits",0)),int(d.get("sky_hits",0)),int(d.get("landing_links",0))],14,PAL.paper)
	label(112,210,"这场不会消耗存档道具，也不会替你通关。" if form_training.is_empty() else "完整空连 %d 次 · 不写入行旅存档" % air_coach.completed,12,PAL.muted)
	but(Rect2(110,245,196,45),"再练一场",func(): launch_practice(form_training),true,true)
	but(Rect2(320,245,200,45),"回标题" if form_training.is_empty() else "换兵器",_exit_practice)

func finish_challenge() -> void:
	if practice_active:
		set_mode("arc_practice_result")
		return
	challenge_run = false
	var records: Dictionary = state.get("challenge_best",{})
	var sec: float = float(battle.clock)
	var new_best := not records.has(challenge_mode) or float(records[challenge_mode]) > sec
	if new_best: records[challenge_mode] = sec
	state.challenge_best = records
	state.coin += 12
	save(true)
	set_mode("challenges")
	toast(("新纪录" if new_best else "演武完成")+" · %.1f 秒，铜钱 +12" % sec)

func play_memoir(d: Dictionary) -> void:
	stage = d.duplicate(true)
	selected = str(d.id)
	play_script(d.get("memoir",[]),"memoir")

func story_ui() -> void:
	var entry: Dictionary = timeline[clampi(scene_index,0,timeline.size()-1)]
	var theme: String = str(stage.get("theme","village"))
	var face: String = str(entry.get("who","旁白"))
	face = speaker(face)
	var words: String = spoken_line(str(entry.get("line","")))
	if scenery != null: scenery.render(self,camera_x,theme,t,float(stage.get("width",960)),str(explorer.stage_id) if script_phase=="explore" and explorer!=null else selected,stage.get("props",[]))
	else: fallback_scenery(theme,camera_x)
	block(Rect2(Vector2.ZERO,SIZE),Color(0.09,0.09,0.08,0.20))
	if characters != null:
		characters.portrait(self,Rect2(438,17,189,203),str(entry.get("portrait",entry.get("who","旁白"))),str(entry.get("mood","normal")))
	var title := str(stage.get("title","柳溪村"))
	if script_phase in ["opening","closing","choice"] and Acts.number_for(selected)>0:
		title = "第 %02d 关  ·  %s   /   %s" % [Acts.number_for(selected),Acts.title_for(selected),title]
	label(32,31,title,13,PAL.gold,392)
	if scene_index==0 and stage.has("subtitle"): label(32,57,stage.subtitle,16)
	panel(Rect2(22,215,596,128))
	block(Rect2(31,224,3,24),PAL.red)
	label(42,243,face,18,PAL.gold)
	lines(44,263,words,552,16,19,3)
	if script_phase=="opening" and state.has(ActTransition.ENTRY):
		# No need to hit a 300 ms target to take a detour. The incoming
		# dialogue remains a safe, unhurried point to leave for the map.
		but(Rect2(293,309,104,27),"回行军图",abandon_level)
	but(Rect2(408,309,75,27),"跳过本段",skip_story)
	but(Rect2(489,309,58,27),"回看",open_log)
	but(Rect2(553,309,53,27),"继续",next_line,true,true)
	label(45,328,"%02d / %02d   按住正文快进" % [scene_index+1,timeline.size()],10,PAL.muted)

func choice_ui() -> void:
	backcloth(str(stage.get("theme","camp")),0.70)
	head("一念之间",str(stage.get("title","抉择")))
	panel(Rect2(51,89,538,235))
	label(72,121,"这个选择会留在后面的故事里。",14,PAL.muted)
	for i in range(choice_data.size()):
		var x: int = i
		var c: Dictionary = choice_data[x]
		var flag := str(c.get("flag",""))
		var ok := (flag != "rule_retire" or _retire_ready()) and (flag != "rescue_ransom" or int(state.food)>=20)
		var detail := "" if ok else ("需 20 粮草" if flag=="rescue_ransom" else "需鹿鸣个人线、其好感 40 与民心 65")
		if flag == "purge_city": detail = "会失民心；关系不足的伙伴可能离队"
		but(Rect2(72,141+53*i,496,43),str(c.get("label","选择")),func(): accept_choice(x),ok,i==0,detail)

func modal(title: String, body: Array, buttons: Array, backdrop := true) -> void:
	if backdrop: backcloth("camp",0.55)
	else: block(Rect2(Vector2.ZERO,SIZE),Color(0.025,0.03,0.024,0.66))
	panel(Rect2(120,88,400,194),Color("#302a20"))
	label(144,126,title,24,PAL.gold)
	var yi := 155
	for msg in body:
		lines(144,yi,str(msg),351,14,22,3,PAL.muted)
		yi += 31
	var w := 352.0/float(buttons.size())
	for i in range(buttons.size()):
		but(Rect2(144+i*w,227,w-6,37),str(buttons[i][0]),buttons[i][1],true,i==buttons.size()-1)

func _draw_flow() -> void:
	var pending := CampaignFlow.pending(db,state)
	var next_stage: Dictionary = db.levels.get(str(pending.get("next","")),{})
	if ActTransition.linked(pending):
		ActTransition.render(self,stage,next_stage,flow_time,open_map)
		return
	backcloth(str(stage.get("theme","camp")),0.38)
	var total := ActTransition.total(state,selected)
	var notice: Dictionary=state.get("arsenal_news",{}) if state.get("arsenal_news",{}) is Dictionary else {}
	if notice.get("stage","")==selected and notice.get("lines") is Array:
		var summary: String="    ".join(notice.lines)
		panel(Rect2(56,112,506,30),Color("#282417"))
		centered(Rect2(60,112,498,30),summary,13,PAL.gold)
	if not total.is_empty():
		FlowInterlude.render(self,Acts.title_for(selected)+" · 全关",Acts.title_for(str(pending.get("next",""))),total,flow_time,open_map)
		return
	FlowInterlude.render(self,str(stage.get("title","本关")),str(next_stage.get("title","下一关")),arcade_result,flow_time,open_map)

func _arcade_routes() -> Array:
	return CampaignFlow.routes(db,state,int(stage.get("chapter",ch)))

func _next_arcade_stage() -> String:
	var routes := _arcade_routes()
	return str(routes[0]) if routes.size()==1 else ""

func _arcade_map() -> void:
	ch=db.unlocked_chapter(state)
	open_map()

func _arcade_camp() -> void:
	ch=db.unlocked_chapter(state)
	open_explore(true)

func _manual_section() -> bool:
	return (not repeat or _story_replay()) and Acts.number_for(selected)>0 and not Acts.is_end(selected)

func result_ui() -> void:
	backcloth(str(stage.get("theme","camp")),0.62)
	if _manual_section():
		# Auto-continue off: choose a destination, without grading each room.
		var target: Dictionary = db.levels.get(_next_arcade_stage(),{})
		var destination := str(target.get("place","请在行军图选择路线"))
		head("行军  /  第 %02d 关" % Acts.number_for(selected),Acts.title_for(selected))
		panel(Rect2(68,153,504,172))
		label(88,181,str(stage.get("place","据点"))+"  ·  已过",13,PAL.gold,460)
		label(87,216,"前往  /  "+destination,22,PAL.paper,460)
		label(88,247,result_caption,12,PAL.muted,460)
		_route_buttons()
		return
	var total := ActTransition.total(state,selected) if not repeat else {}
	var recap := "全关 %s  ·  %d 分  ·  %d 连" % [total.grade,total.score,total.chain] if not total.is_empty() else ""
	head("清场  /  据点战绩",str(stage.get("title","据点已平")),recap)
	panel(Rect2(68,89,504,236))
	var d: Dictionary = arcade_result
	var grade: String = str(d.get("grade","B"))
	var gold := Color("#f7ba64")
	block(Rect2(87,108,92,110),Color("#22221a"))
	draw_rect(Rect2(87,108,92,110),Color("#96704b"),false,1)
	centered(Rect2(87,108,92,77),grade,52,gold if grade in ["S","A"] else PAL.paper)
	centered(Rect2(94,187,78,18),"新纪录" if d.get("best",false) else "战场评价",11,PAL.muted)
	label(202,136,"%06d" % int(d.get("score",0)),35,PAL.paper)
	label(201,165,"最高 %d 连   ·   用时 %d 秒" % [int(d.get("chain",0)),roundi(float(d.get("time",0)))],13,gold)
	label(202,190,"弹反 %d  ·  完美闪避 %d  ·  破防 %d" % [int(d.get("parries",0)),int(d.get("perfect",0)),int(d.get("breaks",0))],12,PAL.muted)
	label(202,212,result_caption,12,PAL.muted)
	var y := 235
	if not loot_staged.is_empty(): lines(91,y,"拾获 · "+str(loot_staged[0][0]),449,12,16,1)
	elif not stage.get("recruits",[]).is_empty() and not repeat:
		label(91,y,"新伙伴入队，回营后可调整阵容。",12,PAL.green)
	_route_buttons()

func _route_buttons() -> void:
	var next := _next_arcade_stage()
	var branch := _arcade_routes().size()>1
	if branch:
		var pick := func():
			if selected in [Liu.RIDGE,Liu.FORD] and _arcade_routes().has(Liu.CELLAR): set_mode("liu_fork")
			else: _arcade_map()
		but(Rect2(87,269,164,36),"选择进军路线",pick,true,true)
	else: but(Rect2(87,269,164,36),"继续闯关",func(): load_level(next),not next.is_empty(),not next.is_empty())
	but(Rect2(260,269,138,36),"行军图",_arcade_map,true,next.is_empty() and not branch)
	but(Rect2(407,269,147,36),"回营地",_arcade_camp,"p3" in state.cleared)

func ending_ui() -> void:
	backcloth("home",0.48)
	var ending: Dictionary = db.endings.get(state.get("ending",""),{})
	var total := ActTransition.total(state,"c6m4")
	var recap := "旧都决战  %s  ·  %d 分  ·  %d 连" % [total.grade,total.score,total.chain] if not total.is_empty() else ""
	head("一卷已毕",str(ending.get("title","布衣天下")),recap)
	panel(Rect2(69,96,502,212))
	lines(94,134,str(ending.get("epilogue","乱世这一笔，由你写下。")),451,16,23,5)
	but(Rect2(94,250,208,35),"回到行军图",open_map,true,true)
	but(Rect2(316,250,229,35),"返回标题",func(): save(true); set_mode("title"))

func escort_art(d: Dictionary) -> String:
	var name := str(d.get("name",""))
	for i in range(Catalog.COMPANIONS.size()):
		if name.contains(Catalog.COMPANIONS[i]): return str(i+1)
	if name.contains("车") or name.contains("舟"): return "supply"
	if name.contains("柳氏") or name.contains("母"): return "mother"
	return "villager"

func fight_ui(with_buttons := true) -> void:
	if battle == null or battle.player.is_empty(): return
	var sx := roundf(camera_x)
	# Move the world, not the HUD or touch hitboxes. This never feeds the
	# follow camera or the fight simulation and is disabled with screen shake.
	if mode == "fight" and with_buttons and bool(state.settings.get("shake",true)):
		sx = CombatCamera.with_contact(sx,float(stage.width),frame_events)
	var p: Dictionary = battle.player
	var theme: String = str(stage.get("theme","forest"))
	if scenery != null: scenery.render(self,sx,theme,t,float(stage.width),selected,run_props)
	else: fallback_scenery(theme,sx)
	if selected==Liu.FORD: Ford.render(self,battle,sx)
	ArcadeSet.render(self,battle,sx,t,theme)
	guide.render_landmarks(self,run_props,sx,float(battle.clock))
	battle.craft.render(self,battle,sx)
	if not practice_active and not challenge_run: arsenal_field.render(self,battle,sx,state)
	var bodies: Array = []
	if battle.escort is Dictionary and not battle.escort.is_empty():
		bodies.append({"d":battle.escort,"id":escort_art(battle.escort),"npc":true,"protected":true})
	if battle.ally is Dictionary and not battle.ally.is_empty():
		bodies.append({"d":battle.ally,"id":str(state.companion),"npc":true})
	for foe in battle.enemies:
		bodies.append({"d":foe,"id":str(foe.id),"npc":false})
	bodies.append({"d":p,"id":"hero","npc":true})
	FoeMotion.party(bodies,battle,frame_events)
	bodies.sort_custom(func(a,b): return a.d.y<b.d.y)
	if combat_fx != null and combat_fx.has_method("overlay"):
		combat_fx.ground(self,battle,sx,t,frame_events)
	else:
		for h in battle.hazards:
			var rx := float(h.get("rx",38.0)); var ry := float(h.get("ry",12.0))
			var px := float(h.x)-sx; var py := float(h.y)
			var danger := Color(1,0.38,0.16,0.23) if not h.get("friendly",false) else Color(0.76,0.82,0.46,0.24)
			block(Rect2(px-rx,py-ry,rx*2,ry*2),danger)
			draw_rect(Rect2(px-rx,py-ry,rx*2,ry*2),Color(danger.r,danger.g,danger.b,0.55),false)
	for b in bodies:
		var d: Dictionary = b.d
		var x := float(d.x)-sx
		if x < -80 or x > 720: continue
		var y := float(d.y)
		var pose: String = str(d.get("pose","idle"))
		actor(Vector2(roundf(x),roundf(y)),str(b.id),pose,float(d.get("t",t)),int(d.get("face",1)),d)
		y -= maxf(0.0,float(d.get("z",0)))
		if b.get("protected",false): guide.render_ribbon(self,Vector2(x,y),int(d.get("face",1)),float(battle.clock))
		if b.npc or float(d.get("hp",0)) <= 0: continue
		var high := 93.0 if d.get("boss",false) else (81.0 if d.id == "rider" else (47.0 if d.id in ["wolf","cart","supply"] else (33.0 if d.id=="trap" else 65.0)))
		if combat_fx==null and float(d.get("wind",0.0)) > 0:
			centered(Rect2(x-12,y-high-20,24,17),"!" if not d.get("red",false) else "◆",17,Color("#ff9959") if d.get("red",false) else PAL.gold)
		meter(Rect2(x-17,y-high,34,4),float(d.get("hp",0)),float(d.get("max_hp",1)),PAL.red)
		if float(d.get("max_guard",0))>0:
			meter(Rect2(x-17,y-high+5,34,3),float(d.get("guard",0)),float(d.get("max_guard",1)),PAL.gold)
		if FoeDefense.is_committed(d):
			var tag := Rect2(clampf(x+21,4,607), maxf(67.0,y-high-4),28,14)
			block(tag,Color("#362516"))
			centered(tag,"霸体",10,Color("#f4bb69"))
	if combat_fx != null and combat_fx.has_method("overlay"):
		combat_fx.overlay(self,battle,sx,t,frame_events,font,state.settings)
	else:
		for shot in battle.shots:
			var v := Vector2(float(shot.x)-sx,float(shot.y)-24)
			var color := PAL.gold if shot.get("friendly",false) else Color("#ff9753")
			draw_line(v, v-Vector2(signf(float(shot.get("vx",1)))*11,0),color,2)
			block(Rect2(v-Vector2(2,2),Vector2(4,4)),Color("#fff1c5"))
		for e in frame_events:
			var typ := str(e.get("type",""))
			var age := float(e.age)
			var origin := Vector2(float(e.get("x",p.x))-sx,float(e.get("y",p.y))-28)
			var fade := clampf(1.25-age*1.5,0.0,1.0)
			var col := Color(1,0.76,0.39,fade) if typ not in ["hurt","player_hit","defeat"] else Color(1,0.44,0.32,fade)
			if age < 0.23 and typ not in ["advance","wave","spawn","win"]:
				for i in range(7):
					var a := Vector2.from_angle(i*TAU/7.0+origin.y)
					var pt := origin+a*(7.0+age*102)
					block(Rect2(pt,Vector2(3,2)),col)
			var amount: Variant = e.get("amount",0)
			if bool(state.settings.numbers) and (amount is float or amount is int) and amount != 0 and typ.contains("hit"):
				label(origin.x-8,origin.y-13-age*29,str(roundi(float(amount))),13,col)
			if str(e.get("text","")) != "" and typ not in ["hit","enemy_hit","player_hit","wave"]:
				centered(Rect2(origin.x-115,origin.y-50-age*19,230,18),e.text,12,col)
	block(Rect2(0,0,640,64),Color(0.067,0.071,0.054,0.87))
	var gear_id := str(p.get("arsenal_weapon",""))
	var weapon_name := str(Arsenal.GEAR.get(gear_id,{}).get("name",Catalog.ARMORY.get(p.get("weapon","blade"),"柴刀")))
	label(19,23,str(state.name)+"   "+weapon_name,12,PAL.paper,170)
	meter(Rect2(19,30,158,10),float(p.hp),float(p.max_hp),PAL.green)
	var full_gauge := float(p.get("energy",0))>=99.9
	meter(Rect2(19,44,113,6),float(p.get("energy",0)),100.0,Color("#ffbc58") if full_gauge else PAL.blue)
	meter(Rect2(19,53,113,4),float(p.get("bond",0)),100.0,PAL.gold)
	label(142,54,"闪避 %s" % ("●".repeat(clampi(int(p.get("dodges",2)),0,2))),10,PAL.gold)
	var heading := Rect2(194,7,363,25)
	var sky_offer: Dictionary = battle.sky_offer() if with_buttons else {}
	var bridge: String = battle.bridge_offer() if with_buttons else ""
	var air_hint: Dictionary = AirCoach.opportunity(battle,input.last_device) if with_buttons and (practice_active or state.settings.get("guide",true)) else {}
	var air_practice := with_buttons and practice_active and form_training!=""
	var form_offer: Dictionary = sky_offer if not sky_offer.is_empty() else (battle.form_offer() if with_buttons else {})
	if air_practice:
		air_coach.render(self,battle,input.last_device,air_hint)
	elif not air_hint.is_empty():
		block(heading,Color("#362819"))
		centered(heading,air_hint.text,14,Color("#ffe1a4"))
	elif (bridge!="" or not form_offer.is_empty()) and (practice_active or state.settings.get("guide",true)):
		block(heading,Color("#362819"))
		centered(heading,("空中武技 · " if not sky_offer.is_empty() else "接武技 · ")+str(form_offer.name) if not form_offer.is_empty() else ("落地可接绝技" if bridge=="landing" else "命中可接绝技"),14,Color("#ffe1a4"))
	elif with_buttons and bool(state.settings.get("guide",true)) and counter_hint.active(float(battle.clock)):
		counter_hint.render(self,heading,float(battle.clock))
	elif with_buttons and not guide.message.is_empty(): guide.render_heading(self,heading)
	elif with_buttons and practice_active:
		centered(heading,"普攻命中后再按  ·  打空从第一段起手" if form_training.is_empty() else "每次命中后再按  ·  第 2 / 3 段可接武技",13,PAL.paper)
	else: ActBadge.render(self,heading,selected,str(stage.get("title","")),state.get("cleared",[]))
	var objective := str(battle.objective_label)
	if with_buttons and int(battle.total_waves)>3:
		centered(Rect2(555,56,80,18),"战段 %d/%d" % [clampi(int(battle.wave)+1,1,int(battle.total_waves)),int(battle.total_waves)],10,PAL.muted)
	var objective_font := 12
	while objective_font>9 and font.get_string_size(objective,HORIZONTAL_ALIGNMENT_LEFT,-1,objective_font).x>364: objective_font-=1
	if not air_practice: centered(Rect2(194,35,364,20),objective,objective_font,PAL.gold)
	for f in battle.enemies:
		if f.get("boss",false) and float(f.get("hp",0))>0:
			meter(Rect2(247,59,270,4),float(f.hp),float(f.max_hp),PAL.red)
			if float(f.get("max_guard",0))>0: meter(Rect2(325,65,114,3),float(f.get("guard",0)),float(f.get("max_guard",1)),PAL.gold)
			break
	var escort: Dictionary = battle.escort
	if not escort.is_empty() and escort.has("hp"):
		label(20,79,str(escort.get("name","护送目标")),11,PAL.paper)
		meter(Rect2(20,85,101,5),float(escort.hp),float(escort.max_hp),PAL.gold)
		if selected==Liu.FORD: Ford.gauge(self,escort)
	for prop in run_props:
		if prop.get("kind","") == "chest" and not prop.get("opened",false) and Vector2(float(prop.x),float(prop.y)).distance_to(Vector2(float(p.x),float(p.y)))<49.0:
			if guide.enabled(): break
			var pin := Rect2(clampf(float(prop.x)-sx-55,90,436),float(prop.y)-84,110,23)
			block(pin,Color(0.08,0.09,0.07,0.9))
			centered(pin,"拾遗  ·  交互",12,PAL.gold)
			break
	if with_buttons and arcade_chain>1:
		var combo: Rect2 = Rect2(497,83,124,39) if not state.settings.get("left_hand",false) else Rect2(19,98,124,39)
		var bright := Color("#ffca7f") if arcade_chain<8 else Color("#ff9661")
		block(combo,Color(0.13,0.10,0.07,0.88))
		draw_rect(combo,Color(0.79,0.54,0.28,0.88),false,1)
		centered(combo,"%02d  连击" % arcade_chain,22,bright)
	if with_buttons and arcade_go>0.0 and ArcadeSet.can_advance(battle):
		var go := Rect2(242,105,156,32)
		block(go,Color(0.14,0.12,0.075,0.88))
		centered(go,"清场  /  向右推进",14,Color("#ffe0a2"))
	if with_buttons:
		ArcadeControls.render(self,input,p,battle,state.settings,guide,run_props,show_touch,_quick_arsenal(),not battle.craft.near(battle).is_empty(),str(form_offer.get("name","")),not sky_offer.is_empty(),bridge,str(air_hint.get("action","")))

func open_explore(is_camp: bool) -> void:
	if CampaignFlow.clear(state): save(true)
	if explorer == null:
		set_mode("camp" if is_camp else "town")
		return
	explorer.setup(ch,is_camp,state)
	explore_from = "explore"
	set_mode("explore")

func explore_update(delta: float) -> void:
	if explorer == null:
		open_map()
		return
	var controls := input.sample()
	if controls.get("confirm",false): controls.interact = true
	if controls.get("pause",false):
		open_map()
		return
	var ev: Dictionary = explorer.step(delta,controls)
	if fx_audio!=null and fx_audio.has_method("travel"): fx_audio.travel(explorer.player,str(explorer.theme),"",delta)
	if ev.is_empty(): return
	if ev.get("changed",false): save(true)
	match str(ev.get("type","")):
		"menu":
			set_mode(str(ev.get("menu","camp")))
			var sub := str(ev.get("panel",""))
			if not sub.is_empty() and systems != null:
				if systems.has_method("open_panel"): systems.open_panel(mode,sub)
				elif systems.has_method("menu") and systems.has_method("action"):
					systems.menu(state,mode,ch)
					systems.action(state,"open",sub,ch)
		"talk":
			stage = {"chapter":ch,"title":explorer.title,"theme":explorer.theme,"width":explorer.width,"props":explorer.props}
			play_script(ev.get("lines",[]),"explore")
			camera_x = float(explorer.camera_x)
		"leave": open_map()
		"pickup": toast(str(ev.get("text","拾取")));sfx("loot")

func explore_ui() -> void:
	if explorer == null: return
	if scenery != null: scenery.render(self,float(explorer.camera_x),str(explorer.theme),t,float(explorer.width),str(explorer.stage_id),explorer.props)
	else: fallback_scenery("camp",float(explorer.camera_x))
	var people: Array = explorer.npcs.duplicate()
	var p: Dictionary = explorer.player.duplicate()
	p.id = "hero"
	people.append(p)
	people.sort_custom(func(a,b): return a.y<b.y)
	for q in people:
		var x: float = float(q.x)-float(explorer.camera_x)
		if x<-85 or x>725: continue
		actor(Vector2(x,float(q.y)),str(q.id),str(q.get("pose","idle")),float(q.get("t",t)),int(q.get("face",1)),q)
		if q.id!="hero":
			centered(Rect2(x-64,float(q.y)-78,128,25),str(q.get("label","")),11,PAL.gold)
	block(Rect2(0,0,640,68),Color(0.07,0.09,0.065,0.79))
	head("非战斗  /  "+Catalog.PLACES[ch],str(explorer.title),resources())
	input.touch_rects = {"interact":Rect2(14 if bool(state.settings.get("left_hand",false)) else 537,270,89,77)}
	block(input.touch_rects.interact,Color(.50,.24,.15,.9))
	draw_rect(input.touch_rects.interact,PAL.gold,false)
	centered(input.touch_rects.interact,"交互",16)
	var stick_center: Vector2 = input.stick_home if input.stick_index != -10 else fixed_stick()
	draw_circle(stick_center,35,Color(0.1,0.1,0.08,.60))
	draw_arc(stick_center,35,0,TAU,32,PAL.line,1.5)
	draw_circle(stick_center+input.stick*24,14,PAL.line)
	if str(explorer.objective)!="":
		block(Rect2(22,81,449,29),Color(0.09,0.11,0.081,0.79))
		label(32,100,str(explorer.objective),14,PAL.paper,429.0)
	but(Rect2(488,81,126,40),"回到行军图",open_map)
	var prompt: String = str(explorer.near_label)
	if prompt.is_empty(): prompt = "走到人或路牌前，再按交互"
	centered(Rect2(130,306,385,31),prompt,15,PAL.paper)

func camp_ui() -> void:
	backcloth("camp",0.38)
	head("歇脚   /   有炊烟的地方",["破庙","义军营地","安平县据点","临河营","朔州大营","陈字王都","陈字王都"][ch],resources())
	panel(Rect2(32,89,295,231))
	label(49,119,"柳氏  ·  熬粥棚",16,PAL.gold)
	var word := "靠墙坐，地上凉。打得过就打，打不过就回来。锅再小，也有你一口。"
	if state.flags.get("mother_frail",false): word = "别把客人都站在门外。病得是我的腰，又不是我们家没凳子。"
	if state.flags.get("mother_stable",false): word = "药苦得很，厨房倒甜。你去叫他们来喝粥，别一个人把锅刷了。"
	lines(49,148,word,254,15,24,4)
	if characters != null: characters.portrait(self,Rect2(71,205,203,113),"mother","normal")
	panel(Rect2(341,89,268,231))
	var entries := [["建设与锻造","atelier"],["随行与援护","formation"],["手札与典籍","records"],["按键与辅助","settings"]]
	for i in range(entries.size()):
		var dat: Array = entries[i]
		but(Rect2(360,106+i*48,230,38),dat[0],func(): game_access_mode="camp"; codex_index=0; set_mode(dat[1]))
	but(Rect2(34,325,130,31),"返回行军图",open_map,true,true)
func resources() -> String:
	return "铜 %d   粮 %d   铁 %d   民心 %d" % [state.get("coin",0),state.get("food",0),state.get("iron_ore",0),state.get("people",0)]

func do_system(action: String, id: String) -> void:
	if systems == null or not systems.has_method("action"):
		toast("该功能尚未装配")
		return
	var r: Variant = systems.action(state,action,id,ch)
	if action == "open": chapter_scroll = 0
	if r is Dictionary:
		toast(str(r.get("message","")))
		if r.get("ok",false): save(true)
	elif r is String: toast(r); save(true)

func extension_ui(context: String, title: String, return_to: String) -> void:
	backcloth("camp" if context != "town" else "town",0.68)
	head("整备  /  "+Catalog.PLACES[ch],title,resources())
	var items: Array = []
	if systems != null and systems.has_method("menu"): items = systems.menu(state,context,ch)
	chapter_scroll = clampi(chapter_scroll,0,maxi(0,ceili(float(items.size())/8.0)-1))
	for j in range(8):
		var i := chapter_scroll*8+j
		if i >= items.size(): break
		var r: Dictionary = items[i]
		var where := Rect2(30+(j%2)*296,90+floori(float(j)/2)*53,283,44)
		but(where,str(r.title),func(): do_system(str(r.action),str(r.id)),bool(r.get("ok",true)),false,str(r.get("detail","")))
	if items.is_empty():
		panel(Rect2(30,90,580,211))
		lines(53,130,"此处还未开放。先过一个据点，回来看看。",518,16)
	but(Rect2(30,318,109,35),"返回",func(): chapter_scroll=0; set_mode(return_to))
	if items.size() > 8:
		but(Rect2(456,318,71,35),"上页",func(): chapter_scroll-=1,chapter_scroll>0)
		but(Rect2(535,318,71,35),"下页",func(): chapter_scroll+=1,(chapter_scroll+1)*8<items.size())
func atelier_ui() -> void: extension_ui("atelier","兵器、农田与火炉",explore_from if explore_from=="explore" else "camp")
func formation_ui() -> void: extension_ui("formation","谁同你上阵",explore_from if explore_from=="explore" else "camp")
func town_ui() -> void: extension_ui("town","城里的生意和消息",explore_from if explore_from=="explore" else "map")
func records_ui() -> void:
	backcloth("camp",0.72)
	head("行旅手札","路上留下的字")
	var record: Array = []
	for id in state.cleared:
		var d: Dictionary = db.levels.get(id,{})
		if not d.get("memoir",[]).is_empty(): record.append(d)
	codex_index = clampi(codex_index,0,maxi(0,ceili(float(record.size())/8.0)-1))
	for j in range(8):
		var i := 8*codex_index+j
		if i>=record.size(): break
		var d: Dictionary = record[i]
		but(Rect2(30+(j%2)*294,90+floori(float(j)/2)*49,280,40),str(d.title),func(): play_memoir(d),true,false,"旧事回看")
	if record.is_empty(): label(32,128,"等过了一个据点，这里会留下可回看的旧事。",14,PAL.muted)
	var notes: Array = state.get("notes",[])
	label(31,298,"行囊拾遗 %d 件   %s" % [notes.size()," / ".join(notes.slice(maxi(0,notes.size()-3)))],12,PAL.gold,571)
	but(Rect2(30,315,122,34),"回到行军图",open_map)
	but(Rect2(167,315,134,34),"伙伴小传",func(): codex_index=0; set_mode("companions"),not companions_archive.is_empty(),true)
	but(Rect2(452,315,72,34),"上页",func(): codex_index-=1,codex_index>0)
	but(Rect2(534,315,72,34),"下页",func(): codex_index+=1,record.size()>(codex_index+1)*8)
func companions_ui() -> void:
	backcloth("camp",0.71)
	head("人物小传","灶火边多了一双筷子")
	for i in range(12):
		var id := str(i+1)
		var name: String = Catalog.COMPANIONS[i]
		var rec: Dictionary = companions_archive.get(id,{})
		var own: bool = state.friends.has(id)
		var formerly: bool = id in state.get("deserted",[])
		var got: bool = own or formerly
		var affinity: int = int(state.friends.get(id,state.get("former",{}).get(id,{})).get("affinity",0))
		var unlock: bool = got and affinity >= int(rec.get("threshold",30))
		var rect := Rect2(28+(i%3)*196,86+floori(float(i)/3.0)*53,189,45)
		var badge: String = "入队后开启"
		if got: badge = (str(rec.get("role","同路人"))+"　好感 %d" % affinity) if own else "曾经同行"
		if unlock: badge += " · 羁绊篇"
		but(rect,name,func(): 
			var text: Array = rec.get("entry",[]).duplicate(true)
			if unlock: text.append_array(rec.get("bond",[]))
			if not unlock: text.append({"who":"旁白","line":"和%s的好感达到 %d，这页上还会多写几行。" % [name,int(rec.get("threshold",30))]})
			selected = "home"
			stage = {"chapter":ch,"title":str(rec.get("title",name)),"theme":"camp","subtitle":str(rec.get("summary",""))}
			play_script(text,"companion"),got and not rec.is_empty(),unlock,badge)
	but(Rect2(28,318,112,33),"返回手札",func(): set_mode("records"))
func log_ui() -> void:
	backcloth("camp",0.72)
	head("对话回看","谁说了什么")
	panel(Rect2(30,85,580,221))
	for i in range(4):
		var j := codex_index+i
		if j>=logbook.size(): break
		var d: Dictionary = logbook[j]
		lines(43,114+i*48,str(d.get("who","旁白")),83,12,17,2,PAL.gold)
		lines(132,113+i*48,str(d.get("line","")),456,12,15,3)
	but(Rect2(30,318,104,33),"返回",func(): set_mode(pause_for_log),true,true)
	but(Rect2(452,318,72,33),"更早",func(): codex_index=maxi(0,codex_index-4),codex_index>0)
	but(Rect2(534,318,72,33),"更近",func(): codex_index=mini(logbook.size()-1,codex_index+4),codex_index+4<logbook.size())

func settings_data() -> Dictionary:
	if state.is_empty() or game_access_mode=="title" and mode in ["title","settings"]:
		return defaults
	return state.get("settings",defaults)

func apply_option(k: String, v: bool) -> void:
	var edit: Dictionary = settings_data()
	edit[k] = v
	if is_same(edit,defaults) or state.is_empty():
		var file := FileAccess.open("user://options.json",FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(defaults))
	else:
		save(true)
	if k == "low_power": Engine.max_fps = 30 if v else 0
	if k == "auto_attack" and game_access_mode=="pause" and battle!=null and battle.has_method("set_auto_attack"):
		battle.set_auto_attack(v)
	set_music(music_context)

func settings_ui() -> void:
	backcloth("camp",0.76)
	head("游玩设置","按键与辅助")
	panel(Rect2(31,86,278,232))
	label(44,116,"键盘 / 控制器",15,PAL.gold)
	lines(44,143,"方向键 / WASD：走位\nJ：攻击，按住可蓄重击\n空格：跳跃　L：闪避　Q：弹反\nK / U：武技　I：援护\nO：合击　Tab：换武　E：交互　H：药\nEsc：暂停　R：回看对白",254,12,23,7)
	var pref := [["music","音乐"],["sound","音效"],["numbers","伤害数字"],["auto_attack","普攻连点"],["low_power","省电 30 FPS"],["touch_large","大按钮"],["left_hand","左手出招"],["shake","震动与击闪"],["guide","场内指引"]]
	for i in range(pref.size()):
		var k: String = pref[i][0]
		var on: bool = bool(settings_data().get(k,defaults.get(k,false)))
		but(Rect2(329,79+30*i,279,27),"%s   %s" % [pref[i][1],"开" if on else "关"],func(): apply_option(k,not on))

	var chain_on: bool = settings_data().get("auto_continue",true)
	but(Rect2(44,278,248,29),"主线自动接关  "+("开" if chain_on else "关"),func():apply_option("auto_continue",not chain_on))
	but(Rect2(32,323,102,32),"返回",func(): set_mode(game_access_mode),true,true)
