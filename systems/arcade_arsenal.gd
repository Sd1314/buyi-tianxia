extends RefCounted
## Named relics are sidegrades over the existing schools and forged equipment.
## Save stable IDs only. A relic never unlocks a school or occupies a charm slot.
const SCHOOLS := ["blade", "spear", "heavy", "bow"]

const GEAR := {
	"blade_1": {"name":"破仓刀", "kind":"weapon", "school":"blade", "trait":"finisher_break",
		"tip":"普攻第四式削韧+35%", "lore":"众人都在等粮官的钥匙。有人等不及了。"},
	"blade_2": {"name":"听更剑", "kind":"weapon", "school":"blade", "trait":"parry_energy",
		"tip":"弹反成功额外回气10", "lore":"更夫说，敲早了不算，敲晚了白敲。"},
	"blade_3": {"name":"孤城刃", "kind":"weapon", "school":"blade", "trait":"last_duel",
		"tip":"生命≤40%时直击首领增伤20%", "lore":"城头只剩一面旗。风大，倒像来了千军。"},
	"spear_1": {"name":"望乡枪", "kind":"weapon", "school":"spear", "trait":"reach",
		"tip":"地面普攻距离+14", "lore":"离家三千里，能近一尺是一尺。"},
	"spear_2": {"name":"分潮矛", "kind":"weapon", "school":"spear", "trait":"push",
		"tip":"二、三式判定加宽9，击退增强", "lore":"河只肯让出一条窄路。船夫说，够了。"},
	"spear_3": {"name":"鸣雷枪", "kind":"weapon", "school":"spear", "trait":"charged_break",
		"tip":"蓄力重击削韧+35%", "lore":"乡亲听见雷声，头一件事还是收衣裳。"},
	"heavy_1": {"name":"开垒斧", "kind":"weapon", "school":"heavy", "trait":"guard_pressure",
		"tip":"直击有韧性目标时削韧+18%", "lore":"乡亲请铁叔题两个字。铁叔题了个「让」。"},
	"heavy_2": {"name":"地鸣锤", "kind":"weapon", "school":"heavy", "trait":"slam",
		"tip":"空中第二击伤害+30%", "lore":"地动那日，全村的枣都熟了。"},
	"heavy_3": {"name":"收秋斧", "kind":"weapon", "school":"heavy", "trait":"execute",
		"tip":"破防追击追加1倍攻击伤害", "lore":"庄稼人知道，最后一垄最费劲。"},
	"bow_1": {"name":"追燕弓", "kind":"weapon", "school":"bow", "trait":"quick_arrow",
		"tip":"箭速+25%", "lore":"燕子捎了封家书。比官驿早了三天。"},
	"bow_2": {"name":"寒渡弓", "kind":"weapon", "school":"bow", "trait":"chill",
		"tip":"命中减速25%持续1.5秒，首领减半", "lore":"桥早拆了。天一冷，河自己又搭了一座。"},
	"bow_3": {"name":"穿营弩", "kind":"weapon", "school":"bow", "trait":"pierce",
		"tip":"普攻箭可贯穿敌人", "lore":"军报上说破营三座。有两座是厨房。"},
	"armor_1": {"name":"百衲甲", "kind":"armor", "school":"", "trait":"guard",
		"tip":"受到的伤害-8%", "lore":"娘说还差一块。你低头看看，补丁上又打了补丁。"},
	"armor_2": {"name":"渡火衣", "kind":"armor", "school":"", "trait":"fire_resist",
		"tip":"受到的地火伤害-50%", "lore":"灶前的老伙夫不怕火，就怕又少一个饭碗。"},
	"armor_3": {"name":"流云袍", "kind":"armor", "school":"", "trait":"dodge_energy",
		"tip":"完美闪避额外回气10", "lore":"走得快，连影子都追不上来讨账。"},
	"armor_4": {"name":"百家袄", "kind":"armor", "school":"", "trait":"vitality",
		"tip":"生命上限+12%", "lore":"左袖是柳溪的，右袖是安平的。都是家。"},
	"armor_5": {"name":"踏雪裘", "kind":"armor", "school":"", "trait":"slow_resist",
		"tip":"冰缓时长-60%", "lore":"朔州人送的。说等春来再还，没说哪年。"},
	"armor_6": {"name":"归人甲", "kind":"armor", "school":"", "trait":"last_stand",
		"tip":"生命≤35%时受伤-25%", "lore":"内衬只绣了四个字：留了晚饭。"},
}

