extends "res://audio/source/arcade_audit.gd"
## godot --headless --path . -s audio/source/arsenal_audit.gd -- --audio-test
const ITEMS := {"heal":"heal","rage":"rally","frost":"ice","flame":"page","ward":"burst_seal"}

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--audio-test"):
		audio.free()
		quit(2)
		return
	root.add_child(audio)
	audio.set_process(false)
	tap.buffer_length = 6.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(audio._mixer),tap)
	await create_timer(.18).timeout
	for id in ITEMS:
		var b := _arena(id,"bandit",900,30.,3,140)
		b.player.hp = 160
		b.step(DT,{})
		b.events.clear()
		_check(b.use_arsenal_item(id),"item available")
		var count := b.events.size()
		_check(not b.use_arsenal_item(id) and b.events.size()==count,"cooldown silent")
		for ev in b.events:
			audio.cue(ev.type,ev)
		for p in audio._fx:
			if p.playing:
				for key in audio.bank:
					if p.stream in audio.bank[key]: cues.append(key)
		_check(cues==[ITEMS[id]],"single activation")
		await _read_mix()
		audio.settings(false,false)
		for ev in b.events: audio.cue(ev.type,ev)
		for p in audio._fx: _check(not p.playing,"mute")
	audio.queue_free()
	await create_timer(.24).timeout
	print("ARSENAL_AUDIO checks=",checks," mixed=",total_samples," peak=",max_peak," failures=",failures)
	quit(1 if failures else 0)
