extends SceneTree
## Godot --headless regression. Exercises real CanvasItem callbacks (dummy GPU);
## reported timings are CPU draw-command build times, NOT mobile frame rates.
const FX = preload("res://combat/vfx.gd")
const Ink = preload("res://combat/fx/ink_index.gd")
const Battle = preload("res://combat/battle.gd")
const Data = preload("res://combat/catalog.gd")
var view := Node2D.new()
var fx := FX.new()
var font: Font
var checks := 0
var failed := 0
var calls := 0
var seen := {}
var moves := {}
var figures := {}
var micros: Array[int] = []
var reached_end := false

func _initialize() -> void:
	font = load("res://art/fonts/ui.otf")
	_check(font != null,"font missing")
	fx.warm(true)
	_atlas()
	_telegraphs()
	root.add_child(view)
	view.draw.connect(_exercise,CONNECT_ONE_SHOT)
	call_deferred("_finish")

func _finish() -> void:
	view.queue_redraw()
	for i in range(4):
		await process_frame
		if reached_end: break
	_check(reached_end,"Godot should deliver the CanvasItem.draw callback")
	micros.sort()
	if not micros.is_empty():
		print("FX CPU draw commands, headless only: p50 %d µs / p95 %d µs" % [micros[micros.size()/2],micros[floori(micros.size()*.95)]])
	print("FX: %d canvas pairs, %d fighters, %d move tells, %d event families, %d checks, %d errors" % [calls,figures.size(),moves.size(),seen.size(),checks,failed])
	quit(0 if failed==0 else 1)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed+=1
		push_error(message)

func _atlas() -> void:
	var count := 0
	for name_ in Ink.FRAMES:
		var seq: Array = Ink.FRAMES[name_]
		for f in seq:
			var page := fx._texture(int(f[6]))
			_check(page!=null and page.get_width()>=f[0]+f[2] and page.get_height()>=f[1]+f[3] and f[0]>=0 and f[1]>=0 and f[2]>0 and f[3]>0,"bad cel "+name_)
			count+=1
	_check(count>=605 and Ink.FRAMES.size()>=84,"lost combat cels")
	for k in Data.PAIRS:
		_check(Ink.FRAMES.has(FX.BONDS.get(Data.PAIRS[k],"")),"bond art "+k)
	_check(Ink.FRAMES.has(FX.BONDS["山河归心"]),"hidden ally bond")
	for id in Data.MOVES:
		_check(id in FX.NO_HIT or id in FX.PROJECTILES or id in FX.AREA or Ink.FRAMES.has(id),"missing enemy motion "+id)
	for weapon in ["blade","heavy","spear"]:
		for suffix in ["1","2","3","_heavy","_skill_a","_skill_b"]:
			_check(Ink.FRAMES.has(weapon+suffix),weapon+suffix)

func _fight(id: String, profile: Dictionary, x := 302.0, y:= 255.0):
	var b := Battle.new()
	b.setup({"width":800,"start":244,"waves":[[{"id":id,"x":x,"y":y,"hp":640}]]},profile)
	return b

func _telegraphs() -> void:
	# Compare projections against the simulator itself, including edge clamps.
	for action in Data.MOVES:
		var m: Array=Data.MOVES[action]
		for side in [-1,1]:
			for spot in [Vector2(37,205),Vector2(412,255),Vector2(757,296)]:
				var b = _fight("bandit",{},spot.x,spot.y)
				var f: Dictionary = b.enemies[0]
				f.action=action; f.action_name=m[6]; f.wind=.46; f.wind_max=m[2]; f.face=side
				f.target_x=spot.x+side*24; f.target_y=spot.y
				f.reach=m[0]; f.lane=m[1]
				if action in FX.AREA:
					var marks := FX.predicted_areas(f,b.width)
					f.wind=0; b._commit(f)
					_check(marks.size()==b.hazards.size(),"hazard count "+action)
					for i in range(marks.size()):
						var h: Dictionary=b.hazards[i]
						var expected:=Rect2(h.x,h.y,h.rx,h.ry)
						_check(expected.is_equal_approx(marks[i]),"locked hazard mismatch "+action)
				elif action in FX.PROJECTILES or action in FX.NO_HIT: continue
				else:
					var rect := FX.swept_lane(f,b.width)
					var arm := 56 if action in ["stab","flurry"] else 37
					var sx := float(f.x)
					for j in range(9):
						var end_x := clampf(sx+side*maxf(0,m[7])*j/8.0,36,b.width-36)
						f.x=end_x
						var reach := float(arm if m[7]>0 else m[0])
						for dx in [-12,reach,0]:
							for y in [spot.y-m[1],spot.y,spot.y+m[1]]:
								var pt := Vector2(end_x+side*dx,y)
								var test := {"x":pt.x,"y":pt.y}
								if b._in_arc(f,test,reach,m[1],action in ["sweep","spikes"]):
									_check(rect.grow(.01).has_point(pt),"damage outside tell "+action)
						if m[7]<=0: break
					f.x=sx
					if action in ["sweep","spikes"]:
						_check(rect.size.x==2*m[0],"bilateral "+action)

