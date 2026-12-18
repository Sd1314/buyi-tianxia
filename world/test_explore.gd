extends SceneTree
const Explore = preload("res://world/explore.gd")
const Profile = preload("res://systems/profile.gd")
const Catalog = preload("res://world/catalog.gd")
var e = Explore.new()
var failures := 0
var interactions := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures+=1
		push_error("街市检查失败："+msg)

# Deliberately simulate the same input as the player; no direct writes to coordinates.
func visit(key: String, type: String) -> Dictionary:
	if not e.targets.has(key):
		check(false,key+" 不存在")
		return {}
	for n in range(400):
		var dx: float = float(e.targets[key].x)-float(e.player.x)
		if e.near_id==key and absf(dx)<10.0: break
		e.step(0.05,{"x":signf(dx)})
	var response: Dictionary = e.step(0.016,{"interact":true})
	check(e.near_id==key,key+" 人物未走到")
	check(response.get("type","")==type,key+" 期待 "+type+" 实际 "+str(response))
	check(e.camera_x>=0.0 and e.camera_x<=e.width-640.0,key+" 镜头越界")
	if type=="talk":
		check(not response.get("lines",[]).is_empty(),key+" 没有台词")
		for l in response.get("lines",[]):
			check(l.get("who","")!="" and l.get("line","")!="" and l.get("portrait","")!="",key+" 空对白")
	interactions+=1
	return response

func _initialize() -> void:
	var s := Profile.fresh()
	for chapter in range(7):
		e.setup(chapter,false,s)
		check(e.step(0.01,{}).get("type","")=="leave","新档不可闯入")
	for path in ["neighbor","relay"]:
		s=Profile.fresh()
		s.friends["1"]={"affinity":18}
		s.companion="1"
		for chapter in range(7):
			if chapter<2: s.cleared=["p1","p2","p3"]
			else: s.cleared.append_array(Catalog.main_ids(chapter-1))
			s.build={"market":1 if chapter>=3 else 0}
			if chapter<6 and chapter>0: check(not Explore.unlocked(chapter+1,false,s),"不能跳章")
			check(Explore.unlocked(chapter,false,s),"第%d章开镇" % chapter)
			e.setup(chapter,false,s)
			for k in ["market","smith","clinic","other"]: visit(k,"menu")
			for k in ["inn","neighbor","relay","east"]: visit(k,"talk")
			for i in range(10):
				var task: Dictionary = e._job()
				if task.is_empty(): break
				var spot: String = path if task.at.size()>1 else str(task.at[0])
				check(visit(spot,"talk").get("changed",false),"委托推进")
				s=JSON.parse_string(JSON.stringify(s))
				e.setup(chapter,false,s)
			check(e._job().is_empty(),"委托应结案")
			check(s.street_book.choices.get(str(chapter),"")==path,"委托分支")
			check(not visit("board","talk").get("changed",false),"不可重复领委托")
			check(visit("chest","talk").get("changed",false),"拾取")
			var old := JSON.stringify(s)
			e.setup(chapter,false,s)
			check(not visit("chest","talk").get("changed",false),"不可重复领宝箱")
			check(old==JSON.stringify(s),"不能重复入账")
			visit("left","leave")
			e.setup(chapter,true,s)
			visit("home","talk")
			for k in ["work","formation","meal"]: visit(k,"menu")
			visit("friend1","talk")
			var archive := visit("book","talk")
			check(bool(archive.get("changed",false))==(chapter==6),"七地旧物合册")
			check(not visit("book","talk").get("changed",false),"不可重复合册")
			visit("exit","leave")
		for i in range(1,13):
			s.friends[str(i)]={"affinity":40}
		e.setup(6,true,s)
		for i in range(1,13):
			for talk in range(4): visit("friend"+str(i),"talk")
		s.deserted=["2"]
		e.step(0.1,{})
		e.step(0.1,{})
		e.step(0.1,{})
		check(not e.targets.has("friend2"),"已离队不在营")
		s.cleared.erase("c3m4")
		e.setup(3,true,s)
		check(e.targets.home.id!="mother","人质事件不许重复出现")
		visit("home","talk")
		s.cleared.append("c3m4")
		e.setup(3,true,s)
		check(e.targets.home.id=="mother","营救后归来")
	print("EXPLORE_CHECK | 7 regions · 14 paths · 12 companions · ",interactions," interactions · ",failures," failures")
	quit(0 if failures==0 else 1)
