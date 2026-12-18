extends RefCounted
## 破阵墨谱 · presentation only. All anchors are ground coordinates in the
## same 640x360 game space as the actors. Optional z is altitude above an
## anchor, never a lane offset. Draw ground BEFORE sorting bodies,
## then overlay AFTER the bodies and BEFORE the HUD. No tweens or global clock:
## re-rendering a paused frame cannot create damage, particles or new cues.

const Data = preload("res://combat/catalog.gd")
const Cels = preload("res://combat/fx/ink_index.gd")
const Actors = preload("res://art/actors.gd")
const INK := Color("#251d29")
const PAPER := Color("#fff1ce")
const GOLD := Color("#ffcf70")
const RUBY := Color("#ff6250")
const TURQ := Color("#8cedcb")
const ICE := Color("#afe3ec")
const LEAF := Color("#cdf38b")
const WINE := Color("#702338")
const DANGEROUS := Color("#ff9c55")
const THREAT := Color("#f6a74e")
const BONDS := {
	"蛮牛冲撞":"ox","追猎":"hunt","背水阵":"tide","清心曲":"song","机关枪阵":"machine",
	"围山猎":"mountain","百炼飞轮":"wheel","百工同心":"forge","同甘共苦":"rice","山河归心":"country"
}
const FINISH := {
	"蛮牛冲撞":"smash","追猎":"pierce","背水阵":"ward","清心曲":"heal","机关枪阵":"turret",
	"围山猎":"rain","百炼飞轮":"blade3","百工同心":"quake","同甘共苦":"heal","山河归心":"bond"
}
const NO_HIT := ["mend","rally","altar","retreat"]
const PROJECTILES := ["arrow","volley","ballista","frost"]
const AREA := ["ember","seal","coin","walls","storm","quake","shadow"]
const DASH := ["rush","ride","stab","bash","flurry","pounce","counter"]
const LETTER := {
	"poqi":"横扫后接奔袭","xiongba":"两翼震地","tugang":"盾撞转强攻","qian":"散钱接退步",
	"hanbao":"符坛再起","lvxiao":"连刺接踏雪","xiangmeng":"震地后勾回","cuixuan":"留心八门",
	"liang":"瞬影换位","final":"震地后接八门"
}
const PLATE := "res://combat/fx/ink%d.png"
const NOVA := {
	"blade":"nova_blade", "spear":"nova_spear",
	"heavy":"nova_heavy", "bow":"nova_bow"
}
# Offsets from the planted heel in form_hero. An impact is the release
# of the move, not proof of a hit: actual damage is still drawn separately.
const FORM_TIP := {
	"blade":Vector2(50,-24),"spear":Vector2(66,-37),
	"heavy":Vector2(47,-3),"bow":Vector2(16,-29)
}
const FORM_LIFE := {"blade":.275,"spear":.285,"heavy":.37,"bow":.18}
# Match the artist's contact keys. The upward launch accent
# is reserved for a genuine lift, not a fourth tap caught by a wall.
const NORMAL_LINE := {
	"blade":[.56,-.78,.08,-.54], "spear":[-.04,.14,-.24,-.53],
	"heavy":[.84,-.66,.12,-.56], "bow":[.0,-.03,.0,-.12]
}
const NORMAL_TRAIL := {
	"blade":[.110,.133,.174], "spear":[.121,.143,.181], "heavy":[.145,.169,.206]
}
const CONTACT := ["hit","hurt","block","execute","break","kill","down","parry","perfect"]
const ENTRY_Y := 106.0
var _field_sheet: Texture2D
var _textures: Array = [null,null,null,null]
var _actors := Actors.new()
var _ellipse := PackedVector2Array()
var _labels: Array[Rect2] = []
var _caption_x := 320.0
# Rebuilt from this exact frame's events. It never confirms a new swing
# because an older projectile connected, or because the player is in reach.
var _contacts := {}

func _init() -> void:
	for i in range(41):
		_ellipse.append(Vector2.from_angle(i*TAU/40.0))

func _texture(page: int) -> Texture2D:
	if _textures[page] == null:
		var path := PLATE % page
		if ResourceLoader.exists(path,"Texture2D"):
			_textures[page] = ResourceLoader.load(path,"Texture2D") as Texture2D
		if _textures[page] == null and FileAccess.file_exists(path):
			var src := Image.new()
			if src.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
				_textures[page] = ImageTexture.create_from_image(src)
	return _textures[page]

## Optional: warm the second atlas on the loading card, before the first combo.
func warm(with_bond := false) -> void:
	_texture(0)
	_texture(2)
	_texture(3)
	if with_bond: _texture(1)

func _cel(n, key: String, point: Vector2, progress: float, face := 1, alpha := 1.0, zoom := Vector2.ONE, angle := 0.0) -> void:
	if progress < 0.0 or progress >= 1.0 or alpha < .02: return
	var seq: Array = Cels.FRAMES[key]
	var f: Array = seq[clampi(floori(progress*seq.size()),0,seq.size()-1)]
	var p := point.round()
	var at := Vector2(f[4],f[5])
	var size := Vector2(f[2],f[3])
	var left := p.x + (at.x if face >= 0 else -at.x-size.x)*zoom.x
	if left > 664 or left + size.x*zoom.x < -24 or p.y+at.y*zoom.y > 375 or p.y+(at.y+size.y)*zoom.y < 51:
		return
	var tex := _texture(f[6])
	if tex == null: return
	var src := Rect2(Vector2(f[0],f[1]),size)
	var tint := Color(1,1,1,clampf(alpha,0,1))
	if face < 0 or angle != 0.0:
		n.draw_set_transform(p,angle,Vector2(-zoom.x if face < 0 else zoom.x,zoom.y))
		n.draw_texture_rect_region(tex,Rect2(at,size),src,tint,false,false)
		n.draw_set_transform(Vector2.ZERO)
	else:
		n.draw_texture_rect_region(tex,Rect2(p+(at*zoom).round(),(size*zoom).round()),src,tint,false,false)

static func _point(d: Dictionary, cx: float) -> Vector2:
	return Vector2(d.x-cx,d.y)

static func _body(d: Dictionary, cx: float) -> Vector2:
	return Vector2(d.x-cx,float(d.y)-maxf(0.0,float(d.get("z",0.0))))

static func _life(d: Dictionary, left: String, cap: String) -> float:
	return clampf(1.0-float(d[left])/maxf(.001,float(d[cap])),0,1)

static func _height(f: Dictionary) -> float:
	if f.boss: return 93.0
	match f.id:
		"rider": return 81.0
		"wolf","cart","supply": return 47.0
		"trap": return 33.0
	return 65.0

## Pre-commit previews exactly mirror the locked, clamped future ground
## centres. Once issued, hazards themselves are the sole source of truth.
static func predicted_areas(f: Dictionary, width: float) -> Array[Rect2]:
	var marks: Array[Rect2] = []
	var x := float(f.target_x)
	var y := float(f.target_y)
	match f.action:
		"ember": marks.append(Rect2(x,y,54,29))
		"seal": marks.append(Rect2(x,y,50,27))
		"coin":
			for i in [-1,0,1]: marks.append(Rect2(x+i*67,y+i*11,33,20))
		"walls":
			var gap := 220 if y>250 else 280
			for i in [212,244,280]:
				if absf(i-gap)>20: marks.append(Rect2(x,i,188,16))
		"storm":
			for i in range(-2,3): marks.append(Rect2(x+i*65,y+sin(i*2.1)*23,42,23))
		"quake":
			marks.append(Rect2(f.x,f.y,92,47))
			for side in [-1,1]: marks.append(Rect2(f.x+side*133,f.y,48,20))
		"shadow": marks.append(Rect2(x,y,66,18))
	for i in range(marks.size()):
		var r := marks[i]
		r.position.x = clampf(r.position.x,16,width-16)
		r.position.y = clampf(r.position.y,204,297)
		marks[i] = r
	return marks

## battle._in_arc is a facing lane, not an ellipse. Movement attacks test
## the actual 37/56 px arm at every sample and have a 12 px rear tolerance.
## The follow-up to flurry has a separate 162 ms startup at the new feet.
static func swept_lane(f: Dictionary, width: float) -> Rect2:
	var x := float(f.x)
	var face := float(f.face)
	var half_lane := float(f.lane)
	var reach := float(f.reach)
	var rear := -12.0
	if f.follow > 0 and f.swing <= 0 and f.wind <= 0:
		reach += 6.0
		half_lane += 3.0
	elif f.action in DASH:
		var travel := float(Data.move_for(str(f.get("id","")),f.action)[7])
		var finish := clampf(x+travel*face,36,width-36) if f.wind>0 else float(f.swing_to)
		reach = absf(finish-x)+(56.0 if f.action in ["flurry","stab"] else 37.0)
	elif f.action in ["sweep","spikes"]:
		rear = -reach
	return Rect2(x+(rear if face>0 else -reach),float(f.y)-half_lane,reach-rear,half_lane*2)

