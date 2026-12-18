extends "res://audio/source/arcade_audit.gd"
## Real battle inputs; the inherited harness captures live PCM after the limiter.
## godot --headless --path . -s audio/source/counter_audit.gd -- --audio-test

func _scenario(mode: String) -> void:
	# A clean string on a bandit no longer causes a forced counter. Only a
	# defender actually blocking the taps may begin a pressure response.
	var b := _arena(mode,"bandit" if mode=="ordinary" else "shield",900,55.,1,119)
	var keys := {"heavy":true} if mode=="broken" else {"attack":true}
	for i in range(116):
		await process_frame
		_step(b,keys)
		keys={}
		for e in b.events:
			if e.type in ["block","hit"] and e.action=="attack" and e.combo<3:
				keys.attack=true
			if e.type=="wind" and e.get("riposte",false) and mode=="interrupt":
				keys.skill_a=true
		if cues.has("hurt") or cues.has("interrupt"): break
	var guarded := mode in ["pressure","interrupt"]
	_check(cues.count("brace")==int(guarded),"shift")
	_check(not cues.has("wake"),"no forced wake in a broken window")
	_check(cues.count("counter_wind")==int(guarded),"distinct warning")
	_check(cues.count("counter_pass")==int(mode=="pressure"),"release vs cancellation")
	_check(cues.count("interrupt")==int(mode=="interrupt"),"no false interrupts")
	_check(cues.count("hurt")==int(mode in ["pressure","ordinary"]),"hurt only on contact")
	if mode=="ordinary":
		_check(cues.count("impact")==3,"clean string")
		_check(cues.has("warn_red") or cues.has("warn_amber"),"ordinary warning retained")
	elif mode=="broken":
		_check(cues.count("break")==1 and cues.count("launch")==1,"shield broken and lifted")
		_check(b.enemies[0].z<=0 and b.enemies[0].broken>0,"lands while broken")
	else:
		_check(cues.count("block")==3,"frontal guard pressure")
		var first := cues.find("brace")
		var warn := cues.find("counter_wind")
		var end := cues.find("interrupt" if mode=="interrupt" else "counter_pass")
		_check(first>=0 and first<warn and warn<end,"counter timing")
		# A normal tell can precede the defensive shift. It must not play
		# again on top of the counter's own warning.
		var answer := cues.slice(maxi(first,0))
		_check(not answer.has("warn_red") and not answer.has("warn_amber"),"no warning doubling")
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
	for mode in ["pressure","broken","interrupt","ordinary"]:
		await _scenario(mode)
	audio.queue_free()
	await create_timer(.24).timeout
	print("COUNTER_AUDIO checks=",checks," events=",events," mixed=",total_samples," post_bus_peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
