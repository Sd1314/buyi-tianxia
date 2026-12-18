extends RefCounted
## Five shelves, one comparison slip. No state changes (including migration)
## while drawing: all equips go through the caller's save transaction.
const Gear = preload("res://systems/arcade_arsenal.gd")
const Routes = preload("res://world/arsenal_routes.gd")
const KEYS := ["blade","spear","heavy","bow","armor"]
const TITLES := ["刀剑","长枪","重兵","弓弩","护甲"]
const GOLD := Color("#f9c57c")
const PAPER := Color("#fff2d3")
const MUTED := Color("#d4c3a5")
const JADE := Color("#9dd5b2")
const INK := Color("#1c1c18")
const LINE := Color("#786345")
const SEAL := Color("#923c2c")

static func render(n, state: Dictionary, page: int, index: int, go_back: Callable,
		on_page: Callable, on_select: Callable, on_equip: Callable) -> void:
	page = clampi(page,0,KEYS.size()-1)
	var key: String = KEYS[page]
	var armor := key == "armor"
	var count := 6 if armor else 3
	index = clampi(index,0,count-1)
	var current := Gear.selected_armor(state) if armor else Gear.selected_weapon(state,key)
	var slot := str(Gear.GEAR[current].name) if current != "" else "空"
	var picked := key + "_" + str(index+1)
	var owned := Gear.owns(state,picked)
	var acquired := 0
	for id in Gear.GEAR:
		if Gear.owns(state,id): acquired += 1
	n.backcloth("camp",.72)
	# Leave the middle of the lintel clear for an equip confirmation and
	# the top right free for the host's separate supply shop.
	n.block(Rect2(29,12,24,26),SEAL)
	n.centered(Rect2(29,12,24,26),"藏",15,PAPER)
	n.label(62,34,"军械谱",23,PAPER)
	n.label(145,31,"%02d / %02d" % [acquired,Gear.GEAR.size()],14,GOLD)
	n.block(Rect2(211,25,122,1),LINE)
	for x in [212,272,332]:
		n.block(Rect2(x-3,24,7,3),GOLD)
		n.block(Rect2(x-1,22,3,7),GOLD)
	for p in KEYS.size():
		var rect := Rect2(29+117*p,51,111,38)
		n.but(rect,TITLES[p],on_page.bind(p),true,page==p)
		if page==p: n.block(Rect2(rect.position.x+32,86,47,3),GOLD)

	# Each row is one focus target, including uncollected entries. Use the
	# host's normal focus ring but paint a bespoke icon/name/status inside.
	for i in count:
		var id := key + "_" + str(i+1)
		var found := Gear.owns(state,id)
		var rect := Rect2(29,101+62*i,281,55)
		if armor: rect = Rect2(29+144*(i%2),101+62*floori(i*.5),137,55)
		n.but(rect,"",on_select.bind(i))
		_tile(n,rect,id,found,current==id,index==i,armor)

	n.but(Rect2(29,296,108,40),"返回行军图",go_back)
	n.label(153,310,"本门已装" if not armor else "护甲已装",12,MUTED)
	n.label(153,332,slot,16,JADE if current!="" else MUTED)
	_detail(n,state,page,picked,owned,current,on_equip)

static func _tile(n, r: Rect2, id: String, got: bool, worn: bool, active: bool, compact: bool) -> void:
	var x := roundi(r.position.x)
	var y := roundi(r.position.y)
	var tint := Color("#34382c") if got else Color("#2b2a24")
	n.block(r.grow(-1),Color("#613626") if active else tint)
	if active:
		n.block(Rect2(x+1,y+2,3,51),GOLD)
		n.block(Rect2(x+4,y+23,3,9),GOLD)
	var badge := Rect2(x+10,y+7,41,41)
	n.block(badge,INK)
	icon(n,badge,id)
	if not got: n.block(badge,Color("#1b1c194d"))
	var status := "已装备" if worn else ("已入手" if got else "未入手")
	var color := JADE if worn else (GOLD if got else MUTED)
	var text: String = Gear.GEAR[id].name
	if compact:
		n.label(x+60,y+23,text,15,PAPER if got or active else MUTED)
		n.label(x+60,y+43,status,12,color)
	else:
		n.label(x+65,y+34,text,18,PAPER if got or active else MUTED)
		n.centered(Rect2(x+192,y+9,74,37),status,13,color)