func _oval(n, anchor: Vector2, rx: float, ry: float, progress: float, friendly: bool, active: bool, muted := false) -> void:
	if anchor.x + rx < -4 or anchor.x-rx > 644: return
	var color := TURQ if friendly else DANGEROUS
	var low := Color("#155951") if friendly else WINE
	var alpha := .52 if muted else (.78 if friendly else 1.0)
	var path := PackedVector2Array()
	var radius := Vector2(rx,ry)
	for v in _ellipse: path.append((anchor+v*radius).round())
	var area := path.slice(0,40)
	n.draw_colored_polygon(area,Color(low,alpha*(.18 if not active else .25)))
	n.draw_polyline(path,Color(INK,alpha*.76),3.0,false)
	n.draw_polyline(path,Color(color,alpha*(.99 if active else .93)),1.0,false)
	if active: return
	# Closing contour is a timer; the outer rim never changes the damage area.
	if not muted and not friendly and progress < .95:
		var arc := PackedVector2Array()
		for j in range(ceili(40*progress)+1):
			arc.append(path[(j+30)%40])
		if arc.size() > 1: n.draw_polyline(arc,Color(PAPER,.94),2.0,false)
	for sign_ in [-1,1]:
		var mark := (anchor+Vector2(rx*sign_,0)).round()
		n.draw_line(mark+Vector2(0,-4),mark+Vector2(0,4),Color(color,alpha),2.0)
	if not friendly and not muted:
		var step := roundf(2+(1.0-progress)*10)
		for side in [-1,1]:
			var p := (anchor+Vector2(step*side,0)).round()
			n.draw_line(p+Vector2(3*side,-3),p,Color(PAPER,.82),1.0)
			n.draw_line(p+Vector2(3*side,3),p,Color(PAPER,.82),1.0)

func _lane(n, rect: Rect2, face: int, red: bool, progress: float, sweep: bool) -> void:
	rect = Rect2(rect.position.round(),rect.size.round())
	if rect.end.x<0 or rect.position.x>640: return
	var col := RUBY if red else THREAT
	var end_x := rect.end.x if face>0 else rect.position.x
	var start_x := rect.position.x if face>0 else rect.end.x
	var center := rect.get_center().round()
	var advance := roundf(lerpf(start_x,end_x,progress))
	var step := int(rect.size.x)/24
	n.draw_rect(rect,Color(WINE if red else Color("#8f4d20"),.16+.095*progress))
	n.draw_rect(rect,Color(INK,.66),false,2.0)
	n.draw_rect(rect,Color(col,.92),false,1.0)
	for side in [-1,1]:
		var yy := rect.position.y if side<0 else rect.end.y
		var a := center.x if sweep else start_x
		var b := roundf(lerpf(a,rect.end.x,progress)) if sweep else advance
		n.draw_line(Vector2(a,yy),Vector2(b,yy),Color(PAPER,.93),2.0)
		if sweep:
			n.draw_line(Vector2(a,yy),Vector2(roundf(lerpf(a,rect.position.x,progress)),yy),Color(PAPER,.93),2.0)
		n.draw_line(Vector2(end_x,yy),Vector2(end_x,yy-side*7),col,2.0)
	for i in range(1,step+1):
		var p := Vector2(roundf(lerpf(start_x,end_x,i/float(step+1))),center.y)
		var dir := -1 if sweep and p.x<center.x else (1 if sweep else face)
		n.draw_line(p-Vector2(3*dir,3),p,Color(col,.8),2.0)
		n.draw_line(p-Vector2(3*dir,-3),p,Color(col,.8),2.0)

## Only mark exits from *this* lane. Never point through an arena boundary,
## draw a second hit box, or leave a hint behind after the player moves out.
static func _open_sides(rect: Rect2, feet: Vector2) -> Array[int]:
	var sides: Array[int] = []
	if not rect.grow(.001).has_point(feet): return sides
	if rect.position.y>204: sides.append(-1)
	if rect.end.y<297: sides.append(1)
	return sides

func _slip_marks(n, rect: Rect2, feet: Vector2, face: int, progress: float) -> void:
	var x := clampf(roundf(feet.x+face*19),maxf(9,rect.position.x+5),minf(631,rect.end.x-5))
	for side in _open_sides(rect,feet):
		var rim := rect.position.y if side<0 else rect.end.y
		var tip := Vector2(roundf(x),clampf(roundf(rim+side*(6+4*progress)),204,297))
		var mark := PackedVector2Array([tip+Vector2(-5,-4*side),tip,tip+Vector2(5,-4*side)])
		n.draw_polyline(mark,Color(INK,.94),4.0,false)
		n.draw_polyline(mark,PAPER,2.0,false)

func _line_of_fire(n, f: Dictionary, cx: float, width: float, progress: float) -> void:
	var face := float(f.face)
	var start := Vector2(float(f.x)+face*8,float(f.y))
	var slope := clampf((f.target_y-f.y)/maxf(49,absf(f.target_x-f.x)),-.63,.63)
	var count := 3 if f.action=="volley" else 1
	var half_width := 13.0 if f.action=="ballista" else 11.0
	for j in range(count):
		var dz := slope+((j-1)*.185 if count==3 else .0)
		var distance := minf(451.0,(width-8-start.x if face>0 else start.x-8))
		if dz>0.0: distance=minf(distance,(320-start.y)/dz)
		if dz<0.0: distance=minf(distance,(181-start.y)/dz)
		var a := (start-Vector2(cx,0)).round()
		var b := (a+Vector2(face,dz)*distance).round()
		var off := Vector2(0,half_width)
		var color := ICE if f.action=="frost" else DANGEROUS
		n.draw_colored_polygon(PackedVector2Array([a-off,b-off,b+off,a+off]),Color(WINE,.085))
		n.draw_dashed_line(a,b,Color(INK,.88),3,6,false)
		n.draw_dashed_line(a,b,Color(color,.96),1.5,6,false)
		var tip := a.lerp(b,progress).round()
		for side in [-1,1]:
			n.draw_line(tip+Vector2(-4*face,4*side),tip,Color(PAPER,.85),2.0)

func ground(canvas: CanvasItem, battle, camera_x: float, t: float, frame_events: Array = []) -> void:
	_ground(canvas,battle,camera_x,float(battle.clock) if battle != null else t,frame_events)

## The wave has already hit; its first outline is the *actual* collision
## ellipse. Segments break away in place, never implying a moving hazard.
## This layer stays underneath fighters, enemy tells and interactive props.
func _pulse_rim(n, e: Dictionary, cx: float) -> void:
	var q := float(e.get("age",0.0))/.38
	if q<0.0 or q>=1.0: return
	var at := _point(e,cx)
	var size := Vector2(e.reach,e.lane)
	if at.x+size.x<0 or at.x-size.x>640: return
	var fade := (1.0-q)*(1.0-q)
	var count := 10-floori(q*q*9)
	for j in range(4):
		var edge := PackedVector2Array()
		for i in range(count+1):
			edge.append((at+_ellipse[j*10+i]*size).round())
		n.draw_polyline(edge,Color(INK,.65*fade),3.0,false)
		n.draw_polyline(edge,Color(TURQ if j%2==0 else GOLD,.95*fade),1.0,false)
		var tip := edge[-1]
		n.draw_rect(Rect2(tip-Vector2(2,1),Vector2(4,2)),Color(PAPER,fade))

func _air_wake(n, d: Dictionary, cx: float, t: float) -> void:
	var z := float(d.get("z",0))
	var speed := float(d.get("vz",0))
	if z<=3.0 or absf(speed)<76.0 or (speed<0 and not d.get("slam",false)): return
	var alpha := clampf(z/18.0,0,1)*clampf(absf(speed)/280.0,0,1)
	var track := "rise_wake" if speed>0 else "dive_wake"
	_cel(n,track,_body(d,cx),fposmod(t*3.7,1),int(d.face),alpha)

## Run-up and commitment are distinct: a short trail behind a running foot
## isn't a hit, and the dust stays where the step began even on interruption.
func _rush_dust(n, at: Vector2, face: int, age: float) -> void:
	if age<0 or age>=.207: return
	var q := age/.207
	var fade := 1.0-q*q
	var boot := (at-Vector2(face*5,1)).round()
	for j in range(4):
		var dx := (5+j*4)*(q*(2.0-q)) + j*2
		var dy := (j%2*4+3)*4*q*(1-q)+j%3
		var mark := (boot-Vector2(face*dx,dy)).round()
		var span := 1.0+roundf((4-j)*fade)
		n.draw_rect(Rect2(mark,Vector2(span,3)),Color(INK,.57*fade))
		n.draw_rect(Rect2(mark,Vector2(span,2)),Color(GOLD if j%2 else PAPER,.88*fade))

