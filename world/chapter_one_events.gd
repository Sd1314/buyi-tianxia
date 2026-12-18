extends RefCounted
## 柳溪 · 河滩。Everything uses the encounter clock (even the advance bell).
## No timers, input rewriting, status injection, physics, or mutable draw state.
## Each bend has a dry lane. Near, far, near: a straight rush cannot miss all 3.
const BANKS := [530,1310,2110]
const SPAN := 170
const H := 63
const LOW := 235
const HIGH := 204
const PERIOD := 5.8
const WARNING := 2.65
const SURGE := 3.70
const WALK := .60
const RESCUE := .65
const MARGINS := [32,20,12,7,5,0,0,4]
const JADE := Color("#9df9d7")
const AMBER := Color("#ffd477")
const FLOOD := Color("#ff9469")
const DARK := Color("#20212b")
const SKIN := Color("#8fdad8")
const FOAM := Color("#dbfcff")
const SPEEDS := [14,28,83]

static func phase(clock: float, bend: int) -> float:
	return fposmod(clock + bend*1.6,PERIOD)

# The wet footprint and the on-screen irregular bank share exactly the same
# 8 terraces. Start from the edge facing the dry lane, not the map's origin.
static func bend_at(x: float,y: float) -> int:
	for i in BANKS.size():
		var u := x-float(BANKS[i])
		if u<0: return -1
		if u>=SPAN: continue
		var row := floori(y-LOW) if i!=1 else HIGH+H-1-floori(y)
		if row<0 or row>=H: return -1
		var pad := int(MARGINS[row>>3])
		return i if u>=pad and u<SPAN-pad else -1
	return -1

## Only multiply *walking* stride. Escorts, jumps, rolls, attacks, knockback,
## recovery and cooldowns deliberately retain their original distances/times.
## A stronger slow wins; frost/chill and ankle-deep water never compound.
static func stride(actor: Dictionary, clock: float) -> float:
	var bend := bend_at(actor.x,actor.y)
	if bend<0 or phase(clock,bend)<SURGE: return 1.0
	if actor.get("z",0.0)>0 or actor.get("vz",0.0)>0 or actor.get("rolling",0.0)>0: return 1.0
	if actor.get("slow_time",0.0)>0 or actor.get("arsenal_frost",0.0)>0: return 1.0
	return WALK/.75 if actor.get("arsenal_chill",0.0)>0 else WALK

## Edge trigger, not a polling loop. Frame skips over 2.65 or 3.70 still
## yield exactly one cue. Pauses, scene changes and hitstop remain silent.
static func cue(n, b, previous: float) -> void:
	if b.player.is_empty() or b.won or b.lost or previous>=b.clock: return
	for i in BANKS.size():
		var dx := float(b.player.x)-float(BANKS[i])
		if dx < -185.0 or dx > SPAN+55.0: continue
		var after := phase(b.clock,i)
		var before := phase(previous,i)
		if before < WARNING and after>=WARNING: n.sfx("ford_warn")
		elif before < SURGE and after>=SURGE: n.sfx("ford_surge")
		break

static func cellar(escort: Dictionary) -> bool:
	return not escort.is_empty() and float(escort.get("hp",0))>=RESCUE*maxf(1.0,float(escort.get("max_hp",0)))

## Drawn after Main's escort bar between y=65 and the enlarged touch row at 93.
static func gauge(n, escort: Dictionary) -> void:
	if escort.is_empty(): return
	var color := JADE if cellar(escort) else FLOOD
	var cut := 20+roundi(101*RESCUE)
	n.block(Rect2(cut-1,84,3,7),DARK)
	n.block(Rect2(cut,84,1,7),color)
	n.block(Rect2(cut-3,81,7,1),color)
	n.block(Rect2(cut-2,82,5,1),color)
	n.block(Rect2(cut-1,83,3,1),color)
	n.block(Rect2(125,69,65,21),Color("#19222bec"))
	n.block(Rect2(125,69,2,21),color)
	n.centered(Rect2(129,69,59,20),"粮窖 65%",12,color)

static func render(n, b, camera_x: float) -> void:
	if b.won or b.lost or b.player.is_empty(): return
	var cx := roundi(camera_x)
	var still := bool(n.state.get("settings",{}).get("low_power",false))
	for i in BANKS.size():
		var x := int(BANKS[i])-cx
		if x+SPAN<0 or x>=640: continue
		var t := phase(b.clock,i)
		var key := 2 if t>=SURGE else (1 if t>=WARNING else 0)
		var y := HIGH if i==1 else LOW
		var stamp := 0 if still else floori(float(b.clock)*12.0)
		_water(n,x,y,key,stamp)
		_gauge_post(n,x+SPAN/2,t,key)
		if key==2:
			_ripples(n,b.player,cx,i,stamp)
			for f in b.enemies:
				if f.hp>0 and not f.static: _ripples(n,f,cx,i,stamp)

