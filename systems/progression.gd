extends RefCounted
## Shared progression model used by the actual combat scene and all camp screens.
## All stored values are JSON-compatible. Submenus are session-local, never game state.
const D = preload("res://systems/progression_data.gd")
const Party = preload("res://combat/catalog.gd")
const CHAPTER_CLEAR = ["p3","c1m4","c2m5","c3m5","c4m6","c5m5"]
const COST_NAMES = {"coin":"铜","food":"粮","iron_ore":"铁","soul":"心得","gifts":"礼"}
const BASE = {
	"soul":0,"gifts":0,"clears_total":0,"gift_log":{},"deserted":[],"former":{},
	"forge":{},"nodes":{},"practice":{},"armor":"cloth","armors":["cloth"],
	"charms":["knot"],"charm_slots":["knot"],"attributes":{"vigor":0,"focus":0,"resolve":0},
	"supper":"","medicine":0,"antidote":false,"last_rewards":{},"decrees":{},"market_jobs":{},
	"people_by_region":{},"page_sets":[],"choice_history":{},"first_patrons":{},"honors":[],
	"known_notes":0,"lesson_read":{},"merits":{},"steward_summary":"","works":[],"practiced":[]}
var _context := ""
var _panel := ""

func reset_menu() -> void:
	_context = ""
	_panel = ""

func _init_state(s: Dictionary) -> void:
	if s.has("camp_format") and int(s.camp_format)==2:
		return
	for key in BASE:
		if not s.has(key):
			s[key] = BASE[key].duplicate(true) if BASE[key] is Array or BASE[key] is Dictionary else BASE[key]
	for k in D.NAMES:
		if not s.nodes.has(k): s.nodes[k] = []
		if not s.practice.has(k): s.practice[k] = 0
		if not s.forge.has(k): s.forge[k] = 0
	for k in D.SITES:
		if not s.build.has(k): s.build[k] = 0
	for id in s.friends:
		var f: Dictionary = s.friends[id]
		if not f.has("talent"): f.talent = 0
		if not f.has("affinity"): f.affinity = 18
		if not f.has("gear"): f.gear = 0
	if "p3" in s.cleared:
		if int(s.build.farm)==0: s.build.farm=1
		if int(s.build.stove)==0: s.build.stove=1
	if "c1m1" in s.cleared: s.build.forge = maxi(int(s.build.forge),1)
	if "c2m1" in s.cleared: s.build.market = maxi(int(s.build.market),1)
	if "c2m4" in s.cleared: s.build.clinic = maxi(int(s.build.clinic),1)
	s.camp_format=2
	_update_collection(s)
	_normalize_slots(s)

func _normalize_slots(s: Dictionary) -> void:
	var arms := []
	for k in s.weapons:
		if k in s.unlocked_weapons and D.NAMES.has(k) and k not in arms:
			arms.append(k)
			if arms.size() == 2: break
	for k in s.unlocked_weapons:
		if arms.size()>=2: break
		if D.NAMES.has(k) and k not in arms: arms.append(k)
	if arms.is_empty(): arms.append("blade")
	s.weapons = arms
	if not s.friends.has(str(s.companion)): s.companion = ""
	if not s.friends.has(str(s.reserve)) or s.reserve==s.companion: s.reserve = ""
	if s.companion == "" and s.reserve!="":
		s.companion = s.reserve
		s.reserve = ""
	for i in range(1,13):
		var k := str(i)
		if not s.friends.has(k) or k in s.deserted: continue
		if s.companion == "": s.companion = k
		elif s.reserve == "" and k != s.companion: s.reserve = k

func _update_collection(s: Dictionary) -> Array:
	var items := []
	for charm in D.CHARMS:
		if charm not in s.charms and D.CHARMS[charm][1] in s.notes:
			s.charms.append(charm)
			items.append(D.CHARMS[charm][0])
	for book in D.BOOKS:
		if book[0] in s.page_sets: continue
		var found := 0
		for page in book[2]:
			if page in s.notes: found+=1
		if found==3:
			s.page_sets.append(book[0])
			items.append("《"+str(book[0])+"》")
	if "补好的针线匣" in s.notes and not s.flags.get("knot_heirloom",false):
		s.flags.knot_heirloom=true
		items.append("平安符 · 百家针")
	s.known_notes = s.notes.size()
	return items

func tier(s: Dictionary) -> int:
	for n in range(CHAPTER_CLEAR.size()-1,-1,-1):
		if CHAPTER_CLEAR[n] in s.cleared: return n+1
	return 0

func threshold(lv: int) -> int:
	var n := maxi(0,lv-1)
	return 20*n + int(n*n*0.54)

func level_of(s: Dictionary) -> int:
	var level := 1
	var cap:=int(D.EXP_CAP[tier(s)])
	while level<cap and int(s.xp)>=threshold(level+1): level+=1
	return level

func points(s: Dictionary) -> int:
	var n := int(level_of(s)/5)
	for k in s.attributes: n -= int(s.attributes[k])
	return maxi(0,n)

func _rank(s: Dictionary, k: String) -> int:
	var practice := int(s.practice.get(k,0))
	return int(practice>=3)+int(practice>=8)+int(practice>=16)

func _aff(s: Dictionary, id: String) -> int:
	return int(s.friends.get(id,{}).get("affinity",0))

func _change(s: Dictionary, id: String, amount: int) -> void:
	if s.friends.has(id):
		s.friends[id].affinity = clampi(_aff(s,id)+amount,0,100)