static func _detail(n, state: Dictionary, page: int, id: String, got: bool, current: String,
		on_equip: Callable) -> void:
	var row: Dictionary = Gear.GEAR[id]
	var armor: bool = row.kind=="armor"
	var active := id==current
	var source := str(Routes.source_for(id))
	var position := "护甲  ·  全流派生效"
	if not armor:
		var carrying: Array = state.get("weapons",[])
		var slot := carrying.find(KEYS[page])
		var status := "未携带，出战时生效"
		if KEYS[page] not in state.get("unlocked_weapons",[]): status = "流派尚未习得"
		elif slot==0: status = "主武"
		elif slot==1: status = "副武"
		position = str(TITLES[page]) + "  ·  " + status
	n.panel(Rect2(321,101,287,235),Color("#29291f"))
	n.block(Rect2(334,114,60,60),LINE)
	n.block(Rect2(335,115,58,58),INK)
	icon(n,Rect2(336,116,56,56),id)
	n.label(407,141,row.name,22,PAPER)
	n.label(407,164,position,12,MUTED,193)
	n.block(Rect2(335,182,259,1),LINE)
	if got:
		n.label(336,203,row.tip,14,JADE,258)
		n.label(336,225,"出处  ·  "+source,12,MUTED,258)
	else:
		n.label(336,203,"寻访  ·  "+source,14,GOLD,258)
		n.label(336,225,"入手后可查看特性",12,MUTED)
	n.lines(336,250,str(row.get("lore","")),255,13,19,2,PAPER)
	var text := "已装备" if active else ("装备  ·  "+str(row.name) if got else "尚未入手")
	var allowed := got and not active
	n.but(Rect2(335,284,259,39),text,on_equip.bind(id),allowed,allowed)

# Pixel atlas for this panel, the satchel and field drops. The same native
# 14x14 motif is snapped to an integer grid at 1x, 2x and 4x, with a bounded
# tiny-size fallback. A horizontal run costs one draw call whatever its size.
const COLORS := {
	"i":Color("#17191b"), "t":Color("#536674"), "s":Color("#a4bcca"), "h":Color("#fff6d8"),
	"b":Color("#824332"), "w":Color("#d7884c"), "g":Color("#ffca66"), "r":Color("#e65333"),
	"p":Color("#8c3031"), "l":Color("#a0efef"), "c":Color("#4e9dad"), "j":Color("#5c776f"),
	"f":Color("#c0d8aa"), "v":Color("#ae88b7")
}
static var _runs := {}

static func icon(n, rect: Rect2, id: String) -> void:
	if not ART.has(id) or not rect.has_area(): return
	if not _runs.has(id):
		var data := []
		var y := 0
		for row in ART[id]:
			var x := 0
			while x < row.length():
				var ink: String = row[x]
				var end := x+1
				while end < row.length() and row[end]==ink: end+=1
				if ink!=".": data.append([x,y,end,COLORS[ink]])
				x = end
			y+=1
		_runs[id]=data
	var limit := minf(rect.size.x,rect.size.y)
	var unit := floorf(limit/14.0) if limit>=14 else limit/14.0
	var start := (rect.get_center() - Vector2.ONE*unit*7).floor()
	for run in _runs[id]:
		var pos := start + Vector2(roundf(run[0]*unit),roundf(run[1]*unit))
		var end := start + Vector2(roundf(run[2]*unit),roundf((run[1]+1)*unit))
		var dest := Rect2(pos,end-pos).intersection(rect)
		if dest.has_area(): n.block(dest,run[3])