# Horizontal foam threads run at 12 cels per second; their stride triples in
# the current. A dashed ochre bank precedes the cyan surge by over a second.
static func _water(n, x: int, y: int, key: int, stamp: int) -> void:
	var depth := Color("#155572ce") if key==2 else Color("#24687982")
	var rim := [SKIN,AMBER,FOAM][key] as Color
	for j in 8:
		var padding := int(MARGINS[j])
		var row := y+j*8 if y==LOW else y+H-mini(H,j*8+8)
		var h := 7 if j==7 else 8
		var s := x+padding
		var w := SPAN-padding*2
		n.block(Rect2(s,row,w,h),depth)
		var bank := row if y==LOW else row+h-1
		if j==0:
			n.block(Rect2(s,bank,w,2 if y==LOW else 1),rim)
		elif j<6:
			var lip := int(MARGINS[j-1])-padding
			n.block(Rect2(s,bank,lip,1),rim)
			n.block(Rect2(s+w-lip,bank,lip,1),rim)
		for edge in [s,s+w-2]:
			n.block(Rect2(edge,row,2,h),Color("#325269e0"))
			n.block(Rect2(edge,row+1,2,h-3),rim)
		# Three interleaved ripples per row; crisp white tips at high water.
		for k in 3:
			var length := 8+((j*7+k*3)%9)+(5 if key==2 else 0)
			var u := posmod(17*j+46*k-floori(float(stamp)*(SPEEDS[key]+(j%4)*3)/12.0),w-5)
			var line_x := s+2+u
			var line_w := mini(length,s+w-2-line_x)
			var line_y := row+1+posmod(j*5+k*2,5)
			n.block(Rect2(line_x,line_y,line_w,1),Color("#b3efee9f"))
			if key==2 and line_w>=7:
				n.block(Rect2(line_x+1,line_y-1,4,1),FOAM)
				n.block(Rect2(line_x+4,line_y+1,line_w-3,1),Color("#58bbcd"))
	# Reeds and dark stepping stones set the scale of the passable dry strip.
	var stone_y := y-11 if y==LOW else y+H+10
	for j in 5:
		var px := x+13+j*34
		var py := stone_y+(3 if j%2 else 0)
		n.block(Rect2(px-2,py,16,4),Color("#263337ce"))
		n.block(Rect2(px,py-2,12,4),Color("#7c8d86"))
		n.block(Rect2(px+2,py-3,8,2),Color("#afc6b1"))
		n.block(Rect2(px+2,py+1,3,1),Color("#526b65"))

static func _gauge_post(n, x: int, t: float, key: int) -> void:
	var color := [JADE,AMBER,FLOOD][key] as Color
	var caption := str(["可渡","将涨","水急"][key])
	# World-space waterline post, not an overlay on movement/skill controls.
	n.block(Rect2(x-12,199,25,4),Color("#1a20288c"))
	n.block(Rect2(x-4,161,8,41),DARK)
	n.block(Rect2(x-2,160,4,40),Color("#9a643a"))
	n.block(Rect2(x-2,160,2,39),Color("#d39f61"))
	n.block(Rect2(x-5,160,10,3),DARK)
	n.block(Rect2(x-4,159,8,2),color)
	n.block(Rect2(x-24,165,48,26),DARK)
	n.block(Rect2(x-22,165,44,1),Color("#c9995f"))
	n.block(Rect2(x-22,188,44,1),Color("#996338"))
	n.centered(Rect2(x-19,165,38,18),caption,12,color)
	var frac := (PERIOD-t)/(PERIOD-SURGE) if key==2 else t/SURGE
	for j in 6:
		n.block(Rect2(x-17+6*j,183,5,3),color if j<ceili(frac*6) else Color("#4d4743"))

static func _ripples(n, a: Dictionary, cx: int, i: int, stamp: int) -> void:
	if a.z>0 or a.vz>0 or a.get("rolling",0.0)>0 or bend_at(a.x,a.y)!=i: return
	var u := roundi(a.x)-cx
	var y := roundi(a.y)
	var reach := 9+posmod(stamp+roundi(a.x),5)
	n.block(Rect2(u-reach,y+1,reach*2,2),Color("#b2e5edba"))
	for dx in [-1,1]:
		var x: int = u+dx*reach
		n.block(Rect2(x-2,y-2,5,3),FOAM)
		n.block(Rect2(x+dx*3,y-5-(stamp%3),2,2),SKIN)