func _price(s: Dictionary, base: int) -> int:
	var discount := clampi(int(s.people*0.12)+int(s.build.market)*3+5*int("辨伪录" in s.page_sets)+3*int(s.friends.has("9")),0,25)
	return maxi(1,ceili(float(base)*(1.0-discount*0.01)))

func _bond(s: Dictionary) -> String:
	return Party.bond_name(Party.partner(s.companion),Party.partner(s.reserve))

func _bond_ready(s: Dictionary) -> bool:
	return _bond(s)!="" and _aff(s,s.companion)+_aff(s,s.reserve)>=42

func battle_profile(s: Dictionary) -> Dictionary:
	_init_state(s)
	_normalize_slots(s)
	var lv := level_of(s)
	var c: Array = s.charm_slots
	var vol: Array = s.page_sets
	var group := int(s.build.drill)
	var armor: Array = D.ARMOR.get(s.armor,D.ARMOR.cloth)
	var companion: Dictionary = s.friends.get(s.companion,{})
	var reserve: Dictionary = s.friends.get(s.reserve,{})
	var hp := 100.0 + float(lv-1)*2.6 + 3*int(s.attributes.vigor)
	var attack := 16.0 + 0.40*float(lv-1)
	var attack_up := 0.012*group
	var defense := float(armor[1])+0.007*group
	var speed := float(armor[2])
	var break_mult := 1.0+int(s.attributes.resolve)*0.01
	var energy := 52+2*int(s.attributes.focus)
	var partner := 1.0 + int(companion.get("gear",0))*0.045+int(reserve.get("gear",0))*0.025+int(reserve.get("talent",0))*0.018
	partner += float(_aff(s,s.companion)) * 0.00055
	if "knot" in c: hp += 13 if s.flags.get("knot_heirloom",false) else 4
	if "straw" in c: speed+=0.04
	if "jade" in c: energy+=8
	if "brass" in c: partner+=0.04
	if "ink" in c: hp+=9
	if "bell" in c: speed+=0.05
	if "badge" in c: defense+=0.02
	if "kite" in c: break_mult+=0.06
	if "cuff" in c: partner+=0.06
	if "flame" in c: energy+=12
	if "wheat" in c: hp+=12
	if "rope" in c: break_mult+=0.08
	if "孙武残篇" in vol: break_mult+=0.05
	if "乡里药录" in vol: hp+=5
	if "河防录" in vol: defense+=0.01
	if "驿牍" in vol: speed+=0.02
	if "安民策" in vol: partner+=0.03
	if "归田书" in vol: energy+=6
	var hp_up := 0.012*group
	if s.supper == "congee":
		hp_up += 0.055+0.005*int(s.build.stove)
		energy+=6
	elif s.supper == "feast":
		attack_up+=0.055
		partner+=0.055
		energy+=10
	if s.antidote: defense+=0.045
	if s.flags.get("tax_army",false): attack_up+=.01
	if s.flags.get("meet_mercy",false): hp_up+=.01
	if s.flags.get("craft_hall",false): break_mult+=.02
	var skill := {}
	for k in D.NAMES:
		skill[k] = _rank(s,k)
	return {"name":str(s.name),"level":lv,"difficulty":int(s.difficulty),
		"max_hp":roundi(hp*(1.0+hp_up)),"attack":attack,"atk_bonus":attack_up,
		"defense":defense,"speed_mult":speed,"break_mult":break_mult,"energy":mini(100,energy),
		"mastery":skill,"forge":s.forge.duplicate(true),"nodes":s.nodes.duplicate(true),
		"weapons":s.weapons.duplicate(),"companion":s.companion,"reserve":s.reserve,
		"talent":int(companion.get("talent",0)),"ally_mult":partner,"bond_unlocked":_bond_ready(s),
		"pots":int(s.build.clinic>0)+int(s.medicine),"auto_attack":s.settings.get("auto_attack",false)}

func after_choice(s: Dictionary, flag: String) -> void:
	_init_state(s)
	if s.choice_history.has(flag): return
	s.choice_history[flag] = true
	for id in D.AFFINITY.get(flag,{}):
		_change(s,id,int(D.AFFINITY[flag][id]))
	if flag=="purge_city":
		for id in ["2","4","8"]:
			if not s.friends.has(id): continue
			# Loyalty is checked before the moral cost, not after it.
			if _aff(s,id) < 30:
				s.flags["left_"+id]=true
				if id not in s.deserted: s.deserted.append(id)
				s.former[id] = s.friends[id].duplicate(true)
				s.friends.erase(id)
			else:
				_change(s,id,-9)
		_normalize_slots(s)
	if flag in ["release","execute","stand_alone","stand_oath","save_clinic","seize_pass","spare_city","purge_city"]:
		s.people_by_region[str(tier(s))]=int(s.people)

