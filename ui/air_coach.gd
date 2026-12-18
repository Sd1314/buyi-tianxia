extends RefCounted
## Session only. This observes battle facts; never injects input, stops time,
## changes enemy stats or serializes progress into the campaign.
const PAPER := Color("#fff0cd")
const GOLD := Color("#ffcf82")
const TEAL := Color("#a8e6d1")
const LABELS := ["挑空","追跳","追斩","空中武技","落地绝技"]
var target := 0
var done := 0
var completed := 0
var best := 0
var success_until := 0.0

func reset() -> void:
	target = 0
	done = 0
	completed = 0
	best = 0
	success_until = 0.0

func _advance(step: int) -> void:
	done = step
	best = maxi(best,step)

func _clear() -> void:
	target = 0
	done = 0

func observe(b) -> void:
	var p: Dictionary = b.player
	var air := _in_air(p)
	for e: Dictionary in b.events:
		match str(e.get("type","")):
			"player_hit":
				_clear()
			"hurt":
				if str(e.get("target",""))=="hero": _clear()
			"launch":
				var uid := int(e.get("target",0))
				if uid>0 and int(p.get("jump_target",0))==uid:
					target = uid
					_advance(1)
			"jump":
				if done==1 and target==int(e.get("target",0)): _advance(2)
			"hit":
				if str(e.get("source",""))!="hero" or int(e.get("target",0))!=target or int(e.get("amount",0))<=0: continue
				if done==2 and e.get("action","")=="air_attack" and int(e.get("air_combo",0))==1 and int(p.get("sky_uid",0))==target:
					_advance(3)
				elif done==3 and e.get("action","")=="air_attack" and int(e.get("air_combo",0))==2 and int(p.get("sky_land",0))==target:
					_advance(4)
			"terrain":
				if done==4 and e.get("id","")=="chain_link" and e.get("text","")=="落地接技":
					_advance(5)
					completed+=1
					success_until=float(b.clock)+1.45
					target=0
	if done==5:
		if float(b.clock)>=success_until: _clear()
	elif done==4:
		if not air and p.get("bridge_kind","")!="landing": _clear()
	elif done in [2,3]:
		if not air or int(p.get("jump_target",0))!=target: _clear()
	elif done==1:
		if float(p.get("jump_window",0))<=0 or int(p.get("jump_target",0))!=target: _clear()

static func _in_air(p: Dictionary) -> bool:
	return float(p.get("z",0.0))>0.0 or float(p.get("vz",0.0))>0.0

static func _key(device: String,touch: String,key: String,pad: String) -> String:
	if device=="pad": return touch+"（"+pad+"）"
	if device=="touch": return "「"+touch+"」"
	return touch+"（"+key+"）"

# Usable in campaign. Never invent a prompt for a dead or out-of-reach
# target, and suppress during hitstun or another incompatible action.
static func opportunity(b, device: String) -> Dictionary:
	var p: Dictionary=b.player
	if not b.active or p.get("stun",0)>0 or p.get("rolling",0)>0 or p.get("parry",0)>0: return {}
	var airborne:=_in_air(p)
	var offer: Dictionary=b.sky_offer()
	if not offer.is_empty():
		return {"action":"skill_a","text":"追斩命中 · 接"+_key(device,str(offer.name),"K","B")}
	if b.bridge_offer()=="landing":
		return {"action":"skill_b","text":"已落地 · 接"+_key(device,"绝技","U","Y")}
	var uid:=int(p.get("jump_target",0))
	if uid<=0: return {}
	var live:=false
	for foe: Dictionary in b.enemies:
		if int(foe.get("uid",0))==uid and float(foe.get("hp",0))>0 and _in_air(foe): live=true;break
	if not live: return {}
	if not airborne and float(p.get("jump_window",0))>0:
		return {"action":"jump","text":"敌已浮空 · 手动按"+_key(device,"追跳","空格","A")}
	if airborne and int(p.get("air_combo",0))==0:
		return {"action":"attack","text":"人在空中 · 按"+_key(device,"普攻","J","X")+"追斩"}
	return {}

func render(n,b,device: String,hint: Dictionary) -> void:
	var r:=Rect2(194,7,363,46)
	n.block(r,Color("#1d1b17eb"))
	n.draw_rect(r,Color("#765e3cb8"),false,1.0)
	for i in 5:
		var box:=Rect2(199+i*71,10,69,17)
		var hit:=i<done
		var current: bool = i==done and bool(b.active)
		n.block(box,Color("#31463e") if hit else Color("#594322") if current else Color("#302d28"))
		n.centered(box, str(i+1)+" "+LABELS[i],11,TEAL if hit else GOLD if current else PAPER)
	var text: String = str(hint.get("text",""))
	if done==5: text="衔接完成 · 完整空连 %d 次" % completed
	elif text.is_empty():
		if not b.active: text="向右走，下一阵"
		elif done==4 and _in_air(b.player): text="空中武技已命中 · 等自己落地"
		elif done==4 and b.player.energy<b.player.skill_b_cost: text="绝技气力不足 · 先用普攻回气"
		elif done==3 and b.player.energy<14: text="空中武技需 14 气 · 下趟先回气"
		elif not _in_air(b.player): text="找无盾小兵 · 连按普攻挑空"
		else: text="打中同一个浮空目标才会亮武技"
	n.centered(Rect2(199,28,350,22),text,13,TEAL if done==5 else GOLD)
