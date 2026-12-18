extends "res://audio/source/arcade_audit.gd"
## godot --headless --path . -s audio/source/feel_audit.gd -- --audio-test
## Exercise the real event stream, not manual mixer triggers. The parent
## harness checks each live voice and captures the actual post-limiter mix.

func _voice(key: String) -> AudioStreamPlayer:
	for p in audio._fx:
		if p.playing and p.stream in audio.bank[key]: return p
	return null

func _strike(label: String, foe: String, x: int, material: String, expected: Array,
		heavy := false, count := 1, run := false) -> void:
	var b := _arena(label,foe,900,52.,count,x)
	if run:
		for i in range(18):
			await process_frame
			_step(b,{"x":1.})
	var contacts := 0
	var swing := -1
	var connected := -1
	var approach := -1
	for frame in range(22):
		await process_frame
		var input := {}
		if frame==0:
			input["heavy" if heavy else "attack"] = true
			if run: input.x = 1.
		var n := cues.size()
		_step(b,input)
		var tick := cues.slice(n)
		for ev in b.events:
			match ev.type:
				"rush_in":
					approach = frame
					var skid := _voice("dodge")
					_check(skid!=null and skid.pitch_scale>1.5,"rush has a distinct compressed cloth cue")
				"swing":
					swing = frame
					_check(tick.has("charged_blade" if heavy else "swing_blade"),"wind-up on commitment")
				"hit","block":
					contacts += 1
					_check(ev.surface==material,"material %s"%ev.surface)
					if connected<0:
						connected = frame
						for key in expected:
							_check(tick.has(key),key+" on actual contact")
				"slash":
					var tail := _voice("end_blade")
					_check(tail!=null and tail.volume_db<=audio._fx_db-12.,"quiet follow-through")
		if connected<0:
			_check(not tick.has("impact") and not tick.has("impact_hard") and not tick.has("block"),"no early hit")
	_check(swing==0,"swing cue on first input frame")
	_check(approach==(0 if run else -1),"rush only at running commitment")
	_check(contacts==(count if material!="" else 0),"target count %d"%contacts)
	if contacts:
		_check(connected>swing,"contact after wind-up")
	for key in ["impact","impact_hard","block","guard","step_wood","break","launch"]:
		_check(cues.count(key)==int(key in expected),"one cue per beat: "+key)
	print(label," commitment=",swing," contact=",connected," count=",contacts)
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
	await _strike("whiff","trap",500,"",[])
	await _strike("body","bandit",130,"body",["impact"])
	await _strike("stopped","shield",130,"guard",["block"])
	await _strike("unbraced spear","spear",130,"body",["impact"])
	await _strike("mail","poqi",130,"armor",["impact","guard"])
	await _strike("wood","trap",130,"object",["impact","step_wood"])
	await _strike("launch crowd","bandit",120,"body",["launch","impact_hard"],true,3)
	await _strike("guard break","shield",130,"armor",["break","launch"],true)
	await _strike("rush miss","trap",500,"",[],false,1,true)
	await _strike("rush hit","trap",215,"object",["impact","step_wood"],false,1,true)
	audio.queue_free()
	await create_timer(.24).timeout
	print("FEEL_AUDIO checks=",checks," events=",events," mixed=",total_samples," post_bus_peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
