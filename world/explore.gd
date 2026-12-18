extends RefCounted
## 横街和行营。只接受玩家移动与一次性 interact；所有会改变存档的交互都返回 changed。
## 陈设坐标是脚下的世界坐标。不要将 name 传给 actor，人物绘制用 id、交互用 key。
const Catalog = preload("res://world/catalog.gd")
const DATA := "res://world/town_text.json"
const TIP := {"trade":"逛市集","forge":"去铁匠铺","supply":"备药与饭","notice":"查委托","build":"营地建设","hall":"议事堂"}
const RES := {"food":"粮","coin":"铜","iron_ore":"铁","people":"民心","fame":"声望"}
const FACE := {"我":"hero","娘":"mother","告":"elder","谣":"elder","守":"guard","书":"elder","灶":"villager","记":"villager"}
const WHO := {"我":"陈野","娘":"柳氏","告":"写榜人","谣":"说书翁","守":"巡夜人","书":"旧书贩","灶":"守灶人","记":"行记"}
const CAMP_THEMES := ["forest","camp","town","fort","snow","field","capital"]
const TOWN_THEMES := ["home","forest","town","docks","snow","river","capital"]
const CAMP_NAMES := ["后山 · 避风棚","黑风 · 破庙营","安平 · 粥棚巷","临河 · 水门营","朔州 · 白草营","中原 · 新垒","旧都 · 百家行营"]
const CUTS := ["p3","c1m4","c2m5","c3m5","c4m6","c5m5"]
var theme := "home"
var title := ""
var stage_id := ""
var width := 1400.0
var near_id := ""
var near_label := ""
var objective := ""
var camera_x := 0.0
var player: Dictionary = {}
var props: Array = []
var npcs: Array = []
var targets: Dictionary = {}
var chapter := 0
var is_camp := false
var _data: Dictionary = {}
var _s: Dictionary = {}
var _book: Dictionary = {}
var _street: Dictionary = {}
var _cursor: Dictionary = {}
var _ch := "0"
var _clock := 0.0
var _sig := ""
var _sync := 0.0
var _open := false

func _init() -> void:
	if FileAccess.file_exists(DATA):
		var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if loaded is Dictionary:
			_data = loaded

static func unlocked(ch: int, _camp: bool, state: Dictionary) -> bool:
	var cleared: Array = state.get("cleared",[])
	if ch<0 or ch>6 or "p3" not in cleared: return false
	for n in range(ch):
		if CUTS[n] not in cleared: return false
	return true

static func _highest(state: Dictionary) -> int:
	var current := 0
	for k in CUTS:
		if k not in state.get("cleared",[]): break
		current += 1
	return current

func setup(ch: int, camp: bool, state: Dictionary) -> void:
	_s = state
	is_camp = camp
	chapter = clampi(ch,0,6)
	_ch = str(chapter)
	_open = unlocked(ch,is_camp,state) and _data.get("streets",[]).size() == 7
	_clock = 0.0
	_sync = 0.0
	_cursor.clear()
	camera_x = 0.0
	near_id = ""
	near_label = ""
	objective = ""
	npcs.clear()
	targets.clear()
	props.clear()
	var arms: Array = _s.get("weapons",[])
	player = {"id":"hero","x":170.0,"y":253.0,"face":1,"pose":"idle","t":0.0,"weapon":arms[0] if not arms.is_empty() else "blade"}
	if not _open:
		theme = "forest"
		stage_id = "not_open"
		title = "路尚未通"
		near_label = "先打通前一处据点"
		return
	_street = _data.streets[chapter]
	if not _s.get("street_book") is Dictionary: _s.street_book = {}
	_book = _s.street_book
	for key in ["jobs","choices","boxes"]:
		if not _book.get(key) is Dictionary: _book[key] = {}
	_render_plan()
	_refresh()

func _signature() -> String:
	return str([_s.get("companion",""),_s.get("reserve",""),_s.get("weapons",[]),_s.get("build",{}),_s.get("friends",{}).keys(),_s.get("deserted",[]),_captives_result()])

