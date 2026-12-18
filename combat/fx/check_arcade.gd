extends SceneTree
## Run: godot --headless --path . -s res://combat/fx/check_arcade.gd
## Real battle input -> event queue -> real CanvasItem calls. No damage or
## success events are fabricated. A headless pass is not a GPU/device test.
const Battle = preload("res://combat/battle.gd")
const Ink = preload("res://combat/fx/ink_index.gd")
const CX := 78.0
const HZ := 60.0

class Observer extends "res://combat/vfx.gd":
	var commands: Array = []
	var all := {}
	var labels: Array = []
	var outline: Array = []
	func _cel(n, key: String, point: Vector2, progress: float, face := 1, alpha := 1.0, zoom := Vector2.ONE, angle := 0.0) -> void:
		if progress>=0 and progress<1 and alpha>.02:
			commands.append([key,point,progress,face,alpha,zoom])
			all[key]=true
		super._cel(n,key,point,progress,face,alpha,zoom,angle)
	func _pulse_rim(n,e: Dictionary,cx: float) -> void:
		if float(e.get("age",0))<.38: outline.append([_point(e,cx),e.reach,e.lane])
		super._pulse_rim(n,e,cx)
	func _text(n,font: Font,at: Vector2,msg: String,size: int,colour: Color,w: float,outline_ := 3) -> void:
		labels.append([at,msg])
		super._text(n,font,at,msg,size,colour,w,outline_)

var fx := Observer.new()
var view := Node2D.new()
var font: Font
var failed := 0
var checks := 0
var calls := 0
var done := false
var seen := {}
var events: Array = []
var expected := {}
var draws: Array[int] = []

func _initialize() -> void:
	font=load("res://art/fonts/ui.otf")
	fx.warm(false)
	root.add_child(view)
	view.draw.connect(_exercise,CONNECT_ONE_SHOT)
	call_deferred("_finish")

func _finish() -> void:
	view.queue_redraw()
	for i in range(4):
		await process_frame
		if done: break
	_expect(done,"Canvas test did not finish")
	draws.sort()
	if not draws.is_empty():
		print("Arcade FX draw commands (headless CPU): p50 %d µs / p95 %d µs" % [draws[draws.size()/2],draws[floori(draws.size()*.95)]])
	print("ARCADE_FX: %d new tracks, %d rendered frames, %d checks, %d errors" % [expected.size(),calls,checks,failed])
	quit(1 if failed else 0)

func _expect(ok: bool, msg: String) -> void:
	checks+=1
	if not ok:
		failed+=1
		push_error(msg)

func _arena(weapon: String, face: int, energy: int, auto := false, foe := "bandit"):
	events=[]
	seen={}
	fx.all.clear()
	var b := Battle.new()
	b.setup({"width":1000,"start":395,"start_y":220,"waves":[[{"id":foe,"x":395+face*38,"y":220,"hp":5000}]]},
		{"max_hp":9999,"weapons":[weapon],"energy":energy,"auto_attack":auto})
	return b

func _paint(b, numbers := true) -> int:
	fx.commands.clear()
	fx.outline.clear()
	fx.labels.clear()
	var before := hash([b.player,b.stats,b.enemies,b.shots,b.hazards,b.events,events])
	var start := Time.get_ticks_usec()
	fx.ground(view,b,CX,b.scene_time,events)
	fx.overlay(view,b,CX,b.scene_time,events,font,{"numbers":numbers,"shake":false})
	draws.append(Time.get_ticks_usec()-start)
	_expect(before==hash([b.player,b.stats,b.enemies,b.shots,b.hazards,b.events,events]),"VFX modified simulation")
	for label in fx.labels:
		_expect(label[0].y>=76.0,"Number overlapped HUD")
		if not numbers: _expect(not str(label[1]).is_valid_int(),"Numbers option ignored")
	calls+=1
	return hash([fx.commands,fx.outline,fx.labels])