func _ground(n, battle, cx: float, t: float, frame_events: Array = []) -> void:
	if battle.player.is_empty(): return
	var p: Dictionary = battle.player
	var feet := _point(p,cx)
	for e in frame_events:
		if e.type=="burst" and e.id=="arcade": _pulse_rim(n,e,cx)
		elif e.type=="rush_in": _rush_dust(n,_point(e,cx),int(e.face),float(e.get("age",0)))
	if p.get("rush_ready",false) and p.pose=="run" and p.stun<=0 and p.get("z",0)<=0:
		var step := (feet-Vector2(11*p.face,4)).round()
		for j in range(2):
			var tick := fposmod(t*5.0+j*.5,1.0)
			var end := (step-Vector2(p.face*(7+tick*9),j*4)).round()
			var start := end+Vector2(p.face*roundf(8-5*tick),0)
			n.draw_line(start,end,Color(INK,.77*(1-tick)),3.0)
			n.draw_line(start,end,Color(GOLD,1-tick),1.0)
	if p.energy>=99.9 and p.skill_b_cd<=0 and p.get("z",0)<=0 and p.hp>0 and p.rolling<=0 and p.stun<=0 and battle.combo_time<=0:
		_cel(n,"full_qi",feet,fposmod(t*.92,1),int(p.face),.89)
	_air_wake(n,p,cx,t)
	if not battle.field.kind.is_empty(): _field_ground(n,battle,cx,t)
	if float(battle.combo_time)>0:
		var progress := clampf(1.0-battle.combo_time/1.32,0,1)
		var clip := str(BONDS.get(battle.bond_name,"country"))
		_cel(n,clip,feet,progress,int(p.face),minf(1.0,progress*9.0),Vector2(1.15,1.1))
		if n is CanvasItem and not str(battle.reserve_name).is_empty():
			var alpha := clampf(minf(progress,1-progress)*5.0,0,.69)
			var spread := roundf(55+37*(1.0-progress)*(1.0-progress))
			# Active partner already has a body in the scene. Only the reserve
			# enters as a spectral flank, so we don't draw that partner twice.
			var sign_ := 1 if battle.ally.get("x",p.x-1) < p.x else -1
			var flank := clampf(feet.x+sign_*spread,26,614)
			_actors.render(n,Vector2(flank,feet.y-10),battle.reserve_name,"combo",progress*1.29,-sign_,{"opacity":alpha,"no_shadow":true})
	if p.rolling>0 and n is CanvasItem:
		var trail := Vector2(p.roll_x*401,p.roll_y*299)
		for i in [2,1]:
			var back := minf(float(p.t),i*.044)
			if back>.016:
				_actors.render(n,feet-trail*back,"hero","dodge",maxf(0,p.t-back),p.face,{"weapon":p.weapon,"opacity":.25/i,"no_shadow":true})
	for f in battle.enemies:
		if f.hp<=0: continue
		_air_wake(n,f,cx,t)
		var anchor := _point(f,cx)
		# The charm and the weaker bow chill share one footprint. Keep it
		# under the actor, not on a now-empty patch of road, until thaw.
		var cold := maxf(f.get("arsenal_frost",0.0),f.get("arsenal_chill",0.0))
		if cold>0:
			_cel(n,"cold",_body(f,cx),fposmod(t*1.44,1),1,minf(.84,4*cold))
		if p.get("jump_window",0.0)>0 and p.get("jump_target",0)==f.uid:
			# Only the locked chase target gets a double chevron. No airborne
			# furniture or commander should suggest an impossible pursuit.
			var arrow := (anchor+Vector2(0,-7-roundf(minf(1,float(f.get("z",0))/32)*9))).round()
			for row in range(2):
				var head := arrow+Vector2(0,5*row)
				var shape := PackedVector2Array([head+Vector2(-5,3),head,head+Vector2(5,3)])
				n.draw_polyline(shape,INK,4.0,false)
				n.draw_polyline(shape,TURQ if row==0 else PAPER,2.0,false)
		if f.boss and f.phase>=2: _cel(n,"elite",anchor,fposmod(t*1.45,1.0))
		if f.sealed>0: continue
		var charge := float(f.wind)>0
		var pursuit: bool = f.follow>0 and f.swing<=0
		var rushing: bool = f.swing>0 and not f.swing_done
		if not charge and not pursuit and not rushing: continue
		var progress := _life(f,"wind","wind_max") if charge else (clampf(1.0-f.follow/.162,0,1) if pursuit else .99)
		if f.action in NO_HIT: continue
		if f.action in PROJECTILES:
			_line_of_fire(n,f,cx,float(battle.width),progress)
		elif f.action in AREA:
			for r in predicted_areas(f,battle.width):
				_oval(n,r.position-Vector2(cx,0),r.size.x,r.size.y,progress,false,false,true)
		else:
			var rect := swept_lane(f,battle.width)
			rect.position.x -= cx
			_lane(n,rect,int(f.face),bool(f.red),progress,f.action in ["sweep","spikes"])
			if charge and f.get("riposte",false) and p.rolling<=0 and p.hp>0:
				_slip_marks(n,rect,feet,int(f.face),progress)
	for h in battle.hazards:
		var anchor := _point(h,cx)
		if anchor.x+h.rx<0 or anchor.x-h.rx>640: continue
		if h.kind == "bond": continue
		if h.friendly:
			if h.get("source","")=="arsenal_flame" and h.delay<=0:
				# Keep the two damage pulses legible between bursts. A jade
				# border, never hostile red, marks the actual grounded area.
				_oval(n,anchor,h.rx,h.ry,1.0,true,true,true)
				_cel(n,"fire",anchor,fposmod(t*1.72,1.0),1,minf(.69,h.duration*6.0),Vector2(h.rx/56.0,.82))
				continue
			# Several arrows or a turret share one patch. Show the current
			# volley in green without painting five overlapping outlines.
			if h.delay>.22 or h.delay<=0: continue
			_oval(n,anchor,h.rx,h.ry,_life(h,"delay","delay_max"),true,false,true)
		else:
			_oval(n,anchor,h.rx,h.ry,_life(h,"delay","delay_max"),false,h.delay<=0)
			if h.kind=="fire" and h.delay<=0:
				_cel(n,"fire",anchor,fposmod(t*1.72,1.0),1,minf(1,h.duration*6.0))
	for s in battle.shots:
		var pt := _point(s,cx).round()
		var trailing := Vector2(s.vx,s.vy).normalized()*13
		n.draw_line(pt,pt-trailing,Color(INK,.38),2)

func _text(n, font: Font, at: Vector2, msg: String, size: int, colour: Color, w: float, outline := 3) -> void:
	if font == null or msg.is_empty(): return
	var baseline := (at+Vector2(-w*.5,size*.36)).round()
	if outline>0:
		n.draw_string_outline(font,baseline,msg,HORIZONTAL_ALIGNMENT_CENTER,w,size,outline,Color(INK,colour.a))
	n.draw_string(font,baseline,msg,HORIZONTAL_ALIGNMENT_CENTER,w,size,colour)

func _caption(n, font: Font, msg: String, color: Color, alpha := 1.0, y := ENTRY_Y) -> void:
	if msg.is_empty() or alpha<=.02: return
	var at := Vector2(_caption_x,y)
	var span := clampf(msg.length()*14.0+42,102,310)
	_labels.append(Rect2(at-Vector2(span*.5+4,14),Vector2(span+8,28)))
	_cel(n,"plaque",at,.0,1,alpha,Vector2(span/180.0,.81))
	for d in [-1,1]:
		var p := at + Vector2((span*.5-12)*d,0)
		n.draw_line(p+Vector2(-2,-4),p+Vector2(2,4),Color(color,alpha),2)
	_text(n,font,at,msg,13,Color(color,alpha),span-24,0)

## Dust and two dry strokes: horizontal for a slipping step, vertical for a
## rising enemy. No ward, hit spark or danger lane until an attack is locked.
## The fighter timer (not event age) also works in hit-stop and slow motion.
func _brace_step(n, f: Dictionary, foot: Vector2, q: float) -> void:
	var rise := bool(f.wake)
	var face := int(f.face)
	_cel(n,"touchdown" if rise else "retreat",foot,q,-face,.85)
	for side in [-1,1]:
		var tip := Vector2(side*15,-12-23*q) if rise else Vector2(face*(13-21*q),-16+6*side)
		var trail := Vector2(-side*3,12) if rise else Vector2(face*17,2*side)
		var a := (foot+tip).round()
		var b := (a+trail*(1.0-.65*q)).round()
		n.draw_line(a,b,Color(INK,.8*(1-q)),3.0)
		n.draw_line(a,b,Color(GOLD,1-q*q),1.0)

func _warning(n, f: Dictionary, cx: float, t: float, font: Font) -> void:
	var foot := _body(f,cx)
	var at := Vector2(foot.x,foot.y-_height(f)-12).round()
	if f.broken>0:
		_cel(n,"broken",at,fposmod(t*1.8,1))
		# Broken is reversible; the bar visibly runs down over its 3 seconds.
		n.draw_rect(Rect2(at.x-14,at.y+6,28,2),INK)
		n.draw_rect(Rect2(at.x-14,at.y+6,roundf(28*f.broken/3.0),2),TURQ)
		return
	if f.sealed>0:
		_cel(n,"snare",foot,fposmod(t*1.59,1.0))
		return
	if f.rally>0: _cel(n,"retinue",foot,fposmod(t*1.31,1.0),1,.72)
	if f.exposed>0:
		for s in [-1,1]:
			var a := at+Vector2(s*20,14)
			n.draw_line(a+Vector2(3*s,-3),a,TURQ,2)
			n.draw_line(a+Vector2(3*s,3),a,TURQ,2)
	var waiting: bool = f.follow>0 and f.swing<=0
	var riposte := bool(f.get("riposte",false))
	var step: bool = riposte and f.get("brace",0)>0
	if f.wind<=0 and not waiting and not step:
		# Only direct attacks are safe to mark: a delayed floor pattern can
		# still hurt even if its owner is beginning to recover.
		if f.boss and f.recover>.026 and f.swing<=0 and f.action in Data.BOSS_PUNISH_CUE and foot.x>=-16 and foot.x<=656:
			var open_at := Vector2(clampf(at.x,36,604),maxf(105.0,at.y)).round()
			n.draw_rect(Rect2(open_at.x-25,open_at.y-8,50,17),Color(INK,.96))
			n.draw_rect(Rect2(open_at.x-25,open_at.y+8,50,1),TURQ)
			_text(n,font,open_at-Vector2(0,1),"可反打",11,TURQ,38,0)
		return
	var elapsed := _life(f,"wind","wind_max")
	if step: elapsed = _life(f,"brace","brace_max")
	elif waiting: elapsed = clampf(1.0-f.follow/.162,0,1)
	var parry := not step and bool(f.red)
	var warn: bool = f.action not in NO_HIT
	var shade := RUBY if parry else (THREAT if warn else ICE)
	var narrow := not bool(f.boss) and not riposte
	var w := 21 if narrow else 52
	if riposte: w=44
	if step:
		shade=GOLD
		w=32
	var where := Vector2(clampf(at.x,12+w*.5,628-w*.5),maxf(105.0,at.y)).round()
	if foot.x < -24 or foot.x > 664:
		if warn and not step:
			var edge := 1 if foot.x<0 else -1
			where=Vector2(12 if edge==1 else 628,foot.y-46)
			for d in [-1,1]: n.draw_line(where+Vector2(7*edge,d*6),where,shade,3)
		return
	var icon := where+Vector2(0 if narrow else (-14 if riposte else -17),0)
	n.draw_rect(Rect2(where.x-w*.5,where.y-8,w,17),Color(INK,.96))
	n.draw_rect(Rect2(where.x-w*.5,where.y+7,w,2),Color("#563847"))
	n.draw_rect(Rect2(where.x-w*.5,where.y+7,maxf(1,roundf(w*elapsed)),2),shade)
	if step:
		_brace_step(n,f,foot,elapsed)
		_text(n,font,where-Vector2(0,1),"起身" if f.wake else "卸身",11,GOLD,28,0)
		return
	if parry:
		for side in [-1,1]:
			n.draw_line(icon+Vector2(0,-6),icon+Vector2(5*side,0),shade,2)
			n.draw_line(icon+Vector2(5*side,0),icon+Vector2(0,5),shade,2)
		n.draw_rect(Rect2(icon.x-1,icon.y-1,2,2),PAPER if f.wind<.145 else shade)
		# Small, local red glint on the hand, never a screen flash.
		_cel(n,"warning",foot+Vector2(16*f.face,-30),fposmod(t*2,1),1,.43+elapsed*.55)
	elif warn:
		n.draw_rect(Rect2(icon.x-1,icon.y-6,3,7),shade)
		n.draw_rect(Rect2(icon.x-1,icon.y+3,3,2),PAPER)
	else:
		n.draw_line(icon+Vector2(-4,0),icon+Vector2(4,0),shade,2)
		n.draw_line(icon+Vector2(0,-4),icon+Vector2(0,4),shade,2)
	if riposte: _text(n,font,where+Vector2(6,-1),"反击",11,PAPER,28,0)
	elif not narrow: _text(n,font,where+Vector2(6,-1),str(f.action_name),10,PAPER,36,0)