func _render_plan() -> void:
	_sig = _signature()
	npcs.clear()
	targets.clear()
	props.clear()
	if not _s.get("weapons",[]).is_empty(): player.weapon = _s.weapons[0]
	if is_camp: _lay_camp()
	else: _lay_street()
	player.x = clampf(float(player.x),28.0,width-28.0)
	camera_x = clampf(player.x-282.0,0,width-640.0)

func _prop(kind: String,x: float,y := 202.0,extra := {}) -> Dictionary:
	var item := {"kind":kind,"x":x,"y":y}
	item.merge(extra,true)
	props.append(item)
	return item

func _person(key: String, actor: String, label: String, x: float, y: float, role: String, prop: String, walk := 0.0) -> Dictionary:
	var info := {"id":actor,"key":key,"name":label,"label":label,"role":role,"x":x,"y":y,"home":x,"range":walk,"face":-1 if npcs.size()%3 else 1,"pose":"idle","t":float(npcs.size())*0.51}
	npcs.append(info)
	targets[key] = info
	if not prop.is_empty(): _prop(prop,x-29.0)
	return info

func _fixture(key: String,kind: String,label: String,x: float,y: float) -> void:
	var item := _prop(kind,x,y,{"key":key,"label":label,"role":"查"})
	targets[key] = item

func _service(key: String, actor: String, label: String, x: float, y: float, menu: String, panel: String, prop: String) -> void:
	var npc := _person(key,actor,label,x,y,"备",prop)
	npc.menu = menu
	npc.panel = panel

func _friend(id: String) -> bool:
	return _s.get("friends",{}).has(id) and id not in _s.get("deserted",[]) and not _s.get("flags",{}).get("left_"+id,false)

func _captives_result() -> String:
	var flags: Dictionary = _s.get("flags",{})
	if not _s.get("cleared",[]).has("c1m4"): return ""
	# The first-play choices are exclusive. Keep the severe consequence if a legacy
	# save somehow contains both flags, instead of rendering conflicting figures.
	if flags.get("execute",false): return "execute"
	if flags.get("release",false): return "release"
	return ""

func _lay_street() -> void:
	theme = TOWN_THEMES[chapter]
	stage_id = "street_"+_ch
	title = _street.title
	var dx := 126.0+float(chapter)*5.0
	var loc := ["left","board","market","neighbor","inn","clinic","relay","smith","east","other","chest"]
	# Streets retain the west bulletin and east end; the middle reflects the local economy.
	if chapter in [1,4]: loc = ["left","board","neighbor","smith","clinic","inn","market","relay","east","other","chest"]
	if chapter in [3,5]: loc = ["left","board","relay","market","smith","inn","neighbor","clinic","east","other","chest"]
	width = dx*(loc.size()-1)+180.0
	for i in range(loc.size()):
		var x := dx*i+58.0
		match loc[i]:
			"left": _fixture("left","signal","回到行军图",x,210.0)
			"board": _person("board","elder","悬榜处",x,229.0,"托","signal")
			"market": _service("market","villager","行商",x,226.0,"town","trade","stall")
			"neighbor": _person("neighbor",_street.neighbor[0],_street.neighbor[1],x,233.0,"谈",_street.neighbor[2],12.0)
			"inn": _person("inn","elder","酒肆 · 说书翁",x,222.0,"闻","lantern")
			"clinic": _service("clinic","healer","医馆",x,222.0,"town","supply","tent")
			"relay": _person("relay",_street.relay[0],_street.relay[1],x,226.0,"谈",_street.relay[2],14.0)
			"smith": _service("smith","hammer","铁匠",x,229.0,"atelier","forge","rack")
			"east": _fixture("east",_street.east[0],_street.east[1],x,219.0)
			"other": _service("other","guard","布告栏",x,226.0,"town","notice","signal")
			"chest":
				_prop(_street.cover,x-16,200.0)
				_fixture("chest","chest","旧物匣",x+20.0,218.0)
				targets.chest.opened = _book.boxes.get(_ch,false)
				_prop("tree",x+98.0,205.0)
	if chapter==2:
		match _captives_result():
			"release": _person("ridge_visitor","villager","山里来的捎信人",264,267,"谈","lantern")
			"execute": _person("ridge_visitor","girl","来安平找人的姑娘",264,267,"谈","crate")
	# Distant props leave the entire foreground street traversable.
	for i in range(1,5):
		_prop(["crate","stone","lantern","tree"][(i+chapter)%4],58.0+(2*i+0.49)*dx,196.0)

