extends RefCounted
## 借势 · The picture reads the fight, never the other way around.
## All body keys are drawn off-line by art/characters/form_enemy.cjs on
## the same rig as the unmodified walk, fall, contact and story strips.
const Data = preload("res://combat/catalog.gd")
const INDEX := "res://art/characters/form_foe.json"
const TELL := {
	"rush":"lunge","ride":"lunge","flurry":"lunge","stab":"lunge","hook":"lunge","shadow":"lunge",
	"slam":"high","quake":"high","sweep":"wide","seal":"cast","storm":"cast","coin":"cast",
	"rally":"cast","mend":"cast","altar":"cast","walls":"cast","ember":"cast","frost":"cast"
}
static var _index:Dictionary={}
static var _loaded:=false

static func _clips(key:String) -> Dictionary:
	if not _loaded:
		_loaded=true
		if FileAccess.file_exists(INDEX):
			var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if value is Dictionary: _index=value
	return _index.get(key,{})

static func _key(clips:Dictionary, name:String, i:int) -> Array:
	var seq:Array=clips.get(name,[])
	return [] if seq.is_empty() else seq[clampi(i,0,seq.size()-1)]

## Pick a reaction only for a real grounded flinch. With a rear contact the
## attacker and victim face the same way. Name the responses by *motion*:
## downward cuts compress, returning cuts lift, straight blows fold the waist.
static func reaction(d:Dictionary) -> String:
	if d.get("impact_source","")!="hero" or d.get("flash_surface","")!="body": return ""
	if int(d.get("impact_face",0))==int(d.get("face",1)): return "rear"
	var weapon:=str(d.get("impact_weapon",""))
	var beat:=int(d.get("impact_combo",0))
	if weapon in ["blade","heavy"]:
		if beat==1 or d.get("impact_kind","")=="heavy": return "press"
		if beat==2: return "snap"
	return "drive" if weapon in ["spear","bow","blade","heavy"] else ""

## An empty key means the canonical atlas must draw the original frame.
## Only a real guard break can show a kneel. Wounds do not cancel a red
## tell on screen when the combat rules did not award that interruption.
static func frame(key:String, pose:String, t:float, d:Dictionary) -> Array:
	if pose in ["dead","launched","land","jump","run","combo"] or float(d.get("z",0))>0:
		return []
	if pose=="assist" and d.has("assist"):
		var length:float=float(d.get("assist_len",.39))
		return _key(_clips(key),"assist",floori(t*6.0/maxf(.01,length)))
	if not d.has("uid") or d.get("static",false) or d.get("dead",false):
		return []
	var c:Dictionary=_clips(key)
	if c.is_empty(): return []
	var broken:float=float(d.get("broken",0))
	if broken>0 and pose=="broken":
		var step:int=mini(3,floori(t/.066))
		if t>.24: step=3+(floori((t-.24)/.22)%2)
		if broken<.14: step=5
		return _key(c,"shatter",step)
	if pose=="hit" and float(d.get("stun",0))>0:
		var length:float=maxf(.01,t+float(d.stun))
		var motion:=reaction(d)
		if not motion.is_empty() and c.has(motion):
			# Actor time pauses on contact. Keep the loaded key pinned until
			# that beat is over; a hidden flash also mutes the extra snap.
			if t>=.082:
				return _key(c,"hit",3 if motion=="rear" or t>=length*.67 else 2)
			if float(d.get("flash",0))>0:
				return _key(c,motion,2 if motion=="rear" and t>=.057 else 1 if t>=.029 else 0)
		return _key(c,"hit",floori(t*4.0/length))
	var move:String=str(d.get("action",""))
	var guarded:bool=c.has("shield") and float(d.get("guard",0))>0 and broken<=0
	if pose=="parry" and float(d.get("brace",0))>0:
		var progress:=1.0-float(d.brace)/maxf(.01,float(d.get("brace_max",.15)))
		if guarded: return _key(c,"shield",2 if progress<.44 else 3)
		return _key(c,"hold",floori(progress*4.0))
	if pose=="idle" and guarded and float(d.get("recover",0))<=0:
		if d.get("flash_surface","")=="guard" and float(d.get("flash",0))>0:
			return _key(c,"shield",2)
		return _key(c,"shield",floori(t*2.7)%2)
	if pose=="wind" and float(d.get("wind",0))>0:
		var q:=clampf(1.0-float(d.wind)/maxf(.001,float(d.get("wind_max",0))),0.0,1.0)
		if move=="counter": return _key(c,"hold",floori(q*4.0))
		if move in ["arrow","volley"]: return _key(c,"aim",floori(q*4.0))
		if move in ["cut","nip"]: return _key(c,"ready",floori(q*5.0))
		# Preserve the original first three keys. Add a shoulder load and
		# weight transfer, leaving the final stretched silhouette for impact.
		if q>=.68:
			if move=="bash" and guarded: return _key(c,"shield",2 if q<.86 else 3)
			if TELL.has(move): return _key(c,TELL[move],0 if q<.86 else 1)
		return []
	if pose!="attack": return []
	if move in ["arrow","volley"]: return _key(c,"loose",floori(t/.09))
	# Dash travel and flurry's second hit do NOT consume the recovery
	# timer. Never show an opening before both actual phases have ended.
	if float(d.get("swing",0))>0: return []
	var follow:float=float(d.get("follow",0))
	if follow>0: return _key(c,"again",0 if follow>.08 else 1)
	var left:float=float(d.get("recover",0))
	if left<=0 or move not in Data.BOSS_PUNISH_CUE: return []
	var travel:=.27 if move=="ride" else .16 if Data.MOVES[move][7]>0 else .0
	var age:=t-travel
	if move=="flurry":
		age-=.162
		if age<.09: return _key(c,"again",2 if age<.05 else 3)
	# Let the contact drawing survive hitstop and the first beat.
	var delay:=.09 if move=="flurry" else .015 if travel>0 else .112
	if age<delay: return []
	var balance:float=(age-delay)/maxf(.001,age-delay+left)
	var missed:bool=travel>0 and not d.get("swing_done",false) and move!="flurry"
	return _key(c,"open",0 if balance<.15 else 1 if balance<(.61 if missed else .44) else 2 if balance<.78 else 3)

