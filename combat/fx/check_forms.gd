extends SceneTree
## godot --headless --path . -s combat/fx/check_forms.gd
## Real input, simulation events and CanvasItem callbacks; not a GPU/FPS test.
const Battle = preload("res://combat/battle.gd")
const Ink = preload("res://combat/fx/ink_index.gd")
const Actors = preload("res://art/actors.gd")
const CX := 93.0

class Trace extends "res://combat/vfx.gd":
	var calls := []
	func _cel(n,key:String,point:Vector2,progress:float,face:=1,alpha:=1.0,zoom:=Vector2.ONE,angle:=0.0) -> void:
		if progress>=0.0 and progress<1.0 and alpha>.02:
			calls.append([key,point,face,progress,alpha])
		super._cel(n,key,point,progress,face,alpha,zoom,angle)

var fx := Trace.new()
var actors := Actors.new()
var canvas := Node2D.new()
var font: Font
var done := false
var failures := 0
var checks := 0
var frames := 0

func _initialize() -> void:
	font=load("res://art/fonts/ui.otf")
	fx.warm()
	root.add_child(canvas)
	canvas.draw.connect(_test,CONNECT_ONE_SHOT)
	call_deferred("_finish")

func _finish() -> void:
	canvas.queue_redraw()
	for j in 5:
		await process_frame
		if done: break
	_expect(done,"CanvasItem.draw callback not completed")
	print("FORM_FX: %d canvas frames / %d checks / %d failures" % [frames,checks,failures])
	quit(1 if failures else 0)

func _expect(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=10: push_error(why)

func _draw(b, events: Array, full: bool) -> Array:
	fx.calls.clear()
	var before := hash([b.player,b.enemies,b.shots,b.stats,events])
	fx.overlay(canvas,b,CX,b.clock,events,font,{"shake":full,"low_power":not full,"numbers":full})
	_expect(before==hash([b.player,b.enemies,b.shots,b.stats,events]),"VFX mutated combat")
	frames+=1
	return fx.calls.map(func(a): return a[0])

func _track(w: String, face: int, hz: int) -> void:
	var b := Battle.new()
	b.setup({"width":960,"start":400,"start_y":245,"waves":[[{"id":"bandit","x":400+face*43,"y":245,"hp":950}]]},
		{"weapons":[w],"energy":70,"auto_attack":false,"max_hp":500})
	var p := b.player
	var next := "attack"
	var evs := []
	var impact := {}
	var seen := {}
	var msg := "%s/%d/%d " % [w,face,hz]
	var draw := "form_draw_"+w
	var release := "form_"+w
	var delta := 1.0/hz
	for frame in range(2*hz):
		b.step(delta,{next:true} if next!="" else {})
		next=""
		for e in evs: e.age+=delta
		evs=evs.filter(func(e): return e.age<.85)
		for e in b.events:
			var copy: Dictionary=e.duplicate()
			copy.age=.0
			evs.append(copy)
			if e.type=="hit" and e.get("source","")=="hero" and e.action=="attack":
				if e.combo==1: next="attack"
				elif e.combo==2: next="skill_a"
			if e.type=="form_impact":
				_expect(impact.is_empty() and e.form==w and e.face==face,msg+"release event")
				impact=copy
		var ids := _draw(b,evs,hz>30)
		for key in ids: seen[key]=true
		if frame%11==0:
			var fingerprint := hash(fx.calls)
			_draw(b,evs,hz>30)
			_expect(fingerprint==hash(fx.calls),msg+"paused frame changed")
		if draw in ids:
			var a: Array = fx.calls[ids.find(draw)]
			_expect(impact.is_empty() and a[1].is_equal_approx(Vector2(p.x-CX,p.y)) and a[2]==face,msg+"draw follows live heel")
			var actor: Dictionary = actors._index[actors.resolve("hero",p)]
			var i := floori(a[3]*Ink.FRAMES[draw].size())
			_expect(actors.frame_data("hero",p.pose,p.t,p)==actor.form[i],msg+"wind and sprite frame out of sync")
		if release in ids:
			var a: Array=fx.calls[ids.find(release)]
			var tip: Vector2=fx.FORM_TIP[w]
			_expect(ids.count(release)==1 and not impact.is_empty() and a[2]==face and
				a[1].is_equal_approx(Vector2(impact.x-CX+face*tip.x,impact.y+tip.y)),msg+"snapshot shifted")
			_expect(w+"_skill_a" not in ids and draw not in ids and "charge" not in ids and "fletch" not in ids,msg+"stacked generic effect")
		var fan := 0
		for s in b.shots:
			if s.move.get("form","")!="bow": continue
			fan+=1
			var key := "form_arrow_"+("up" if s.vy<0 else ("down" if s.vy>0 else "level"))
			_expect(ids.count(key)==1 and fx.calls[ids.find(key)][1].is_equal_approx(Vector2(s.x-CX,s.y-29)),msg+"detached fan arrow")
		_expect(fan==ids.count("form_arrow_up")+ids.count("form_arrow_down")+ids.count("form_arrow_level"),msg+"phantom arrow")
	_expect(draw in seen and release in seen and not impact.is_empty(),msg+"linked sequence missing")
	if w=="bow":
		_expect("form_arrow_up" in seen and "form_arrow_down" in seen and "form_arrow_level" in seen,msg+"fan not visible")
	# A stored release played on its own is never a confirmed hit. Removing
	# the old swing and shots should remove all travel and damage art too.
	if not impact.is_empty():
		var lone: Dictionary=impact.duplicate()
		lone.age=0
		var ids:=_draw(b,[lone],true)
		_expect(release in ids and "hit" not in ids and "crit" not in ids and "block" not in ids,msg+"false hit")
		var alpha: float=fx.calls[ids.find(release)][4]
		ids=_draw(b,[lone],false)
		_expect(fx.calls[ids.find(release)][4]<alpha,msg+"reduced flashes")
		lone.age=.49
		_expect(release not in _draw(b,[lone],true),msg+"never-ending trail")

func _test() -> void:
	for w in ["blade","spear","heavy","bow"]:
		for side in [-1,1]:
			for hz in [30,60]: _track(w,side,hz)
	done=true