func _player_state(n, p: Dictionary, cx: float, t: float) -> void:
	var pt := _body(p,cx)
	var hand := pt+Vector2(16*p.face,-24)
	if p.ward>0: _cel(n,"ward",pt,fposmod(t*1.57,1),1,minf(.91,p.ward*3.0))
	if p.parry>0: _cel(n,"guard",pt,fposmod(t*2.1,1),p.face)
	if p.slow_time>0: _cel(n,"cold",pt,fposmod(t*1.44,1))
	if p.surge>0: _cel(n,"charge",hand,fposmod(t*1.54,1),1,.71,Vector2(.62,.62))
	if p.charge>0:
		var at := (pt+Vector2(0,-65)).round()
		_cel(n,"charge",hand,fposmod(t*2.05,1),1,.54+p.charge*.46)
		n.draw_rect(Rect2(at.x-17,at.y-2,34,5),INK)
		n.draw_rect(Rect2(at.x-16,at.y-1,roundf(32*p.charge),3),GOLD if p.charge<.8 else PAPER)

func _missile(n, s: Dictionary, cx: float, t: float) -> void:
	# Draw each actual fan arrow only while it is in the live shot table.
	# Pre-tilted feathers stay on the pixel grid, even on the low-power path.
	if s.friendly and s.get("move",{}).get("form","")=="bow":
		var lane := "up" if s.vy<0 else ("down" if s.vy>0 else "level")
		_cel(n,"form_arrow_"+lane,_point(s,cx)+Vector2(0,-29),fposmod(t*4.0,1.0),int(s.face))
		return
	var shot := "hostile"
	if s.friendly: shot = "cloud" if s.heavy or s.pierce else ("ally" if s.source=="ally" else "arrow")
	elif s.kind=="frost": shot="frost"
	var tilt := atan2(float(s.vy),absf(s.vx))*float(s.face)
	_cel(n,shot,_point(s,cx)+Vector2(0,-24),fposmod(t*4,1),int(s.face),1.0,Vector2.ONE,tilt)

func _spell(n, e: Dictionary, pos: Vector2, age: float, bond: String) -> void:
	var kind := str(e.id)
	var scale_x := 1.0
	var duration := .36
	var strength := 1.0
	var start := .0
	if kind == "fire": kind="embers"
	match kind:
		"arcade":
			var nova := str(NOVA.get(e.get("weapon",""),""))
			if not nova.is_empty():
				_cel(n,nova,pos,age/.46,int(e.get("face",1)),.94)
			return
		"rain":
			scale_x=float(e.reach)/96.0
			strength=.92
			start=.625
			duration=.177
		"smash": scale_x = float(e.reach)/167; duration = .47
		"pierce": scale_x = float(e.reach)/80.0; duration = .23
		"bond":
			kind = str(FINISH.get(bond,"bond"))
			duration=.39
			strength=.82
			if kind in ["ward","heal"]:
				scale_x=1.6
				_cel(n,"perfect",pos,age/.375,1,.74,Vector2(1.29,.81))
		"quake": scale_x = float(e.reach)/92.0; duration = .43
		"wall": duration = .34
		"storm": duration = .29
		"turret":
			strength=.92
			start=.625
			duration=.18
	if Cels.FRAMES.has(kind):
		_cel(n,kind,pos,start+age/duration*(1.0-start),1,strength,Vector2(scale_x,1))

func _incoming(n,h: Dictionary,cx: float) -> void:
	if h.kind not in ["rain","turret"] or h.delay<=0 or h.delay>.18: return
	# A volley must already be falling before the hit event. Frame 5 makes
	# contact, then the burst event continues the same strip from frame 5.
	var progress := 1.0-float(h.delay)/minf(.18,float(h.delay_max))
	var scale_x := float(h.rx)/96.0 if h.kind=="rain" else 1.0
	_cel(n,h.kind,_point(h,cx),progress*.625,1,.82,Vector2(scale_x,1.0))

func _form_wind(n, hero: Dictionary, e: Dictionary, cx: float, shake: bool) -> void:
	# The bow steps back and the spear steps in; an old event position would
	# leave the wind-up behind. A stun/roll/swap must kill the wind-up too.
	if hero.pose!="skill_a" or hero.get("form_active","")!=e.form or hero.swing_id!=e.swing_id: return
	var q := float(hero.t)/maxf(.001,float(e.duration))
	if q<1.0:
		_cel(n,"form_draw_"+str(e.form),_body(hero,cx),q,int(e.face),.84 if shake else .62)

func _form_release(n, hero: Dictionary, e: Dictionary, pos: Vector2, age: float, shake: bool) -> void:
	var school := str(e.get("form",""))
	if not FORM_TIP.has(school): return
	var face := int(e.face)
	var tip: Vector2 = FORM_TIP[school]
	var at := pos+Vector2(tip.x*face,tip.y)
	var q := age/float(FORM_LIFE[school])
	# The turn and lift must ride the actor clock through hitstop and haste.
	# Dust and bow recoil, on the other hand, are free after release. Keep
	# their original world point even after a dodge or instant jump cancel.
	if school in ["blade","spear"] and hero.get("form_active","")==school and hero.swing_id==e.swing_id:
		q=maxf(0.0,float(hero.t-hero.wind_max))/maxf(.001,float(hero.pose_len-hero.wind_max))
	if q>=1.0: return
	var opacity := .84 if school=="bow" or _contacts.has(e.swing_id) else .56
	_cel(n,"form_"+school,at,q,face,opacity if shake else opacity*.76)

func _weapon(n, e: Dictionary, pos: Vector2, age: float) -> void:
	if FORM_TIP.has(e.get("form","")): return # form_impact owns the stroke
	var family := str(e.id)
	if not NOVA.has(family): return
	var effect := family
	var action := str(e.action)
	var combo := clampi(int(e.get("combo",e.get("amount",1))),1,4)
	# A sweep survives a miss or a block; an extended bright edge does not.
	# Use the swing snapshot, never p.confirmed (which may already have reset).
	var confirmed := not e.has("swing_id") or _contacts.has(e.swing_id)
	var opacity := .82 if confirmed else .53
	if action=="air_attack":
		var air_stage := clampi(int(e.get("air_combo",1)),1,2)
		_cel(n,family+"_air"+str(air_stage),pos,age/(.158 if air_stage==1 else .19),e.face,opacity)
		return
	if action=="attack": effect += str(combo)
	elif action=="heavy": effect += "_lift"
	else: effect += "_"+action
	if not Cels.FRAMES.has(effect): return
	var duration := .150 if family!="heavy" else .208
	if action=="skill_b": duration=.44 if family=="heavy" else .36
	elif action=="skill_a": duration=.34
	elif action=="heavy": duration=.35
	elif combo==4: duration=.255
	elif action=="attack" and NORMAL_TRAIL.has(family):
		# Release the brush before the next wind-up; a late edge would
		# mask the recoil and make the first and second hits look fused.
		duration=NORMAL_TRAIL[family][combo-1]
	if not confirmed: duration*=.83
	# Full energy also emits a real shock wave. Keep this contact trail short
	# and translucent so it doesn't wash out either the fighters or the nova.
	if e.get("arcade",false):
		_cel(n,effect,pos,age/.23,e.face,.50,Vector2(.82,.85))
	else:
		_cel(n,effect,pos,age/duration,e.face,opacity)