static func draw(node:CanvasItem,actors,where:Vector2,scale:Vector2,tint:Color,id:String,pose:String,elapsed:float,accent:Dictionary,_base:Array) -> bool:
	if not accent.has("uid") and not accent.has("assist"): return false
	var key:String=actors.resolve(id,accent)
	var tile:Array=frame(key,pose,elapsed,accent)
	if tile.size()<7 or actors._page(tile[0])==null:
		return false
	actors._blit(node,tile,where,scale,tint)
	return true

## A manual assist previously played Chen Ye's call and an effect, but the
## helper's actual gesture was missing. Use the accepted, visible event only.
## A temporary body belongs to the draw list, not the party or collision list.
static func party(bodies:Array,battle,events:Array=[]) -> void:
	if events.is_empty() or battle.combo_time>0: return
	for i in range(events.size()-1,-1,-1):
		var e:Dictionary=events[i]
		if float(e.get("age",1.0))>=.43: break
		if e.get("type","")!="assist" or e.get("auto",true): continue
		var age:float=maxf(.0,float(e.age))
		var who:String=str(e.get("id",""))
		if not Data.FRIEND.has(who): return
		var direction:int=1 if float(e.fx)>=float(e.x) else -1
		if who==str(battle.ally.get("name","")):
			for body in bodies:
				if is_same(body.d,battle.ally):
					# Never obscure a fresh real strike from the same companion.
					if body.d.pose in ["attack","assist","hit","dead"]: return
					var helper:Dictionary=body.d.duplicate()
					helper.merge({"pose":"assist","t":age,"assist_len":.43,"face":1 if float(e.fx)>=float(helper.x) else -1},true)
					body.d=helper
					return
			return
		if who!=str(battle.reserve_name): return
		var fade:=minf(smoothstep(.0,.065,age),1.0-smoothstep(.28,.43,age))
		var offset:float=57.0+roundf(14.0*(1.0-fade))
		var x:=clampf(float(e.x)-direction*offset,30.0,float(battle.width)-30.0)
		# Lock the lane to the actual call. Looking at a moving companion
		# each draw would make this visitor jump from front to back.
		var edge:bool=float(e.x)-direction*57.0<30.0 or float(e.x)-direction*57.0>float(battle.width)-30.0
		var y:=clampf(float(e.y)-(34.0 if edge else 21.0),184.0,282.0)
		var guest:={"x":x,"y":y,"face":direction,"t":age,"pose":"assist","assist_len":.43,
			"assist":Data.FRIEND[who][1],"opacity":.86*fade,"no_shadow":true}
		bodies.append({"d":guest,"id":who,"npc":true})
		return

static func warm(actors) -> void:
	if _clips("bandit").is_empty(): return
	for page in ["form_foe_0","form_foe_1","form_foe_2","form_foe_3"]:
		actors._page(page)
