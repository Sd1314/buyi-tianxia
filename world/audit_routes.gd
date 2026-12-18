extends SceneTree
## No game save or test controls are installed by this audit.
## Run: godot --headless --path . --script res://world/audit_routes.gd
const Liu = preload("res://systems/liu_route.gd")
const Routes = preload("res://world/routes.gd")
const Catalog = preload("res://world/catalog.gd")
const Battle = preload("res://combat/battle.gd")
const Data = preload("res://combat/catalog.gd")
# The historical levels are also the source for pending 0.3.1 checkpoints.
# New encounters belong in the overlays, never in this fallback.
const LEGACY_SHA256 := "ee8ebc78e239e15a5ce4c41ca2016874190db1500d49a0110c17b7a78c9c69bf"
# A cleared detour only removes the named defender in the original encounter.
# The rest of the extended road must still be playable, including on a retry.
const WITHDRAWALS := {
	"c2m2":[1,"fire"], "c2m3":[0,"crossbow"],
	"c5m4":[2,"crossbow"], "c6m4":[1,"crossbow"]
}
var issues := []
var rooms := 0
var checked := 0
var units := 0
var restored := 0
var devices := 0
var revivals := 0
var keys := {}
var bosses := {}
var weather := {}
var goals := {}
var notes := {}
var places := {}

func check(value: bool, label: String) -> void:
	if not value:
		push_error(label)
		issues.append(label)

func audit_catalog(db: Catalog) -> void:
	check(db.loaded and db.issues.is_empty(),"production catalogue failed: "+str(db.issues))
	check(FileAccess.get_sha256("res://world/levels.json")==LEGACY_SHA256,"0.3.1 legacy map source changed")
	var base := {}
	for original in Catalog.read_json("res://world/levels.json",[]):
		check(not base.has(original.id), original.id+" duplicate legacy id")
		base[original.id]=original
	var patches := {}
	for chapter in range(1,7):
		var path := "res://world/remake/c%d.json" % chapter
		var changes: Variant = Catalog.read_json(path,{})
		var ids := Catalog.main_ids(chapter)+Catalog.side_ids(chapter)
		if not changes is Dictionary or changes.size()!=ids.size() or not changes.has_all(ids):
			check(false, path+" must contain one overlay per main and side stage")
			continue
		for id in ids:
			if not changes[id] is Dictionary or not base.has(id):
				check(false, id+" invalid overlay or missing legacy stage")
				continue
			var patch: Dictionary = changes[id]
			check(patch.has_all(["style_card","waves","triggers","checkpoints","stagecraft"]),id+" incomplete remake")
			check(patch.get("waves",[])!=base[id].waves and patch.get("stagecraft",[]).size()>=2,id+" missing new road or encounters")
			for key in ["id","chapter","side","opening","closing","choice","recruits","objective","boss"]:
				check(not patch.has(key),id+" patch overwrites identity, story, objective or boss: "+key)
			patches[id]=patch
	check(patches.size()==49 and base.size()==55,"six overlays must update 49 of 55 scenes")
	# Verify each applied patch independently, not just that the source files exist.
	# The six original Liu Creek scenes must exactly match the unpatched records.
	for id in base:
		if not db.levels.has(id):
			check(false, id+" missing in production")
			continue
		var current: Dictionary = db.levels[id]
		var expected: Dictionary = base[id].merged(patches.get(id,{}),true)
		for field in expected:
			check(current.has(field) and current[field]==expected[field],id+" unexpected live field: "+field)
		if int(base[id].chapter)==0:
			check(not current.has("stagecraft") and not patches.has(id),id+" chapter one was overwritten")
		else:
			var is_box := func(p): return p.kind=="chest"
			check(current.props.filter(is_box)==base[id].props.filter(is_box),id+" original keepsake changed")
			devices+=current.get("stagecraft",[]).size()

