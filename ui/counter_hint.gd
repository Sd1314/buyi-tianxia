extends RefCounted
## Short teaching cue derived from real enemy events, never from pressing A.
const TINT := Color("#ffba77")
var text := ""
var until := 0.0
var seen := {}
var pending := false
var attacker_uid := 0

func reset_feedback() -> void:
	text = ""
	until = 0.0
	pending = false
	attacker_uid = 0

func reset_run() -> void:
	reset_feedback()
	seen.clear()

func observe(event: Dictionary, battle_time: float, stage_id: String, enabled: bool) -> void:
	if not enabled or not stage_id in ["p1","p2","p3","c1m1","c1m2"]: return
	var event_type := str(event.get("type",""))
	if event_type=="brace" and not pending and not seen.has("brace"):
		text="敌人脱身了，别站在正面一直砍"
		until=battle_time+1.9
		seen.brace=true
		pending=false
	elif event_type=="wind" and event.get("riposte",false) and not seen.has("riposte"):
		text="反击要来了，错开身位或闪开"
		until=battle_time+maxf(1.45,float(event.get("duration",0.0))+.55)
		seen.riposte=true
		attacker_uid = int(event.get("target",0))
		pending=true
	elif event_type=="enemy" and event.get("riposte",false) and pending and int(event.get("target",0))==attacker_uid:
		text="闪过反击，再趁收招打回去"
		until=battle_time+1.0
		pending=false

func maintain(enemies: Array, battle_time: float) -> void:
	if not pending or attacker_uid<=0: return
	if active(battle_time):
		for e in enemies:
			if int(e.get("uid",0))==attacker_uid and float(e.get("hp",0))>0 and e.get("riposte",false):
				return
	# A dead or interrupted soldier cannot still be the subject of this tell.
	seen.erase("riposte")
	reset_feedback()

func active(battle_time: float) -> bool:
	return not text.is_empty() and battle_time<until

func render(n, area: Rect2, battle_time: float) -> void:
	if not active(battle_time): return
	var alpha := minf(1.0,(until-battle_time)*6.0)
	var w := minf(area.size.x,n.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+26.0)
	var badge := Rect2(area.get_center().x-w*.5,area.position.y,w,area.size.y)
	n.block(badge,Color(.15,.085,.073,.9*alpha))
	n.draw_rect(badge,Color(TINT,.61*alpha),false,1)
	n.centered(badge,text,14,Color(TINT,alpha))