func after_clear(s: Dictionary, stage: Dictionary, first: bool) -> void:
	_init_state(s)
	_normalize_slots(s)
	var id: String = str(stage.get("id",""))
	var chapter: int = int(stage.get("chapter",tier(s)))
	s.clears_total = int(s.clears_total)+1
	var food := int(s.build.farm)+int("算粮法" in s.page_sets)
	if int(s.build.home)>0 and int(s.clears_total)%2==0: food += int(s.build.home)
	var copper := int(s.build.market)+2*int("百业图" in s.page_sets)
	var iron := int("营造诀" in s.page_sets and int(s.clears_total)%2==0)
	var soul := 1
	if first:
		soul += 3 if str(stage.get("boss",""))!="" else (2 if stage.get("side",false) else 0)
		if id=="p3":
			s.build.farm=maxi(1,int(s.build.farm))
			s.build.stove=maxi(1,int(s.build.stove))
			s.last=int(Time.get_unix_time_from_system())
		if id=="c1m1": s.build.forge=maxi(1,int(s.build.forge))
		if id=="c2m1": s.build.market=maxi(1,int(s.build.market))
		if id=="c2m4": s.build.clinic=maxi(1,int(s.build.clinic))
		if id=="c6m4" and int(s.difficulty)==2 and "万里孤行" not in s.honors:
			s.honors.append("万里孤行")
		if D.QUESTS.has(id):
			var qi: String = D.QUESTS[id]
			if s.friends.has(qi) and id not in s.works:
				s.works.append(id)
				_change(s,qi,10)
				s.friends[qi].personal=true
		if int(s.clears_total)%2==0: _change(s,s.reserve,1)
		s.people_by_region[str(chapter)]=int(s.people)
		if id == "c3m5": s.flags.courtesy_name=true
	if id in ["p1","p2","p3"] and "p3" not in s.cleared: copper=0
	var gained: Array = _update_collection(s)
	for idx in range(s.weapons.size()):
		var w: String = s.weapons[idx]
		# Main weapon +2 per clear, secondary +1. No fake evidence of actual use;
		# these are training credits for the equipped schools.
		s.practice[w] = int(s.practice.get(w,0))+(2 if idx==0 else 1)
	s.soul+=soul
	s.coin+=copper
	s.iron_ore+=iron
	s.food+=food
	s.supper=""
	s.medicine=0
	s.antidote=false
	s.last_rewards={"coin":copper,"food":food,"iron_ore":iron,"soul":soul,"collection":gained}
	s.steward_summary="铜 +%d　粮 +%d　铁 +%d　心得 +%d" % [copper, food, iron, soul]
	
func _row(verb: String, id: String, title: String, info: String, ok := true) -> Dictionary:
	return {"action":verb,"id":id,"title":title,"detail":info,"ok":ok}

func _open(id: String, title: String, info: String, ok := true) -> Dictionary:
	return _row("open",id,title,info,ok)

func _add_cost(row: Dictionary, s: Dictionary, bill: Dictionary) -> Dictionary:
	if not row.ok: return row
	row.bill = bill
	var coins := []
	for key in bill:
		if int(bill[key])<=0: continue
		var name: String = COST_NAMES.get(key,key)
		coins.append("%d%s" % [bill[key],name])
		if int(s.get(key,0)) < int(bill[key]): row.ok = false
	if not coins.is_empty():
		row.title += "　" + " ".join(coins)
	return row

func _blocked(row: Dictionary, why: String) -> Dictionary:
	row.ok=false
	row.detail=why
	return row

func _shop(s: Dictionary, verb: String, id: String, title: String, detail: String, bill: Dictionary) -> Dictionary:
	return _add_cost(_row(verb,id,title,detail),s,bill)

func _site_limit(s: Dictionary) -> int:
	return mini(8,5+int(s.build.home))

func _site_count(s: Dictionary) -> int:
	var count := 0
	for k in s.build:
		if int(s.build[k])>0 and k!="home": count+=1
	return count

func _progress_info(s: Dictionary) -> String:
	var lv := level_of(s)
	if lv >= D.EXP_CAP[tier(s)]: return "本章等级已满，经验结转"
	return "距升级还需 %d 经验" % (threshold(lv+1)-int(s.xp))

func _building(s: Dictionary, id: String) -> Dictionary:
	var data: Array = D.SITES[id]
	var rank := int(s.build[id])
	var row := _row("build",id,"%s · %d阶" % [data[0],rank],str(data[2]))
	if tier(s) < int(data[1]): return _blocked(row,"第%d章开放" % data[1])
	if rank>=3: return _blocked(row,"已建满 · "+str(data[2]))
	if rank>=int(D.INVEST[tier(s)]): return _blocked(row,"推进章节后方可再建")
	# Keep the two plot-granted sites free even if a player buys early.
	var reserved := int(int(s.build.market)==0)+int(int(s.build.clinic)==0)
	if rank==0 and id in ["hall","drill"] and _site_count(s)+reserved>=_site_limit(s):
		return _blocked(row,"空地预留给市集医馆，请先扩建民居" if reserved else "营房已满，请先扩建民居")
	if id=="drill": row.detail = D.MILITIA[rank]+" → "+D.MILITIA[rank+1]+"  ·  攻、生 +1.2%"
	return _add_cost(row,s,{"coin":int(data[3])+rank*7,"food":int(data[4])+rank*3,"iron_ore":int(data[5])+rank})

func _forge(s: Dictionary, id: String) -> Dictionary:
	var rank := int(s.forge[id])
	var current: String = D.WEAPONS[id][rank]
	var row := _row("forge",id,current,"")
	if id not in s.unlocked_weapons: return _blocked(row,"尚未解锁：推进第一章主线")
	if rank>=4: return _blocked(row,"名器已成 · 此流派威力 +8%")
	if rank>=int(D.FORGE_CAP[tier(s)]): return _blocked(row,"本章锻造上限 · "+str(rank)+"阶")
	if int(s.build.forge) < mini(3,rank+1): return _blocked(row,"需铁匠铺 %d 阶" % mini(3,rank+1))
	row.detail="升为"+str(D.WEAPONS[id][rank+1])+" · 本流派威力 +2%"
	return _add_cost(row,s,{"coin":10+rank*8,"iron_ore":maxi(1,2+rank*2-int(s.friends.has("5")))})