func _init() -> void:
	var db := Catalog.new()
	audit_catalog(db)
	if not issues.is_empty():
		quit(1)
		return
	var order: Array = []
	for chapter in range(7):
		order.append_array(Catalog.main_ids(chapter))
		order.append_array(Catalog.side_ids(chapter))
	check(order.size()==52,"32 main + 20 side map entries")
	order.append_array(Liu.INTERNAL)
	check(order.size()==55 and db.levels.size()==55 and db.levels.has_all(order),"55 records including two roads and a cellar")
	for row in db.levels.values():
		var id: String = row.id
		check(id in order and not keys.has(id),id+" missing or duplicate id")
		check(int(row.chapter)==(0 if id.begins_with("p") else int(id[1])), id+" chapter")
		check(row.side==(id==Liu.CELLAR if id in Liu.INTERNAL else id.contains("s")),id+" side tag")
		check(str(row.weather) in ["ashes","rain","fireflies","snow","wind","petals"], id+" weather")
		check(row.theme in ["village","forest","fort","town","docks","river","shrine","snow","field","capital","home","camp"], id+" scene")
		var min_width := 900 if row.objective=="defend" else 2000
		# Only the final capital march extends beyond the old 3,600 px ceiling.
		var max_width := 4500 if row.chapter==6 else 3600
		check(row.width >= min_width and row.width <= max_width and row.exit > row.width-100 and row.exit <= row.width-36, id+" width and exit")
		check(not places.has(row.place),id+" duplicate location")
		places[row.place] = true
		keys[id] = row
		weather[row.weather]=true
		goals[row.objective]=true
		var boxes := 0
		for prop in row.props:
			check(prop.x>=36 and prop.x<=row.exit and str(prop.label)!="",id+" prop range")
			check(prop.kind in ["chest","signal","cart","stone","lantern","altar","crate","tent","hearth","boat","bell","rack"],id+" unknown prop")
			if prop.kind=="chest":
				boxes+=1
				check(prop.y>=204 and prop.y<=297 and prop.x<row.exit-30,id+" chest location")
				check(not notes.has(prop.note) and str(prop.note).length()>9, id+" chest writing")
				notes[prop.note]=true
			else:
				check(prop.y==202,id+" scenery in the walking lane")
		check(boxes==1,id+" needs one keepsake")
		var original := JSON.stringify(row)
		var prepared: Dictionary = Routes.prepare(row,[],[])
		check(not prepared.has("variants"), id+" remove unused routes")
		for w in prepared.waves:
			for e in w:
				if Data.FIGHTERS.has(e.id) and Data.FIGHTERS[e.id].size()>7:
					bosses[Data.FIGHTERS[e.id][0]]=true
				units+=1
		rooms+=prepared.waves.size()
		audit_stage(prepared)
		check(JSON.stringify(row)==original,id+" modified source")
	# Every branch gets the exact same spawn and recovery checks as a base route.
	for row in [
		["c2m2", [], ["c2m3"], "escort", false],
		["c2m3", [], ["c2m2"], "defend", false],
		["c3m2", ["ally_county"], [], "defend", false],
		["c3m2", ["ally_yellow"], [], "defend", false],
		["c3m4", ["rescue_sneak"], [], "timed", true],
		["c3m4", ["rescue_storm"], [], "destroy", false],
		["c3m4", ["rescue_ransom"], [], "escort", false],
		["c4m4", ["save_clinic"], [], "escort", false],
		["c4m4", ["save_clinic"], ["c4s3"], "escort", false],
		["c4m4", ["seize_pass"], [], "escort", false],
		["c4m4", ["seize_pass"], ["c4s3"], "escort", false],
		["c5m4", [], ["c5s2"], "clear", false],
		["c6m4", [], ["c6s3"], "boss", false]
	]:
		var src: Dictionary = keys[row[0]]
		var fingerprint := JSON.stringify(src)
		var variant := Routes.prepare(src,row[1],row[2])
		check(not variant.route_label.is_empty(),src.id+" branch not communicated")
		check(variant.objective==row[3] and variant.solo==row[4],src.id+" wrong branch objective or party")
		audit_branch(src,variant,row[1],row[2])
		audit_stage(variant)
		check(JSON.stringify(src)==fingerprint,src.id+" variant modified source")
	# Also run the real first act controller's conditional p3 withdrawals.
	# Re-run the checkpoint oracle on all four distinct layouts, not only
	# on the unmodified p3 fallback still used by older saves.
	var host=load("res://main.gd").new()
	for path in [Liu.RIDGE,Liu.FORD]:
		for saved_grain in [false,true]:
			host.selected="p3"
			host.state={"liu_route":path,"liu_cellar":saved_grain}
			host.stage=Routes.prepare(keys.p3,[],[])
			var before: Array=host.stage.waves.duplicate(true)
			host._prepare_liu_scene()
			var after: Array=host.stage.waves
			var expected:=before.duplicate(true)
			var front: Array=expected[6]
			var rear: Array=expected[7]
			if path==Liu.RIDGE:
				front=front.filter(func(e): return e.id!="archer")
			else:
				rear=rear.filter(func(e): return e.id!="raider")
			if saved_grain:
				rear=rear.filter(func(e): return e.id!="bandit")
			expected[6]=front
			expected[7]=rear
			check(before[6].size()+before[7].size()-front.size()-rear.size()==(2 if saved_grain else 1),"expected defenders "+path)
			check(after==expected and after!=before, "correct p3 route withdrawals "+path)
			check(keys.p3.waves==before, "p3 source intact")
			audit_stage(host.stage)
	host.free()
	var first := Routes.prepare(keys.c2m2,[],["c2m2","c2m3"])
	var second := Routes.prepare(keys.c2m3,[],["c2m2","c2m3"])
	check(first.route_label.is_empty() and not second.route_label.is_empty(),"replay preserves order")
	var s := {"cleared":["p1","p2","p3","c1m1","c1m2","c1m3","c1m4","c2m1"]}
	check(db.requirement("c2m2",s).ok and db.requirement("c2m3",s).ok and not db.requirement("c2m4",s).ok,"dock/warehouse fork")
	s.cleared.append("c2m3")
	check(not db.requirement("c2m4",s).ok,"cannot skip the pier")
	s.cleared.append("c2m2")
	check(db.requirement("c2m4",s).ok,"fork rejoins after both")
	check(bosses.size()==9 and weather.size()==6 and goals.size()==7 and notes.size()==55,"aggregate counts")
	print("WORLD BASICS: %s levels, %s rooms, %s enemy placements, %s unique leaders, %s objectives, %s box notes" % [keys.size(),rooms,units,bosses.size(),goals.size(),notes.size()])
	print("WORLD REMAKE: 49 live overlays, %d base devices, %d active device restores across all scenarios" % [devices,revivals])
	print("WORLD ROUTES: %d scenarios, %d checkpoint restarts, %d issues" % [checked,restored,issues.size()])
	quit(0 if issues.is_empty() else 1)