func _record(b, input: Dictionary) -> void:
	b.step(1.0/HZ,input)
	for e in events: e.age+=1.0/HZ
	events=events.filter(func(e): return e.age<.85)
	for source in b.events:
		var e: Dictionary=source.duplicate()
		e.age=0.0
		events.append(e)
		seen[e.type]=true
	var state := _paint(b)
	if calls%23==0:
		_expect(state==_paint(b),"Redrawing a paused frame changed VFX")
		_paint(b,false)
	for e in b.events:
		var loc := Vector2(e.x-CX,e.y-float(e.get("z",0)))
		if e.type=="hit" and e.get("air_combo",0)>0:
			var contact := "catch_air" if e.air_combo==1 else "drive_down"
			_expect(_at(contact,loc-Vector2(0,25),e.face),"Contact did not follow enemy altitude")
		if e.type=="slash" and e.action=="air_attack":
			_expect(_at(str(e.id)+"_air"+str(e.air_combo),loc,e.face),"Juggle trail detached from actor")
		if e.type=="slam":
			_expect(_at("scatter" if e.target else "crater",loc,e.face),"Landing did not use ground position")
		if e.type=="burst" and e.id=="arcade":
			_expect(fx.outline==[[loc,e.reach,e.lane]],"Wave rim must use the actual hit ellipse")
			_expect(_at("nova_"+str(e.weapon),loc,e.face),"Burst not at true impact centre")
		if e.type=="arcade_burst":
			# A wind-up now advances on every tick, including its first one.
			# The charge follows the hand, not the original takeoff ground.
			var hand := Vector2(b.player.x-CX+15*b.player.face,b.player.y-b.player.z-27)
			_expect(_at("gather_qi",hand,b.player.face),"Gather must be near hero's hand")
			_expect(not fx.all.has("nova_"+str(e.id)) and fx.outline.is_empty(),"Early flash before impact")

func _at(key: String, loc: Vector2, face: int) -> bool:
	for item in fx.commands:
		if item[0]==key and item[1].is_equal_approx(loc) and item[3]==face: return true
	return false

func _exercise() -> void:
	var cells := 0
	for key in Ink.FRAMES:
		if Ink.FRAMES[key][0][6]!=2: continue
		expected[key]=false
		for c in Ink.FRAMES[key]:
			cells+=1
			var tex := fx._texture(c[6])
			_expect(tex!=null and c[0]>0 and c[1]>0 and c[2]>0 and c[3]>0 and c[2]+c[0]<tex.get_width() and c[3]+c[1]<tex.get_height(),"Broken cel "+key)
	_expect(cells>=250 and expected.size()>=32,"Missing arcade clips")
	for weapon in ["blade","spear","heavy","bow"]:
		for dir in [1,-1]:
			var id := str(weapon)+str(dir)
			var b = _arena(weapon,dir,100)
			_paint(b)
			_expect(fx.all.has("full_qi"),"Full energy cue "+id)
			for i in range(70): _record(b,{"skill_b":i==0})
			_expect(fx.all.has("gather_qi") and fx.all.has("nova_"+weapon) and seen.has("arcade_burst"),"Burst missed "+id)
			_expect(fx.outline.is_empty(),"Persistent rim "+id)
			_collect()
			b=_arena(weapon,dir,80)
			for i in range(58): _record(b,{"skill_b":i==0})
			_expect(not fx.all.has("gather_qi") and not fx.all.has("nova_"+weapon),"Ordinary skill showed super "+id)
			b=_arena(weapon,dir,20)
			var jumped := false
			var attacks := 0
			for i in range(86):
				var input := {"heavy":i==0}
				if not jumped and b.player.jump_window>0:
					input.jump=true
					jumped=true
				if jumped and b.player.z>18 and attacks==0:
					input.attack=true
					attacks=1
				elif attacks==1 and b.player.air_combo==1 and b.player.confirmed:
					input.attack=true
					attacks=2
				_record(b,input)
			for key in ["jump","launch","slam"]: _expect(seen.has(key),"Live "+key+" "+id)
			for key in [weapon+"_lift",weapon+"_air1",weapon+"_air2","crater","scatter","catch_air","drive_down"]:
				_expect(fx.all.has(key),"Missed "+key+" "+id)
			_collect()
			b=_arena(weapon,dir,20,true,"trap")
			# A trap may interrupt the first string. Wait for one full combo
			# rather than suppressing its response to satisfy a frame count.
			for i in range(210):
				_record(b,{"attack":true})
				if i>=144 and fx.all.has(weapon+"4"): break
			_expect(fx.all.has(weapon+"4"),"Missing fourth hit "+id)
			_expect(not seen.has("launch") and not fx.all.has("toss"),"An immovable prop was launched "+id)
			_collect()
	var clean = _arena("blade",1,12)
	for i in range(65): _record(clean,{"jump":i==0})
	_expect(seen.has("land") and not seen.has("slam"),"Plain jump should not slam")
	_collect()
	for key in expected: _expect(expected[key],"Never drew "+key)
	done=true

func _collect() -> void:
	for key in fx.all:
		if key in expected: expected[key]=true
