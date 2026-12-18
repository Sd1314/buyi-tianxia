extends RefCounted
## A free school selector, never connected to a save slot. All four routes
## go through the ordinary combat simulation and its hit-confirm check.
const Forms = preload("res://combat/weapon_forms.gd")
const Training = preload("res://systems/arcade_training.gd")
const GOLD := Color("#ffcf82")
const PAPER := Color("#fff0cd")
const TEAL := Color("#a8e6d1")
const NAMES := ["刀剑","长枪","重兵","弓弩"]
const USES := ["前后受夹，回身横扫。","挑起小兵，跳起接两击。","砸地重削前排架势。","撤步分射，穿透三路敌兵。"]
const TINTS := [Color("#64402d"),Color("#274743"),Color("#503437"),Color("#304354")]

static func render(n, choose: Callable, back: Callable) -> void:
	n.backcloth("fort",0.65)
	n.head("校场   /   选兵试招","四兵连式","不限装备  ·  不写入存档")
	n.panel(Rect2(26,79,588,42))
	n.centered(Rect2(30,81,580,18),"普攻命中后再按 · 打空或格挡就从第一段起手",13,GOLD)
	n.centered(Rect2(30,101,580,18),"第四段挑空 → 手动跳 → 空中普攻 → 武技 → 落地绝技",12,PAPER)
	for i in 4:
		var school: String = Forms.WEAPONS[i]
		var row := Forms.data(school)
		var x := 26+(i%2)*299
		var y := 131+(i/2)*89
		n.but(Rect2(x,y,289,80),"",choose.bind(school),not row.is_empty())
		n.block(Rect2(x+2,y+2,101,76),TINTS[i])
		n.block(Rect2(x+103,y+2,1,76),Color("#927858"))
		# Preview the same character, form and timing as in the fight.
		var phase := fposmod(float(n.t)*0.61+i*0.29,1.54)
		var delay := float(row.get("delay",0.1))
		var length := delay+float(row.get("recovery",0.3))
		n.actor(Vector2(x+44,y+72),"hero","skill_a" if phase<length else "idle",phase,1,
			{"weapon":school,"form_active":school,"wind_max":delay,"pose_len":length,"scale":0.86})
		n.label(x+114,y+32,NAMES[i]+" · "+str(row.get("name","未载入")),17,GOLD,169)
		n.label(x+114,y+59,USES[i],12,PAPER,169)
	n.but(Rect2(26,309,112,43),"回标题",back)
	n.centered(Rect2(148,309,465,43),"格挡不算命中。遇盾兵，绕背或等他出招后再接。",13,PAPER)

static func _valid(school: String) -> String:
	return school if school in Forms.WEAPONS else "blade"

static func tune(profile: Dictionary, school: String) -> void:
	Training.tune(profile)
	profile.weapons=[_valid(school)]
	profile.auto_attack=false

static func stage(school: String) -> Dictionary:
	var w := _valid(school)
	# First contact is in reach from spawn. The next formation makes each
	# school's geometry useful. Finish on a guard with an unarmoured partner.
	var second := [{"id":"bandit","x":560,"y":251,"hp":106}]
	match w:
		"blade": second.append({"id":"bandit","x":441,"y":264,"hp":76})
		"spear": second.append({"id":"bandit","x":617,"y":257,"hp":82})
		"heavy": second.append({"id":"brute","x":594,"y":273,"hp":104})
		"bow": second.append({"id":"bandit","x":670,"y":214,"hp":76})
	return {
		"id":"arc_practice","title":"四兵连式 · "+str(Forms.data(w).get("name","校场")),
		"chapter":0,"theme":"fort","solo":true,"objective":"clear","form_school":w,
		"width":1200,"start":210,"start_y":255,"exit":0,"triggers":[0,505,883],
		"waves":[[{"id":"bandit","name":"陪练 · 接招","x":257,"y":255,"hp":250}],
			second,[{"id":"bandit","x":936,"y":247,"hp":105},{"id":"shield","x":1013,"y":265,"hp":126}]]
	}
