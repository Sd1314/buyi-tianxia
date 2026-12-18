extends RefCounted

## Defaults only. All actor coordinates are ground anchors in a 640 x 360 view.
## Enemy damage, guard, movement, scaling and actions have separate knobs.
const FIGHTERS = {
	#            title      art      hp  speed  poise dmg    tell sequence (last entry: phase II splice)
	"bandit":   ["黑风喽啰", "blade", 64,  54,   0,   8,  ["cut","cut","rush"]],
	"archer":   ["山弓客",   "bow",   34,  46,   0,   7,  ["arrow","arrow","cut"]],
	"fire":     ["掷火贼",   "heavy", 39,  52,   0,   8,  ["ember","cut","ember"]],
	"brute":    ["山寨力士", "heavy", 86,  36,  38,  13,  ["slam","cut","sweep"]],
	"wolf":     ["灰脊狼",   "blade", 29, 100,   0,   6,  ["pounce","nip"]],
	"scout":    ["短刀游哨", "blade", 56,  90,   0,   8,  ["nip","retreat","rush"]],
	"shield":   ["县衙盾役", "blade", 73,  48,  42,  10,  ["bash","cut"]],
	"spear":    ["郡府枪卒", "spear", 69,  53,  37,  10,  ["stab","cut"]],
	"crossbow": ["连弩手",   "bow",   49,  43,   0,  10,  ["volley","arrow"]],
	"captain":  ["牙门都伯", "blade", 94,  54,  52,  12,  ["rally","rush","sweep"]],
	"healer":   ["符水使",   "bow",   44,  46,   0,   6,  ["mend","arrow"]],
	"fanatic":  ["黄帻义众", "blade", 68,  62,   0,   8,  ["cut","rush","nip"]],
	"monk":     ["执幡道徒", "spear", 71,  42,  26,   9,  ["seal","stab","seal"]],
	"raider":   ["涉水悍卒", "heavy", 79,  60,  25,  11,  ["hook","cut","slam"]],
	"rider":    ["朔州骑卒", "spear", 87,  85,  39,  11,  ["ride","stab","retreat"]],
	"lancer":   ["白马亲卫", "spear", 92,  69,  48,  12,  ["flurry","stab","ride"]],
	"frost":    ["塞上猎手", "bow",   58,  55,   0,   9,  ["frost","volley","retreat"]],
	"assassin": ["夜行刺客", "blade", 61,  94,  22,  10,  ["shadow","nip","rush"]],
	"elite":    ["梁氏虎贲", "blade", 85,  65,  45,  11,  ["counter","rush","sweep"]],
	"hammer":   ["破垒重甲", "heavy",121,  37,  65,  14,  ["quake","slam","bash"]],
	"banner":   ["传令旌旗", "spear", 65,   0,  38,   7,  ["rally","seal"]],
	"guard":    ["宫门铁卫", "spear",106,  51,  63,  12,  ["bash","stab","counter"]],
	"duelist":  ["游剑士",   "blade", 81,  79,  23,  10,  ["counter","flurry","retreat"]],
	"cart":     ["攻城车",   "bow",   93,   0,  34,  12,  ["ballista","ember"]],
	"trap":     ["地刺机关", "heavy", 34,   0,   0,   9,  ["spikes"]],
	"poqi":     ["跛脚七",   "blade",174,  52,  83,  10,  ["cut","rush","sweep"],["sweep","rush","cut","hook"]],
	"xiongba":  ["熊霸",     "heavy",314,  45,  83,  14,  ["slam","sweep","bash"],["quake","sweep","rush","slam"]],
	"tugang":   ["屠刚",     "heavy",216,  55,  61,  12,  ["bash","hook","sweep"],["rush","slam","bash"]],
	"qian":     ["钱满仓",   "bow",  166,  54,  37,   8,  ["coin","rally","arrow"],["coin","retreat","volley"]],
	"hanbao":   ["韩宝",     "spear",316,  48,  69,  11,  ["altar","seal","sweep","stab"],["altar","storm","ride","seal"]],
	"lvxiao":   ["吕骁",     "spear",392,  80,  81,  13,  ["ride","stab","counter","retreat"],["flurry","ride","sweep","stab"]],
	"xiangmeng":["项猛",     "heavy",476,  42, 119,  16,  ["quake","slam","rush"],["quake","hook","slam","sweep"]],
	"cuixuan":  ["崔玄",     "bow",  374,  57,  74,  11,  ["walls","seal","volley"],["storm","walls","shadow","coin"]],
	"liang":    ["梁崇",     "blade",445,  70,  88,  13,  ["counter","rush","sweep","coin"],["flurry","shadow","sweep","ride"]],
	"final":    ["梁崇",     "blade",631,  73, 104,  14,  ["counter","ride","sweep","walls"],["storm","shadow","flurry","quake","ride","sweep"]]
}
# Range tracks the full telegraph, not just the end point of a dash.
#                      x   half-y wind  rec   power  red?  label        dash
const MOVES = {
	"cut":      [ 53, 23, .51, .88, 1.00, true,  "斜斩",   0],
	"nip":      [ 47, 18, .35, .63,  .82, true,  "扑咬",   0],
	"bash":     [ 77, 27, .67, .93, 1.16, false, "盾撞",  40],
	"sweep":    [ 95, 39, .78,1.10, 1.31, false, "横扫",   0],
	"slam":     [ 77, 24, .83,1.26, 1.49, true,  "劈山",   0],
	"rush":     [140, 18, .61, .86, 1.01, true,  "奔袭", 112],
	"pounce":   [131, 21, .62, .80, 1.00, false, "扑身", 118],
	"stab":     [102, 16, .53, .82, 1.08, true,  "直刺",  46],
	"flurry":   [122, 16, .52, .83,  .88, true,  "连环刺", 66],
	"ride":     [236, 19, .79,1.13, 1.32, true,  "踏雪", 214],
	"hook":     [102, 24, .59, .81,  .92, true,  "勾回",   0],
	"counter":  [ 79, 21, .75, .88, 1.18, true,  "回马",  42],
	"retreat":  [151, 23, .39, .43,  .80, false, "退步", -85],
	"arrow":    [272, 21, .67,1.20, 1.00, false, "穿柳",   0],
	"volley":   [266, 58, .88,1.55,  .88, false, "三连弩", 0],
	"ballista": [352, 19,1.14,1.92, 1.42, false, "绞弦",   0],
	"frost":    [242, 30, .80,1.48, 1.04, false, "寒星",   0],
	"ember":    [226, 68, .66,1.29, 1.02, false, "火罐",   0],
	"rally":    [292, 96, .94,1.40,  .00, false, "号令",   0],
	"mend":     [272, 94, .95,1.60,  .00, false, "符水",   0],
	"seal":     [258, 86, .64, .93, 1.11, false, "点符",   0],
	"spikes":   [ 42, 21, .56,1.74, 1.15, false, "地刺",   0],
	"shadow":   [222, 74, .57, .84, 1.06, false, "瞬影",   0],
	"quake":    [139, 48, .87,1.22, 1.32, false, "震地",   0],
	"coin":     [240, 86, .76,1.31,  .91, false, "散钱",   0],
	"altar":    [246, 92, .79,1.37, 1.00, false, "立坛",   0],
	"storm":    [263, 96, .88,1.16, 1.08, false, "八门",   0],
	"walls":    [272, 94, .89,1.03, 1.22, false, "封门",   0]
}