func audit_branch(src: Dictionary, stage: Dictionary, flags: Array, cleared: Array) -> void:
	var id: String = src.id
	var expected: Array = src.waves.duplicate(true)
	var layout: Dictionary = src
	if WITHDRAWALS.has(id):
		var target: Array = WITHDRAWALS[id]
		var room: Array = expected[target[0]]
		var withdrawn := room.filter(func(e): return e.id==target[1])
		check(withdrawn.size()==1,id+" withdrawal target missing or ambiguous")
		if withdrawn.size()==1: room.erase(withdrawn[0])
	elif id=="c3m2":
		var raft := "ally_yellow" in flags
		check(stage.guard_name==("鸭蛋筏" if raft else "官渡大船") and stage.guard_hp==(215 if raft else 285),id+" incorrect crossing")
		if raft:
			expected=src.variants.ally_yellow.waves
			var absent := 0
			for i in expected.size():
				absent+=src.waves[i].size()-expected[i].size()
			check(absent==2,id+" shallow crossing should remove two enemies")
	elif id=="c3m4":
		layout = src.variants[flags[0]] if src.variants[flags[0]].has("waves") else src
		expected = layout.waves
		var carts := 0
		for room in stage.waves:
			carts+=room.filter(func(e): return e.id=="cart").size()
		check(carts==(2 if "rescue_storm" in flags else 0),id+" siege carts on wrong route")
		if "rescue_ransom" in flags: check(stage.escort_name=="柳氏",id+" wrong rescue escort")
		if "rescue_sneak" in flags:
			check(stage.waves.all(func(w): return w.size()<=2),id+" stealth became a pitched battle")
	elif id=="c4m4":
		check(stage.escort_name=="药车" and (stage.get("guard_hp",0)==280)==("c4s3" in cleared),id+" medicine cart protection")
		if "seize_pass" in flags:
			for i in range(expected.size()):
				expected[i] = expected[i].filter(func(e): return e.id!="rider")
			check(expected!=src.waves,id+" there were no reinforcements to cut off")
	check(stage.waves==expected,id+" branch changed unrelated enemy placements")
	check(stage.triggers==layout.triggers and stage.checkpoints==layout.checkpoints,id+" branch gate alignment")