func _abducted() -> bool:
	return "c3m3" in _s.cleared and "c3m4" not in _s.cleared

func _lay_camp() -> void:
	# The chapter on the map may be a replay. The camp follows the current story, not the replay.
	var era := _highest(_s)
	if era==1 and "c1m1" not in _s.cleared: era=0
	theme = CAMP_THEMES[era]
	stage_id = "barrack_"+str(era)
	title = CAMP_NAMES[era]
	var build: Dictionary = _s.get("build",{})
	_fixture("left","signal","回到行军图",53.0,207.0)
	_person("home","villager" if _abducted() else "mother","守灶人" if _abducted() else "柳氏",188,222,"家","hearth")
	_service("work","villager","营务",323,227,"atelier","","tent")
	_service("formation","guard","点将",454,220,"formation","","signal")
	_service("meal","healer","药食",581,216,"atelier","supply","well")
	_person("book","elder","七地旧物",720,228,"录","crate")
	_prop("tree",105)
	_prop("cart",654)
	if int(build.get("home",0))>0: _prop("tent",387)
	if int(build.get("farm",0))>1: _prop("stall",516)
	var ids: Array = []
	# Never show a companion after a flag-based departure, even when an old save has stale slot IDs.
	for k in [str(_s.get("companion","")),str(_s.get("reserve",""))]:
		if _friend(k) and k not in ids: ids.append(k)
	for i in range(1,13):
		if _friend(str(i)) and str(i) not in ids: ids.append(str(i))
	var x := 866.0
	if era==2:
		match _captives_result():
			"release":
				_person("ridge_camp","villager","来还绑绳的归乡者",x,228,"谈","rack")
				x+=126
			"execute":
				_fixture("ridge_camp","signal","未曾领走的木牌",x,228)
				x+=126
	for n in range(ids.size()):
		var id := str(ids[n])
		var prop: String = ["stone","rack","cart","tent","crate","lantern","hearth"][(n+era)%7]
		if id=="5": prop="rack"
		if id=="4": prop="well"
		var who := str(Catalog.COMPANIONS[int(id)-1])
		var tag := " · 随行" if id==_s.get("companion","") else (" · 援护" if id==_s.get("reserve","") else "")
		_person("friend"+id,id,who+tag,x,226.0+float(n%2)*12.0,"谈",prop,12.0)
		x += 126
	if int(build.get("market",0))>0 or "c2m1" in _s.cleared:
		_service("market","villager","集市",x,224,"town","trade","stall")
		x+=128
	if int(build.get("hall",0)) > 0:
		_service("hall","elder","议事堂",x,214,"atelier","hall","altar")
		x+=128
	_fixture("exit","bell","回到行军图",x,216.0)
	width = x+92.0

func _progress() -> int:
	return clampi(int(_book.jobs.get(_ch,0)),0,_street.quest.size())

func _job() -> Dictionary:
	if is_camp or _progress()>=_street.quest.size(): return {}
	return _street.quest[_progress()]

