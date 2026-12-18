extends "res://audio/source/arcade_audit.gd"
## godot --headless --path . -s audio/source/form_audit.gd -- --audio-test
## The inherited harness checks that each triggered clip is really playing,
## and captures the dedicated post-limiter bus with music switched off.

func _chain(school: String, taps: int, muted := false) -> void:
	var b := _arena("%s %d%s" % [school,taps," muted" if muted else ""],"bandit",950,62.,3,130,school)
	if muted: audio.settings(false,false)
	var linked := taps in [2,3]
	var input := {"attack":true}
	var gather := "gather_"+school
	var release := "form_"+school
	var start := -1
	var commit := -1
	var shots := 0
	var contacts := 0
	var pressed := 1
	for i in range(146):
		await process_frame
		var mark := cues.size()
		_step(b,input)
		input = {}
		var tick := cues.slice(mark)
		for ev in b.events:
			if ev.type=="hit" and ev.source=="hero":
				if ev.action=="attack" and ev.combo==pressed and start<0:
					if pressed<taps:
						input.attack=true
						pressed+=1
					else: input.skill_a=true
				elif ev.action=="skill_a":
					contacts+=1
					if linked: _check(commit>=0,"contact before release")
			elif ev.type=="skill" and ev.action=="skill_a":
				start=i
				_check((ev.form==school)==linked,"selected art")
				if not muted: _check(tick.has(gather if linked else "a_"+school),"gather on activation")
			elif ev.type=="shot" and ev.action=="skill_a":
				shots+=1
				_check((ev.form=="bow")==linked,"only a fan is attenuated")
			elif ev.type=="form_impact":
				_check(start>=0 and start<i and commit<0,"one release after wind-up")
				commit=i
				if not muted: _check(tick.count(release)==1,"release on motion frame")
		if commit<0: _check(not tick.has(release),"no early release")
		if start>=0 and i-start>=40: break
	_check(start>=0 and (commit>=0)==linked and contacts>0,"playable string")
	_check(shots==((3 if linked else 1) if school=="bow" else 0),"fan size")
	if muted:
		_check(cues.is_empty(),"silent activation and release")
		return
	_check(cues.count(gather)==int(linked) and cues.count(release)==int(linked),"one accent for the entire crowd")
	_check(cues.count("a_"+school)==int(not linked),"no base melody over the form")
	_check(cues.count("swing_"+school)==taps,"basic motion preserved")
	if school=="bow": _check(cues.count("end_bow")==taps+1,"one snap per volley")
	else: _check(cues.count("end_"+school)==taps+int(not linked),"only the form replaces its tail")
	print(case_name," start=",start," release=",commit," contacts=",contacts)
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
		for taps in [1,2,3]:
			await _chain(school,taps)
	await _chain("bow",2,true)
	audio.queue_free()
	await create_timer(.24).timeout
	print("FORM_AUDIO checks=",checks," events=",events," mixed=",total_samples," post_bus_peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
