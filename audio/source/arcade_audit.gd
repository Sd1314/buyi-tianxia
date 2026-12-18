extends SceneTree
## Godot --headless --path . -s audio/source/arcade_audit.gd -- --audio-test
## Use public battle inputs. Never send synthetic combat events to the mixer.
const Battle = preload("res://combat/battle.gd")
const Director = preload("res://audio/director.gd")
const DT := 1.0/60.0
const SCHOOLS := ["blade","spear","heavy","bow"]
var failures := 0
var checks := 0
var events := 0
var audio := Director.new()
var tap := AudioEffectCapture.new()
var cues: Array = []
var max_peak := 0.
var total_samples := 0
var case_name := ""

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",case_name," ",label)

func _arena(tag: String, enemy := "bandit", hp := 900, energy := 52., count := 1, x := 130, school := "blade") -> Battle:
	case_name = tag
	cues.clear()
	audio.settings(false,false)
	audio._process(2.)
	audio.settings(false,true)
	tap.clear_buffer()
	var first := []
	for i in range(count):
		first.append({"id":enemy,"x":x+5*i,"y":255,"hp":hp})
	var b := Battle.new()
	b.setup({"width":840,"waves":[first,["bandit"]],"triggers":[0,670],"exit":800},
		{"weapons":[school],"energy":energy,"max_hp":300})
	return b

func _step(b: Battle, input: Dictionary) -> void:
	b.step(DT,input)
	audio._process(DT)
	audio.travel(b.player,"village",b.champion,DT)
	for ev in b.events:
		var before := audio._played.duplicate()
		audio.cue(str(ev.type),ev)
		events += 1
		for key in audio._played:
			if audio._played[key]==before.get(key,-1.) or key=="_talk":
				continue
			var sample: AudioStreamWAV = audio.bank[key][audio._recent[key]]
			var live := false
			for p in audio._fx:
				if p.playing and p.stream==sample: live=true
			_check(live,"no live voice for "+key)
			cues.append(key)

func _read_mix() -> void:
	# Music stays off throughout; only actual combat audio can pass this test.
	await create_timer(.18).timeout
	var raw := tap.get_buffer(tap.get_frames_available())
	var peak := 0.
	var power := 0.
	for v in raw:
		power += v.length_squared()
		peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
	_check(peak>.02 and peak<.92 and power>.01,"empty or clipped mix")
	_check(tap.get_discarded_frames()==0,"capture overrun")
	max_peak=maxf(max_peak,peak)
	total_samples+=raw.size()
	print(case_name,": ",cues," peak=",peak," frames=",raw.size())

func _chase(school: String) -> void:
	var battle := _arena(school+" chase","bandit",900,52.,1,130,school)
	var input := {"attack":true}
	for i in range(220):
		await process_frame
		_step(battle,input)
		input={}
		for ev in battle.events:
			if ev.type=="launch": input={"jump":true,"attack":true}
			elif ev.type=="hit" and ev.action=="attack" and ev.combo<4: input.attack=true
			elif ev.type=="hit" and ev.action=="air_attack" and ev.air_combo==1: input.attack=true
		if battle.stats.slams>0 and battle.player.pose=="idle": break
	_check(cues.count("swing_"+school)==4 and audio._recent.get("swing_"+school)==3,"distinct fourth attack")
	if school!="bow": _check(cues.count("end_"+school)==4,"no duplicated ground finish in air")
	for k in ["launch","jump","air1","air2","land","slam"]:
		_check(cues.count(k)==1,"expected exactly one "+k)
	_check(audio._recent.get("jump")==1,"chase variant")
	await _read_mix()

func _burst(school: String) -> void:
	for full in [false,true]:
		var battle := _arena(school+(" burst" if full else " ordinary"),"bandit",900,100. if full else 60.,3,130,school)
		for i in range(31):
			await process_frame
			_step(battle,{"skill_b":i==0})
		_check(cues.count("b_"+school)==1,"school preserved")
		for k in ["arcade_burst","burst_arcade","launch"]:
			_check(cues.count(k)==int(full),"single "+k+" for whole crowd only at full power")
		if full:
			_check(battle.stats.launches>1 and cues.find("arcade_burst")<cues.find("burst_arcade"),"activation precedes shock wave")
		await _read_mix()

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--audio-test"):
		printerr("Pass -- --audio-test")
		audio.free()
		quit(2)
		return
	Engine.max_fps=60
	root.add_child(audio)
	audio.set_process(false)
	tap.buffer_length=6.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(audio._mixer),tap)
	for school in SCHOOLS:
		await _chase(school)
	var battle=_arena("miss","trap",900,52.,1,500)
	for i in range(49):
		await process_frame
		_step(battle,{"jump":i==0,"attack":i==0 or i==11})
	_check(audio._recent.get("jump")==0 and cues.count("land")==1,"free jump landing")
	_check(cues.count("air1")==1 and cues.count("air2")==1,"empty airborne swing")
	for k in ["impact","impact_hard","launch","slam"]:
		_check(not cues.has(k),"false hit "+k)
	await _read_mix()
	for school in SCHOOLS:
		await _burst(school)
	battle=_arena("grounded","trap")
	for i in range(24):
		await process_frame
		_step(battle,{"heavy":i==0})
	_check(not cues.has("launch") and battle.stats.damage>0,"grounded target should not sound like a lift")
	await _read_mix()
	battle=_arena("clear","bandit",3)
	for i in range(61):
		await process_frame
		_step(battle,{"attack":i==0})
	_check(cues.count("arcade_clear")==1 and not cues.has("clear"),"GO not exit")
	await _read_mix()
	battle=_arena("muted")
	audio.settings(false,false)
	var last := audio._played.duplicate()
	for i in range(52):
		await process_frame
		_step(battle,{"jump":i==0,"attack":i==6})
	_check(cues.is_empty() and last==audio._played,"settings mute")
	audio.queue_free()
	await create_timer(.24).timeout
	print("ARCADE_AUDIO checks=",checks," events=",events," mixed=",total_samples," post_bus_peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