func _enemy_action(n, battle, e: Dictionary, pos: Vector2, age: float, cx: float) -> void:
	var action := str(e.action)
	if age > .42: return
	if action in PROJECTILES: return # projectile position comes from shots
	if action in AREA or action in ["rally","altar","mend"]:
		_cel(n,"warning",pos+Vector2(e.face*21,-36),age/.184,1,.83)
		return
	if not Cels.FRAMES.has(action): return
	var point := pos
	var duration := .27
	if action in DASH:
		# Match the combatant by UID on counters. Legacy events only give
		# the type, so pick the best matching actor on the locked path.
		var best := 300.0
		if action=="flurry" and not e.has("reach"): action="follow"
		else:
			var travel := float(Data.move_for(e.id,action)[7])
			for f in battle.enemies:
				if f.id != e.id or f.face != e.face or f.action != action or f.hp<=0: continue
				if e.has("target") and f.uid!=e.target: continue
				var p := _point(f,cx)
				var along := float((p.x-pos.x)*e.face)
				if along < -4 or along>travel+6 or absf(p.y-pos.y)>5: continue
				var cost := absf(p.y-pos.y)*5+absf(along-minf(1,age/(.27 if action=="ride" else .16))*travel)
				if cost < best: best=cost; point=p
		duration=.34 if action=="ride" else .24
	elif action in ["slam","sweep","spikes"]: duration=.38
	_cel(n,action,point,age/duration,int(e.face))
	if e.get("riposte",false) and age<.14:
		# Snap the small red glint off the leading hand, not the entire screen.
		var q := age/.14
		var start := (point+Vector2((14+13*q)*e.face,-29)).round()
		var end := (start+Vector2(13*e.face,-6)*(1.0-q)).round()
		n.draw_line(start,end,Color(RUBY,1-q),3.0)
		n.draw_line(start,end,Color(PAPER,1-q),1.0)

func _assist(n, e: Dictionary, pos: Vector2, age: float, cx: float) -> void:
	var v := Vector2(float(e.fx)-cx,float(e.fy))
	var face := 1 if v.x>=pos.x else -1
	var scale_ := .72 if e.auto else .86
	match e.id:
		"顾怀安","沈青": _cel(n,"song",pos,age/.54,face,scale_)
		"石大牛","周重山": _cel(n,"tide",pos,age/.49,face,scale_)
		"苏宛": _cel(n,"rice",pos,age/.55,face,scale_,Vector2(.8,.8))
		"柳青禾","马六": _cel(n,"fletch",pos,age/.23,face)
		"秦铁","墨羽": _cel(n,"wheel",v,age/.53,face,scale_,Vector2(.65,.65))
		"阿蛮","裴元","鹿鸣":
			var ink := "country" if e.id=="鹿鸣" else ("blade2" if e.id=="阿蛮" else "spear2")
			_cel(n,ink,v,age/.39,face,scale_)

## One anchored impact, drawn from the event rather than the target's later
## pose. Hero hurt uses the hero body, not the attacking id (e.g. a wolf).
static func _contact_point(e: Dictionary, pos: Vector2) -> Vector2:
	var lift := 25.0
	if e.type!="hurt" and e.get("air_combo",0)==0:
		var target := str(e.get("id",""))
		match target:
			"trap": lift=8.0
			"wolf": lift=17.0
			"cart","supply": lift=20.0
			"rider": lift=39.0
			"guard","hammer","brute": lift=30.0
			_:
				if LETTER.has(target): lift=35.0
	var offset := -int(e.get("face",1))*12 if e.type=="block" else 0
	return pos+Vector2(offset,-lift)

## Solid at contact, then torn into a dry taper. The first pixels stay at
## the registered collision while the weapon and the victim move apart.
func _streak(n, at: Vector2, vector: Vector2, shade: Color, q: float, width: float) -> void:
	var head := (at+vector*(.78+.31*q)).round()
	var tail := (at+vector*(.98*q*q)).round()
	var a := 1.0-q*q
	n.draw_line(tail,head,Color(INK,.75*a),width+2)
	n.draw_line(tail,head,Color(shade,a),width)
	n.draw_line(tail,tail.lerp(head,.73).round(),Color(PAPER,a),1.0)

## A single pressure mark cut from the same line as the swing. The black
## shoulders make the instant of contact legible against a sunlit background.
## No new hit, damage, airborne cue or second pulse when it breaks apart.
func _bite(n, at: Vector2, axis: Vector2, shade: Color, school: String, beat: int, strong: bool, q: float) -> void:
	if q<0.0 or q>=1.0: return
	var heavy := school=="heavy"
	var point := school in ["spear","bow"]
	var length := (33.0 if strong else 22.0+clampi(beat,1,3)*2.0)
	if point and not strong: length+=3.0
	var radius := (7.0 if strong else 4.0) + (2.0 if heavy else -1.0 if point else 0.0)
	var edge := Vector2(-axis.y,axis.x)
	var lift := 1.0-(1.0-q)*(1.0-q)
	var a := 1.0-q*q
	var pigment := Color("#ff8740") if shade==GOLD else Color("#599f9f")
	var reach := length*(.81+.35*lift)
	# A short pressure key followed by two flecks peeling away. Keep the
	# negative space between the flecks so a crowd doesn't turn into bloom.
	if q<.52:
		var tail := at-axis*radius*(1.3-1.5*q)
		var hub := at+axis*radius
		var tip := at+axis*reach
		for i in 3:
			var width := maxf(1.0,radius*float([1.12,.89,.38][i])*(1.0-q))
			var ink:Color = [INK,pigment,PAPER][i]
			var end := tip-axis*i*2
			n.draw_colored_polygon(PackedVector2Array([(tail+axis*i).round(),(hub-edge*width).round(),
				end.round(),(hub+edge*width).round()]),Color(ink,a))
	for side in [-1,1]:
		var ray:Vector2 = axis*(.6 if side<0 else .42)+edge*side*(.30 if point and not strong else .60)
		var head := (at+ray*length*(.63+.67*lift)).round()
		var tail := (at+ray*length*(.19+1.03*lift)).round()
		n.draw_line(tail,head,Color(INK,.89*a),4 if heavy or strong else 3)
		n.draw_line(tail,head,Color(shade,a),2 if heavy or strong else 1)
		if q>.21:
			n.draw_rect(Rect2(head-Vector2.ONE,Vector2(3,2)),Color(PAPER,a))

func _contact_ink(n, e: Dictionary, at: Vector2, age: float, shake := false) -> void:
	if e.get("source","")=="ally" or e.get("surface","")=="object": return
	var face := int(e.get("face",1))
	var kind := str(e.get("impact","light"))
	var surface := str(e.get("surface","body"))
	var strong := bool(e.get("heavy",false)) or kind in ["heavy","launch","slam"]
	# Don't stack a third bright centre on the dedicated break/execute art.
	if kind in ["break","execute"] or e.get("critical",false): return
	var limit := .14 if strong else .097
	if age>=limit: return
	var q := age/limit
	if e.type=="block" or surface=="armor":
		# An intact guard catches the swing on a vertical rim. Armour chips
		# toss two short flecks back, rather than promising hitstun.
		if e.type=="block":
			var rim := PackedVector2Array([at+Vector2(5*face,-14),at+Vector2(0,-8),at+Vector2(0,8),at+Vector2(5*face,14)])
			n.draw_polyline(rim,Color(INK,.9*(1-q*q)),5.0)
			n.draw_polyline(rim,Color(ICE,1-q*q),3.0)
		_streak(n,at,Vector2(-15*face,-11),ICE,q,2)
		_streak(n,at,Vector2(-10*face,8),ICE,q,2)
		return
	var beat := int(e.get("combo",0))
	var school := str(e.get("weapon",""))
	var slope := -0.62 if beat==2 else .55
	var colour := GOLD
	if e.get("action","")=="attack" and beat in [1,2,3,4] and NORMAL_LINE.has(school):
		slope=NORMAL_LINE[school][beat-1]
	elif school in ["bow","spear"]: slope=-.09
	if e.type=="hurt":
		slope=-.35
		colour=RUBY
	elif kind=="launch" or e.get("air_combo",0)==1:
		colour=TURQ
		slope=-2.45
	elif kind=="slam" or e.get("air_combo",0)==2: slope=2.2
	elif e.get("source","")=="parry": colour=TURQ
	var force := Vector2(face,slope).normalized()
	var accent := 5.0 if e.type=="hit" and not strong and beat==3 else 0.0
	_streak(n,at,force*(29.0 if strong else 19.0+accent),colour,q,4 if strong else 3)
	_streak(n,at,-force*(12.0 if strong else 8.0),colour,q,2)
	if strong: _streak(n,at,force.orthogonal()*12,colour,q,2)
	if shake and e.type=="hit" and e.get("source","")=="hero" and e.get("stop_ticks",0)>0 and surface=="body":
		_bite(n,at,force,colour,school,beat,strong,q)