func _study(s: Dictionary, weap: String, n: int) -> Dictionary:
	var id := "%s:%d" % [weap,n]
	var row := _row("study",id,D.TREE[weap][n],D.STATS[n])
	# A JSON roundtrip turns numbers into floats. Array.has() would miss them.
	var known := PackedInt32Array(s.nodes[weap])
	if weap not in s.unlocked_weapons: return _blocked(row,"尚未解锁此流派")
	if n in known: return _blocked(row,"已习得 · "+str(D.STATS[n]))
	if tier(s)<D.NODE_TIERS[n]: return _blocked(row,"第 %d 章开放" % D.NODE_TIERS[n])
	if int(D.TEACH[n])>=0 and int(D.TEACH[n]) not in known:
		return _blocked(row,"先学「%s」" % D.TREE[weap][D.TEACH[n]])
	if int(s.practice[weap])<D.NODE_PRACTICE[n]:
		return _blocked(row,"需练度 %d · 带上该武器出战" % D.NODE_PRACTICE[n])
	return _add_cost(row,s,{"soul":D.COSTS[n]})

func _today() -> int:
	return int((Time.get_unix_time_from_system()+28800.0)/86400.0)

func _gift_count(s: Dictionary, id: String) -> int:
	var q: Dictionary = s.gift_log.get(id,{})
	return int(q.get("count",0)) if int(q.get("day",-1))==_today() else 0

func _gift(s: Dictionary, id: String) -> Dictionary:
	var n := _gift_count(s,id)
	var gift: String = D.PEOPLE[id][1]
	var r := _row("gift",id,"赠 · "+gift,"好感 +5，今日已赠 %d / 2" % n)
	if _aff(s,id)>=100: return _blocked(r,"彼此心意已足")
	if n>=2: return _blocked(r,"明早再来，别让人欠太多人情")
	if s.gifts>0: return _add_cost(r,s,{"gifts":1})
	if not int(s.build.market)>0: return _blocked(r,"先在安平县开市集，或领同伴礼")
	return _add_cost(r,s,{"coin":_price(s,8)})

func _talent(s: Dictionary, id: String) -> Dictionary:
	var f: Dictionary = s.friends[id]
	var n := int(f.talent)
	if n>=3: return _row("talent",id,"天赋 · "+D.PEOPLE[id][6],"天赋已满 · 随行威力 +16.5%",false)
	var r := _row("talent",id,"悟「"+str(D.PEOPLE[id][4+n])+"」","随行威力 +5.5%，后备 +1.8%")
	if n==1 and _aff(s,id)<22: return _blocked(r,"需好感 22，可送礼或并肩作战")
	if n==2 and not f.get("personal",false): return _blocked(r,"完成伙伴个人线可领悟")
	return _add_cost(r,s,{"soul":n+1})

func _goods(s: Dictionary, id: String) -> Dictionary:
	var f: Dictionary = s.friends[id]
	var row := _row("gear",id,"配 "+str(D.PEOPLE[id][0]),"随行威力 +4.5%，后备 +2.5%")
	if int(f.gear)>0: return _blocked(row,"专属物件已佩戴")
	if int(s.build.forge)==0: return _blocked(row,"先建铁匠铺")
	return _add_cost(row,s,{"coin":11,"iron_ore":2})

func _request(s: Dictionary, chapter: int, weekly: bool) -> Dictionary:
	var key := "week" if weekly else "day"
	var cycle := int((_today()+3)/7) if weekly else _today()
	var title := "周托 · 铁换谷种" if weekly else "日托 · 备好路粮"
	var info := "得 20 粮、4 心得、1 礼" if weekly else "得 12 铜、1 心得、1 礼"
	var r := _row("request",key,title,info)
	if int(s.market_jobs.get(key,-1))>=cycle: return _blocked(r,"本期已交，切勿再折腾")
	if int(s.build.market)<(2 if weekly else 1): return _blocked(r,"需 %d 阶市集" % (2 if weekly else 1))
	return _add_cost(r,s,{"iron_ore":3} if weekly else {"food":6})

func _buddy_line(s: Dictionary, id: String) -> Dictionary:
	var person := Party.partner(id)
	var role := "随行" if id==s.companion else ("援护" if id==s.reserve else "同伴")
	var f: Dictionary = s.friends[id]
	var assist: String = Party.FRIEND[person][1]
	return _open("person:"+id,"%s · %s　好感 %d" % [role,person,_aff(s,id)],"%s  /  天赋 %d  ·  %s" % [assist,f.talent,"有信物" if int(f.gear)>0 else "未配信物"])