func _refresh() -> void:
	var job := _job()
	var eligible: Array = job.get("at",[])
	var js := _progress()
	var first_key := str(eligible[0]) if not eligible.is_empty() else ""
	if is_camp:
		objective = "同伴在东 · 旧物 %d/7" % _book.boxes.size()
	elif job.is_empty():
		objective = "已结 · "+str(_street.job)
		if not _book.boxes.has(_ch): objective += "　东头有旧物"
	else:
		var dx: float = float(targets[first_key].x)-float(player.x)
		var arrow := "" if absf(dx)<57.0 or eligible.size()>1 else ("→ " if dx>0 else "◀ ")
		objective = arrow + str(job.hint)
	for q in npcs:
		q.label = ("◆ " if q.key in eligible else "")+str(q.name)
		if q.key=="board" and js>=_street.quest.size(): q.label="悬榜处 · 已结"
	near_id = ""
	near_label = ""
	var best := INF
	for k in targets:
		var ref: Dictionary = targets[k]
		var dx := absf(float(ref.x)-float(player.x))
		var dy := absf(float(ref.y)-float(player.y))
		# Interaction remains accessible from the main lane. The forgotten chest is tucked upstage.
		if dx > (49.0 if k=="chest" else 60.0) or dy > (43.0 if k=="chest" else 69.0): continue
		var dist := dx*dx + dy*dy*0.33
		if dist < best:
			best=dist
			near_id=str(k)
	if near_id.is_empty(): return
	var q: Dictionary = targets[near_id]
	if near_id in ["left","exit"]:
		near_label = "离开 · 回到行军图"
	elif near_id in eligible:
		near_label = "◆ "+str(_street.job)+" · "+str(q.get("name",q.label))
	elif near_id=="chest":
		near_label = "重看 · "+str(_street.relic[0]) if q.opened else "打开旧物匣"
	elif q.has("menu"):
		near_label = str(TIP.get(q.panel,q.label))
	else:
		near_label = "交谈 · "+str(q.get("name",q.label)) if q.has("id") else "查看 · "+str(q.label)

func step(dt: float, input: Dictionary) -> Dictionary:
	if not _open: return {"type":"leave"}
	var frame := clampf(dt,0.0,0.1)
	_clock += frame
	_sync -= frame
	if _sync <= 0:
		_sync = 0.25
		if _signature()!=_sig: _render_plan()
	var v := Vector2(float(input.get("x",0.0)),float(input.get("y",0.0))).limit_length()
	if absf(v.x)>0.05: player.face = 1 if v.x>0 else -1
	var prev := Vector2(player.x,player.y)
	player.x = clampf(player.x+v.x*176.0*frame,28.0,width-28.0)
	player.y = clampf(player.y+v.y*108.0*frame,211.0,279.0)
	var moved := prev.distance_squared_to(Vector2(player.x,player.y))>0.01
	_pose(player,"run" if moved else "idle",frame)
	for q in npcs:
		var close := absf(float(q.x)-float(player.x))<73
		var shift := 0.0
		if close:
			q.face = 1 if q.x<player.x else -1
		elif q.range>0:
			var wanted := float(q.home)+float(q.range)*sin(_clock*1.06+float(q.home)*0.019)
			shift = clampf(wanted-float(q.x),-frame*20,frame*20)
			if absf(shift)>frame*2: q.face=1 if shift>0 else -1
			q.x += shift
		_pose(q,"run" if absf(shift)>frame*4 else "idle",frame)
	camera_x = lerpf(camera_x,clampf(player.x-282.0,0,width-640.0),1.0-exp(-12.0*frame))
	_refresh()
	if not input.get("interact",false) or near_id.is_empty(): return {}
	var key := near_id
	if absf(float(targets[key].x)-player.x)>2: player.face=1 if targets[key].x>player.x else -1
	_pose(player,"idle",0)
	var out := _act(key)
	_refresh()
	return out

func _pose(q: Dictionary, desired: String, dt: float) -> void:
	if q.pose!=desired:
		q.pose = desired
		q.t = 0.0
	q.t += dt