# The battlefield owns usage and charges. One-shots never go into arsenal_owned.
const ITEMS := {
	"heal": {"name":"热粥", "kind":"item", "school":"", "trait":"heal",
		"tip":"恢复30%生命并解除冰缓", "lore":"锅底还热。"},
	"rage": {"name":"战鼓", "kind":"item", "school":"", "trait":"rage",
		"tip":"恢复40气力", "lore":"听，营门那边应了一声。"},
	"frost": {"name":"寒符", "kind":"item", "school":"", "trait":"frost",
		"tip":"周围敌人减速40%持续3秒，首领减半", "lore":"从朔州带回来的一点冬天。"},
	"flame": {"name":"火符", "kind":"item", "school":"", "trait":"flame",
		"tip":"前方落火两次，每次0.9倍攻击伤害", "lore":"朱砂画的是个灶字。"},
	"ward": {"name":"护印", "kind":"item", "school":"", "trait":"ward",
		"tip":"护体3秒，减伤53%", "lore":"印上是全村人的手印。"},
}

## Migrate an old save in place. Keep acquisition order, not dictionary order,
## so a damaged selection falls back to the first find, never an unowned one.
static func sanitize(state: Dictionary) -> Dictionary:
	var owned := []
	var weapons := {}
	var armor := ""
	var saved: Variant = state.get("arsenal_owned")
	if saved is Array:
		for id in saved:
			if not id is String or not GEAR.has(id) or id in owned:
				continue
			owned.append(id)
			var gear: Dictionary = GEAR[id]
			if gear.kind == "weapon":
				if not weapons.has(gear.school):
					weapons[gear.school] = id
			elif armor.is_empty():
				armor = id
	var slots: Variant = state.get("arsenal_weapons")
	if slots is Dictionary:
		for school in weapons:
			var id: Variant = slots.get(school)
			if id is String and id in owned and GEAR[id].school == school:
				weapons[school] = id
	var worn: Variant = state.get("arsenal_armor")
	if worn is String and worn in owned and GEAR[worn].kind == "armor":
		armor = worn
	state.arsenal_owned = owned
	state.arsenal_weapons = weapons
	state.arsenal_armor = armor
	return state

static func owns(state: Dictionary, id: String) -> bool:
	var owned: Variant = state.get("arsenal_owned")
	return GEAR.has(id) and owned is Array and id in owned

## Only a newly acquired treasure returns true. A replay does not alter choices.
static func grant(state: Dictionary, id: String) -> bool:
	if not GEAR.has(id) or owns(state, id):
		return false
	sanitize(state)
	state.arsenal_owned.append(id)
	var gear: Dictionary = GEAR[id]
	if gear.kind == "weapon":
		if not state.arsenal_weapons.has(gear.school):
			state.arsenal_weapons[gear.school] = id
	elif state.arsenal_armor == "":
		state.arsenal_armor = id
	return true

static func equip(state: Dictionary, id: String) -> bool:
	if not owns(state, id):
		return false
	sanitize(state)
	var gear: Dictionary = GEAR[id]
	if gear.kind == "weapon":
		state.arsenal_weapons[gear.school] = id
	else:
		state.arsenal_armor = id
	return true

# Query helpers are read-only even when called on a pre-arsenal save.
static func selected_weapon(state: Dictionary, school: String) -> String:
	var slots: Variant = state.get("arsenal_weapons")
	if school not in SCHOOLS or not slots is Dictionary:
		return ""
	var id: Variant = slots.get(school)
	if id is String and owns(state, id) and GEAR[id].school == school:
		return id
	return ""

static func selected_armor(state: Dictionary) -> String:
	var id: Variant = state.get("arsenal_armor")
	if id is String and owns(state, id) and GEAR[id].kind == "armor":
		return id
	return ""

static func equipped(state: Dictionary, school: String) -> Dictionary:
	return {"weapon":selected_weapon(state, school), "armor":selected_armor(state)}