func _root_items(s: Dictionary, context: String, chapter: int) -> Array:
	var rows := []
	var lv := level_of(s)
	if context == "formation":
		var combo := _bond(s)
		var progress := "未结羁绊，点选两人查看"
		if not combo.is_empty():
			progress = combo+" · "+("合击已开" if _bond_ready(s) else "两人好感合计需达 42")
		rows.append(_open("pairs","羁绊谱 · 等级 %d" % lv,progress))
		rows.append(_row("switch","team","互换随行与后备","%s / %s" % [Party.partner(s.companion),Party.partner(s.reserve) if s.reserve!="" else "尚无后备"],s.reserve!="" and s.companion!=""))
		for n in range(1,13):
			var k := str(n)
			if s.friends.has(k): rows.append(_buddy_line(s,k))
			elif k in s.deserted:
				rows.append(_row("left",k,Party.partner(k)+" · 已别过","当日城门一念，故人各行",false))
		return rows
	if context=="atelier":
		var main: String = s.weapons[0]
		var bonus := "  ·  可分配 %d 点" % points(s) if points(s)>0 else ""
		rows = [
			_open("build","营地建设","作坊 %d/%d · %s" % [_site_count(s),_site_limit(s),D.MILITIA[int(s.build.drill)]]),
			_open("forge","炉火锻造","%s · 按流派锻造" % D.WEAPONS[main][int(s.forge[main])]),
			_open("weapons","出战与防具","%s  /  %s" % [D.NAMES[main],D.ARMOR[s.armor][0]]),
			_open("schools","武学 · 心得 %d" % s.soul,"每门六式，带上战场增长练度"),
			_open("attributes","本领 · 等级 %d%s" % [lv,bonus],_progress_info(s)),
			_open("supply","出征行囊","百家饭、医馆、养兵"),
			_open("charms","信物与典籍","宝物 %d/12 · 成册 %d/10" % [s.charms.size(),s.page_sets.size()]),
			_open("hall","议事堂 · 声望 %d" % s.fame,"仁德 %d　铁血 %d　民心 %d" % [s.virtue,s.iron,s.people])]
		return rows
	if context=="town":
		var open := int(s.build.market)>0
		var key := clampi(chapter,0,6)
		rows = [
			_open("trade","街市与行商","低买自用，卖出余粮" if open else "安平第一关后开市",open),
			_open("notice","布告栏","委托自愿，错过不扣物资" if open else "安平第一关后开市",open),
			_open("forge","铁匠铺","铁叔在营，铸造少耗一份铁" if s.friends.has("5") else "金石有价，手艺另算"),
			_open("supply","医馆和灶房","出征前调配药食"),
			_row("rumor",str(key),"听闻 · "+str(D.RUMORS[key][0]),"酒碗一挪，便是天南海北"),
			_open("hall","议事","见势力、看民心、断轻重"),
			_open("books","街边旧书摊","从行囊拾遗里找出旧章"),
			_open("charms","当铺认宝","可同时佩两件；绝不收你的钗环")]
		return rows
	return []