func _act(key: String) -> Dictionary:
	var q: Dictionary = targets[key]
	if key in ["left","exit"]: return {"type":"leave"}
	if q.has("menu"):
		var panel := str(q.panel)
		# Disabled market rows explain their prerequisites; never deep-link past their gates.
		if panel in ["trade","notice"] and int(_s.get("build",{}).get("market",0))==0 and "c2m1" not in _s.cleared:
			panel=""
		return {"type":"menu","menu":q.menu,"panel":panel}
	if key in ["ridge_visitor","ridge_camp"]: return _ridge_echo(key,q)
	if is_camp: return _camp_dialogue(key,q)
	var job := _job()
	if key in job.get("at",[]): return _quest(key,job)
	match key:
		"chest": return _open_box()
		"board":
			if job.is_empty():
				return _talk(["告："+str(_street.finish.get(_book.choices.get(_ch,""),_street.after))])
			return _talk(["告："+str(job.hint)+"。", "告："+str(_street.help)])
		"inn":
			var sections: Array = [_street.rumor, _street.memory, _street.legend]
			var lines: Array = _next("inn",sections).duplicate()
			if not _book.boxes.has(_ch): lines.append("谣："+str(_street.clue))
			return _talk(lines)
		"relay","neighbor":
			var lines: Array = []
			var echo: Array = []
			for check in _street.echo:
				if _s.get("flags",{}).get(check,false) or check in _s.cleared:
					echo = _street.echo[check]
					break
			if not echo.is_empty() and key=="neighbor": lines.append(echo)
			lines.append_array(_street[key+"_talk"])
			if job.is_empty() and _book.choices.get(_ch,"")==key: lines.push_front(_street[key+"_thanks"])
			return _talk(_next(key,lines))
		"east":
			if job.is_empty(): return _talk(["记："+str(_street.east[3])])
			return _talk(["记："+str(_street.east[2])])
	return {}

func _ridge_echo(key: String, q: Dictionary) -> Dictionary:
	var executed := _captives_result()=="execute"
	if key=="ridge_camp":
		if executed:
			return _talk(["记：刀背刮过木头，字还在。今早又有人来翻，只带走了半截绳。","我：把牌挂低些。来找人的，不见得都认得字。"])
		return _talk(["伴：那日捆我的绳，借我拴过回村的柴。现在有新绳了，旧的还你。","我：旧绳拿去吧。下回来看我们，别又空手只带一截绳。","伴：那下回带一捆柴。先说好，不能又算我欠你。"],false,q.name,q.id)
	if executed:
		return _talk(["伴：我从山那头一路问来。他左耳缺一口，想听什么，就把右耳凑过去。","我：簿子在我那里。你把名字写下来，我替你查。","伴：我不会写。你就记他右耳听得清。"],false,q.name,q.id)
	return _talk(["伴：山口肯递信了。先说好，人情是人情，信钱还是一文。","我：我还以为是你们来还人情。","伴：我是替人跑腿，又不是替人过日子。你要写哪家？"],false,q.name,q.id)

func _next(key: String, lines: Array) -> Array:
	var i := int(_cursor.get(key,0))%lines.size()
	_cursor[key]=i+1
	return lines[i]

func _camp_dialogue(key: String, q: Dictionary) -> Dictionary:
	if key=="home":
		if _abducted(): return _talk(_data.missing)
		var index := _highest(_s)
		var groups: Array = _data.home[index].duplicate()
		if index==1 and "c1m1" not in _s.cleared: groups=_data.home[0].duplicate()
		if "c3m4" in _s.cleared and index==3: groups.push_front(_data.homecoming)
		if "c5m5" in _s.cleared: groups.push_back(_data.letter)
		if _s.flags.get("mother_stable",false): groups.push_back(_data.better)
		elif _s.flags.get("mother_frail",false): groups.push_front(_data.worse)
		if _s.get("ending","") in ["ba","retire","fall"]: return _talk(_data["after_"+_s.ending])
		return _talk(_next(key,groups))
	if key=="book": return _archive()
	if key.begins_with("friend"):
		var id: String = q.id
		var friend: Dictionary = _data.friends[id]
		var lines: Array = [friend.idle,friend.late]
		if friend.quest in _s.cleared: lines.push_front(friend.solved)
		if int(_s.friends[id].get("affinity",0))>=35: lines.push_front(friend.close)
		if _abducted() and friend.has("missing"): return _talk(friend.missing)
		return _talk(_next(key,lines),false,str(Catalog.COMPANIONS[int(id)-1]),id)
	return {}