func _impact(n, e: Dictionary, pos: Vector2, age: float, shake: bool) -> void:
	if age>=.43: return
	var weight := bool(e.get("heavy",false))
	var p := _contact_point(e,pos)
	var effect := str(e.type)
	var alpha := 1.0
	var duration := .192
	var scale_ := Vector2.ONE
	var kind := str(e.get("impact",""))
	var surface := str(e.get("surface",""))
	var face := int(e.get("face",1))
	match effect:
		"hit":
			# Break/execute and damage arrive on the same simulation tick.
			# Let the dedicated marker own this contact, not two full bursts.
			if kind in ["break","execute"] or e.get("critical",false): return
			effect = "crit" if weight else "hit"
			if e.get("source","")=="ally":
				alpha=.69; scale_=Vector2(.8,.8); duration=.15
			elif e.get("air_combo",0)==2: effect="drive_down"; duration=.22
			elif e.get("air_combo",0)==1: effect="catch_air"; duration=.175
			elif kind=="launch": effect="catch_air"; duration=.18
			elif surface=="armor": effect="block"; duration=.146; scale_=Vector2(.61,.61)
			elif surface=="object":
				effect="chain_cut" if e.get("combo",0)>=3 else "hit"
				duration=.15; scale_=Vector2(.77,.77)
			elif e.get("source","")=="parry": effect="catch_air"; duration=.18
			elif e.get("action","")=="arcade": effect="chain_cut"; duration=.24
			elif e.get("combo",0)>=3: effect="chain_cut"; duration=.19
			elif weight: duration=.239
		"block": duration=.189; scale_=Vector2(.77,.85)
		"hurt": duration=.231
		"break": duration=.344
		"execute": duration=.285
		"kill":
			if e.get("z",0)>4: return
			effect="fall"; p=pos; duration=.35
		"down": effect="fall"; p=pos; duration=.43
	# Stop locks combat, not wall-time event ages. Hold a single bright cel
	# through most of that short pause; never jitter camera or damage anchors.
	var hold := minf(.065,float(e.get("stop_ticks",0))*.006)
	var elapsed := maxf(0.0,age-hold)
	if elapsed>=duration: return
	_cel(n,effect,p,elapsed/duration,face,alpha,scale_)
	if e.type in ["hit","hurt","block"]: _contact_ink(n,e,p.round(),elapsed,shake)

## Pin the small, single-use brush marks to the cast, never to today's
## player position. Live status circles, damage and hit stop belong to the
## simulation. Pixel centres are snapped only after projection.
func _item_stroke(n, path: PackedVector2Array, ink: Color, alpha: float) -> void:
	n.draw_polyline(path,Color(INK,alpha*.8),4.0,false)
	n.draw_polyline(path,Color(ink,alpha),2.0,false)

func _item_cast(n, id: String, pos: Vector2, face: int, age: float) -> void:
	if age<0 or age>=.54 or pos.x< -70 or pos.x>710: return
	var t := age/.54
	var fade := 1.0-t*t
	var ease := t*(2.0-t)
	var mid := (pos-Vector2(0,26)).round()
	match id:
		"heal":
			# Steam curls off the bowl, with two ascending jade crosses.
			for side in [-1,1]:
				var base := (mid+Vector2(side*21,15-36*ease+(5 if side<0 else 0))).round()
				var steam := PackedVector2Array()
				for j in range(6):
					steam.append(base+Vector2(roundf(2*sin(j*1.2-t*8)),j*3))
				_item_stroke(n,steam,PAPER,fade*.66)
				var p := base-Vector2(0,6)
				for arm in [Vector2(1,0),Vector2(0,1)]:
					_item_stroke(n,PackedVector2Array([p-arm*5,p+arm*5]),LEAF,fade)
				n.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),Color(PAPER,fade))
		"rage":
			# Double drumbeat. Leave a gap over the fighter's head and feet.
			for beat in range(2):
				var q := (t-.26*beat)/.74
				if q<0 or q>=1: continue
				for side in [-1,1]:
					var ring := PackedVector2Array()
					for j in range(-4,5):
						ring.append((mid+_ellipse[posmod(j,40)]*Vector2(side*(20+33*q),18+14*q)).round())
					_item_stroke(n,ring,GOLD if beat else DANGEROUS,1.0-q*q)
		"frost":
			# Six little side crystals. The affected foes carry their own
			# frost at their feet; this fan does not preview an attack area.
			for side in [-1,1]:
				for j in range(-1,2):
					var tip := (mid+Vector2(side*(16+ease*(42-12*absi(j))),j*(8+13*ease)-5*t)).round()
					for arm in [Vector2(0,6),Vector2(4,-2),Vector2(4,2)]:
						_item_stroke(n,PackedVector2Array([tip-arm,tip+arm]),ICE,fade)
					n.draw_rect(Rect2(tip-Vector2.ONE,Vector2(2,2)),Color(PAPER,fade))
		"flame":
			# A forward scatter of sparks. The separate hazard owns the
			# landing point (including clamping at either end of the lane).
			for j in range(5):
				var q := (t-j*.05)/.8
				if q<0 or q>=1: continue
				var root := mid+Vector2(face*14,j*2-3)
				_streak(n,root,Vector2(face*(42-j*3),-25+j*10),RUBY if j%2 else GOLD,q,2.0)
		"ward":
			# Two chased brass plates lock together around the ward cel.
			for side in [-1,1]:
				var offset := roundf(15.0*pow(maxf(0,1-4*t),2))
				var a := mid+Vector2(side*offset,0)
				var plate := PackedVector2Array([a+Vector2(side*3,-26),a+Vector2(side*24,-19),
					a+Vector2(side*24,6),a+Vector2(side*15,15),a+Vector2(side*3,22)])
				_item_stroke(n,plate,GOLD,fade)
				var stud := a+Vector2(side*24,-6)
				n.draw_rect(Rect2(stud-Vector2(3,3),Vector2(6,6)),Color(INK,fade))
				n.draw_rect(Rect2(stud-Vector2(2,2),Vector2(4,4)),Color(PAPER,fade))

func _event(n, battle, e: Dictionary, cx: float, shake: bool) -> void:
	var kind := str(e.type)
	var pos := _body(e,cx)
	var age := float(e.get("age",0))
	if age > .77 or pos.x < -340 or pos.x>980: return
	match kind:
		"arsenal_item": _item_cast(n,str(e.id),pos,int(e.get("face",1)),age)
		"jump": _cel(n,"takeoff",pos,age/.245,int(e.face))
		"launch": _cel(n,"toss",pos,age/.26,int(e.face),.88)
		"land": _cel(n,"touchdown",pos,age/.228,int(e.face))
		"slam":
			if e.get("target",0)==0:
				_cel(n,"crater",pos,age/.37,int(e.face))
			else:
				_cel(n,"scatter",pos,age/.29,int(e.face),.91)
		"arcade_burst":
			# A gather is NOT the pulse. Follow the live actor's wind-up,
			# including haste, hitstop and interruptions. Only burst:arcade
			# can emit the actual contact art, at the simulator's centre.
			var hero: Dictionary = battle.player
			if hero.get("arcade",false) and hero.pose=="skill_b":
				var gather := float(hero.t)/maxf(.001,float(e.get("duration",.2)))
				_cel(n,"gather_qi",_body(hero,cx)+Vector2(15*hero.face,-27),gather,int(hero.face))
		"sky_hit":
			if age<.22:
				var tone: Color = {"blade":GOLD,"spear":TURQ,"heavy":RUBY,"bow":ICE}.get(str(e.id),PAPER)
				var f := 1.0-age/.22
				var heel := _point(e,cx)
				var dir := float(e.get("face",1))
				for i in range(3):
					var step := float(i*6)
					var at := pos+Vector2(-dir*(18.0+step),-20.0-step*.6)
					var tip := pos.lerp(heel,minf(1.0,.32+age*4.1))+Vector2(dir*(4.0+step),-4)
					n.draw_line(at.round(),tip.round(),Color(tone,f*(.94-i*.16)),2.0 if i==0 else 1.0)
		"form_impact": _form_release(n,battle.player,e,pos,age,shake)
		"slash":
			# Haste or a cancel can overtake a brush mark. Keep the impact
			# on its target, but do not draw an old stroke over a new swing.
			if e.action=="attack" and e.has("swing_id") and battle.player.get("swing_id",0)>e.swing_id: return
			_weapon(n,e,pos,age)
		"enemy": _enemy_action(n,battle,e,pos,age,cx)
		"burst": _spell(n,e,pos,age,battle.bond_name)
		"shot":
			if e.friendly and e.get("form","")!="bow":
				var who: Dictionary = battle.player if e.id=="hero" else battle.ally
				var face := int(e.get("face",who.get("face",1)))
				if e.id=="hero" and (e.get("combo",0)==4 or e.get("action","")=="heavy"):
					var flare := "bow_lift" if e.get("action","")=="heavy" else "bow4"
					_cel(n,flare,pos-Vector2(8*face,0),age/.22,face)
				else: _cel(n,"fletch",pos,age/.17,face)
		"hit","hurt","block","execute","break","kill","down":
			_impact(n,e,pos,age,shake)
		"parry":
			var dir := int(e.get("face",battle.player.face))
			var pivot := pos+Vector2(dir*19,-25)
			_cel(n,"parry",pivot,age/.365,dir,.94,Vector2(.85,.85))
			if age<.153:
				var q := age/.153
				_streak(n,pivot,Vector2(dir*28,-17),TURQ,q,4)
				_streak(n,pivot,Vector2(dir*12,17),TURQ,q,2)
		"dodge": _cel(n,"dodge",pos,age/.284,int(e.face))
		"perfect": _cel(n,"perfect",pos,age/.57)
		"phase": _cel(n,"phase",pos,age/.74)
		"heal","mend": _cel(n,"heal",pos,age/.75)
		"rally": _cel(n,"retinue",pos,age/.61)
		"assist": _assist(n,e,pos,age,cx)
		"ally":
			var school := str(Data.FRIEND.get(e.id,["blade"])[0])
			if school != "bow" and e.id!="顾怀安":
				_cel(n,school+"1",pos,age/.235,int(e.face),.66,Vector2(.83,.89))
		"skill":
			if not e.get("arcade",false) and not FORM_TIP.has(e.get("form","")):
				_cel(n,"charge",pos+Vector2(14*int(e.face),-29),age/(.127 if e.action=="skill_a" else .218))
		"swing":
			if FORM_TIP.has(e.get("form","")): _form_wind(n,battle.player,e,cx,shake)
			elif e.action=="heavy": _cel(n,"charge",pos+Vector2(16*int(e.face),-29),age/.134)
		"swap": _cel(n,"charge",pos+Vector2(0,-26),age/.24,1,.67,Vector2(.79,.79))

