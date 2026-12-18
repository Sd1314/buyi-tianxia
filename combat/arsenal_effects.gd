extends RefCounted
## Battle-only sidegrades. The campaign owns purchases, charges and saving;
## this code cannot charge inventory, unlock a school, or learn a skill.
const Catalog = preload("res://systems/arcade_arsenal.gd")
const FIRE_RX := 91.0
const FIRE_RY := 43.0
const FIRE_OFFSET := 77.0
const FROST_RX := 180.0
const FROST_RY := 71.0

static func _slot(profile: Dictionary, school: String) -> String:
	var loadout: Variant = profile.get("arsenal_loadout")
	if not loadout is Dictionary: return ""
	var arms: Variant = loadout.get("weapons")
	var id: Variant = loadout.get("armor") if school.is_empty() else (arms.get(school) if arms is Dictionary else "")
	if not id is String or not Catalog.GEAR.has(id): return ""
	return id if Catalog.GEAR[id].school == school else ""

static func armor(profile: Dictionary) -> String:
	return _slot(profile,"")

static func select(p: Dictionary, profile: Dictionary) -> void:
	p.arsenal_weapon = _slot(profile,p.weapon)
	p.arsenal_trait = Catalog.GEAR.get(p.arsenal_weapon,{}).get("trait","")
	if p.arsenal_trait == "reach": p.reach += 14

## Capture the relic at wind-up: an arrow released before 换武 keeps its
## own properties, never a newly equipped melee bonus. All delays, recovery
## and cancel frames stay identical to the corresponding unadorned school.
static func swing(p: Dictionary, atk: Dictionary) -> void:
	atk.arsenal_weapon = p.arsenal_weapon
	atk.arsenal_trait = p.arsenal_trait
	match p.arsenal_trait:
		"finisher_break":
			if atk.action=="attack" and p.combo==4: atk["break"] *= 1.35
		"reach":
			if atk.action=="attack": atk.reach += 14.0
		"push":
			if atk.action=="attack" and p.combo in [2,3]:
				atk.lane += 9.0
				atk.push = 139.0 if p.combo==2 else 154.0
		"charged_break":
			if atk.action=="heavy": atk["break"] *= 1.35
		"guard_pressure":
			atk["break"] *= 1.18
		"slam":
			if atk.action=="air_attack" and p.air_combo==2: atk.power *= 1.30

static func defense(p: Dictionary, source: Dictionary) -> float:
	match p.arsenal_armor:
		"armor_1": return .92
		"armor_2":
			# A cut from a fire thrower is not fire. Check the actual patch.
			if source.get("hazard","")=="fire": return .50
		"armor_6":
			if p.hp*100 <= p.max_hp*35: return .75
	return 1.0

## Cold changes footwork, not attack wind-ups, red cues or airborne physics.
## The stronger status wins; neither can freeze an enemy or stack slows.
static func stride(f: Dictionary) -> float:
	var loss := .40 if f.arsenal_frost>0 else .25 if f.arsenal_chill>0 else .0
	return 1.0-loss*(.5 if f.boss else 1.0)

static func cold(b, f: Dictionary, charm: bool) -> void:
	if f.static or f.hp<=0: return
	var draw: bool = charm or (f.arsenal_chill<=0 and f.arsenal_frost<=0)
	if charm: f.arsenal_frost = 3.0
	else: f.arsenal_chill = 1.5
	if draw:
		b._signal("burst",f.x,f.y,"",0,"cold",{"friendly":true,"target":f.uid,"z":f.z,
			"reach":27.0,"lane":12.0,"source":"frost" if charm else "bow_2"})

static func _fire_x(b) -> float:
	return clampf(b.player.x+FIRE_OFFSET*b.player.face,16,b.width-16)

static func _target(b, f: Dictionary, frost: bool) -> bool:
	if f.hp<=0 or f.inv>0: return false
	if frost:
		if f.static or f.arsenal_frost>0: return false
		return Vector2((f.x-b.player.x)/FROST_RX,(f.y-b.player.y)/FROST_RY).length_squared()<=1.0
	return f.z<=18 and Vector2((f.x-_fire_x(b))/FIRE_RX,(f.y-b.player.y)/FIRE_RY).length_squared()<=1.0

static func item_block(b, id: String) -> String:
	var p: Dictionary = b.player
	if not Catalog.ITEMS.has(id): return "行囊里没有此物"
	if p.is_empty() or b.won or b.lost or p.hp<=0: return "战斗已结束"
	if p.arsenal_cd>0: return "行囊冷却中"
	if p.stun>0 or p.rolling>0: return "站稳再用"
	match id:
		"heal":
			if p.hp>=p.max_hp and p.slow_time<=0: return "体力已满"
			if p.pot_cd>0: return "刚喝过药汤"
		"rage":
			if p.energy>=p.max_energy: return "气力已满"
		"ward":
			if p.ward>0: return "护体尚在"
		"frost","flame":
			if id=="flame":
				for patch in b.hazards:
					if patch.source=="arsenal_flame": return "火符尚未散尽"
			for foe in b.enemies:
				if _target(b,foe,id=="frost"): return ""
			return "靠近未受寒符影响的敌兵" if id=="frost" else "面向近处的敌人"
		_: return "不能使用"
	return ""

static func use_item(b, id: String) -> bool:
	if not item_block(b,id).is_empty(): return false
	var p: Dictionary = b.player
	var amount := 0
	var name_: String = Catalog.ITEMS[id].name
	match id:
		"heal":
			var old_hp: int = p.hp
			b._heal(.30,name_)
			p.pot_cd = 1.0
			amount = p.hp-old_hp
		"rage":
			var before: float = p.energy
			b._gain(40,0)
			amount = roundi(p.energy-before)
			b._signal("burst",p.x,p.y-27,"",0,"charge",{"friendly":true,"reach":32,"lane":21,"source":id})
		"ward":
			p.ward = 3.0
		"frost":
			for foe in b.enemies:
				if _target(b,foe,true):
					cold(b,foe,true)
					amount += 1
		"flame":
			# Same bounded ellipse for preview, pulses, and target validation.
			# A .90s lifetime covers exactly two .62s pulses at 120 Hz.
			b._hazard(_fire_x(b),p.y,FIRE_RX,FIRE_RY,.14,p.attack*.90,"fire",true,6.0,.90,"arsenal_flame")
	p.arsenal_cd = 1.0
	b._signal("arsenal_item",p.x,p.y,name_,amount,id,{"face":p.face,"z":p.z,"source":"arsenal"})
	return true