func _menu(s: Dictionary, context: String, panel: String, chapter: int) -> Array:
	var rows := []
	if panel == "": return _root_items(s,context,chapter)
	var split := panel.split(":")
	var k := split[1] if split.size()>1 else ""
	match split[0]:
		"build":
			for id in D.SITES:
				rows.append(_building(s,id))
			rows.append(_open("","回到营务","每章提高建设上限；扩民居能腾出地"))
		"forge":
			for id in D.NAMES: rows.append(_forge(s,id))
			rows.append(_open("armor","防具工坊","移速与减伤有别，任意换穿"))
			rows.append(_open("weapons","选出战武器","择一门主武，一门后备"))
			rows.append(_open("build","扩建铁匠铺","现为 %d 阶" % int(s.build.forge)))
			rows.append(_open("","返回","回到来处"))
		"armor":
			for id in D.ARMOR:
				var a: Array = D.ARMOR[id]
				var stats := "减伤 %.1f%%  /  移速 %+.1f%%" % [float(a[1])*100,(float(a[2])-1)*100]
				var row := _row("armor",id,("已穿 · " if id==s.armor else ("换穿 " if id in s.armors else "锻造 ")) + str(a[0]),stats,id!=s.armor)
				if id not in s.armors:
					if int(s.build.forge)<int(a[5]): row=_blocked(row,"需铁匠铺 %d 阶" % a[5])
					else: row = _add_cost(row,s,{"coin":a[3],"iron_ore":a[4]})
				rows.append(row)
			rows.append(_open("weapons","选兵器","换好衣裳，再挑趁手家伙"))
			rows.append(_open("","返回","回到来处"))
		"weapons":
			for id in D.NAMES:
				var w: Array = D.WEAPONS[id]
				var eq: int = s.weapons.find(id)
				var status: String = ["主武","副武"][eq] if eq>=0 else "未携"
				var known: bool = id in s.unlocked_weapons
				var info := "%s · 熟练度 %d/3" % [w[int(s.forge[id])],_rank(s,id)] if known else "推进第一章后习得"
				rows.append(_open("weapon:"+id,str(D.NAMES[id])+" · "+status,info,known))
			rows.append(_open("armor","防具 · "+str(D.ARMOR[s.armor][0]),"防御、速度与心气的取舍"))
			rows.append(_open("charms","行囊 · 信物","佩戴两件可用信物"))
			rows.append(_open("","返回","回到来处"))
		"weapon":
			if k not in s.unlocked_weapons or not D.NAMES.has(k): return []
			var wname: String = D.WEAPONS[k][int(s.forge[k])]
			var info := "当前%s　威力 +%d%%" % [wname,int(s.forge[k])*2]
			rows.append(_row("first",k,"作为主武",info,s.weapons[0]!=k))
			rows.append(_row("second",k,"作为副武",info,s.unlocked_weapons.size()>1 and (s.weapons.size()<2 or s.weapons[1]!=k)))
			rows.append(_open("study:"+k,"研习此门","可用心得 %d" % s.soul))
			rows.append(_forge(s,k))
			rows.append(_open("weapons","返回武器栏","换武按 Tab 或点「换武」"))
		"schools":
			for id in D.NAMES:
				var known: bool = id in s.unlocked_weapons
				var info := "练度 %d · 本门威力 +%.1f%%" % [s.practice[id],2.8*_rank(s,id)] if known else "推进第一章后习得"
				rows.append(_open("study:"+id,"%s  %d/6 式" % [D.NAMES[id],s.nodes[id].size()],info,known))
			rows.append(_open("weapons","出战配置","每胜主武练度 +2，副武练度 +1"))
			rows.append(_open("","返回","现有心得 %d" % s.soul))
		"study":
			if not D.NAMES.has(k) or k not in s.unlocked_weapons: return []
			for n in range(6): rows.append(_study(s,k,n))
			rows.append(_open("schools","返回武学","本门练度 %d · 余 %d 心得" % [s.practice[k],s.soul]))
			rows.append(_open("weapons","选择出战","仅当前流派享受本门加成"))
		"attributes":
			var stats := battle_profile(s)
			var left := points(s)
			rows.append(_row("read","growth","%s　等 %d · 余 %d 点" % [s.name,stats.level,left],_progress_info(s),false))
			rows.append(_row("read","status","生命 %d  ·  气力 %d" % [stats.max_hp,stats.energy],"基础威力 %.1f · 减伤 %.1f%%" % [stats.attack*(1+stats.atk_bonus),stats.defense*100.0],false))
			for id in D.ATTRIBUTES:
				var a: Array = D.ATTRIBUTES[id]
				rows.append(_row("point",id,"添一点 · %s  %d" % [a[0],s.attributes[id]],a[1]+" · 每五级得一点",left>0))
			rows.append(_row("redistribute","points","重理本领","退回已分配点数，不扣经验",left<int(stats.level/5.0)))
			rows.append(_open("","返回","主角与伙伴共享等级，不用分开练"))
		"supply":
			var supper: String = str(s.supper)
			var meal_free := supper==""
			var soup := _row("eat","congee","百家饭","下战生命 +%.1f%%，初始气 +6" % (5.5+0.5*int(s.build.stove)),meal_free)
			var feast := _row("eat","feast","围桌宴","下战全队威力提高，初始气 +10",meal_free)
			if not meal_free:
				soup.detail="已备"+("百家饭" if supper=="congee" else "围桌宴")+"，下战生效"
				feast.detail="一场只备一份饭"
			if int(s.build.stove)<1: soup=_blocked(soup,"先搭熬粥棚")
			if int(s.build.farm)<2: feast=_blocked(feast,"需农田二阶")
			rows.append(_add_cost(soup,s,{"food":4}))
			rows.append(_add_cost(feast,s,{"food":7,"coin":3}))
			var clinic: int = int(s.build.clinic)
			var med := _row("brew","medicine","备药 · 共 %d 剂" % (int(s.medicine)+int(clinic>0)),"下战加一剂，医馆本就送一剂")
			if clinic<1: med=_blocked(med,"建起医馆，出门自带一剂")
			elif int(s.medicine)>=mini(2,clinic): med=_blocked(med,"随身药已备足")
			rows.append(_add_cost(med,s,{"coin":4 if s.friends.has("4") else 6,"food":2}))
			var ward := _row("brew","antidote","开方 · 祛寒散","下战减伤 +4.5%")
			if clinic<2: ward=_blocked(ward,"需医馆二阶")
			elif s.antidote: ward=_blocked(ward,"已服用，下场生效")
			rows.append(_add_cost(ward,s,{"coin":7,"food":2}))
			var can_give: bool = int(s.build.stove)>0 and not s.first_patrons.has(str(int(s.clears_total))) and int(s.people)<100
			rows.append(_add_cost(_row("relief","soup","借灶施粥","民心 +2 · 每过一役可再施",can_give),s,{"food":6}))
			rows.append(_open("build","扩建作坊","田地、医馆和灶房均在此"))
			rows.append(_open("","返回","药食在下一次战胜后消耗"))
		"hall":
			rows.append(_row("read","morals","仁德 %d  ·  铁血 %d" % [s.virtue,s.iron],"民心 %d　声望 %d　伙伴 %d" % [s.people,s.fame,s.friends.size()],false))
			var advice := "若是粮仓与码头，先收一处可牵制另一处。"
			if tier(s)>=3: advice = "离队看城门前的好感：青禾、苏宛、周伯需 30。"
			if tier(s)>=5: advice = "鹿鸣的身世有两道线索；让位还须得民心。"
			rows.append(_row("advice","counsel","顾怀安 · 一语","在营时可问计" if not s.friends.has("3") else "打听下一步",s.friends.has("3")))
			rows[-1].message=advice
			var choices := [["meet_mercy","县中义舍","全队生命 +1%，民心 +2",{"food":6}],
				["tax_army","整顿军费","战斗威力 +1%，民心 −1",{"coin":12}],
				["craft_hall","置匠学","破韧 +2%，获 2 心得",{"iron_ore":3}]]
			for idx in range(3):
				var c: Array = choices[idx]
				var row := _row("decree",c[0],c[1],c[2])
				if s.flags.get(c[0],false): row=_blocked(row,"已议定 · "+str(c[2]))
				elif int(s.build.hall)<idx+1: row=_blocked(row,"需议事堂 %d 阶" % (idx+1))
				rows.append(_add_cost(row,s,c[3]))
			rows.append(_open("build","修议事堂","升级可再议一策"))
			rows.append(_open("","返回","军中有议，诸事有据"))
		"trade":
			if int(s.build.market)<1: return []
			rows.append(_shop(s,"trade","ore","买一铁","作坊用料，民心会影响售价",{"coin":_price(s,8)}))
			rows.append(_shop(s,"trade","food","购四粮","粮备得足，遇事多条路",{"coin":_price(s,7)}))
			rows.append(_shop(s,"trade","gift","买一份心意","在伙伴页送礼 · 已存 %d" % s.gifts,{"coin":_price(s,7)}))
			rows.append(_shop(s,"trade","sell_food","出四粮","换 3 铜，不动行囊旧物",{"food":4}))
			rows.append(_shop(s,"trade","sell_ore","出一铁","换 3 铜，不动行囊旧物",{"iron_ore":1}))
			rows.append(_open("","返回","市集升级，商人再让一分"))
		"notice":
			rows.append(_request(s,chapter,false))
			rows.append(_request(s,chapter,true))
			rows.append(_open("","返回","本地结算 · 东八区每日与周一更新"))
		"pairs":
			var match_count := 0
			for pk in Party.PAIRS:
				var pair: PackedStringArray = pk.split("+")
				var a := pair[0]
				var b := pair[1]
				var present: bool = s.friends.has(a) and s.friends.has(b)
				var affinity := _aff(s,a)+_aff(s,b)
				var info := Party.partner(a)+" ＋ "+Party.partner(b)
				if present:
					info += "　好感 %d/42" % affinity
					match_count+=1
				else: info+=" · 尚未相聚"
				rows.append(_row("pair",pk,str(Party.PAIRS[pk]),info,present))
			if s.friends.has("12"):
				for id in s.friends:
					if id!="12":
						rows.append(_row("pair",id+"+12","山河归心","鹿鸣 ＋ "+Party.partner(id)+" · 好感 %d/42" % (_aff(s,id)+_aff(s,"12"))))
			rows.append(_open("","回到伙伴","点已相聚的组合可一键编组"))
		"person":
			if not s.friends.has(k) or not D.PEOPLE.has(k): return []
			var f: Dictionary = s.friends[k]
			var pname := Party.partner(k)
			rows.append(_row("lead",k,"随行 · "+pname,"自动跟随、出手 · 好感 %d" % _aff(s,k),k!=s.companion))
			rows.append(_row("support",k,"后备 · "+pname,"手动援护 · "+str(Party.FRIEND[pname][1]),k!=s.reserve and s.friends.size()>1))
			rows.append(_gift(s,k))
			rows.append(_talent(s,k))
			rows.append(_goods(s,k))
			rows.append(_row("talk",k,"聊两句","在意的人和事 · 只听，不花钱"))
			var status: String = "个人线已完成" if f.get("personal",false) else "个人线待访"
			rows.append(_row("read",k,"好感 %d　天赋 %d" % [_aff(s,k),int(f.talent)],status+" · 心得 %d" % s.soul,false))
			rows.append(_open("","返回同伴","同一人不能同时随行和后备"))
		"charms":
			rows.append(_open("books","十卷拾遗 · %d/10" % s.page_sets.size(),"每卷三物，集齐永久生效"))
			rows.append(_open("","返回","信物同时佩两件，点已佩可卸下"))
			for id in D.CHARMS:
				var data: Array = D.CHARMS[id]
				var have: bool=id in s.charms
				var on: bool=id in s.charm_slots
				var title := ("卸下 · " if on else ("佩戴 · " if have else "未见 · ")) + str(data[0])
				var detail := str(data[2]) if have else "线索："+str(data[1])
				if id=="knot" and s.flags.get("knot_heirloom",false): detail="百家针 · 生命 +13"
				if not on and have and s.charm_slots.size()>=2: detail+=" · 先卸下一件"
				rows.append(_row("charm",id,title,detail,have and (on or s.charm_slots.size()<2)))
		"books":
			rows.append(_open("charms","返回信物","点卷名可看缺了哪些物件"))
			for n in range(D.BOOKS.size()):
				var title: String = D.BOOKS[n][0]
				var count := 0
				for note in D.BOOKS[n][2]:
					if note in s.notes: count+=1
				rows.append(_row("book",str(n),"《%s》  %d/3" % [title,count],("已成 · " if count==3 else "成册 · ") + str(D.BOOKS[n][1])))
	return rows