func _quest(key: String, job: Dictionary) -> Dictionary:
	_book.jobs[_ch] = _progress()+1
	if job.at.size()>1: _book.choices[_ch]=key
	var branch := str(_book.choices.get(_ch,""))
	var lines: Array = job.get(branch,job.get("say",[])).duplicate()
	if _progress()==_street.quest.size():
		var bill: Dictionary = _street.prizes.get(branch,_street.prizes["default"])
		lines.append("记："+str(_street.job)+" · 已结。"+_apply(bill))
	else:
		lines.append("记："+str(_street.job)+" · "+str(_job().hint)+"。")
	return _talk(lines,true)

func _apply(bill: Dictionary) -> String:
	var pieces: Array[String]=[]
	for key in RES:
		if not bill.has(key): continue
		var old := int(_s.get(key,0))
		var now := old+int(bill[key])
		if key=="people": now = mini(now,100)
		if now>old:
			_s[key]=now
			pieces.append("%s +%d" % [RES[key],now-old])
	return "　".join(pieces)

func _open_box() -> Dictionary:
	var item: Array = _street.relic
	var gained := not bool(_book.boxes.get(_ch,false))
	var words := ["记：旧物 · "+str(item[0])+"。"+str(item[1]),"记："+str(item[2])]
	if gained:
		_book.boxes[_ch]=true
		targets.chest.opened=true
		words.append("记：七地旧物 %d/7。%s。回营找旧书贩，可读来路。" % [_book.boxes.size(),_apply(_street.find)])
		if _book.boxes.size()==7: words.append("我：印记全了。老先生一直等这最后一片，得回营问问。")
	return _talk(words,gained)

func _archive() -> Dictionary:
	var pieces: Array = []
	for i in range(7):
		if not _book.boxes.get(str(i),false): continue
		var place: Dictionary = _data.streets[i]
		pieces.append(["书："+str(place.title)+" · "+str(place.relic[0])+"。", "书："+str(place.relic[3]), "我："+str(place.relic[4])])
	if pieces.is_empty(): return _talk(_data.first_page)
	if pieces.size()==7:
		if not _book.get("bound",false):
			_book.bound=true
			var ending: Array = _data.last_page.duplicate()
			ending.append("记：七地旧物 · 合册。"+_apply({"coin":5,"fame":1}))
			return _talk(ending,true)
		pieces.append(_data.last_page)
	var page: Array = _next("book",pieces).duplicate()
	page.append("书：再来翻下一页吧。七地方言，七样东西，你收了 %d 样。" % _book.boxes.size())
	return _talk(page)

func _talk(script: Array, changed := false, person := "", face := "") -> Dictionary:
	var result: Array = []
	for raw in script:
		var str_line := str(raw)
		var index := str_line.find("：")
		var prefix := str_line.left(index) if index>=0 else "记"
		var line := str_line.substr(index+1)
		var who := str(WHO.get(prefix,prefix))
		var actor := str(FACE.get(prefix,who))
		if prefix=="伴":
			who=person
			actor=face
		if prefix in ["邻","驿"]:
			var data: Array = _street.neighbor if prefix=="邻" else _street.relay
			who=data[1]
			actor=data[0]
		var mood := "normal"
		if line.begins_with("~"):
			line=line.substr(1)
			mood="sad"
		elif line.begins_with("!"):
			line=line.substr(1)
			mood="fierce"
		result.append({"who":who,"line":line,"mood":mood,"portrait":actor})
	return {"type":"talk","lines":result,"changed":changed}