# Keep move IDs stable for the collision, art and sound code. The soldiers
# below have their own startup and punish windows rather than borrowing a
# commander's variant. For dash moves, reach must fit within travel + the
# 56 px (stab/flurry) or 37 px (all others) contact check in _dash_enemy.
# A move's travel is shared with MOVES so the ground cue stays exact.
const FIELD_MOVES := {
	"bandit": {
		"cut":     [ 59, 21, .46, .83,  .97, true,  "斜斩",    0],
		"rush":    [140, 17, .67, .98, 1.04, true,  "抢步斩",112]
	},
	"scout": {
		"nip":     [ 53, 17, .39, .66,  .86, true,  "快切",    0],
		"rush":    [140, 16, .56, .93, 1.02, true,  "折返斩",112]
	},
	"fanatic": {
		"nip":     [ 52, 18, .42, .69,  .88, true,  "短劈",    0]
	},
	"shield": {
		"bash":    [ 77, 24, .72,1.16, 1.18, false, "横盾撞", 40],
		"cut":     [ 60, 20, .47, .91,  .97, true,  "盾侧斩",  0]
	},
	"spear": {
		"stab":    [102, 15, .55,1.06, 1.12, true,  "探步刺", 46],
		"cut":     [ 65, 22, .48, .85,  .87, true,  "横架",    0]
	},
	"archer": {
		"arrow":   [282, 24, .77,1.08, 1.00, false, "定弦",    0],
		"cut":     [ 58, 19, .50,1.04,  .77, true,  "推离",    0]
	},
	"crossbow": {
		"volley":  [266, 53, .96,1.46,  .88, false, "三连弩",  0],
		"cut":     [ 58, 19, .50,1.04,  .77, true,  "推离",    0]
	}
}