const ART := {
	"blade_1":[
		"............i","...........ihi",".........ihhsi","........ihhsti",
		".......ihhsti","......ihhsti","...i.ihhsti","..igiihsti",
		"...igisti","...ibigi","..irbiigi",".iwbi..i","igbi",".ii"],
	"blade_2":[
		"...........iii","..........ihsi",".........ihsti","........ihsti",
		".......ihsti","......ihsti","...i.ihsti","..igiisti",
		"...igcgi","...ibighi","..ijbi.i",".igji","irbi","pi.rr"],
	"blade_3":[
		"...........ii",".........irgi","........irhgi",".......ibhgi",
		"......irhgi",".....irhgi","...iirhgi","..igirhi..pr",
		"...igwgiirp","...ipiggggi","..igpi..ip",".iwpi..pr","iggi",".ii"],
	"spear_1":[
		"...........iii","..........ihhi",".........ihsti",".........isti",
		"........igii","...prrrrgi","..rrrprgbi",".pr..rgbi",
		"....igbi","...igbi","..iwbi",".iwbi","igbi",".ii"],
	"spear_2":[
		"..........i.ii",".........iliii",".........ilcli",".......iilcci",
		"......ilghii","......iigli","......igbili",".....iwbii",
		"....iwbi","...igbi","..icbi",".icbi","ilci",".ii"],
	"spear_3":[
		"...........igi","........i.ighi",".......igighgi","........ighgi",
		".....p.igghi","...rprigwiigi","..prriggi..i","..r.igwi",
		"....iwbi","...igbi","..irbi",".irbi","igbi",".ii"],
	"heavy_1":[
		".....iii.i","....ihsiiwi","...ihstgwi","..iistiggi",
		"....iiigsti","......ihhsti",".....igiihsti","....iwbi.ihhti",
		"...iwbi...ihhi","..iwbi.....ihi",".igbi.......i","igbi",".ii",""],
	"heavy_2":[
		".....iii","....ihssi.ii","...ihstgsiwi","..ihstgggsi",
		"..isstgigstii","...iitggiissti",".....igtstshti","....iwwittshi",
		"...iwbii.ihi","..iwbi...ii",".igbi","irpi","ipi","."],
	"heavy_3":[
		"....ii....i","...ihgi..igi","..ihgwi.igi","..ihgtiggi",
		"..ihggwgigi","...igtwgiwgi","....iiwgtggi",".....igiigghi",
		"....irbi.ighi","...irbi...ihi","..igbi.....i",".iwbi","igbi",".ii"],
	"bow_1":[
		"...gg","...iwgg","...ihibwg","...i.h.ibwg",
		"...i..h..iwgi.","...i...h..iwbi","..rwgggghhggi",
		"..rpwwwgwwggi","...i...h..iwbi","...i..h..iwgi","...i.h.ibwg",
		"...ihibwg","...iwgg","...gg"],
	"bow_2":[
		"..ilci","...ichiil","....ilsslci","....is.iccsi",
		"....i.s..ilci","....i..s..ici","..llglllhhgcli",
		"..ccgcccscgcli","....i..s..ici","....i.s..ilci","....is.iccsi",
		"....ilsslci","...ichiil","..ilci"],
	"bow_3":[
		"........igi",".......igbi","......itggi",".....it.igbi",
		"....it..irgi","...it...irgi",".ighhhhhhghhsi","igwwwgwwrgwbi",
		"igbibi..irgi","...bi...irgi","..ii....igbi",".......itgi",
		"........ibi",".........i"],
	"armor_1":[
		"....ii..ii","..ijtbiibtji",".ifsjsbwsjsfi","ifjttsjjsstjfi",
		"ijfittssstifji",".iiifjjsjfiii","...ijjfjjsi","...ibbggbbi",
		"..ifsjiissji","..ijjsisjjfi","..ifjfijfsji","...iiiiiiii"],
	"armor_2":[
		"....ii..ii","...igpiipgi","..irpgppgpri",".irprpggrprpi",
		".ippwrrgprpri","irpiprgprpipri","igpiibbggippgi",
		"iiiirbbgbriiii","...irppgpri","..irpprgppbi","..igprpgrrgi",
		".igwrrpgprwgi",".iiiiiiiiiiii"],
	"armor_3":[
		"....ii..ii","...icliilci","..ilccllclci",".ilcctclctcli",
		"ilcciclctitcli","icciltlcctiici","ihciiggwwiiiil","iililccctci.il",
		"...iccctcci","..ilcctcccsi",".ilcctcccscsi",".ihllcccslhli",
		".iiilllhliii","....iiiii"],
	"armor_4":[
		"....ii..ii","..iwffiiffwi",".iggwbffbrpri","iwwbrwfbgrppri",
		"iwwipwbgfrijji","igbibrgbpwifji","iffibwbgpwiffi",".iiibgggbbiii",
		"...iggbgppi","...iggpgpri","...iffbgffi","...iiiiiiii"],
	"armor_5":[
		"...iii..iii","..ihhsiishhi",".ihhshhshhhsi",".isvshhshsvsi",
		"ittvsstssttvsi","isvitstsltivti","ihsittslstishi","iiiitsslttiiii",
		"...itvsttvi","..itvststtvi","..itsvttsvti","..ihshsshshi",
		".ihhshhshhhsi",".iiiiiiiiiiii"],
	"armor_6":[
		"...iii..iii","..igrgiigrgi",".iggrrggrrggi","igwwigrwgiwwgi",
		"igrigsggsgrigi",".iiirgssgriii","...iggwgggi","...ibbggbbi",
		"..irgwggwgri","..iggbggbgwi","..igrggggrgi",".igpgbiibgpgi",
		".iggii..iiggi","..ii......ii"],
	"heal":[
		".....h..s","...s..h..h","..h..h..s","...s..s....ig",
		".....iiii.ig","..iiihhhhiwi",".ihhhgfhhphhi","ihhfhhrhhhghhi",
		"isccccccccccti",".ishsshhsshti","..isssccssti","...ittsssti",
		"....iiiiii","....issssi"],
	"rage":[
		"..........igi",".........igbi",".ig.....iwi",".iwbii.iwi",
		"..ibgggggggi",".ighhhhhhhwgi","igwhhhwhhwgwgi","irgwhhhhggwgpi",
		"iprgwwggwgprpi","irgprrrprrpgpi","igrwgrwgrwgrgi",".igppppppppgi",
		"..iggggggggi","...iiiiiiii"],
	"frost":[
		".....icli",".....icli","...iillllii","..ilccccccli",
		"..ilhhclhhci","..ilcchhclci","..ilhhclhhci","..ilcchhclci",
		"..ilhhclhhci","..illlllllci","...iiicliii",".....icli",
		"....ilccli","....ic.i.i"],
	"flame":[
		".....igwi",".....igwi","...iiggggii","..igwwwwwwgi",
		"..ighgrgggwi","..iggrprggwi","..igrphgrgwi","..igprhhpgwi",
		"..iggrrrggwi","..igggggggwi","...iiigwiii",".....irpi",
		"....irprpi","....ip.i.i"],
	"ward":[
		"......iii",".....igggi","....iggwgi","...iigwgii",
		"..igggggwggi",".ighhffhgwwgi","iggggggggggggi","ibwwwwwwwwwbbi",
		"irrrrrrrrrrrpi","irhrrhhrrhrrpi","irhrrhrrrhrrpi","irhhhhhhhhrrpi",
		"ippppppppppppi",".iiiiiiiiiiii"]
}