func _number(n, e: Dictionary, cx: float, font: Font) -> void:
	var age := float(e.get("age",0))
	var amount := int(e.get("amount",0))
	if age>.719 or amount<=0: return
	var kind := str(e.type)
	var text := str(amount)
	var shade := PAPER
	var size := 14
	var priority := 0
	match kind:
		"hit":
			if e.get("surface","")=="armor": shade=ICE; size=12; text="甲"+text
			elif e.get("critical",false): size=19; shade=GOLD; priority=1
			elif e.get("heavy",false): size=16; shade=GOLD
			elif e.get("source","")=="ally": size=12; shade=TURQ
		"hurt": shade=RUBY; size=16; text="-"+text; priority=1
		"mend","heal": shade=LEAF; size=14; text="+"+text
		"arsenal_item":
			if e.id!="rage": return # heal already has a number; frost counts foes.
			shade=GOLD; size=12; text="气+"+text
		"block": shade=ICE; size=12; text="挡"+text
		_: return
	var base := _body(e,cx)
	if base.x<0 or base.x>640: return
	var dir := int(e.get("face",-1))
	var high: bool = e.get("z",0.0)>5.0
	var desired := (base+Vector2(dir*((26 if high else 15)+age*15),-47-24*sqrt(age))).round()
	desired.y=maxf(87,desired.y)
	var w := float(5+text.length()*(size*.65))
	if text.begins_with("甲") or text.begins_with("挡") or text.begins_with("气"): w+=size*.35
	var actual := Rect2(desired-Vector2(w/2.0,size*.5),Vector2(w,size+1))
	actual.position.x = clampf(actual.position.x,5,635-w)
	var placed := false
	for row in range(5):
		var busy := false
		for taken in _labels:
			if taken.intersects(actual): busy=true; break
		if not busy:
			placed = true
			break
		actual.position.y -= size+2
		if actual.position.y<119:
			actual.position.y=desired.y+5
			actual.position.x = clampf(actual.position.x+dir*(w+3),5,635-w)
	if not placed:
		if priority==0: return
		actual.position.y = 133.0
		for taken in _labels:
			if taken.intersects(actual): return
	_labels.append(actual)
	var ease := minf(1.0,(.72-age)*4.3)
	_text(n,font,actual.get_center(),text,size,Color(shade,ease),ceilf(w)+4)

func _caption_home(battle,cx: float) -> void:
	_caption_x=320
	for f in battle.enemies:
		if f.hp<=0: continue
		if f.get("riposte",false):
			if f.y-_height(f)>145: continue
		elif not f.boss or f.y>247 or (f.wind<=0 and f.follow<=0 and f.broken<=0): continue
		var sx := float(f.x)-cx
		if absf(sx-320)<180:
			_caption_x=180 if sx>320 else 460
			return
	for f in battle.enemies:
		if f.hp<=0 or f.get("z",0)<=0 or float(f.y)-float(f.z)-_height(f)>124: continue
		var sx := float(f.x)-cx
		if absf(sx-320)<134:
			_caption_x=180 if sx>320 else 460
			return

func _bond_banner(n,battle,font: Font) -> void:
	var q := clampf(1.0-battle.combo_time/1.32,0,1)
	var alpha := clampf(minf(q,1.0-q)*11,.0,1)
	var who := str(battle.ally.get("name",""))
	var reserve := str(battle.reserve_name)
	var name_ := str(battle.bond_name)
	if _caption_x!=320 or not n is CanvasItem:
		_caption(n,font,who+" · "+name_+" · "+reserve,GOLD,alpha)
		return
	# Battle expression portraits use the existing cast portrait atlas.
	# Draw them above the field, never over a fighter's tell or the controls.
	var v := clampf(1.0-minf(q,1.0-q)*6,.0,1.0)
	var travel := roundf(29.0*v*v)
	var pos := Vector2(320,115)
	_cel(n,"plaque",pos,.0,1,alpha,Vector2(1.72,1.4))
	if alpha>.18:
		for sign_ in [-1,1]:
			var s := .48*(1.0-.32*v)
			var x: float = 320+sign_*(113+travel)
			var rect := Rect2(x-64*s,134-96*s,128*s,96*s)
			_actors.portrait(n,rect,who if sign_<0 else reserve,"battle")
			var a := Vector2(320+sign_*74,113)
			n.draw_line(a+Vector2(-3,-10),a+Vector2(3,10),Color(GOLD,alpha),2.0)
			n.draw_line(a+Vector2(1,-9),a+Vector2(6,8),Color(TURQ,alpha*.7),1.0)
	_text(n,font,Vector2(320,107),name_,17,Color(GOLD,alpha),132,1)
	_text(n,font,Vector2(320,124),who+"   ·   "+reserve,11,Color(PAPER,alpha),144,1)

## One focal line at a time. Never stamp a second number for execute/kill,
## and never let an automatic support cast erase a boss or parry warning.
func _cues(n, battle, events: Array, font: Font) -> void:
	if battle.combo_time>0:
		_bond_banner(n,battle,font)
		return
	var best := -1
	var msg := ""
	var c := PAPER
	var alpha := 1.0
	for e in events:
		var age := float(e.get("age",0))
		var label := str(e.get("text",""))
		if age>.845 or label.is_empty(): continue
		var rank := -1
		var color := GOLD
		var lifetime := .8
		match e.type:
			"phase":
				label=str(label).split(" · ")[0]+" · "+str(LETTER.get(e.id,"变招"))
				if e.id=="xiongba" and battle.field.kind=="brazier": label="熊霸 · 震落火盆"
				if e.id=="poqi" and battle.field.kind=="watch" and battle._level.get("id","")=="p3":
					label="跛脚七 · 断索未成" if battle.field.rope=="disarmed" else "跛脚七 · 断索横扫"
				color=Color("#ff9270"); rank=9; lifetime=.85
			"parry","perfect": color=TURQ; rank=8
			"error": rank=7; color=DANGEROUS
			"interrupt": rank=6; color=TURQ; lifetime=.43
			"break": color=ICE; rank=6
			"execute": rank=5; lifetime=.5
			"down": color=ICE; rank=5
			"rally": rank=4; color=DANGEROUS
			"arcade_burst":
				label="爆气 · "+label
				rank=5; lifetime=.77
			"skill":
				if e.get("arcade",false): continue
				rank=3; lifetime=.665
			"assist":
				if e.auto: continue
				rank=3; color=TURQ
			"swap": rank=2; lifetime=.48; color=PAPER
			"exit": rank=2; lifetime=.83
			"mend","heal": rank=1; color=LEAF
			_: continue
		if rank < best or age>=lifetime: continue
		msg=label; best=rank; c=color; alpha=minf(1.0,(lifetime-age)*7)
	if best>=0: _caption(n,font,msg,c,alpha)

func overlay(canvas: CanvasItem, battle, camera_x: float, t: float, frame_events: Array, font: Font, settings: Dictionary) -> void:
	_overlay(canvas,battle,camera_x,float(battle.clock) if battle != null else t,frame_events,font,settings)

func _overlay(n, battle, cx: float, t: float, frame_events: Array, font: Font, settings: Dictionary) -> void:
	if battle.player.is_empty(): return
	_labels.clear()
	_contacts.clear()
	for e in frame_events:
		if e.type=="hit" and e.get("source","")=="hero" and e.get("swing_id",-1)>=0:
			_contacts[e.swing_id]=true
	var shake := bool(settings.get("shake",true))
	if not battle.field.kind.is_empty(): _field_overlay(n,battle,cx,t,font)
	for h in battle.hazards: _incoming(n,h,cx)
	for e in frame_events:
		if e.type not in CONTACT: _event(n,battle,e,cx,shake)
	for s in battle.shots: _missile(n,s,cx,t)
	_player_state(n,battle.player,cx,t)
	# Damage can be emitted before the slash that caused it. Contact glints
	# stay in front of that trail, without redrawing or re-spawning them.
	for e in frame_events:
		if e.type in CONTACT: _event(n,battle,e,cx,shake)
	_caption_home(battle,cx)
	_cues(n,battle,frame_events,font)
	# Draw tells on top of sparks. Reserve their cells before floating damage.
	for f in battle.enemies:
		if f.hp<=0: continue
		_warning(n,f,cx,t,font)
		var foot := _body(f,cx)
		var h := _height(f)
		var y := foot.y-h
		var warning: bool = f.wind>0 or f.follow>0 or f.broken>0 or f.get("brace",0)>0
		_labels.append(Rect2(foot.x-26,y-(22 if warning else 1),52,31 if warning else 10))
	if settings.get("numbers",true):
		for i in range(frame_events.size()-1,-1,-1):
			_number(n,frame_events[i],cx,font)

## 黑风山 · the road and broken shackles stay in world space, never in the
## HUD. Timings come from the same clock as the collision and checkpoint.
func _field_cell(n, idx: int, at: Vector2, alpha := 1.0) -> void:
	if at.x < -64 or at.x > 704 or alpha<=0: return
	if _field_sheet==null:
		const SHEET := "res://combat/fx/field_props.png"
		if ResourceLoader.exists(SHEET,"Texture2D"):
			_field_sheet = ResourceLoader.load(SHEET,"Texture2D") as Texture2D
		elif FileAccess.file_exists(SHEET):
			var sheet := Image.new()
			if sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(SHEET))==OK:
				_field_sheet = ImageTexture.create_from_image(sheet)
	if _field_sheet==null: return
	var src := Rect2(128*(idx%5),64*floori(idx/5.0),128,64)
	n.draw_texture_rect_region(_field_sheet,Rect2(at.round()-Vector2(64,48),src.size),src,Color(1,1,1,alpha))