# Recoveries are the first punishable frames AFTER travel/secondary strike.
# Give large commitments a visible opening without changing damage or HP.
const BOSS_PUNISH_CUE := ["cut","nip","stab","flurry","ride","hook","rush","sweep","slam","bash","counter"]

static func boss_recovery(action: String, difficulty: int) -> float:
	var base := .38
	match action:
		"retreat": return .0
		"slam","quake","ride","sweep": base = .65
		"storm","walls","altar": base = .56
		"flurry","counter","rush","hook","bash": base = .50
	return base + [.06,.0,-.05][clampi(difficulty,0,2)]

static func move_for(id: String, action: String) -> Array:
	if FIELD_MOVES.has(id) and FIELD_MOVES[id].has(action):
		return FIELD_MOVES[id][action]
	return MOVES[action]

# Pure selection, run only before committing the tell. Crossing a threshold
# during startup must never retarget the move or change its collision lane.
static func action_for(f: Dictionary, target: Dictionary, action: String, left := 36.0, right := INF) -> String:
	var dx := float(target.x - f.x)
	var gap := absf(dx)
	match f.id:
		"archer","crossbow","scout":
			# A ranged fighter may disengage once but can be cornered.
			# Last committed action, not a tick timer, prevents repeated hops.
			var room := float(f.x)-left if dx>0 else right-float(f.x)
			var can_retreat: bool = room>=85.0 and f.action!="retreat" and absf(dx)>1.0
			if f.id=="scout":
				if action=="retreat" and (not can_retreat or gap>72.0):
					return "rush" if gap>72.0 else "nip"
				if action=="nip" and gap>93.0 and f.sequence>0:
					return "rush"
				return action
			if gap<65.0:
				return "retreat" if can_retreat else "cut"
			return "arrow" if action=="cut" else action
		"spear":
			return "cut" if gap<=59.0 else "stab"
		"shield":
			return "bash" if gap>54.0 else action
		"bandit":
			if gap>85.0 and f.sequence>0:
				return "rush"
	return action