# Map each command to its canonical screen. Validation always reconstructs the
# row from the live inventory: a stale tap can never spend the same items twice.
func _source(verb: String, id: String) -> String:
	match verb:
		"build","forge","armor","trade": return verb
		"study": return "study:"+id.get_slice(":",0)
		"first","second": return "weapon:"+id
		"point","redistribute": return "attributes"
		"eat","brew","relief": return "supply"
		"decree","advice": return "hall"
		"request": return "notice"
		"rumor","switch": return ""
		"pair": return "pairs"
		"lead","support","gift","talent","gear","talk": return "person:"+id
		"charm": return "charms"
		"book": return "books"
	return "!invalid"

func open_panel(context: String, panel: String) -> void:
	_context=context
	_panel=panel

func menu(s: Dictionary, context: String, chapter: int) -> Array:
	_init_state(s)
	if _context!=context: open_panel(context,"")
	var rows := _menu(s,context,_panel,chapter)
	if rows.is_empty() and not _panel.is_empty():
		_panel=""
		rows=_root_items(s,context,chapter)
	return rows

func _result(ok: bool, message: String) -> Dictionary:
	return {"ok":ok,"message":message}

func action(s: Dictionary, verb: String, id: String, chapter: int) -> Dictionary:
	_init_state(s)
	if verb=="open":
		if _context.is_empty(): _context="atelier"
		if _menu(s,_context,id,chapter).is_empty(): return _result(false,"这里还没开门。")
		_panel=id
		return _result(true,"")
	var source:=_source(verb,id)
	if source=="!invalid": return _result(false,"此项只供查阅。")
	var context: String = "town" if verb=="rumor" else ("formation" if verb=="switch" else _context)
	var row: Dictionary={}
	for item in _menu(s,context,source,chapter):
		if item.action==verb and item.id==id:
			row=item
			break
	if row.is_empty(): return _result(false,"此处尚未开放。")
	var bill: Dictionary=row.get("bill",{})
	for key in bill:
		if int(s.get(key,0))<int(bill[key]):
			return _result(false,"还差 %d %s。" % [int(bill[key])-int(s.get(key,0)),COST_NAMES.get(key,key)])
	if not row.ok: return _result(false,str(row.detail))
	for key in bill: s[key]=int(s[key])-int(bill[key])
	var message: String = row.detail
	match verb:
		"build":
			s.build[id]=int(s.build[id])+1
			if id=="farm" and int(s.build[id])==1: s.last=int(Time.get_unix_time_from_system())
			message="%s已建成 %d 阶" % [D.SITES[id][0],s.build[id]]
		"forge":
			s.forge[id]=int(s.forge[id])+1
			message="锻成「%s」 · 本门威力 +%d%%" % [D.WEAPONS[id][int(s.forge[id])],int(s.forge[id])*2]
		"study":
			var k:=id.get_slice(":",0)
			var n:=id.get_slice(":",1).to_int()
			s.nodes[k].append(n)
			message="习得「%s」 · %s" % [D.TREE[k][n],D.STATS[n]]
		"first","second":
			var slot:=0 if verb=="first" else 1
			if id in s.weapons:
				s.weapons.reverse()
			elif s.weapons.size()<=slot:
				s.weapons.append(id)
			else:
				s.weapons[slot]=id
			_normalize_slots(s)
			message=("主武" if slot==0 else "副武")+" · "+str(D.NAMES[id])
		"armor":
			if id not in s.armors: s.armors.append(id)
			s.armor=id
			message="已穿上"+str(D.ARMOR[id][0])
		"point": s.attributes[id]=int(s.attributes[id])+1
		"redistribute":
			for k in s.attributes: s.attributes[k]=0
			message="本领点数已退回。"
		"eat": s.supper=id
		"brew":
			if id=="medicine": s.medicine=int(s.medicine)+1
			else: s.antidote=true
		"relief":
			s.first_patrons[str(int(s.clears_total))]=true
			s.people=mini(100,int(s.people)+2)
		"decree":
			s.flags[id]=true
			if id=="meet_mercy": s.people=mini(100,int(s.people)+2)
			if id=="tax_army": s.people=maxi(0,int(s.people)-1)
			if id=="craft_hall": s.soul=int(s.soul)+2
		"advice": message=str(row.message)
		"trade":
			match id:
				"ore": s.iron_ore+=1; message="得铁一份。"
				"food": s.food+=4; message="得四份粮。"
				"gift": s.gifts+=1; message="心意已放入行囊。"
				"sell_ore","sell_food": s.coin+=3; message="收下三枚铜钱。"
		"request":
			s.market_jobs[id]=int((_today()+3)/7) if id=="week" else _today()
			if id=="week": s.food+=20; s.soul+=4
			else: s.coin+=12; s.soul+=1
			s.gifts+=1
		"rumor": message=str(D.RUMORS[int(id)][1])
		"switch","lead","support","pair":
			if verb=="switch" or (verb=="lead" and s.reserve==id) or (verb=="support" and s.companion==id):
				var tmp: String=s.companion
				s.companion=s.reserve
				s.reserve=tmp
			elif verb=="lead": s.companion=id
			elif verb=="support": s.reserve=id
			else:
				s.companion=id.get_slice("+",0)
				s.reserve=id.get_slice("+",1)
			_normalize_slots(s)
			message="随行 · "+Party.partner(s.companion)
			if s.reserve!="": message+="　援护 · "+Party.partner(s.reserve)
			if _bond_ready(s): message+="　"+_bond(s)
		"gift":
			var count:=_gift_count(s,id)
			_change(s,id,5)
			s.gift_log[id]={"day":_today(),"count":count+1}
			message="%s · 好感 %d" % [Party.partner(id),_aff(s,id)]
		"talent":
			s.friends[id].talent+=1
			message="领悟「"+str(D.PEOPLE[id][int(s.friends[id].talent)+3])+"」"
		"gear": s.friends[id].gear=1
		"talk": message=Party.partner(id)+"："+str(D.PEOPLE[id][3 if _aff(s,id)>=28 else 2])
		"charm":
			if id in s.charm_slots:
				s.charm_slots.erase(id)
				message="卸下"+str(D.CHARMS[id][0])
			else:
				s.charm_slots.append(id)
				message=str(D.CHARMS[id][3])
		"book":
			var missing: Array=[]
			for note in D.BOOKS[int(id)][2]:
				if note not in s.notes: missing.append(note)
			if not missing.is_empty(): message="尚缺："+"、".join(missing)
	return _result(true,message)