func _paint(b, events: Array, settings: Dictionary) -> void:
	var before := 0
	var inspect := calls%167==0
	if inspect: before=hash([b.enemies,b.player,b.ally,b.shots,b.hazards,events])
	var cx := maxf(0,b.player.x-230)
	var start := Time.get_ticks_usec()
	fx.ground(view,b,cx,b.scene_time)
	fx.overlay(view,b,cx,b.scene_time,events,font,settings)
	micros.append(Time.get_ticks_usec()-start)
	if inspect:
		_check(before==hash([b.enemies,b.player,b.ally,b.shots,b.hazards,events]),"renderer mutated battle")
	calls+=1

func _exercise() -> void:
	var counter := 0
	var settings := {"numbers":true,"shake":true}
	var arms := ["blade","spear","heavy","bow"]
	for id in Data.FIGHTERS:
		var companion := 1+counter%12
		var b = _fight(id,{"companion":companion,"reserve":1+(counter+5)%12,"weapons":[arms[counter%4],arms[(counter+1)%4]],"energy":100,"max_hp":9999},296 if id!="trap" else 274)
		var events:= []
		figures[id]=true
		for tick in range(209):
			var input: Dictionary={}
			if tick == 6: input.skill_a=true
			if tick == 28: input.skill_b=true
			if tick == 57: input.assist=true
			if tick == 62: input.swap=true
			if tick in [67,78,89,100]: input.attack=true
			if tick in [114,121]: input.dodge=true
			if tick==138: input.parry=true
			if tick==194: input.heal=true
			if tick>=149 and tick<=180: input.attack=true
			if tick>135: input.x=-.51
			for e in events: e.age+=1.0/30.0
			events=events.filter(func(e): return e.age<.85)
			b.step(1.0/30,input)
			for e in b.events:
				var fresh: Dictionary=e.duplicate()
				fresh.age=0.0
				events.append(fresh); seen[fresh.type]=true
				if e.type=="wind": moves[e.action]=true
			if tick%3==0: _paint(b,events,settings)
		counter+=1
	# Explicit action fixtures cover moves whose AI may have been interrupted.
	for move in Data.MOVES:
		var b = _fight("final",{"companion":9,"reserve":4,"max_hp":20000})
		var f: Dictionary=b.enemies[0]
		var m: Array=Data.MOVES[move]
		f.action=move; f.action_name=m[6]; f.red=m[5]; f.wind=.1; f.wind_max=m[2]; f.phase=2
		f.target_x=245; f.target_y=255; f.reach=m[0]; f.lane=m[1]
		_paint(b,[],settings); moves[move]=true
		var events := []
		for tick in range(62):
			b.step(1.0/30,{})
			for ev in events: ev.age+=1.0/30.0
			for ev in b.events:
				var e: Dictionary=ev.duplicate();e.age=0.0
				events.append(e); seen[e.type]=true
			if tick%3==0: _paint(b,events,settings)
	for pair in Data.PAIRS.keys()+["1+12"]:
		var ids: PackedStringArray=str(pair).split("+")
		var b = _fight("final",{"companion":int(ids[0]),"reserve":int(ids[1])})
		var events := []
		b.player.bond=100.0
		var bond_seen:=false
		for tick in range(49):
			b.step(1.0/30.0,{"combo":tick==0})
			for ev in events: ev.age+=1.0/30.0
			for ev in b.events:
				var e: Dictionary=ev.duplicate(); e.age=0.0
				events.append(e); seen[e.type]=true
				if ev.type=="combo": bond_seen=true
			_paint(b,events,settings)
		_check(bond_seen,"failed bond "+pair)
	for action in ["parry","dodge"]:
		var b = _fight("bandit",{},270)
		var did_it:=false
		for tick in range(146):
			var f: Dictionary = b.enemies[0]
			var input: Dictionary={}
			if f.wind>0 and f.wind<.115: input[action]=true
			b.step(1.0/120.0,input)
			for e in b.events:
				seen[e.type]=true
				if e.type==("perfect" if action=="dodge" else "parry"):
					did_it=true
					_paint(b,b.events,settings)
		_check(did_it,"real "+action+" window")
	var target = _fight("bandit",{},263)
	var hit := {"type":"hit","id":"bandit","x":301,"y":257,"amount":14,"age":.06}
	_paint(target,[hit],settings)
	_check(fx._labels.size()==2,"one damage label")
	_paint(target,[hit],{"numbers":false,"shake":false})
	_check(fx._labels.size()==1,"numbers disabled")
	for key in ["slash","hit","hurt","dodge","parry","perfect","combo","assist","shot","enemy","wind","burst","swap","skill"]:
		_check(seen.has(key),"missing live "+key)
	reached_end=true