const ALLIES = ["","石大牛","柳青禾","顾怀安","苏宛","秦铁","马六","阿蛮","周重山","沈青","裴元","墨羽","鹿鸣"]
const FRIEND = {
	"石大牛":["heavy","挡在前头",65,1.17,1.03],
	"柳青禾":["bow","落羽",195,.80,.87],
	"顾怀安":["blade","持节",157,.58,.93],
	"苏宛":["bow","续命针",143,.52,1.04],
	"秦铁":["heavy","机弩",72,1.01,.96],
	"马六":["bow","识途",174,.72,.77],
	"阿蛮":["blade","双燕",62,.71,.51],
	"周重山":["spear","旧袍",97,.89,.91],
	"沈青":["bow","定风曲",184,.60,.83],
	"裴元":["spear","破阵",113,1.02,.86],
	"墨羽":["bow","木鸢",182,.79,.85],
	"鹿鸣":["blade","归林",94,1.10,.73]
}
const PAIRS = {
	"1+7":"蛮牛冲撞", "2+6":"追猎", "3+8":"背水阵", "4+9":"清心曲", "10+11":"机关枪阵",
	"1+2":"围山猎", "5+11":"百炼飞轮", "3+5":"百工同心", "1+4":"同甘共苦"
}
# reach, lane half-width, wind, recovery (full duration rounded at 120hz), power, break, movement
const SCHOOLS = {
	"blade":[ 68,25,.072,.208,1.00, 8,166,"旋锋","回风斩","三折柳"],
	"spear":[108,17,.100,.235,1.04,10,158,"突阵","雨打芭蕉","远贯"],
	"heavy":[ 76,33,.179,.297,1.62,18,141,"崩岩","震八方","碎甲"],
	"bow":  [290,20,.092,.209, .86, 6,174,"贯云","百羽","飞絮"]
}
const IDS = {"跛脚七":"poqi","黑风寨主":"xiongba","县尉":"qian","铁面客·屠刚":"tugang","白马枪":"lvxiao","梁崇（终）":"final","梁崇（最终）":"final","liangchong":"liang","qianmancang":"qian","boss":"xiongba","soldier":"spear","sword":"bandit","thief":"scout","berserker":"fanatic","archers":"archer","horse":"rider","beast":"wolf","engine":"cart","shaman":"monk","officer":"captain","axe":"brute"}
const ARM_ALIASES = {"刀":"blade","刀剑":"blade","剑":"blade","柴刀":"blade","sword":"blade","dao":"blade","枪":"spear","长枪":"spear","pole":"spear","qiang":"spear","重兵":"heavy","斧":"heavy","锤":"heavy","axe":"heavy","hammer":"heavy","弓":"bow","弓弩":"bow","弩":"bow","archer":"bow"}
const FRIEND_IDS = ["","daniu","qinghe","huaian","suwan","qintie","maliu","aman","zhongshan","shenqing","peiyuan","moyu","luming"]

static func enemy_id(raw, chapter: int = 0) -> String:
	var s := str(raw).strip_edges().to_lower()
	if s == "梁崇" or s == "liangchong":
		return "final" if chapter >= 6 else "liang"
	if FIGHTERS.has(s):
		return s
	if IDS.has(s):
		return IDS[s]
	for k in FIGHTERS:
		if s == FIGHTERS[k][0]:
			return k
	return "bandit"

static func partner(raw) -> String:
	if raw is Dictionary:
		return partner(raw.get("name",raw.get("id","")))
	var s := str(raw).strip_edges()
	if FRIEND.has(s):
		return s
	var n := int(s) if s.is_valid_int() else FRIEND_IDS.find(s.to_lower())
	if n < 1 and (s.begins_with("p") or s.begins_with("c")):
		n = s.substr(1).to_int()
	return ALLIES[n] if n > 0 and n < ALLIES.size() else ""

static func arm(raw) -> String:
	var s := str(raw).to_lower()
	if s.is_valid_int():
		var n := int(s)
		return ["blade","spear","heavy","bow"][clampi(n,0,3)]
	return ARM_ALIASES.get(s,s if SCHOOLS.has(s) else "blade")

static func bond_name(a: String,b: String) -> String:
	var x := ALLIES.find(a)
	var y := ALLIES.find(b)
	if x < 1 or y < 1 or x == y:
		return ""
	if x == 12 or y == 12:
		return "山河归心"
	return PAIRS.get("%s+%s" % [mini(x,y),maxi(x,y)],"")
