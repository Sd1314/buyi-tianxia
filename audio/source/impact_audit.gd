extends "res://audio/source/arcade_audit.gd"
## godot --headless --path . -s audio/source/impact_audit.gd -- --audio-test
## Real ground strings and charged attacks, including secondary bow contacts.
## Inherited _step checks that the mixer actually started the selected clips.
var cuts := {}

func _string(school: String, charged: bool) -> void:
	var b := _arena(school+(" charge" if charged else " normal"),"bandit",900,52.,1,130,school)
	var input := {"heavy":true} if charged else {"attack":true}
	var beats := {}
	for frame in range(135):
		await process_frame
		var n := cues.size()
		_step(b,input)
		input={}
		var tick := cues.slice(n)
		for ev in b.events:
			if ev.type=="swing":
				var key := ("charged_" if charged else "swing_")+school
				_check(tick.has(key),"windup cue")
				for voice in audio._fx:
					if voice.playing and voice.stream in audio.bank[key]:
						_check(voice.volume_db<=audio._fx_db-(3.4 if charged else 6.4),"movement stays behind hit")
			if ev.type!="hit" or ev.source!="hero": continue
			var beat := int(ev.combo)
			if beats.has(beat): continue
			beats[beat] = true
			var hard := charged or beat==4
			var key := "impact_hard" if hard else "impact"
			var index := 4+SCHOOLS.find(school)*(2 if hard else 3)+(int(charged) if hard else beat-1)
			_check(tick.has(key),"contact played on the event frame")
			_check(audio._recent.get(key,-1)==index,"correct school/beat %s %s" % [key,index])
			_check(audio._duck>=.08,"short space for contact")
			cuts[key+":"+str(index)] = true
			if not hard: input.attack=true
		if beats.size()==(1 if charged else 4): break
	_check(beats.size()==(1 if charged else 4),"complete actual string")
	_check(cues.count("impact_hard")==1,"one final accent")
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
		await _string(school,false)
		await _string(school,true)
	_check(cuts.size()==20,"all 20 distinct contact cuts played")
	audio.queue_free()
	await create_timer(.24).timeout
	print("IMPACT_AUDIO checks=",checks," contacts=",cuts.size()," events=",events," mixed=",total_samples," post_bus_peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