func _field_ground(n,battle,cx: float,t: float) -> void:
	var room = battle.field
	for mark in room.scorches:
		if mark.get("grain",false):
			_spilled_grain(n,_point(mark,cx),mark.age)
		else:
			_field_cell(n,9 if mark.hot else 8,_point(mark,cx),.92-minf(1,mark.age/2.0)*.27)
	if room.kind=="bamboo":
		var root := Vector2(roundf(room.spec.gate-cx),room.spec.split)
		if root.x>665 or root.x< -134: return
		for lane in [-1,1]:
			var show: bool = room.route.is_empty() or (room.route=="shade")== (lane==-1)
			var edge := TURQ if lane==-1 else GOLD
			var strong: bool = room.fork_open and (battle.player.y<root.y)==(lane==-1)
			var alpha := 1.0 if strong else (.81 if show else .22)
			var dy := float(lane*30)
			var steps := PackedVector2Array([root+Vector2(-95,0),root+Vector2(-34,dy),root+Vector2(96,dy),root+Vector2(128,0)])
			n.draw_polyline(steps,Color(INK,.49*alpha),7.0)
			n.draw_polyline(steps,Color(edge,.69*alpha),2.0)
			for j in range(4):
				var pos := root+Vector2(3+j*28,dy)
				for row in [-1,1]:
					var tip := pos+Vector2(-6,row*5)
					n.draw_line(tip,pos,Color(INK,alpha),4.0)
					n.draw_line(tip,pos,Color(edge,alpha),2.0)
		_field_cell(n,4,root+Vector2(roundf(.5*room.spec.length),0))
	elif room.kind=="winch" and not room.anchor.is_empty():
		var a: Dictionary = room.anchor
		var pin := _point(a,cx).round()
		var loose := bool(a.get("loose",false))
		var tip := Vector2(a.cart-cx,0)
		for f in battle.enemies:
			if f.id=="cart": tip.y=f.y-9; break
		var progress := 1.0 if not loose else clampf(room.release/.48,0,1)
		if progress>0 and tip.y>0:
			var start := pin-Vector2(0,16)
			var stop := tip.lerp(start,progress)
			var belly := tip.lerp(stop,.52)+Vector2(0,11+27*(1-progress))
			var nodes := PackedVector2Array([stop.round(),belly.round(),tip.round()])
			n.draw_polyline(nodes,Color(INK,progress),3.0)
			n.draw_polyline(nodes,Color(GOLD,progress),1.0)
			var knot := stop.lerp(tip,fposmod(t*1.09,1))
			knot.y += 11*(1.0-absf(fposmod(t*1.09,1)*2.0-1.0))
			n.draw_rect(Rect2(knot.round()-Vector2(2,1),Vector2(5,2)),Color(PAPER,progress))
		if not loose:
			var rim := PackedVector2Array()
			for v in _ellipse: rim.append((pin+v*Vector2(42,24)).round())
			var tint := TURQ if room.near else GOLD
			n.draw_colored_polygon(rim.slice(0,40),Color(tint,.12))
			n.draw_polyline(rim,Color(INK,.63),3.0)
			n.draw_polyline(rim,Color(tint,.84),1.0)
		_field_cell(n,6 if loose else 5,pin)
		if loose and room.release>0:
			_cel(n,"fletch",pin-Vector2(0,26),1.0-progress)

func _field_overlay(n,battle,cx: float,t: float,font: Font) -> void:
	var room = battle.field
	if room.kind=="bamboo":
		if room.fork_open:
			var x := roundf(room.spec.gate-cx)
			if x>97 and x<506:
				if battle._level.get("id","")=="p2":
					_text(n,font,Vector2(x-21,room.spec.split-43),"上路竹岗",12,TURQ,62)
					_text(n,font,Vector2(x-21,room.spec.split+46),"下路河滩",12,GOLD,62)
				else:
					_text(n,font,Vector2(x-21,room.spec.split-43),"避火",12,TURQ,40)
					_text(n,font,Vector2(x-21,room.spec.split+46),"护民",12,GOLD,40)
		if room.route=="road" and not battle.escort.is_empty() and battle.escort.inv>.71:
			_cel(n,"ward",_point(battle.escort,cx),fposmod(t*1.08,1),1,.71)
	elif room.kind=="winch" and not room.anchor.is_empty() and not room.anchor.get("loose",false):
		var p := _point(room.anchor,cx).round()
		if p.x>=76 and p.x<=542:
			var clr := TURQ if room.near else GOLD
			var top := p-Vector2(0,51+roundf(2.5*sin(t*6)))
			for side in [-1,1]:
				n.draw_line(top,top+Vector2(side*5,-5),INK,4)
				n.draw_line(top,top+Vector2(side*5,-5),clr,2)
			if room.near:
				_text(n,font,p-Vector2(0,76),"交互 · 松索",12,clr,91)
			else:
				_cel(n,"warning",p-Vector2(1,35),fposmod(t*1.21,1),1,.57)
	if room.kind=="watch":
		for h in battle.hazards:
			if h.source=="watch_grain" and h.delay>0.0:
				_grain_sling(n,_point(h,cx).round(),_life(h,"delay","delay_max"))
		return
	if room.kind not in ["rockfall","brazier"]: return
	for h in battle.hazards:
		if h.source not in ["rockfall","brazier"] or h.delay<=0.0: continue
		var landing := _point(h,cx).round()
		if landing.x< -32 or landing.x>672: continue
		var fire: bool = h.source=="brazier"
		var q := _life(h,"delay","delay_max")
		var v := clampf((q-.33)/.67,0,1)
		var mid := Vector2(landing.x,119.0 if fire else 95.0)
		mid.x += roundf((1.0-v)*(5.0*sin(t*6.0) if fire else 8.0))
		mid.y += roundf((landing.y-mid.y)*v*v)
		if fire:
			for side in [-1,1]:
				var knot := mid+Vector2(10*side,-31)
				var rope := Vector2(landing.x+side*12,69)
				if q>.33:
					rope.y -= 73.0*v
					knot.y -= (landing.y-89.0)*v
				if knot.y>66.0:
					n.draw_line(rope,knot,INK,3.0)
					n.draw_line(rope,knot,Color("#e79b52"),1.0)
			_field_cell(n,7,mid)
			for j in range(7):
				var s := fposmod(t*1.75+j*.27,1)
				var place := mid+Vector2(sin(7*s+j)*12,-18-24*s)
				n.draw_rect(Rect2(place.round(),Vector2(2,3)),Color(GOLD,1-s))
		else:
			_field_cell(n,mini(3,floori(q*4)),mid,minf(1,q*9))
			for j in range(4):
				var fade := fposmod(t*1.7+j*.21,1.0)
				var bit := mid+Vector2(-11+j*7,3+(landing.y-mid.y)*fade*fade)
				n.draw_rect(Rect2(bit.round(),Vector2(2,2)),Color(PAPER,.8*(1.0-fade)))

## Granary duel: a taut cord, a loose end and the falling stamped sack.
## The single collision ellipse is painted by ground(), on the same clock.
func _grain_sling(n, foot: Vector2, q: float) -> void:
	if foot.x < -32 or foot.x>672: return
	var v := clampf((q-.48)/.52,0,1)
	var top := Vector2(foot.x,74)
	var at := Vector2(foot.x+roundf(sin(q*14.0)*5*(1-v)),roundf(133+(foot.y-145)*v*v))
	var knot := at-Vector2(0,12)
	var tip := knot.lerp(top,sqrt(v))
	if tip.y>top.y:
		n.draw_line(top,tip.round(),INK,4.0)
		n.draw_line(top,tip.round(),GOLD,2.0)
	if v>0.0:
		n.draw_line(knot,knot+Vector2(4,-5),GOLD,2.0)
		for side in [-1,1]:
			var a := at+Vector2(side*16,-6)
			n.draw_line(a,a-Vector2(0,roundf(v*25)),Color(PAPER,.65),2)
	# Stepped outline, ochre weave and a broken vermilion grain seal.
	for row in [
		[-9,-11,18,24,INK],[-13,-7,26,17,INK],[-7,-9,14,20,Color("#b87740")],
		[-11,-5,22,13,Color("#d99e4d")],[-9,-5,15,10,GOLD],[-6,-15,12,6,INK],
		[-4,-14,8,3,GOLD],[-6,-11,12,2,RUBY],[-5,-5,10,11,WINE],[-3,-4,6,9,RUBY],
		[-1,-3,2,7,PAPER],[-3,-1,6,2,PAPER],[7,1,2,6,Color("#965334")],[-9,-5,3,2,PAPER]
	]:
		n.draw_rect(Rect2(at+Vector2(row[0],row[1]),Vector2(row[2],row[3])),row[4])

func _spilled_grain(n, at: Vector2, age: float) -> void:
	if at.x < -60 or at.x>700: return
	# Chaff arcs out and settles without adding a lingering danger zone.
	for j in range(22):
		var v := clampf(age/(.32+.05*(j%5)),0,1)
		var distance := Vector2((j*41)%97-48,(j*11)%31-15)
		var point := (at+distance*v-Vector2(0,(16+3*(j%4))*4*v*(1-v))).round()
		n.draw_rect(Rect2(point,Vector2(3,2)),Color(INK,.57))
		n.draw_rect(Rect2(point,Vector2(2,1)),GOLD if j%2 else PAPER)