func audit_stage(stage: Dictionary) -> void:
	var id: String = stage.id
	checked+=1
	var minimum := 4 if stage.objective=="defend" else 5
	check(stage.waves.size()>=minimum and stage.triggers.size()==stage.waves.size() and stage.checkpoints.size()==stage.waves.size(),id+" insufficient rooms or missing gate/checkpoint")
	if stage.objective=="defend":
		check(absf(stage.guard_x-stage.triggers[0]) < 225 and stage.guard_name!="",id+" defense has no focal point")
	elif stage.objective=="escort":
		check(stage.escort_name!="",id+" escort missing")
	elif stage.objective in ["timed","chase"]:
		check(stage.limit>40,id+" clock")
	elif stage.objective=="boss":
		check(not stage.get("boss","").is_empty() and stage.waves.back().any(func(e): return e.id==stage.boss),id+" missing boss")
	elif stage.objective=="destroy":
		check(stage.waves.back().any(func(e): return e.id in ["trap","cart","banner"]),id+" missing machinery")
	var fired := {}
	var mechanisms: Array = stage.get("stagecraft",[])
	for i in range(stage.waves.size()):
		var room: Array = stage.waves[i]
		var gate: int = int(stage.triggers[i])
		var pos := "%s.%d" % [id,i+1]
		check(room.size()>=1 and room.size()<=5,pos+" spawn size")
		check(gate>=0 and gate<stage.exit and stage.checkpoints[i]==maxi(75,gate-20),pos+" invalid checkpoint")
		if i>0:
			check((gate==stage.triggers[i-1] if stage.objective=="defend" else gate>stage.triggers[i-1]) and stage.checkpoints[i]<gate,pos+" unsorted gate")
		for e in room:
			check(Data.FIGHTERS.has(e.id),pos+" unknown id "+e.id)
			check(e.x>=36 and e.x<=stage.width-36 and e.y>=204 and e.y<=297,pos+" enemy outside lane")
			if stage.objective!="defend":
				check(e.x>gate+125,pos+" unsafe trigger")
				if i+1<stage.waves.size(): check(e.x<stage.triggers[i+1]-10,pos+" unreachable enemy")
		var branch: Dictionary = stage.duplicate(true)
		branch.waves = stage.waves.slice(i)
		branch.triggers = stage.triggers.slice(i)
		branch.checkpoints = stage.checkpoints.slice(i)
		branch.start = stage.checkpoints[i]
		var run = Battle.new()
		var profile := {"difficulty":1,"weapons":["blade","spear"],"companion":"" if stage.solo else "石大牛","reserve":"" if stage.solo else "柳青禾"}
		run.setup(branch,profile)
		approach(run, pos)
		# Defence rooms share a gate. Their absolute first-spawn x must select
		# the same one-off device even after the checkpoint truncates the wave list.
		var live: Array = run.craft.current(run)
		var expected_devices := []
		for index in mechanisms.size():
			var p: Dictionary = mechanisms[index]
			if p.gate!=gate or p.get("first_x",room[0].x)!=room[0].x: continue
			var name := "device_%d" % index
			check(not fired.has(name),pos+" re-used single-room device: "+p.label)
			fired[name]=true
			expected_devices.append(p.merged({"key":name}))
		check(live==expected_devices,pos+" device not active at its authored gate")
		check(run.total_waves==stage.waves.size()-i and run.enemies.size()==room.size(),pos+" lost or duplicate enemies")
		check(run.ally.is_empty()==stage.solo,pos+" solo")
		for j in range(mini(run.enemies.size(), room.size())):
			check(run.enemies[j].id==room[j].id, pos+" enemy type after spawn")
		if stage.objective=="chase" and i==stage.waves.size()-1:
			check(run.enemies[0].uid_leader,pos+" chase leader")
		if stage.objective=="defend": check(absf(run.escort.x-stage.guard_x)<1,pos+" guard target")
		if stage.objective=="escort": check(run.escort.name==stage.escort_name,pos+" escort name")
		# Serialize a safe point as the real save path does, preserving absolute x.
		var saved: Variant = JSON.parse_string(JSON.stringify(run.checkpoint()))
		check(saved.stage.waves==branch.waves and saved.stage.triggers==branch.triggers,pos+" checkpoint lost or duplicated a later wave")
		check(saved.stage.props==stage.props and saved.stage.get("field",{})==stage.get("field",{}),pos+" scenery or mechanism changed on save")
		check(saved.stage.get("stagecraft",[])==mechanisms,pos+" stagecraft changed on save")
		var resumed = Battle.new()
		resumed.resume(saved,profile)
		approach(resumed,pos+".restored")
		check(resumed.total_waves==run.total_waves and resumed.enemies.size()==room.size(),pos+" changed on restore")
		check(resumed.width==stage.width and resumed.exit_x==stage.exit and resumed.objective==stage.objective,pos+" lost goal on restore")
		check(resumed._waves==branch.waves and resumed._triggers==branch.triggers,pos+" restored a different route")
		check(resumed.ally.is_empty()==stage.solo and resumed.field.gate==gate,pos+" party or gate changed on restore")
		check(resumed.craft.current(resumed)==live,pos+" active devices changed on restore")
		revivals+=live.size()
		for j in range(mini(resumed.enemies.size(),room.size())):
			check(resumed.enemies[j].id==room[j].id,pos+" enemy type after restore")
		if stage.objective in ["escort","defend"]:
			check(resumed.escort.name==run.escort.name and resumed.escort.max_hp==run.escort.max_hp and resumed.escort.moving==(stage.objective=="escort"),pos+" escort changed on restore")
			if stage.has("guard_hp"): check(resumed.escort.max_hp==stage.guard_hp,pos+" lost side quest protection")
		restored+=1
	check(fired.size()==mechanisms.size(),id+" unreachable device on this route")

func approach(run, pos: String) -> void:
	for _frame in range(70):
		if run.active: break
		run.step(1./60.,{"x":1.})
	check(run.active and run.wave==0 and not run.lost and not run.won,pos+" cannot enter room")
